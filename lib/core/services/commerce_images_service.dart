import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';

typedef RowData = Map<String, dynamic>;

class ImageFailure implements Exception {
  final int status;
  final bool planRequired;
  const ImageFailure(this.status) : planRequired = false;
  const ImageFailure._planRequired() : status = 403, planRequired = true;

  factory ImageFailure.fromResponse(http.Response response) {
    if (response.statusCode == 403) {
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is Map && body['code'] == 'IMAGE_PLAN_REQUIRED') {
          return const ImageFailure._planRequired();
        }
      } on FormatException {
        // A proxy or access filter may return plain text instead of JSON.
      }
    }
    return ImageFailure(response.statusCode);
  }
}

class CommerceImagesService {
  CommerceImagesService(this.company, this.language, {this.superUser = false});
  final String company, language;
  final bool superUser;
  final _auth = AuthService();
  static const prefix =
      'https://api.sixappback.com/private/api/commerce-images/file/';
  static final _pending = <String, Future<Uint8List>>{};
  static Future<Uint8List> privateBytes(String url) async {
    final company = await AuthService().getEmpresaId();
    if (company == null || !url.startsWith(prefix)) {
      throw const ImageFailure(403);
    }
    final id = url.substring(prefix.length);
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) throw const ImageFailure(400);
    final key = '$company/$id';
    return _pending.putIfAbsent(key, () async {
      try {
        return await CommerceImagesService(
          company,
          'en',
        ).request('GET', path: '/file/$id');
      } finally {
        _pending.remove(key);
      }
    });
  }

  Future<Uint8List> request(
    String method, {
    String path = '',
    RowData? body,
    Map<String, String>? fields,
    Uint8List? bytes,
    String mime = 'image/png',
  }) async {
    final token = await _auth.getAccessToken();
    if (token == null ||
        (!superUser &&
            (company.isEmpty || company != await _auth.getEmpresaId()))) {
      throw const ImageFailure(401);
    }
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/commerce-images${superUser ? '/super' : ''}$path',
    );
    final http.BaseRequest req;
    if (fields != null) {
      final form = http.MultipartRequest(method, uri)..fields.addAll(fields);
      if (bytes != null) {
        form.files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: 'image.${mime.split('/').last}',
            contentType: MediaType.parse(mime),
          ),
        );
      }
      req = form;
    } else {
      final r = http.Request(method, uri);
      if (body != null) {
        r.headers['content-type'] = 'application/json';
        r.body = jsonEncode(body);
      }
      req = r;
    }
    req.headers.addAll({
      'Authorization': 'Bearer $token',
      'Accept-Language': language,
      if (!superUser) 'idUnicoDaEmpresa': company,
    });
    final client = createHttpClient();
    try {
      final response = await http.Response.fromStream(
        await client.send(req).timeout(const Duration(seconds: 40)),
      );
      if (response.statusCode ~/ 100 != 2) {
        throw ImageFailure.fromResponse(response);
      }
      if (!superUser && company != await _auth.getEmpresaId()) {
        throw const ImageFailure(401);
      }
      return response.bodyBytes;
    } finally {
      client.close();
    }
  }

  Future<RowData> load() async =>
      jsonDecode(utf8.decode(await request('GET'))) as RowData;
}

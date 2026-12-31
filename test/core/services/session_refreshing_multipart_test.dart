import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/services/session_refreshing_http_client.dart';

void main() {
  test('preserva o boundary e o anexo nas duas tentativas autenticadas', () async {
    final attempts = <http.Request>[];
    final client = SessionRefreshingHttpClient(
      inner: MockClient((request) async {
        attempts.add(request);
        return http.Response('', attempts.length == 1 ? 401 : 201);
      }),
      refreshHandler: () => (_) async => 'novo',
    );
    addTearDown(client.close);
    final upload = http.MultipartRequest('POST', Uri.https('example.test', '/chat'))
      ..headers['Idempotency-Key'] = 'upload-1'
      ..headers['Authorization'] = 'Bearer inicial'
      ..files.add(http.MultipartFile.fromBytes('arquivos', [0, 128, 255],
          filename: 'foto.jpg'));
    final response = await client.send(upload);
    expect(response.statusCode, 201);
    expect(attempts, hasLength(2));
    for (final request in attempts) {
      final type = request.headers['content-type'];
      expect(type, startsWith('multipart/form-data; boundary='));
      final boundary = type!.split('boundary=').last;
      final body = latin1.decode(request.bodyBytes);
      expect(body, contains('--$boundary\r\n'));
      expect(body, contains('name="arquivos"; filename="foto.jpg"'));
      expect(body, contains(latin1.decode([0, 128, 255])));
      expect(body, endsWith('--$boundary--\r\n'));
    }
    expect(attempts.last.bodyBytes, attempts.first.bodyBytes);
    expect(attempts.last.headers['authorization'], 'Bearer novo');
  });
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import 'connection_monitor.dart';
import 'http_client_factory_stub.dart'
    if (dart.library.html) 'http_client_factory_web.dart';

class OperationCheck {
  OperationCheck(this.key, this.company, this.authorization);
  final String key;
  final String company;
  final String authorization;

  static final queue = ValueNotifier<List<OperationCheck>>([]);
  void enqueue() => queue.value = [...queue.value, this];
  void dismiss() => queue.value = queue.value.where((v) => v != this).toList();

  Future<bool> verify() async {
    final client = createPlatformHttpClient();
    try {
      for (var i = 0; i < 3; i++) {
        final result = await client
            .get(
              Uri.parse(
                '${AppConfig.baseUrl}/private/api/operation-receipts/$key',
              ),
              headers: {
                'Authorization': authorization,
                'idUnicoDaEmpresa': company,
              },
            )
            .timeout(const Duration(seconds: 5));
        if (result.statusCode != 200) return false;
        if (result.body == 'ACKNOWLEDGED') return true;
        if (result.body != 'PENDING') break;
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    } catch (_) {
      // Missing acknowledgement is never proof of failure.
    } finally {
      client.close();
    }
    return false;
  }
}

class ConnectionClient extends http.BaseClient {
  ConnectionClient(this.inner, this.monitor);
  final http.Client inner;
  final ConnectionMonitor monitor;
  static final cashChanged = ValueNotifier<int>(0);
  static final _critical = RegExp(
    r'^/(operacao/inserir|private/api/(caixa/(abrir|fechar|movimentos|vendas-nao-liquidadas)|agenda-financeira/(lancamentos2?|recebiveis-vendas)|produto/estoque/movimentacoes|devolucoes-produtos))(/|$)',
  );
  // Same session and payload while a submission is in flight, including calls
  // from different services. Release references as soon as the response ends.
  static final _inFlight = <http.Request>{};
  static String pending = 'Aguarde a confirmação da operação.';
  static String failure = 'Não foi possível conectar ao SixoApp.';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!request.url.hasAuthority ||
        request.url.origin != Uri.parse(AppConfig.baseUrl).origin) {
      return inner.send(request);
    }
    final write = const {
      'POST',
      'PUT',
      'PATCH',
      'DELETE',
    }.contains(request.method);
    final company = request.headers['idUnicoDaEmpresa'] ?? '';
    final auth = request.headers['Authorization'] ?? '';
    final private =
        auth.startsWith('Bearer ') && !request.url.path.startsWith('/public/');
    if (private && (monitor.blocked || (write && monitor.paused))) {
      throw http.ClientException(failure);
    }
    OperationCheck? operation;
    if (private &&
        write &&
        company.isNotEmpty &&
        _critical.hasMatch(request.url.path)) {
      if (OperationCheck.queue.value.any((item) => item.company == company)) {
        throw http.ClientException(pending);
      }
      if (request is http.Request) {
        final duplicate = _inFlight.any(
          (other) =>
              other.method == request.method &&
              other.url == request.url &&
              other.headers['idUnicoDaEmpresa'] == company &&
              other.headers['Authorization'] == auth &&
              other.headers['espacoFinanceiro'] ==
                  request.headers['espacoFinanceiro'] &&
              listEquals(other.bodyBytes, request.bodyBytes),
        );
        if (duplicate) throw http.ClientException(pending);
        _inFlight.add(request);
      }
      operation = OperationCheck(const Uuid().v4(), company, auth);
      request.headers['X-Six-Operation'] = operation.key;
    }
    try {
      final response =
          operation == null
              ? await inner.send(request)
              : await inner.send(request).timeout(const Duration(seconds: 45));
      if (response.statusCode >= 500) {
        monitor.check();
        operation?.enqueue();
      }
      if (private && write && response.statusCode >= 200 && response.statusCode < 300 &&
          RegExp(r'^/(operacao/inserir|private/api/(caixa|agenda-financeira/(lancamentos2?|recebiveis-vendas)|devolucoes-produtos|atendimentos-tecnicos))(/|$)').hasMatch(request.url.path)) {
        cashChanged.value++;
      }
      if (operation == null) return response;
      // A dropped response body is as ambiguous as lost headers.
      final bytes = await response.stream.toBytes().timeout(
        const Duration(seconds: 30),
      );
      return http.StreamedResponse(
        Stream.value(bytes),
        response.statusCode,
        headers: response.headers,
        contentLength: bytes.length,
        request: response.request,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (error) {
      if (error is! http.ClientException &&
          error is! TimeoutException &&
          error.runtimeType.toString() != 'SocketException') {
        rethrow;
      }
      monitor.suspect();
      if (operation != null &&
          !OperationCheck.queue.value.contains(operation)) {
        operation.enqueue();
      }
      throw http.ClientException(failure);
    } finally {
      if (operation != null) _inFlight.remove(request);
    }
  }

  @override
  void close() => inner.close();
}

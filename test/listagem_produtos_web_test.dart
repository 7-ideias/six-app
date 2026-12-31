import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/services/produtos/listagem_produtos_web.dart';

void main() {
  const settings = {
    'sort': 'price',
    'desc': true,
    'columns': ['price', 'sku'],
    'size': 24,
  };
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'accessToken': 'token-test',
      'idUnicoDaEmpresa': 'loja',
      'userData': '{"id":"ana"}',
    }),
  );
  test('Sincroniza em outro navegador e separa empresas', () async {
    final server = <String, String>{};
    ListagemProdutosWeb open() => ListagemProdutosWeb(
      client: MockClient((r) async {
        final company = r.headers['idUnicoDaEmpresa']!;
        if (r.method == 'POST') {
          expect(r.url.queryParameters['produtosWeb'], 'true');
          server[company] = r.body;
          return http.Response('', 200);
        }
        expect(r.url.path, endsWith('/produtos/web/preferencias'));
        return http.Response(server[company] ?? '{}', 200);
      }),
    );
    final first = open();
    await first.restore((_) {});
    await first.save(settings);
    first.dispose();
    final local = await SharedPreferences.getInstance();
    await local.remove(jsonEncode(['produtos.web', 'ana', 'loja']));
    final second = open();
    Map<String, dynamic> found = {};
    await second.restore((data) => found = data);
    expect(found, settings);
    await local.setString('idUnicoDaEmpresa', 'outra');
    await expectLater(second.save(settings), throwsStateError);
    second.dispose();
    final third = open();
    await third.restore((data) => expect(data, isEmpty));
    third.dispose();
  });

  test('menu de cadastro usa preferências separadas da listagem', () async {
    final remote = <String, String>{};
    ListagemProdutosWeb open() => ListagemProdutosWeb(
      cadastro: true,
      client: MockClient((r) async {
        final empresa = r.headers['idUnicoDaEmpresa']!;
        if (r.method == 'POST') {
          expect(r.url.queryParameters['produtosCadastroWeb'], 'true');
          remote[empresa] = r.body;
          return http.Response('', 200);
        }
        expect(r.url.queryParameters['cadastro'], 'true');
        return http.Response(remote[empresa] ?? '{}', 200);
      }),
    );
    final first = open();
    await first.restore((_) {});
    await first.save({'menuRecolhido': true});
    first.dispose();
    final cache = await SharedPreferences.getInstance();
    await cache.remove(jsonEncode(['produtos.cadastro.web', 'ana', 'loja']));
    final second = open();
    Map<String, dynamic> found = {};
    await second.restore((data) => found = data);
    expect(found, {'menuRecolhido': true});
    second.dispose();
    expect(cache.getString(jsonEncode(['produtos.web', 'ana', 'loja'])), isNull);
  });

  test('Leitura lenta não sobrescreve a escolha mais recente', () async {
    final started = Completer<void>();
    final pending = Completer<http.Response>();
    final api = ListagemProdutosWeb(
      client: MockClient((r) async {
        if (r.method == 'POST') return http.Response('', 200);
        started.complete();
        return pending.future;
      }),
    );
    final restore = api.restore((data) => expect(data, isEmpty));
    await started.future;
    await api.save(settings);
    pending.complete(http.Response('{"sort":"product"}', 200));
    await restore;
    api.dispose();
  });

  test(
    'diretório sincroniza preferências separadas por plataforma e comércio',
    () async {
      for (final platform in ['web', 'mobile']) {
        final requests = <String>[];
        final prefs = ListagemProdutosWeb(
          directoryPlatform: platform,
          client: MockClient((r) async {
            expect(
              r.url.path,
              endsWith('/admin/diretorio/preferencias/$platform'),
            );
            expect(r.headers['idUnicoDaEmpresa'], 'loja');
            requests.add(r.method);
            return http.Response('{}', 200);
          }),
        );
        await prefs.restore((_) {});
        await prefs.save({
          'columns': ['name', 'total'],
          'sort': 'total',
          'desc': true,
        });
        expect(requests, ['GET', 'POST']);
        prefs.dispose();
      }
    },
  );
}

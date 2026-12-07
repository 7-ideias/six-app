import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/rascunhos_atendimento.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'userData': '{"keycloakId":"usuario-1"}',
      'idUnicoDaEmpresa': 'loja-1',
    });
  });

  test('persiste formulários incompletos e remove apenas o concluído', () async {
    final store = RascunhosAtendimento();
    expect(await store.listar(), isEmpty);
    final primeiro = await store.salvar(null, {'etapa': 0});
    final segundo = await store.salvar(null, {'etapa': 2});
    final reaberto = RascunhosAtendimento();
    expect(await reaberto.listar(), hasLength(2));
    await reaberto.salvar(segundo, {'etapa': 3, 'campos': {'marca': 'ABC'}});
    await reaberto.remover(primeiro);
    final restante = (await store.listar()).single;
    expect(restante.chave, segundo);
    expect(restante.dados['etapa'], 3);
    expect(restante.dados['campos'], {'marca': 'ABC'});
  });

  test('isola rascunhos por usuário e empresa', () async {
    final store = RascunhosAtendimento();
    await store.listar();
    final chave = await store.salvar(null, {'etapa': 1});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('idUnicoDaEmpresa', 'loja-2');
    await expectLater(store.salvar(null, {'etapa': 0}), throwsStateError);
    expect(await RascunhosAtendimento().listar(), isEmpty);
    await prefs.setString('idUnicoDaEmpresa', 'loja-1');
    await prefs.setString('userData', '{"keycloakId":"usuario-2"}');
    expect(await RascunhosAtendimento().listar(), isEmpty);
    await expectLater(store.remover(chave), throwsStateError);
  });
}

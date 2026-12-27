import 'package:sixpos/presentation/components/nomes_lancamento.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/alteracoes_pessoas.dart';
import 'package:sixpos/data/models/cliente_usuario_model.dart';
import 'package:sixpos/data/models/venda_nao_liquidada_models.dart';
import 'package:sixpos/data/services/cliente_usuario/cliente_usuario_api_client.dart';
import 'package:sixpos/data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import 'package:sixpos/domain/services/atendimento_tecnico/rascunhos_atendimento.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class _Acesso extends ColaboradorAutorizacoesProvider {
  @override
  String get empresaIdCarregada => empresa;
  String empresa = 'loja';
}

class _Lista extends StatefulWidget {
  const _Lista(this.reler);
  final Future<void> Function(CadastroAlterado) reler;

  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> with NomesAtuais<_Lista> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) => widget.reler(tipo);

  @override
  Widget build(BuildContext context) => const Text('Lista');
}

void main() {
  test('rascunho prioriza cliente pelo ID e preserva o conteúdo salvo', () {
    const item = RascunhoAtendimento('chave', {
      'cliente': '1',
      'nomeCliente': 'Antes',
    });
    expect(item.nomeClienteAtual({'1': ' Atual ', '2': 'Outra'}), 'Atual');
    expect(item.nomeClienteAtual({'2': 'Outra'}), 'Antes');
    expect(item.nomeClienteAtual({'1': '  '}), 'Antes');
    expect(item.dados['nomeCliente'], 'Antes');
  });

  test('retomada exige mesmo cliente e recebimento e preserva o saldo', () {
    VendaNaoLiquidadaModel venda(String id, String cliente, String nome) =>
        VendaNaoLiquidadaModel.fromJson({
          'idRecebimento': id,
          'idCliente': cliente,
          'nomeCliente': nome,
          'valorAberto': 42,
        });
    final antiga = venda('1', 'A', 'Antes');
    expect(
      antiga.nomeClienteRevalidado([
        venda('2', 'A', 'X'),
        venda('1', 'B', 'Y'),
      ]),
      isNull,
    );
    expect(antiga.nomeClienteRevalidado([venda('1', 'A', 'José')]), 'José');
    expect(antiga.valorAberto, 42);
  });

  test(
    'edição confirmada invalida a empresa correta, inclusive sem corpo e com acentos',
    () async {
      final eventos = <CadastroAlterado>[];
      final sub = AlteracoesPessoas.eventos.listen((e) {
        expect(e.empresa, 'loja');
        eventos.add(e.tipo);
      });
      addTearDown(sub.cancel);
      final api = HttpClienteUsuarioApiClient(
        httpClient: MockClient(
          (req) async => http.Response.bytes(
            utf8.encode('{"id":"1","nome":"João 新"}'),
            200,
          ),
        ),
        accessTokenProvider: () async => 'token',
        empresaIdProvider: () async => 'loja',
      );
      final retorno = await api.atualizarClienteUsuario(
        '1',
        ClienteUsuario.fromJson({'nome': 'Antes'}).toRequest(),
      );
      expect(retorno.nome, 'João 新');
      final colaborador = HttpColaboradorUsuarioApiClient(
        httpClient: MockClient((_) async => http.Response('', 204)),
        accessTokenProvider: () async => 'token',
        empresaIdProvider: () async => 'loja',
      );
      await colaborador.editarColaborador({});
      await Future<void>.delayed(Duration.zero);
      expect(eventos, [CadastroAlterado.cliente, CadastroAlterado.colaborador]);
    },
  );

  test('recusa de gravação não dispara atualização', () async {
    final eventos = <CadastroAlterado>[];
    final sub = AlteracoesPessoas.eventos.listen((e) => eventos.add(e.tipo));
    addTearDown(sub.cancel);
    final api = HttpColaboradorUsuarioApiClient(
      httpClient: MockClient((_) async => http.Response('', 403)),
      accessTokenProvider: () async => 'token',
      empresaIdProvider: () async => 'loja',
    );
    await expectLater(
      api.editarColaborador({}),
      throwsA(isA<ColaboradorUsuarioApiException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(eventos, isEmpty);
  });

  testWidgets('agrupa edições, ignora outro comércio e cancela assinaturas', (
    tester,
  ) async {
    final tipos = <CadastroAlterado>[];
    await tester.pumpWidget(
      ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
        create: (_) => _Acesso(),
        child: MaterialApp(home: _Lista((tipo) async => tipos.add(tipo))),
      ),
    );
    AlteracoesPessoas.informar('outra', CadastroAlterado.cliente);
    await tester.pumpAndSettle();
    expect(tipos, isEmpty);
    AlteracoesPessoas.informar('loja', CadastroAlterado.cliente);
    AlteracoesPessoas.informar('loja', CadastroAlterado.colaborador);
    await tester.pumpAndSettle();
    expect(tipos, [CadastroAlterado.ambos]);
    await tester.pumpWidget(const SizedBox());
    AlteracoesPessoas.informar('loja', CadastroAlterado.cliente);
    await tester.pumpAndSettle();
    expect(tipos, hasLength(1));
  });

  testWidgets('adiar a leitura até a rota voltar ao primeiro plano', (
    tester,
  ) async {
    final tipos = <CadastroAlterado>[];
    await tester.pumpWidget(
      MaterialApp(home: _Lista((tipo) async => tipos.add(tipo))),
    );
    final nav = Navigator.of(tester.element(find.text('Lista')));
    unawaited(
      nav.push<void>(MaterialPageRoute(builder: (_) => const Text('Edição'))),
    );
    await tester.pumpAndSettle();
    AlteracoesPessoas.informar('loja', CadastroAlterado.cliente);
    await tester.pumpAndSettle();
    expect(tipos, isEmpty);
    nav.pop();
    await tester.pumpAndSettle();
    expect(tipos, [CadastroAlterado.cliente]);
  });

  testWidgets('retomar o app revalida as duas categorias uma vez', (
    tester,
  ) async {
    final tipos = <CadastroAlterado>[];
    await tester.pumpWidget(
      MaterialApp(home: _Lista((tipo) async => tipos.add(tipo))),
    );
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
      await tester.pumpAndSettle();
    }
    expect(tipos, [CadastroAlterado.ambos]);
  });

  test('preserva texto editado e não associa clientes de outro ID', () {
    final contato = TextEditingController(text: 'Antes');
    final responsavel = TextEditingController(text: 'Primeiro');
    addTearDown(contato.dispose);
    addTearDown(responsavel.dispose);
    final nomes = NomesLancamento()..registrar(contato.text, responsavel.text);
    void atualizar(String id) => nomes.atualizar(
      {
        'contato': {'id': id, 'nome': 'Depois', 'tipo': 'CLIENTE'},
        'responsavel': {'nome': 'Segundo'},
      },
      idContato: '1',
      contato: contato,
      responsavel: responsavel,
    );
    atualizar('2');
    expect(contato.text, 'Antes');
    expect(responsavel.text, 'Segundo');
    responsavel.text = 'Manual';
    atualizar('1');
    expect(contato.text, 'Depois');
    expect(responsavel.text, 'Manual');
  });

  testWidgets('descarta evento pendente se o comércio mudou', (tester) async {
    final acesso = _Acesso();
    final tipos = <CadastroAlterado>[];
    await tester.pumpWidget(
      ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
        create: (_) => acesso,
        child: MaterialApp(home: _Lista((tipo) async => tipos.add(tipo))),
      ),
    );
    final nav = Navigator.of(tester.element(find.text('Lista')));
    unawaited(
      nav.push<void>(MaterialPageRoute(builder: (_) => const Text('Edição'))),
    );
    await tester.pumpAndSettle();
    AlteracoesPessoas.informar('loja', CadastroAlterado.cliente);
    await tester.pumpAndSettle();
    acesso.empresa = 'outra';
    nav.pop();
    await tester.pumpAndSettle();
    expect(tipos, isEmpty);
  });
}

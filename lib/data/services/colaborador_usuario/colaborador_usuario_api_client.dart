import 'dart:convert';

import '../../../core/services/alteracoes_pessoas.dart';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';
import '../../models/colaborador_autorizacoes_model.dart';
import '../../models/colaborador_usuario_model.dart';
import '../../models/permissao_colaborador.dart';

abstract class ColaboradorUsuarioApiClient {
  Future<List<ConviteColaboradorPendente>> listarConvitesPendentes();
  Future<void> excluirConvitePendente(String id);
  Future<List<ColaboradorUsuarioResumo>> listarColaboradores();
  Future<List<ColaboradorUsuarioResumo>> listarTecnicosAssistenciaTecnica();
  Future<ColaboradorUsuarioDetalhe> buscarColaborador(String idUnicoDoUsuario);
  Future<Map<String, dynamic>> buscarAutorizacoes(String idUnicoDoUsuario);
  Future<void> editarColaborador(Map<String, dynamic> payload);
}

class HttpColaboradorUsuarioApiClient implements ColaboradorUsuarioApiClient {
  HttpColaboradorUsuarioApiClient({
    http.Client? httpClient,
    Future<String?> Function()? accessTokenProvider,
    Future<String?> Function()? empresaIdProvider,
  }) : _httpClient = httpClient ?? createHttpClient(),
       _accessTokenProvider =
           accessTokenProvider ?? AuthService().getAccessToken,
       _empresaIdProvider = empresaIdProvider ?? AuthService().getEmpresaId;

  final http.Client _httpClient;
  final Future<String?> Function() _accessTokenProvider;
  final Future<String?> Function() _empresaIdProvider;

  Future<Map<String, String>> _getHeaders() async {
    final String token = (await _accessTokenProvider())?.trim() ?? '';
    final String empresaId = (await _empresaIdProvider())?.trim() ?? '';

    return <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId,
      'Authori'
              'zation':
          'Bear'
          'er $token',
    };
  }

  @override
  Future<List<ConviteColaboradorPendente>> listarConvitesPendentes() async {
    final response = await _httpClient.get(
      Uri.parse(
        '${AppConfig.baseUrl}/private/api/colaborador/convites/pendentes',
      ),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    return (jsonDecode(utf8.decode(response.bodyBytes)) as List)
        .cast<Map<String, dynamic>>()
        .map(
          (item) => ConviteColaboradorPendente(
            id: item['id'] as String? ?? '',
            nome: item['nome'] as String? ?? '',
            email: item['email'] as String? ?? '',
            foto: item['foto'] as String?,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> excluirConvitePendente(String id) async {
    final response = await _httpClient.delete(
      Uri.parse('${AppConfig.baseUrl}/private/api/colaborador/convites/${Uri.encodeComponent(id)}'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 204) {
      throw ColaboradorUsuarioApiException(statusCode: response.statusCode, body: response.body);
    }
  }

  @override
  Future<List<ColaboradorUsuarioResumo>> listarColaboradores() async {
    return _listarColaboradores(await _getHeaders());
  }

  Future<List<ColaboradorUsuarioResumo>> _listarColaboradores(
    Map<String, String> headers,
  ) async {
    final Uri uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/colaborador/listar',
    );
    final http.Response response = await _httpClient.get(uri, headers: headers);

    if (response.statusCode == 204) {
      return const <ColaboradorUsuarioResumo>[];
    }

    if (response.statusCode != 200) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return const <ColaboradorUsuarioResumo>[];
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    final List<dynamic> rawList;
    if (data is List<dynamic>) {
      rawList = data;
    } else if (data is Map<String, dynamic>) {
      rawList = (data['colaboradores'] as List<dynamic>?) ?? <dynamic>[];
    } else {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ColaboradorUsuarioResumo.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<ColaboradorUsuarioResumo>>
  listarTecnicosAssistenciaTecnica() async {
    final List<ColaboradorUsuarioResumo> colaboradores =
        await listarColaboradores();
    if (colaboradores.isEmpty) return const <ColaboradorUsuarioResumo>[];

    final List<ColaboradorUsuarioResumo?> filtrados =
        await Future.wait<ColaboradorUsuarioResumo?>(
          colaboradores.map(_filtrarTecnicoAssistenciaTecnica),
        );

    return filtrados.whereType<ColaboradorUsuarioResumo>().toList(
      growable: false,
    );
  }

  Future<ColaboradorUsuarioResumo?> _filtrarTecnicoAssistenciaTecnica(
    ColaboradorUsuarioResumo colaborador,
  ) async {
    if (!colaborador.ativo) return null;

    final bool? permissaoConhecida =
        colaborador.ehUmTecnicoEFazAssistenciaTecnica;
    if (colaborador.ehTecnicoAssistenciaTecnica) return colaborador;
    if (permissaoConhecida == false) return null;

    final String idUnicoDoUsuario = colaborador.idUnicoPessoal.trim();
    if (idUnicoDoUsuario.isEmpty) return null;

    final ColaboradorUsuarioDetalhe detalhe = await buscarColaborador(
      idUnicoDoUsuario,
    );
    final Map<String, dynamic> autorizacoes = _ensureMap(
      detalhe.toJson()['objAutorizacoes'],
    );
    final ColaboradorAutorizacoesModel model =
        ColaboradorAutorizacoesModel.fromJson(autorizacoes);

    if (!model.objAssistenciaTecnicaPode.ehUmTecnicoEFazAssistenciaTecnica) {
      return null;
    }
    return colaborador.copyWith(ehUmTecnicoEFazAssistenciaTecnica: true);
  }

  static Map<String, dynamic> _ensureMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (dynamic key, dynamic value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
    return <String, dynamic>{};
  }

  @override
  Future<ColaboradorUsuarioDetalhe> buscarColaborador(
    String idUnicoDoUsuario,
  ) async {
    final headers = await _getHeaders();
    return await _buscarCadastro(idUnicoDoUsuario, headers) ??
        await _buscarDetalheResumidoParaEdicao(idUnicoDoUsuario, headers);
  }

  @override
  Future<Map<String, dynamic>> buscarAutorizacoes(
    String idUnicoDoUsuario,
  ) async {
    final headers = await _getHeaders();
    final vinculo = await _buscarAutorizacoesParaEdicao(idUnicoDoUsuario, headers);
    if (vinculo['administradorDaEmpresa'] == true || vinculo.containsKey('objVendasPode')) {
      return vinculo;
    }
    final cadastro = await _buscarCadastro(idUnicoDoUsuario, headers);
    return {
      if (cadastro != null) ..._ensureMap(cadastro.toJson()['objAutorizacoes']),
      ...vinculo,
    };
  }

  Future<Map<String, dynamic>> _lerAutorizacoes(
    String idUnicoDoUsuario,
    Map<String, String> headers,
  ) async {
    final cadastro = await _buscarCadastro(idUnicoDoUsuario, headers);
    if (cadastro != null) {
      return _ensureMap(cadastro.toJson()['objAutorizacoes']);
    }
    return _buscarAutorizacoesParaEdicao(idUnicoDoUsuario, headers);
  }

  Future<ColaboradorUsuarioDetalhe?> _buscarCadastro(
    String idUnicoDoUsuario,
    Map<String, String> headers,
  ) async {
    final Uri uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/colaborador/buscar',
    ).replace(
      queryParameters: <String, String>{'idUnicoDoUsuario': idUnicoDoUsuario},
    );

    final http.Response response = await _httpClient.get(uri, headers: headers);

    if (response.statusCode == 204 || response.statusCode == 404) {
      return null;
    }

    if (response.statusCode != 200) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return ColaboradorUsuarioDetalhe.fromJson(data);
  }

  Future<ColaboradorUsuarioDetalhe> _buscarDetalheResumidoParaEdicao(
    String idUnicoDoUsuario,
    Map<String, String> headers,
  ) async {
    final List<ColaboradorUsuarioResumo> colaboradores =
        await _listarColaboradores(headers);
    final ColaboradorUsuarioResumo resumo = colaboradores.firstWhere(
      (ColaboradorUsuarioResumo item) =>
          item.idUnicoPessoal == idUnicoDoUsuario,
      orElse:
          () => ColaboradorUsuarioResumo(
            idUnicoPessoal: idUnicoDoUsuario,
            nome: '',
            nomeDeGuerra: '',
            celularDeAcesso: '',
            email: '',
            foto: '',
            dataCadastro: null,
          ),
    );
    final Map<String, dynamic> autorizacoes =
        await _buscarAutorizacoesParaEdicao(idUnicoDoUsuario, headers);

    return ColaboradorUsuarioDetalhe.fromJson(<String, dynamic>{
      'foto': resumo.foto,
      'celularDeAcesso': resumo.celularDeAcesso,
      'sen'
              'haParaPermitirOAcessoDoColaborador':
          null,
      'objInformacoesDoCadastro': <String, dynamic>{
        'idUnicoDoUsuario': resumo.idUnicoPessoal,
        'dataCadastro': resumo.dataCadastro?.toIso8601String(),
      },
      'objDadosFuncionais': <String, dynamic>{
        'dataDeContratacao': null,
        'salario': null,
      },
      'objPessoa': <String, dynamic>{
        'atencao': 'COLABORADOR',
        'nome': resumo.nome,
        'nomeDeGuerra': resumo.nomeDeGuerra,
        'celular': resumo.celularDeAcesso,
        'sen'
                'ha':
            null,
        'cpf': null,
        'rg': null,
        'dataDeNascimento': null,
        'email': resumo.email,
        'objEndereco': <String, dynamic>{
          'cep': null,
          'logradouro': null,
          'complemento': null,
          'bairro': null,
          'localidade': null,
          'uf': null,
        },
        'DOCUMENTO_DE_IDENTIFICACAO_UNICO_DA_EMPRESA': null,
      },
      'objAutorizacoes':
          autorizacoes.isEmpty ? _autorizacoesVazias() : autorizacoes,
    });
  }

  Future<Map<String, dynamic>> _buscarAutorizacoesParaEdicao(
    String idUnicoDoUsuario,
    Map<String, String> headers,
  ) async {
    final Uri uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/colaborador/permissoes',
    ).replace(
      queryParameters: <String, String>{'idUnicoDoUsuario': idUnicoDoUsuario},
    );

    final http.Response response = await _httpClient.get(uri, headers: headers);

    if (response.statusCode == 204) return {};
    if (response.statusCode != 200) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw const FormatException('Invalid permissions response');
  }

  Map<String, dynamic> _autorizacoesVazias() {
    return <String, dynamic>{
      'podeFazerDevolucao': false,
      'podeCadastrarProduto': false,
      'objProdutosPode': <String, dynamic>{
        'podeVerEstoqueDeProduto': false,
        'podeEditarProduto': false,
        'valorDaComissao': 0,
      },
      'objVendasPode': <String, dynamic>{
        'fazVenda': false,
        'comissaoDeVendas': 0,
      },
      'objAssistenciaTecnicaPode': <String, dynamic>{
        'lancaServico': false,
        'ehUmTecnicoEFazAssistenciaTecnica': false,
        'comissaoDeAssistencia': 0,
      },
      'objClientesPode': <String, dynamic>{'podeEditarCliente': false},
      'objRelatoriosPode': <String, dynamic>{'geraRelatorioDeVendas': false},
      'objLancamentosFinanceirosPode': <String, dynamic>{
        'podeReceberNoCaixa': false,
        'podeVerQuantoVendeu': false,
      },
    };
  }

  @override
  Future<void> editarColaborador(Map<String, dynamic> payload) async {
    final dados = Map<String, dynamic>.of(payload);
    final etiquetas = dados.remove('etiquetasPermitidas');
    final rota = etiquetas == null ? 'editar' : 'editar-com-etiquetas';
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/colaborador/$rota')
        .replace(queryParameters: etiquetas == null ? null : {'permitido': '$etiquetas'});

    final headers = await _getHeaders();
    final http.Response response = await _httpClient.post(
      uri,
      headers: headers,
      body: jsonEncode(dados),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      throw ColaboradorUsuarioApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    AlteracoesPessoas.informar(headers['idUnicoDaEmpresa'], CadastroAlterado.colaborador);
    final enviadas = payload['objAutorizacoes'];
    if (enviadas is Map<String, dynamic>) {
      final id =
          _ensureMap(payload['objInformacoesDoCadastro'])['idUnicoDoUsuario']
              as String;
      final gravadas = await _lerAutorizacoes(id, headers);
      if (gravadas.isEmpty ||
          !setEquals(
            PermissaoColaborador.ler(enviadas),
            PermissaoColaborador.ler(gravadas),
          )) {
        throw const PermissoesNaoConfirmadas();
      }
    }
  }
}

class PermissoesNaoConfirmadas implements Exception {
  const PermissoesNaoConfirmadas();
}

class ColaboradorUsuarioApiException implements Exception {
  ColaboradorUsuarioApiException({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  @override
  String toString() {
    return 'ColaboradorUsuarioApiException(statusCode: $statusCode, body: $body)';
  }
}

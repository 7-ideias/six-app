import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'admin_cockpit_snapshot.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import '../../data/models/agenda_email_models.dart';

enum AdminRequestWindowUnit {
  minutes('MINUTES'),
  hours('HOURS');

  const AdminRequestWindowUnit(this.apiValue);

  final String apiValue;

  static AdminRequestWindowUnit fromApiValue(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'HOURS':
        return AdminRequestWindowUnit.hours;
      case 'MINUTES':
      default:
        return AdminRequestWindowUnit.minutes;
    }
  }
}

class AdminActuatorResumo {
  const AdminActuatorResumo({
    required this.status,
    required this.uptimeSegundos,
    required this.memoriaHeapUsadaBytes,
    required this.memoriaHeapMaxBytes,
    required this.memoriaNonHeapUsadaBytes,
    required this.memoriaNonHeapMaxBytes,
    required this.threadsAtivas,
    required this.threadsPico,
    required this.threadsDaemon,
    required this.processadoresDisponiveis,
    required this.cargaSistema,
    required this.versaoJava,
  });

  final String status;
  final int uptimeSegundos;
  final int memoriaHeapUsadaBytes;
  final int memoriaHeapMaxBytes;
  final int memoriaNonHeapUsadaBytes;
  final int memoriaNonHeapMaxBytes;
  final int threadsAtivas;
  final int threadsPico;
  final int threadsDaemon;
  final int processadoresDisponiveis;
  final double cargaSistema;
  final String versaoJava;

  factory AdminActuatorResumo.fromJson(Map<String, dynamic> json) =>
      AdminActuatorResumo(
        status: json['status']?.toString() ?? 'UNKNOWN',
        uptimeSegundos: _toInt(json['uptimeSegundos']),
        memoriaHeapUsadaBytes: _toInt(json['memoriaHeapUsadaBytes']),
        memoriaHeapMaxBytes: _toInt(json['memoriaHeapMaxBytes']),
        memoriaNonHeapUsadaBytes: _toInt(json['memoriaNonHeapUsadaBytes']),
        memoriaNonHeapMaxBytes: _toInt(json['memoriaNonHeapMaxBytes']),
        threadsAtivas: _toInt(json['threadsAtivas']),
        threadsPico: _toInt(json['threadsPico']),
        threadsDaemon: _toInt(json['threadsDaemon']),
        processadoresDisponiveis: _toInt(json['processadoresDisponiveis']),
        cargaSistema: _toDouble(json['cargaSistema']),
        versaoJava: json['versaoJava']?.toString() ?? '-',
      );

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
  static double _toDouble(dynamic value) =>
      value is num
          ? value.toDouble()
          : double.tryParse(value?.toString() ?? '') ?? 0;
}

class AdminBancoDadosResumo {
  const AdminBancoDadosResumo({
    required this.nome,
    required this.tamanhoDadosBytes,
    required this.tamanhoArmazenadoBytes,
    required this.tamanhoIndicesBytes,
    required this.tamanhoTotalBytes,
    this.available,
    required this.quantidadeColecoes,
    required this.quantidadeObjetos,
  });

  final String nome;
  final int tamanhoDadosBytes;
  final int tamanhoArmazenadoBytes;
  final int tamanhoIndicesBytes;
  final int tamanhoTotalBytes;
  final bool? available;
  final int quantidadeColecoes;
  final int quantidadeObjetos;

  factory AdminBancoDadosResumo.fromJson(Map<String, dynamic> json) =>
      AdminBancoDadosResumo(
        available: json['available'] as bool?,
        nome: json['nome']?.toString() ?? 'MongoDB',
        tamanhoDadosBytes: _toInt(json['tamanhoDadosBytes']),
        tamanhoArmazenadoBytes: _toInt(json['tamanhoArmazenadoBytes']),
        tamanhoIndicesBytes: _toInt(json['tamanhoIndicesBytes']),
        tamanhoTotalBytes: _toInt(json['tamanhoTotalBytes']),
        quantidadeColecoes: _toInt(json['quantidadeColecoes']),
        quantidadeObjetos: _toInt(json['quantidadeObjetos']),
      );

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
}

class AdminRequestStatusResumo {
  const AdminRequestStatusResumo({
    required this.status200,
    required this.status400,
    required this.status500,
    required this.janelaValor,
    required this.janelaUnidade,
  });

  final int status200;
  final int status400;
  final int status500;
  final int janelaValor;
  final AdminRequestWindowUnit janelaUnidade;

  factory AdminRequestStatusResumo.fromJson(Map<String, dynamic> json) =>
      AdminRequestStatusResumo(
        status200: _toInt(json['status200']),
        status400: _toInt(json['status400']),
        status500: _toInt(json['status500']),
        janelaValor: _toInt(json['janelaValor']),
        janelaUnidade: AdminRequestWindowUnit.fromApiValue(
          json['janelaUnidade']?.toString(),
        ),
      );

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
}

class AdminPortalResumo {
  const AdminPortalResumo({
    required this.totalEmpresasCadastradas,
    required this.totalEmpresasAtivas,
    this.bancosDeDados = const <AdminBancoDadosResumo>[],
    this.actuator,
    this.cockpit,
    this.requestsHttp,
  });

  final int totalEmpresasCadastradas;
  final int totalEmpresasAtivas;
  final List<AdminBancoDadosResumo> bancosDeDados;
  final AdminCockpitSnapshot? cockpit;
  final AdminActuatorResumo? actuator;
  final AdminRequestStatusResumo? requestsHttp;

  factory AdminPortalResumo.fromJson(Map<String, dynamic> json) {
    final dynamic bancosRaw = json['bancosDeDados'];
    final dynamic actuatorRaw = json['actuator'];
    final dynamic requestsRaw = json['requestsHttp'];
    return AdminPortalResumo(
      totalEmpresasCadastradas: _toInt(json['totalEmpresasCadastradas']),
      totalEmpresasAtivas: _toInt(json['totalEmpresasAtivas']),
      bancosDeDados:
          bancosRaw is List
              ? bancosRaw
                  .whereType<Map<String, dynamic>>()
                  .map(AdminBancoDadosResumo.fromJson)
                  .toList(growable: false)
              : const <AdminBancoDadosResumo>[],
      cockpit:
          json['cockpit'] is Map<String, dynamic>
              ? AdminCockpitSnapshot.fromJson(json['cockpit'])
              : null,
      actuator:
          actuatorRaw is Map<String, dynamic>
              ? AdminActuatorResumo.fromJson(actuatorRaw)
              : null,
      requestsHttp:
          requestsRaw is Map<String, dynamic>
              ? AdminRequestStatusResumo.fromJson(requestsRaw)
              : null,
    );
  }

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
}

class AdminEmpresaAtiva {
  const AdminEmpresaAtiva({
    required this.idUnicoDaEmpresa,
    required this.nomeEmpresa,
    required this.nomeFantasia,
    required this.documentoNoBrasilCNPJ,
    required this.ativo,
    required this.dataCadastro,
    required this.usuarios,
  });

  final String idUnicoDaEmpresa;
  final String nomeEmpresa;
  final String nomeFantasia;
  final String documentoNoBrasilCNPJ;
  final bool ativo;
  final DateTime? dataCadastro;
  final List<AdminUsuarioEmpresaAtiva> usuarios;

  String get nomeExibicao {
    if (nomeFantasia.trim().isNotEmpty) return nomeFantasia.trim();
    if (nomeEmpresa.trim().isNotEmpty) return nomeEmpresa.trim();
    return idUnicoDaEmpresa;
  }

  factory AdminEmpresaAtiva.fromJson(Map<String, dynamic> json) {
    final dynamic usuariosRaw = json['usuarios'];
    return AdminEmpresaAtiva(
      idUnicoDaEmpresa: json['idUnicoDaEmpresa']?.toString() ?? '',
      nomeEmpresa: json['nomeEmpresa']?.toString() ?? '',
      nomeFantasia: json['nomeFantasia']?.toString() ?? '',
      documentoNoBrasilCNPJ: json['documentoNoBrasilCNPJ']?.toString() ?? '',
      ativo: json['ativo'] == true,
      dataCadastro: _parseDate(json['dataCadastro']),
      usuarios:
          usuariosRaw is List
              ? usuariosRaw
                  .whereType<Map<String, dynamic>>()
                  .map(AdminUsuarioEmpresaAtiva.fromJson)
                  .toList(growable: false)
              : const <AdminUsuarioEmpresaAtiva>[],
    );
  }
}

class AdminCommerce {
  final String id, name, code;
  final Map<String, String> names;
  final DateTime? registered, paidAt, expires, trialUntil, manualUntil;
  final bool paid, trial, manual;
  final int version;
  bool get indefinite => manual && manualUntil == null;
  bool wouldBlock(DateTime now) =>
      !(expires?.isAfter(now) ?? false) && !(trialUntil?.isAfter(now) ?? false);
  String plan(String locale) =>
      names[locale] ??
      names.entries
          .where((e) => e.key.split('-').first == locale.split('-').first)
          .firstOrNull
          ?.value ??
      code;
  AdminCommerce.fromJson(Map<String, dynamic> m)
    : id = m['id'],
      name = m['nome'],
      code = m['plano'] ?? '',
      names = Map<String, String>.from(m['nomesPlano'] ?? {}),
      registered = _parseDate(m['cadastro']),
      paidAt = _parseDate(m['pagamento']),
      expires = _parseDate(m['vencimento']),
      trialUntil = _parseDate(m['testeAte']),
      manualUntil = _parseDate(m['manualAte']),
      paid = m['pago'] == true,
      trial = m['teste'] == true,
      manual = m['manual'] == true,
      version = m['versao'] ?? 0;
}

class AdminUsuarioEmpresaAtiva {
  const AdminUsuarioEmpresaAtiva({
    required this.idUnicoDoUsuario,
    required this.keycloakId,
    required this.nome,
    required this.email,
    required this.celular,
    required this.tipoDoAssinante,
    required this.papel,
    required this.status,
    required this.dataCadastro,
    required this.fezOnboardingInicial,
    this.ultimoLoginEm,
    this.planoPago = false,
    this.liberacaoManualAtiva = false,
    this.admins = const [],
    this.staff = 0,
    this.hasAccounts = false,
  });

  final String idUnicoDoUsuario;
  final String keycloakId;
  final String nome;
  final String email;
  final String celular;
  final String tipoDoAssinante;
  final String papel;
  final String status;
  final DateTime? dataCadastro;
  final bool fezOnboardingInicial;
  final DateTime? ultimoLoginEm;
  final bool planoPago;
  final bool liberacaoManualAtiva;
  final List<AdminCommerce> admins;
  final int staff;
  final bool hasAccounts;

  String get identificador =>
      idUnicoDoUsuario.trim().isNotEmpty
          ? idUnicoDoUsuario.trim()
          : keycloakId.trim();

  String get nomeExibicao {
    if (nome.trim().isNotEmpty) return nome.trim();
    if (email.trim().isNotEmpty) return email.trim();
    if (celular.trim().isNotEmpty) return celular.trim();
    if (idUnicoDoUsuario.trim().isNotEmpty) return idUnicoDoUsuario.trim();
    return keycloakId.trim();
  }

  factory AdminUsuarioEmpresaAtiva.fromJson(Map<String, dynamic> json) {
    return AdminUsuarioEmpresaAtiva(
      idUnicoDoUsuario: json['idUnicoDoUsuario']?.toString() ?? '',
      keycloakId: json['keycloakId']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      celular: json['celular']?.toString() ?? '',
      tipoDoAssinante: json['tipoDoAssinante']?.toString() ?? '',
      papel: json['papel']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      dataCadastro: _parseDate(json['dataCadastro']),
      ultimoLoginEm: _parseDate(json['ultimoLoginEm']),
      planoPago: json['planoPago'] == true,
      liberacaoManualAtiva: json['liberacaoManualAtiva'] == true,
      hasAccounts: json['contas'] != null,
      admins:
          ((json['contas']?['admins'] as List?) ?? [])
              .cast<Map<String, dynamic>>()
              .map(AdminCommerce.fromJson)
              .toList(),
      staff: json['contas']?['colaboradores'] ?? 0,
      fezOnboardingInicial: json['fezOnboardingInicial'] == true,
    );
  }
}

class AdminUsuarioDetalhe {
  const AdminUsuarioDetalhe({
    required this.idUnicoDoUsuario,
    required this.keycloakId,
    required this.tipoDoAssinante,
    required this.fezOnboardingInicial,
    required this.idsUnicosDasEmpresas,
    required this.permissoes,
    required this.smsFoiValidado,
    required this.testeExpiraEm,
    required this.dataCadastro,
    required this.quantidadeDeLogs,
    required this.dadosPessoais,
    required this.preferenciasGlobais,
    required this.preferenciasIndividuais,
    required this.vinculos,
    required this.empresas,
  });

  final String idUnicoDoUsuario;
  final String keycloakId;
  final String tipoDoAssinante;
  final bool fezOnboardingInicial;
  final List<String> idsUnicosDasEmpresas;
  final List<String> permissoes;
  final bool smsFoiValidado;
  final DateTime? testeExpiraEm;
  final DateTime? dataCadastro;
  final int quantidadeDeLogs;
  final Map<String, dynamic> dadosPessoais;
  final Map<String, dynamic> preferenciasGlobais;
  final Map<String, dynamic> preferenciasIndividuais;
  final List<Map<String, dynamic>> vinculos;
  final List<Map<String, dynamic>> empresas;

  String get nomeExibicao {
    for (final String key in <String>['nome', 'nomeDeGuerra', 'email']) {
      final String value = dadosPessoais[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    if (idUnicoDoUsuario.trim().isNotEmpty) return idUnicoDoUsuario.trim();
    return keycloakId.trim();
  }

  String get identificador {
    if (idUnicoDoUsuario.trim().isNotEmpty) return idUnicoDoUsuario.trim();
    return keycloakId.trim();
  }

  factory AdminUsuarioDetalhe.fromJson(Map<String, dynamic> json) {
    return AdminUsuarioDetalhe(
      idUnicoDoUsuario: json['idUnicoDoUsuario']?.toString() ?? '',
      keycloakId: json['keycloakId']?.toString() ?? '',
      tipoDoAssinante: json['tipoDoAssinante']?.toString() ?? '',
      fezOnboardingInicial: json['fezOnboardingInicial'] == true,
      idsUnicosDasEmpresas: _stringList(json['idsUnicosDasEmpresas']),
      permissoes: _stringList(json['permissoes']),
      smsFoiValidado: json['smsFoiValidado'] == true,
      testeExpiraEm: _parseDate(json['testeExpiraEm']),
      dataCadastro: _parseDate(json['dataCadastro']),
      quantidadeDeLogs: _toInt(json['quantidadeDeLogs']),
      dadosPessoais: _jsonMap(json['dadosPessoais']),
      preferenciasGlobais: _jsonMap(json['preferenciasGlobais']),
      preferenciasIndividuais: _jsonMap(json['preferenciasIndividuais']),
      vinculos: _jsonMapList(json['vinculos']),
      empresas: _jsonMapList(json['empresas']),
    );
  }

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const <String>[];
    return value.map((dynamic item) => item.toString()).toList(growable: false);
  }

  static Map<String, dynamic> _jsonMap(dynamic value) {
    if (value is! Map<dynamic, dynamic>) return const <String, dynamic>{};
    return value.map<String, dynamic>(
      (dynamic key, dynamic item) =>
          MapEntry<String, dynamic>(key.toString(), item),
    );
  }

  static List<Map<String, dynamic>> _jsonMapList(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value
        .whereType<Map<dynamic, dynamic>>()
        .map((Map<dynamic, dynamic> item) => _jsonMap(item))
        .toList(growable: false);
  }
}

class AdminAiFeedbackResumo {
  const AdminAiFeedbackResumo({
    required this.total,
    required this.ajudou,
    required this.naoAjudou,
    required this.aderenciaPercentual,
  });

  final int total;
  final int ajudou;
  final int naoAjudou;
  final double aderenciaPercentual;

  factory AdminAiFeedbackResumo.fromJson(Map<String, dynamic> json) =>
      AdminAiFeedbackResumo(
        total: _toInt(json['total']),
        ajudou: _toInt(json['ajudou']),
        naoAjudou: _toInt(json['naoAjudou']),
        aderenciaPercentual: _toDouble(json['aderenciaPercentual']),
      );

  static int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
  static double _toDouble(dynamic value) =>
      value is num
          ? value.toDouble()
          : double.tryParse(value?.toString() ?? '') ?? 0;
}

class AdminPortalService {
  final bool cockpit;
  AdminPortalService({
    this.cockpit = false,
    AuthService? authService,
    http.Client? client,
  }) : _authService = authService ?? AuthService(),
       _client = client ?? createHttpClient();

  final AuthService _authService;
  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final String? token = await _authService.getAccessToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    return <String, String>{
      'accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> onboardingLembretes() =>
      _onboarding('lembretes');
  Future<Map<String, dynamic>> configurarOnboardingLembretes(
    bool ativo,
    int intervalo,
    int maximo,
  ) => _onboarding(
    'lembretes',
    body: {'ativo': ativo, 'intervaloHoras': intervalo, 'maximo': maximo},
  );

  Future<Map<String, dynamic>> onboardingPolitica() => _onboarding('politica');
  Future<Map<String, dynamic>> onboardingMetricas() => _onboarding('metricas');
  Future<Map<String, dynamic>> onboardingCatalogoSugestoes() =>
      _onboarding('catalogo/sugestoes');
  Future<Map<String, dynamic>> onboardingCatalogo() => _onboarding('catalogo');
  Future<Map<String, dynamic>> configurarCatalogoOnboarding(
    List<Map<String, dynamic>> segmentos,
  ) => _onboarding('catalogo', body: segmentos);

  Future<Map<String, dynamic>> configurarOnboarding(
    bool ativo,
    int percentual, {
    List<String>? empresasPiloto,
  }) => _onboarding(
    'politica',
    body: {
      'ativo': ativo,
      'percentual': percentual,
      if (empresasPiloto != null) 'empresasPiloto': empresasPiloto,
    },
  );

  Future<Map<String, dynamic>> _onboarding(String path, {Object? body}) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/admin/onboarding/$path',
    );
    final headers = await _headers();
    final response =
        body == null
            ? await _client.get(uri, headers: headers)
            : await _client.put(
              uri,
              headers: {...headers, 'Content-Type': 'application/json'},
              body: jsonEncode(body),
            );
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<AdminPortalResumo> buscarResumo({
    int? janelaValor,
    AdminRequestWindowUnit? janelaUnidade,
  }) async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final Uri uri = Uri.parse('$baseUrl/private/api/admin/resumo').replace(
      queryParameters: <String, String>{
        if (cockpit) 'cockpit': 'true',
        if (janelaValor != null) 'janelaValor': janelaValor.toString(),
        if (janelaUnidade != null) 'janelaUnidade': janelaUnidade.apiValue,
      },
    );
    final http.Response response = await _client.get(
      uri,
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return AdminPortalResumo.fromJson(decoded);
      }
      throw Exception('Resposta inválida do resumo administrativo.');
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para acessar o portal administrativo.',
      );
    }
    throw Exception(
      'Falha ao carregar resumo administrativo (${response.statusCode}).',
    );
  }

  Future<List<AdminEmpresaAtiva>> listarUsuariosAtivos() async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final http.Response response = await _client.get(
      Uri.parse('$baseUrl/private/api/admin/usuarios-ativos'),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(AdminEmpresaAtiva.fromJson)
            .toList(growable: false);
      }
      throw Exception('Resposta inválida dos usuários ativos.');
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para acessar o portal administrativo.',
      );
    }
    throw Exception(
      'Falha ao carregar usuários ativos (${response.statusCode}).',
    );
  }

  Future<List<AdminUsuarioEmpresaAtiva>> listarUsuariosSixo() async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final http.Response response = await _client.get(
      Uri.parse('$baseUrl/private/api/admin/usuarios-sixo'),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(AdminUsuarioEmpresaAtiva.fromJson)
            .toList(growable: false);
      }
      throw Exception('Resposta inválida dos usuários do Sixo.');
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para acessar os usuários do Sixo.',
      );
    }
    throw Exception(
      'Falha ao carregar usuários do Sixo (${response.statusCode}).',
    );
  }

  Future<AdminUsuarioDetalhe> buscarUsuarioSixo(String idUsuario) async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final String id = Uri.encodeComponent(idUsuario.trim());
    final http.Response response = await _client.get(
      Uri.parse('$baseUrl/private/api/admin/usuarios-sixo/$id'),
      headers: await _headers(),
    );
    return _parseUsuarioDetalhe(response, 'carregar os detalhes do usuário');
  }

  Future<AdminUsuarioDetalhe> atualizarOnboardingInicial({
    required String idUsuario,
    required bool fezOnboardingInicial,
  }) async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final String id = Uri.encodeComponent(idUsuario.trim());
    final Map<String, String> headers = await _headers();
    headers['content-type'] = 'application/json';
    final http.Response response = await _client.put(
      Uri.parse(
        '$baseUrl/private/api/admin/usuarios-sixo/$id/onboarding-inicial',
      ),
      headers: headers,
      body: jsonEncode(<String, bool>{
        'fezOnboardingInicial': fezOnboardingInicial,
      }),
    );
    return _parseUsuarioDetalhe(response, 'alterar o onboarding do usuário');
  }

  Future<List<AgendaEmailDestino>> listarDestinosAgendaEmail(
    String idUsuario,
  ) async {
    final response = await _client
        .get(
          Uri.parse(
            '${AppConfig.baseUrl}/private/api/admin/usuarios-sixo/${Uri.encodeComponent(idUsuario)}/agenda-email/destinos',
          ),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw AgendaEmailException.fromResponse(response);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) throw const AgendaEmailException('RESPOSTA_INVALIDA');
    return decoded
        .map(
          (item) => AgendaEmailDestino.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgendaEmailResultado> reenviarAgendaEmail({
    required String idUsuario,
    required String idEmpresa,
    required String chaveRequisicao,
  }) async {
    final headers = await _headers();
    headers['content-type'] = 'application/json';
    final response = await _client
        .post(
          Uri.parse(
            '${AppConfig.baseUrl}/private/api/admin/usuarios-sixo/${Uri.encodeComponent(idUsuario)}/agenda-email/reenvios',
          ),
          headers: headers,
          body: jsonEncode({
            'idEmpresa': idEmpresa,
            'chaveRequisicao': chaveRequisicao,
          }),
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      throw AgendaEmailException.fromResponse(response);
    }
    return AgendaEmailResultado.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> resetarSenhaPadraoUsuarioSixo({
    required String idUsuario,
  }) async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty || idUsuario.trim().isEmpty) {
      throw const AdminPasswordResetException('error');
    }
    final String id = Uri.encodeComponent(idUsuario.trim());
    final response = await _client.put(
      Uri.parse(
        '$baseUrl/private/api/admin/usuarios-sixo/$id/resetar-senha-padrao',
      ),
      headers: await _headers(),
    );
    if (response.statusCode == 204) return;
    throw AdminPasswordResetException(switch (response.statusCode) {
      401 || 403 => 'forbidden',
      404 => 'notFound',
      409 => 'policy',
      _ => 'error',
    });
  }

  Future<void> resetarSenhaUsuarioSixo({required String idUsuario}) async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final String id = Uri.encodeComponent(idUsuario.trim());
    final http.Response response = await _client.put(
      Uri.parse('$baseUrl/private/api/admin/usuarios-sixo/$id/resetar-senha'),
      headers: await _headers(),
    );
    if (response.statusCode == 200 ||
        response.statusCode == 202 ||
        response.statusCode == 204) {
      return;
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para resetar a senha de usuários do Sixo.',
      );
    }
    if (response.statusCode == 404) {
      throw Exception('Usuário não encontrado.');
    }
    throw Exception(
      'Falha ao resetar a senha do usuário (${response.statusCode}).',
    );
  }

  AdminUsuarioDetalhe _parseUsuarioDetalhe(
    http.Response response,
    String action,
  ) {
    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return AdminUsuarioDetalhe.fromJson(decoded);
      }
      throw Exception('Resposta inválida dos detalhes do usuário.');
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para acessar os usuários do Sixo.',
      );
    }
    if (response.statusCode == 404) {
      throw Exception('Usuário não encontrado.');
    }
    throw Exception('Falha ao $action (${response.statusCode}).');
  }

  Future<AdminAiFeedbackResumo> buscarResumoFeedbackIa() async {
    final String baseUrl = AppConfig.baseUrl;
    if (baseUrl.trim().isEmpty) {
      throw Exception('API_BASE_URL não configurado.');
    }
    final http.Response response = await _client.get(
      Uri.parse('$baseUrl/private/api/admin/ia/feedbacks/resumo'),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return AdminAiFeedbackResumo.fromJson(decoded);
      }
      throw Exception('Resposta inválida das métricas de IA.');
    }
    if (response.statusCode == 401) {
      throw Exception('Sessão expirada. Faça login novamente.');
    }
    if (response.statusCode == 403) {
      throw Exception(
        'Seu usuário não possui autorização para acessar o portal administrativo.',
      );
    }
    throw Exception(
      'Falha ao carregar métricas da IA (${response.statusCode}).',
    );
  }
}

DateTime? _parseDate(dynamic value) {
  final String normalized = value?.toString().trim() ?? '';
  if (normalized.isEmpty) return null;
  return DateTime.tryParse(normalized);
}

class AdminPasswordResetException implements Exception {
  const AdminPasswordResetException(this.messageKey);
  final String messageKey;
}

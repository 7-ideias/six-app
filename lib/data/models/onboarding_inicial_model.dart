import 'perfil_negocio_model.dart';

class OnboardingInicialModel {
  const OnboardingInicialModel({
    required this.fezOnboardingInicial,
    required this.podeConfigurarEmpresa,
    required this.idiomaPreferencial,
    required this.nomeUsuario,
    this.nomeDeGuerra = '',
    this.corrigirNomeDeGuerra = false,
    required this.nomeEmpresa,
    required this.realizaVendas,
    required this.prestaServicosTecnicos,
  });

  final bool fezOnboardingInicial;
  final bool podeConfigurarEmpresa;
  final String idiomaPreferencial;
  final String nomeUsuario;
  final String nomeDeGuerra;
  final bool corrigirNomeDeGuerra;
  bool get configurarEmpresa => podeConfigurarEmpresa && !corrigirNomeDeGuerra;
  final String nomeEmpresa;
  final bool realizaVendas;
  final bool prestaServicosTecnicos;

  factory OnboardingInicialModel.fromJson(Map<String, dynamic> json) {
    return OnboardingInicialModel(
      fezOnboardingInicial: json['fezOnboardingInicial'] == true,
      podeConfigurarEmpresa: json['podeConfigurarEmpresa'] == true,
      idiomaPreferencial: json['idiomaPreferencial']?.toString() ?? '',
      nomeDeGuerra: json['nomeDeGuerra']?.toString() ?? '',
      corrigirNomeDeGuerra: json['corrigirNomeDeGuerra'] == true,
      nomeUsuario: json['nomeUsuario']?.toString() ?? '',
      nomeEmpresa: json['nomeEmpresa']?.toString() ?? '',
      realizaVendas: json['realizaVendas'] == true,
      prestaServicosTecnicos: json['prestaServicosTecnicos'] == true,
    );
  }
}

class ConcluirOnboardingInicialRequest {
  const ConcluirOnboardingInicialRequest({
    required this.idiomaPreferencial,
    required this.nomeUsuario,
    required this.nomeDeGuerra,
    required this.nomeEmpresa,
    required this.realizaVendas,
    required this.prestaServicosTecnicos,
    this.perfilNegocio,
    this.corrigirNomeDeGuerra = false,
  });

  final String idiomaPreferencial;
  final String nomeUsuario;
  final String nomeDeGuerra;
  final String nomeEmpresa;
  final bool realizaVendas;
  final bool prestaServicosTecnicos;
  final bool corrigirNomeDeGuerra;
  final AtualizarPerfilNegocioRequest? perfilNegocio;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'idiomaPreferencial': idiomaPreferencial,
    'nomeUsuario': nomeUsuario,
    'nomeDeGuerra': nomeDeGuerra,
    if (corrigirNomeDeGuerra) 'corrigirNomeDeGuerra': true,
    'nomeEmpresa': nomeEmpresa,
    'realizaVendas': realizaVendas,
    'prestaServicosTecnicos': prestaServicosTecnicos,
    if (perfilNegocio != null) 'perfilNegocio': perfilNegocio!.toJson(),
  };
}

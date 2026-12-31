import 'package:flutter/foundation.dart';

import '../core/services/onboarding_inicial_service.dart';
import '../data/models/onboarding_inicial_model.dart';

class OnboardingInicialProvider extends ChangeNotifier {
  OnboardingInicialProvider({OnboardingInicialService? service})
    : _service = service ?? OnboardingInicialService();

  final OnboardingInicialService _service;

  OnboardingInicialModel? _estado;
  bool _carregando = false;
  bool _salvando = false;
  bool _mostrarSucesso = false;
  int _revisaoRascunho = 0;
  int get revisaoRascunho => _revisaoRascunho;
  bool get mostrandoSucesso => _mostrarSucesso;
  Object? _erro;

  OnboardingInicialModel? get estado => _estado;
  bool get carregando => _carregando;
  bool get salvando => _salvando;
  Object? get erro => _erro;
  bool get precisaFazerOnboarding =>
      _estado != null &&
      (_mostrarSucesso ||
          !_estado!.fezOnboardingInicial ||
          _estado!.corrigirNomeDeGuerra);

  String? get idiomaDaJornadaPendente =>
      precisaFazerOnboarding ? _estado!.idiomaPreferencial : null;

  Future<OnboardingInicialModel> carregar({bool force = false}) async {
    if (!force && _estado != null) return _estado!;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final OnboardingInicialModel estado = await _service.buscar();
      _estado = estado;
      return estado;
    } catch (error) {
      _erro = error;
      rethrow;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<OnboardingInicialModel> concluir(
    ConcluirOnboardingInicialRequest request,
  ) async {
    if (_salvando) {
      return _estado ?? (throw StateError('Onboarding ainda não carregado.'));
    }
    _salvando = true;
    _erro = null;
    notifyListeners();
    try {
      final OnboardingInicialModel estado = await _service.concluir(request);
      _estado = estado;
      return estado;
    } catch (error) {
      _erro = error;
      rethrow;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  Future<OnboardingInicialModel> concluirProgressivo(
    String empresa,
    ConcluirOnboardingInicialRequest request,
  ) async {
    _salvando = true;
    _erro = null;
    notifyListeners();
    try {
      final estado = await _service.concluirProgressivo(empresa, request);
      _estado = estado;
      return estado;
    } catch (error) {
      _erro = error;
      rethrow;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  Future<bool> reconciliarConclusao(String empresa) async {
    final estado = await _service.buscarProgressivo(empresa);
    if (estado.empresaId != empresa ||
        !estado.fezOnboardingInicial ||
        estado.corrigirNomeDeGuerra) {
      return false;
    }
    _estado = estado;
    _mostrarSucesso = true;
    notifyListeners();
    return true;
  }

  Future<void> recarregarProgressivo(String empresa) async {
    final estado = await _service.buscarProgressivo(empresa);
    _estado = estado;
    _mostrarSucesso =
        estado.fezOnboardingInicial && !estado.corrigirNomeDeGuerra;
    _revisaoRascunho++;
    notifyListeners();
  }

  Future<Map<String, dynamic>> buscarConfiguracaoOrigem(
    String empresa,
    String origem,
  ) => _service.buscarConfiguracaoOrigem(empresa, origem);

  Future<Map<String, dynamic>> salvarRascunho(
    String etapa,
    int? versao,
    ConcluirOnboardingInicialRequest dados, {
    required String empresa,
  }) => _service.salvarRascunho(etapa, versao, dados, empresa: empresa);

  void mostrarSucesso(bool value) {
    _mostrarSucesso = value;
    notifyListeners();
  }

  void limpar() {
    _mostrarSucesso = false;
    _revisaoRascunho++;
    _estado = null;
    _carregando = false;
    _salvando = false;
    _erro = null;
    notifyListeners();
  }
}

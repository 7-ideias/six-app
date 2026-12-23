import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/services/auth_service.dart';
import '../../core/services/empresa_service.dart';
import '../../data/services/aparencia/aparencia_api_client.dart';
import '../../data/services/regionalizacao/regionalizacao_api_client.dart';
import '../../design_system/helpers/six_theme_resolver.dart';
import '../../domain/services/aparencia/aparencia_service.dart';
import '../../domain/services/regionalizacao/regionalizacao_service.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../providers/empresa_provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/onboarding_inicial_provider.dart';
import '../../providers/usuario_provider.dart';

class WebAuthenticatedBootstrapService {
  static final WebAuthenticatedBootstrapService _instance =
      WebAuthenticatedBootstrapService._internal();

  factory WebAuthenticatedBootstrapService() => _instance;

  WebAuthenticatedBootstrapService._internal()
    : _testSessionKeyResolver = null,
      _testBootstrapOperation = null;

  @visibleForTesting
  WebAuthenticatedBootstrapService.forTesting({
    required Future<String> Function() sessionKeyResolver,
    required Future<void> Function() bootstrapOperation,
  }) : _testSessionKeyResolver = sessionKeyResolver,
       _testBootstrapOperation = bootstrapOperation;

  final Future<String> Function()? _testSessionKeyResolver;
  final Future<void> Function()? _testBootstrapOperation;

  Future<void>? _bootstrapFuture;
  String? _bootstrappedSessionKey;
  int _generation = 0;

  Future<void> bootstrap(BuildContext context, {bool force = false}) async {
    final ColaboradorAutorizacoesProvider autorizacoesProvider =
        context.read<ColaboradorAutorizacoesProvider>();
    final LocaleSettingsProvider localeProvider =
        context.read<LocaleSettingsProvider>();
    final OnboardingInicialProvider onboardingProvider =
        context.read<OnboardingInicialProvider>();

    await _bootstrapSession(
      force: force,
      operation:
          () => _bootstrapInternal(
            autorizacoesProvider: autorizacoesProvider,
            localeProvider: localeProvider,
            onboardingProvider: onboardingProvider,
          ),
    );
  }

  @visibleForTesting
  Future<void> bootstrapForTesting({bool force = false}) {
    final Future<void> Function()? operation = _testBootstrapOperation;
    if (operation == null) {
      throw StateError('bootstrapForTesting requer bootstrapOperation.');
    }
    return _bootstrapSession(force: force, operation: operation);
  }

  Future<void> _bootstrapSession({
    required bool force,
    required Future<void> Function() operation,
  }) async {
    final String sessionKey = await _currentSessionKey();
    if (!force &&
        _bootstrapFuture == null &&
        _bootstrappedSessionKey == sessionKey) {
      return;
    }

    final Future<void>? current = _bootstrapFuture;
    if (current != null) {
      return current;
    }

    final int generation = _generation;
    final Future<void> bootstrapFuture = operation();
    _bootstrapFuture = bootstrapFuture;

    try {
      await bootstrapFuture;
      if (generation == _generation) {
        _bootstrappedSessionKey = sessionKey;
      }
    } finally {
      if (identical(_bootstrapFuture, bootstrapFuture)) {
        _bootstrapFuture = null;
      }
    }
  }

  void reset() {
    _generation += 1;
    _bootstrappedSessionKey = null;
    _bootstrapFuture = null;
  }

  void clearInMemorySession([BuildContext? context]) {
    reset();
    if (context != null) {
      context.read<ColaboradorAutorizacoesProvider>().limpar();
      context.read<OnboardingInicialProvider>().limpar();
    }
    UsuarioProvider().clear();
    EmpresaProvider().clear();
  }

  Future<void> _bootstrapInternal({
    required ColaboradorAutorizacoesProvider autorizacoesProvider,
    required LocaleSettingsProvider localeProvider,
    required OnboardingInicialProvider onboardingProvider,
  }) async {
    final profile = UsuarioService().buscarDadosDoUsuario_atualizaProviders();
    final revision = AuthService.sessionRevision;
    await Future.wait<void>([
      profile.then<void>((_) {}),
      autorizacoesProvider.carregarAutorizacoesDoUsuarioLogado(force: true),
      if (EmpresaProvider().empresa == null) _carregarEmpresa(),
      _carregarAparencia(),
    ]);
    await onboardingProvider.carregar(force: true);
    final idiomaDePreferencia = await profile;

    try {
      final RegionalizacaoService regionalizacaoService = RegionalizacaoService(
        apiClient: HttpRegionalizacaoApiClient(),
      );
      final regionalizacao = await regionalizacaoService.buscarRegionalizacao();
      if (revision != AuthService.sessionRevision) return;
      await localeProvider.applyAuthenticatedLocale(
        idiomaDePreferencia: idiomaDePreferencia,
        idiomaDaJornada: onboardingProvider.idiomaDaJornadaPendente,
        primeiroAcesso: onboardingProvider.precisaFazerOnboarding,
        regionalizacao: regionalizacao,
      );
    } catch (e) {
      debugPrint('Erro ao aplicar idioma/regionalização no login web: $e');
      if (revision != AuthService.sessionRevision) return;
      await localeProvider.applyAuthenticatedLocale(
        idiomaDePreferencia: idiomaDePreferencia,
        idiomaDaJornada: onboardingProvider.idiomaDaJornadaPendente,
        primeiroAcesso: onboardingProvider.precisaFazerOnboarding,
      );
    }
  }

  Future<void> _carregarAparencia() async {
    try {
      final AparenciaService aparenciaService = AparenciaService(
        apiClient: HttpAparenciaApiClient(),
      );
      final config = await aparenciaService.buscarAparencia();
      SixThemeResolver().atualizarPaleta(config.paleta);
    } catch (e) {
      debugPrint('Erro ao carregar aparência no login web: $e');
    }
  }

  Future<void> _carregarEmpresa() async {
    try {
      await EmpresaService().buscarDadosDaEmpresa();
    } catch (error) {
      debugPrint('Erro ao carregar o comércio atual na web: $error');
    }
  }

  Future<String> _currentSessionKey() async {
    final Future<String> Function()? testResolver = _testSessionKeyResolver;
    if (testResolver != null) {
      return testResolver();
    }

    final AuthService authService = AuthService();
    final String userId = (await authService.getUserId())?.trim() ?? '';
    final String empresaId = (await authService.getEmpresaId())?.trim() ?? '';
    return '$userId|$empresaId';
  }
}

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ui/app_feedback.dart';
import '../domain/services/usuario/usuario_service.dart';
import '../l10n/six_i18n.dart';
import 'usuario_provider.dart';
import '../design_system/helpers/six_theme_resolver.dart';
import '../design_system/themes/app_theme.dart';
import '../design_system/themes/six_mobile_typography.dart';
import '../domain/models/aparencia_models.dart';
import '../presentation/theme/web_pdv_theme.dart';
import '../presentation/theme/six_web_action_styles.dart';
import '../presentation/theme/web_theme_tokens.dart';

abstract class ThemePreferenceStorage {
  Future<String?> readThemeMode();

  Future<void> writeThemeMode(String code);
}

class SharedPreferencesThemePreferenceStorage
    implements ThemePreferenceStorage {
  const SharedPreferencesThemePreferenceStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<String?> readThemeMode() async {
    return _preferences.getString(ThemeProvider.themeModePreferenceKey);
  }

  @override
  Future<void> writeThemeMode(String code) async {
    await _preferences.setString(ThemeProvider.themeModePreferenceKey, code);
  }
}

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    bool enableLocalPersistence = !kIsWeb,
    ThemePreferenceStorage? storage,
    TemaSistema initialTheme = TemaSistema.claro,
  }) : _enableLocalPersistence = enableLocalPersistence,
       _storage = enableLocalPersistence ? storage : null {
    _resolver.atualizarTema(
      enableLocalPersistence
          ? _supportedLocalTheme(initialTheme)
          : initialTheme,
    );
    _resolver.addListener(_handleResolverChanged);
  }

  static const String themeModePreferenceKey = 'six.theme.mode';

  final bool _enableLocalPersistence;
  final ThemePreferenceStorage? _storage;
  final SixThemeResolver _resolver = SixThemeResolver();

  UsuarioProvider? _usuarios;
  late TemaSistema _temaVisitante;
  String? _conta;
  int _revisao = 0;
  bool _pendente = false;
  Future<void> _fila = Future.value();
  late Future<void> Function(String, String) _salvarModo;

  void vincularUsuario({Future<void> Function(String, String)? salvar}) {
    if (_usuarios != null) return;
    _salvarModo = salvar ?? UsuarioService().salvarModoTema;
    _temaVisitante = _resolver.tema;
    _usuarios = UsuarioProvider()..addListener(_lerModoIndividual);
    _lerModoIndividual();
  }

  void _lerModoIndividual() {
    final usuario = _usuarios?.usuario;
    if (_conta != usuario?.email) {
      _revisao++;
      _pendente = false;
      _conta = usuario?.email;
    }
    if (_pendente) return;
    _resolver.atualizarTema(usuario == null
        ? _temaVisitante
        : _themeFromCode(usuario.preferenciasIndividuaisDoUsuario.modoTema) ?? TemaSistema.claro);
  }

  bool get usesLocalPersistence => _enableLocalPersistence;

  static Future<ThemeProvider> load({
    bool enableLocalPersistence = !kIsWeb,
    ThemePreferenceStorage? storage,
    TemaSistema fallbackTheme = TemaSistema.claro,
  }) async {
    final ThemePreferenceStorage? effectiveStorage =
        enableLocalPersistence
            ? storage ?? await _tryCreateSharedPreferencesStorage()
            : null;
    final TemaSistema initialTheme =
        enableLocalPersistence
            ? await _readStoredTheme(
              storage: effectiveStorage,
              fallbackTheme: fallbackTheme,
            )
            : SixThemeResolver().tema;

    return ThemeProvider(
      enableLocalPersistence: enableLocalPersistence,
      storage: effectiveStorage,
      initialTheme: initialTheme,
    );
  }

  @override
  void dispose() {
    _usuarios?.removeListener(_lerModoIndividual);
    _resolver.removeListener(_handleResolverChanged);
    super.dispose();
  }

  ThemeMode get themeMode => _resolver.themeMode;

  ThemeData get lightTheme {
    final ThemeData theme = AppTheme.getThemeWithScheme(
      _resolver.getLightScheme(),
      isDark: false,
      visualDensity: _resolver.visualDensity,
    );

    return _platformTheme(theme);
  }

  ThemeData get darkTheme {
    final ThemeData theme = AppTheme.getThemeWithScheme(
      _resolver.getDarkScheme(),
      isDark: true,
      visualDensity: _resolver.visualDensity,
    );

    return _platformTheme(theme);
  }

  ThemeData _platformTheme(ThemeData theme) {
    if (!kIsWeb) return SixMobileTypography.apply(theme);
    final tokens = WebThemeTokens.resolve(theme);
    return SixWebActionStyles.apply(theme).copyWith(
      extensions: [
        ...theme.extensions.values,
        tokens,
        WebPdvTheme.fromTheme(theme, tokens),
      ],
    );
  }

  Future<void> toggleTheme(bool isDarkMode) {
    return setTheme(isDarkMode ? TemaSistema.escuro : TemaSistema.claro);
  }

  Future<void> setTheme(TemaSistema tema) async {
    final TemaSistema effectiveTheme =
        _enableLocalPersistence ? _supportedLocalTheme(tema) : tema;
    if (_resolver.tema == effectiveTheme) {
      return;
    }

    _resolver.atualizarTema(effectiveTheme);

    final conta = _conta;
    if (conta != null) {
      final revisao = ++_revisao;
      _pendente = true;
      _fila = _fila.then((_) async {
        if (revisao != _revisao) return;
        try {
          await _salvarModo(conta, effectiveTheme.name);
        } catch (erro) {
          if (revisao == _revisao) {
            _pendente = false;
            _lerModoIndividual();
            final context = AppFeedback.scaffoldMessengerKey.currentContext;
            if (context != null) AppFeedback.show(context.t('paymentSettings.saveError'));
          }
        } finally {
          if (revisao == _revisao) _pendente = false;
        }
      });
      await _fila;
      return;
    }
    _temaVisitante = effectiveTheme;
    if (!_enableLocalPersistence) {
      return;
    }

    try {
      await _storage?.writeThemeMode(effectiveTheme.name);
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao salvar preferência local de tema: $error\n$stackTrace',
      );
    }
  }

  void _handleResolverChanged() {
    notifyListeners();
  }

  static Future<ThemePreferenceStorage?>
  _tryCreateSharedPreferencesStorage() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return SharedPreferencesThemePreferenceStorage(prefs);
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao inicializar armazenamento local de tema: $error\n$stackTrace',
      );
      return null;
    }
  }

  static Future<TemaSistema> _readStoredTheme({
    required ThemePreferenceStorage? storage,
    required TemaSistema fallbackTheme,
  }) async {
    if (storage == null) {
      return _supportedLocalTheme(fallbackTheme);
    }

    try {
      final String? savedTheme = await storage.readThemeMode();
      return _themeFromCode(savedTheme) ?? _supportedLocalTheme(fallbackTheme);
    } catch (error, stackTrace) {
      debugPrint('Erro ao ler preferência local de tema: $error\n$stackTrace');
      return _supportedLocalTheme(fallbackTheme);
    }
  }

  static TemaSistema? _themeFromCode(String? code) {
    switch (code) {
      case 'claro':
        return TemaSistema.claro;
      case 'escuro':
        return TemaSistema.escuro;
      default:
        return null;
    }
  }

  static TemaSistema _supportedLocalTheme(TemaSistema tema) {
    return tema == TemaSistema.escuro ? TemaSistema.escuro : TemaSistema.claro;
  }
}

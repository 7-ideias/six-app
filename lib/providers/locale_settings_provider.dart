import 'dart:async';
import '../core/services/auth_service.dart';
import '../mappers/configuracao_regionalizacao_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show mapEquals;

import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/regionalizacao_models.dart';
import '../core/utils/company_time.dart';
import '../data/services/i18n/web_i18n_api_client.dart';
import '../domain/models/regionalizacao_models.dart';
import '../domain/services/regionalizacao/regionalizacao_service.dart';
import '../l10n/web_i18n_store.dart';

class LocaleSettingsProvider extends ChangeNotifier
    with WidgetsBindingObserver {
  LocaleSettingsProvider({
    required RegionalizacaoService regionalizacaoService,
    SixI18nApiClient? i18nApiClient,
    WebI18nApiClient? webI18nApiClient,
    DateTime Function()? now,
  }) : _regionalizacaoService = regionalizacaoService,
       _now = now ?? DateTime.now,
       _i18nApiClient = i18nApiClient ?? webI18nApiClient ?? SixI18nApiClient();

  static const List<Locale> supportedLocales = <Locale>[
    Locale('pt', 'BR'),
    Locale('en', 'US'),
    Locale('es', 'ES'),
  ];

  static const Locale _systemFallbackLocale = Locale('pt', 'BR');
  static const String _languageCodeKey = 'user_language_code';
  static const String _countryCodeKey = 'user_country_code';
  static const String idiomaPreferenciaDefault = 'DEFAULT';

  final RegionalizacaoService _regionalizacaoService;
  final DateTime Function() _now;
  final SixI18nApiClient _i18nApiClient;

  ConfiguracaoRegionalizacaoSistema _companyConfig =
      ConfiguracaoRegionalizacaoSistema.defaultConfiguration();
  Locale? _userOverrideLocale;
  bool _initialized = false;
  bool _i18nLoading = false;
  bool _regionalizacaoLoading = false;
  bool _regionalizacaoSaving = false;
  String? _regionalizacaoError;

  bool get initialized => _initialized;

  /// `true` enquanto uma busca de traduções de UI está em andamento.
  bool get i18nLoading => _i18nLoading;

  bool get regionalizacaoLoading => _regionalizacaoLoading;

  bool get regionalizacaoSaving => _regionalizacaoSaving;

  String? get regionalizacaoError => _regionalizacaoError;

  ConfiguracaoRegionalizacaoSistema get companyConfig => _companyConfig;

  Locale get currentLocale =>
      _sanitizeLocale(_userOverrideLocale ?? _companyConfig.locale);

  AppRegionalFormatting get currentFormatting => _companyConfig.formatting;

  String get languageCode => _companyConfig.languageCode;

  String get countryCode => _companyConfig.countryCode;

  String get currencyCode => currentFormatting.currencyCode;

  String get currencySymbol => currencySymbolForCode(currencyCode);

  String get timeZone => currentFormatting.timeZone;

  String get dateFormat => currentFormatting.dateFormat;

  String get timeFormat => currentFormatting.timeFormat;

  String get decimalSeparator => currentFormatting.decimalSeparator;

  String get thousandSeparator => currentFormatting.thousandSeparator;

  String get firstDayOfWeek => currentFormatting.firstDayOfWeek;

  String get numberPattern => currentFormatting.numberPattern;

  int get decimalPlaces => currentFormatting.decimalPlaces;

  bool get allowMultipleCurrencies => currentFormatting.allowMultipleCurrencies;

  bool get applyFinancialRounding => currentFormatting.applyFinancialRounding;

  Future<void> initialize() async {
    await _loadUserOverride();
    if (_session >= 0) {
      _userOverrideLocale = null;
      _initialized = true;
      notifyListeners();
      return;
    }
    if (_userOverrideLocale == null) {
      final browserLocale = _detectSystemLocale();
      _companyConfig = _companyConfig.copyWith(
        languageCode: browserLocale.languageCode,
        countryCode:
            browserLocale.countryCode ?? _systemFallbackLocale.countryCode!,
      );
    }
    _initialized = true;
    notifyListeners();

    await _loadTranslations(currentLocale, force: false);
  }

  StreamSubscription<String>? _subscription;
  Timer? _recovery;
  bool _closed = false;
  bool _refreshing = false;
  bool _pendingRefresh = false;
  int _version = 0;
  int _translationVersion = 0;
  int _session = -1;
  int presentationRevision = 0;
  static LocaleSettingsProvider? active;
  bool _companyLoaded = false;
  bool get hasActiveCompany =>
      _companyLoaded && _session == AuthService.sessionRevision;
  int get configurationVersion => _version;

  void bindRegionalChanges(Stream<String> changes) {
    active = this;
    WidgetsBinding.instance.addObserver(this);
    _subscription = changes.listen((company) async {
      if (company == await AuthService().getEmpresaId()) {
        await refreshCompanyConfig();
      }
    });
    _recovery = Timer.periodic(const Duration(minutes: 1), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(refreshCompanyConfig());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refreshCompanyConfig());
  }

  @override
  void dispose() {
    _closed = true;
    _version++;
    _translationVersion++;
    if (active == this) active = null;
    if (_subscription != null) WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _recovery?.cancel();
    super.dispose();
  }

  Future<void> refreshCompanyConfig() async {
    if (_closed || _session != AuthService.sessionRevision) return;
    if (_refreshing || _regionalizacaoSaving) {
      _pendingRefresh = true;
      return;
    }
    _refreshing = true;
    final version = _version;
    try {
      final response = await _regionalizacaoService.buscarRegionalizacao();
      if (_closed || _session != AuthService.sessionRevision) return;
      if (version != _version) {
        _pendingRefresh = true;
        return;
      }
      final config = _regionalizacaoService.converterResponseParaDominio(
        response,
      );
      final previous = ConfiguracaoRegionalizacaoMapper.toRequest(
        _companyConfig,
      ).toJson();
      final next = ConfiguracaoRegionalizacaoMapper.toRequest(config).toJson();
      if (!hasActiveCompany ||
          !mapEquals(previous, next) ||
          config.podeAlterarFusoHorario !=
              _companyConfig.podeAlterarFusoHorario ||
          !SixI18nStore.instance.hasLanguage(config.languageCode)) {
        await _applyCompany(config);
      }
    } catch (_) {
      // Keep the last valid snapshot during an outage. Resume and STOMP retry.
    } finally {
      _refreshing = false;
      _drainRefresh();
    }
  }

  void _drainRefresh() {
    if (!_pendingRefresh || _regionalizacaoSaving || _refreshing) return;
    _pendingRefresh = false;
    unawaited(refreshCompanyConfig());
  }

  Future<void> _applyCompany(ConfiguracaoRegionalizacaoSistema config) async {
    if (_closed) return;
    final previous = currentLocale;
    final initial = !hasActiveCompany;
    _version++;
    _session = AuthService.sessionRevision;
    _companyConfig = config;
    _companyLoaded = true;
    _userOverrideLocale = null;
    presentationRevision++;
    notifyListeners();
    if (initial ||
        previous != currentLocale ||
        !SixI18nStore.instance.hasLanguage(languageCode)) {
      await _loadTranslations(currentLocale, force: true);
    }
  }

  Future<ConfiguracaoRegionalizacaoSistema>
  carregarRegionalizacaoDaEmpresa() async {
    final version = _version;
    final session = AuthService.sessionRevision;
    _regionalizacaoLoading = true;
    _regionalizacaoError = null;
    notifyListeners();

    try {
      final response = await _regionalizacaoService.buscarRegionalizacao();
      final config = _regionalizacaoService.converterResponseParaDominio(
        response,
      );
      if (version != _version || session != AuthService.sessionRevision) {
        return _companyConfig;
      }
      await _applyCompany(config);
      return _companyConfig;
    } catch (e) {
      _regionalizacaoError = _normalizarErro(e);
      rethrow;
    } finally {
      _regionalizacaoLoading = false;
      if (!_closed) notifyListeners();
    }
  }

  Future<void> atualizarConfiguracaoDaEmpresaPorResponse(
    ConfiguracaoRegionalizacaoResponse response,
  ) async {
    await _applyCompany(
      _regionalizacaoService.converterResponseParaDominio(response),
    );
  }

  Future<void> atualizarConfiguracaoDaEmpresa(
    ConfiguracaoRegionalizacaoSistema config,
  ) => _applyCompany(config);

  Future<ConfiguracaoRegionalizacaoSistema> saveCompanyConfig(
    ConfiguracaoRegionalizacaoSistema config,
  ) => saveCompanyConfigAndApply(config);

  Future<ConfiguracaoRegionalizacaoSistema> saveRegionalSettings(
    ConfiguracaoRegionalizacaoSistema config, {
    Locale? selectedLanguage,
  }) async {
    return saveCompanyConfig(
      config.copyWith(languageCode: selectedLanguage?.languageCode),
    );
  }

  Future<ConfiguracaoRegionalizacaoSistema> saveCompanyConfigAndApply(
    ConfiguracaoRegionalizacaoSistema config,
  ) async {
    final session = AuthService.sessionRevision;
    _version++;
    _regionalizacaoSaving = true;
    _regionalizacaoError = null;
    notifyListeners();

    try {
      final configSalva = await _regionalizacaoService.salvarRegionalizacao(
        config,
      );
      if (!_closed && session == AuthService.sessionRevision) {
        await _applyCompany(configSalva);
      }
      return configSalva;
    } catch (e) {
      _regionalizacaoError = _normalizarErro(e);
      rethrow;
    } finally {
      _regionalizacaoSaving = false;
      _drainRefresh();
      if (!_closed) notifyListeners();
    }
  }

  Future<void> applyAuthenticatedLocale({
    String? idiomaDePreferencia,
    String? idiomaDaJornada,
    bool primeiroAcesso = false,
    ConfiguracaoRegionalizacaoResponse? regionalizacao,
  }) async {
    if (_closed) return;
    if (regionalizacao != null) {
      await atualizarConfiguracaoDaEmpresaPorResponse(regionalizacao);
      return;
    }
    _version++;
    _session = AuthService.sessionRevision;
    _companyLoaded = false;
    _companyConfig = ConfiguracaoRegionalizacaoSistema.defaultConfiguration();
    presentationRevision++;
    // Only use personal settings if no commerce configuration is available.
    final preferenceLocale =
        _localeFromIdiomaDePreferencia(idiomaDaJornada) ??
        _localeFromIdiomaDePreferencia(idiomaDePreferencia) ??
        (primeiroAcesso ? _detectSystemLocale() : null);

    if (preferenceLocale != null) {
      await setUserLocale(preferenceLocale);
      return;
    }

    await clearUserOverride(loadTranslations: false);
    await _loadTranslations(currentLocale, force: true);
  }

  /// Prévia efêmera durante a configuração inicial; não altera a preferência persistida.
  Future<void> previewOnboardingLocale(Locale locale) async {
    if (_closed) return;
    _userOverrideLocale = _sanitizeLocale(locale);
    notifyListeners();
    await _loadTranslations(currentLocale, force: true);
  }

  Future<void> setUserLocale(Locale locale) async {
    if (hasActiveCompany || _closed) return;
    final sanitized = _sanitizeLocale(locale);
    _userOverrideLocale = sanitized;
    _i18nLoading = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageCodeKey, sanitized.languageCode);
    await prefs.setString(
      _countryCodeKey,
      sanitized.countryCode ?? _systemFallbackLocale.countryCode!,
    );

    notifyListeners();

    // Troca de idioma deve baixar o pacote completo do idioma ativo, persistir
    // localmente e remover os pacotes anteriores para economizar espaço.
    await _loadTranslations(sanitized, force: true, alreadyLoading: true);
  }

  /// Força uma nova busca das traduções do locale corrente.
  Future<void> reloadWebTranslations() => reloadTranslations();

  Future<void> reloadTranslations() =>
      _loadTranslations(currentLocale, force: true);

  int get weekStartIndex => switch (firstDayOfWeek) {
    'SUNDAY' => 0,
    'SATURDAY' => 6,
    _ => 1,
  };

  bool get symbolAfter => currentFormatting.currencySymbolPosition == 'AFTER';
  String? get currencyPrefix => symbolAfter ? null : '$currencySymbol ';
  String? get currencySuffix => symbolAfter ? ' $currencySymbol' : null;

  /// Parse user input using the company's grouping and decimal conventions.
  /// Reject malformed groups instead of silently joining unrelated digits.
  double? tryParseAmount(String input) {
    var text = input.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ').trim();
    for (final marker in [currencyCode, currencySymbol]) {
      if (marker.isEmpty) continue;
      if (text.toUpperCase().startsWith(marker.toUpperCase())) {
        text = text.substring(marker.length).trim();
        break;
      }
      if (text.toUpperCase().endsWith(marker.toUpperCase())) {
        text = text.substring(0, text.length - marker.length).trim();
        break;
      }
    }
    final negative = text.startsWith('-');
    if (negative) text = text.substring(1);
    final parts = text.split(decimalSeparator);
    if (parts.length > 2 || parts.first.isEmpty) return null;
    final groups = thousandSeparator.isEmpty
        ? [parts.first]
        : parts.first.split(thousandSeparator);
    final digits = RegExp(r'^\d+$');
    if (!digits.hasMatch(groups.first)) return null;
    if (groups.length > 1 &&
        (groups.first.length > 3 ||
            groups.skip(1).any((g) => g.length != 3 || !digits.hasMatch(g)))) {
      return null;
    }
    if (parts.length == 2 && !digits.hasMatch(parts.last)) return null;
    final value = double.tryParse(
      groups.join() + (parts.length == 2 ? '.${parts.last}' : ''),
    );
    return value == null || !value.isFinite
        ? null
        : (negative ? -value : value);
  }

  bool validAdjustment(String raw) {
    if (raw.trim().isEmpty) return true;
    final amount = tryParseAmount(raw);
    return amount != null &&
        amount >= 0 &&
        (amount * 100 - (amount * 100).round()).abs() < 1e-7;
  }

  // API numbers are independent of the locale used to type an amount.
  double parseApiNumber(dynamic value) {
    if (value is num) return value.toDouble();
    final raw = value?.toString().trim() ?? '';
    return double.tryParse(raw) ?? tryParseAmount(raw) ?? 0;
  }

  String editableNumber(num value, {int precision = 10}) {
    final raw = value.toStringAsFixed(precision);
    final trimmed = raw.contains('.')
        ? raw.replaceFirst(RegExp(r'\.?0+$'), '')
        : raw;
    return trimmed.replaceAll('.', decimalSeparator);
  }

  String formatMoneyFor(num value, String code) => currentFormatting
      .withCurrencySymbol(formatDecimal(value), currencySymbolForCode(code));

  String formatDecimal(num value) {
    final minimum = decimalPlaces.clamp(0, 6).toInt();
    final maxDigits = applyFinancialRounding ? 2 : 12;
    // Avoid exposing binary floating-point residue when displaying large amounts.
    final shortest = value.abs().toString();
    final raw =
        !shortest.contains('e') && shortest.split('.').last.length <= maxDigits
        ? shortest
        : value.abs().toStringAsFixed(maxDigits);
    final significant = raw.contains('.')
        ? raw.split('.').last.replaceFirst(RegExp(r'0+$'), '').length
        : 0;
    final casasDecimais = significant > minimum ? significant : minimum;
    final String normalizado = value.toStringAsFixed(casasDecimais);
    final bool negativo = normalizado.startsWith('-');
    final List<String> partes = normalizado.replaceFirst('-', '').split('.');
    final String inteiro = _aplicarSeparadorDeMilhar(partes.first);
    final String decimal = casasDecimais > 0 && partes.length > 1
        ? '$decimalSeparator${partes[1]}'
        : '';

    return '${negativo ? '-' : ''}$inteiro$decimal';
  }

  String formatQuantity(num value) {
    final raw = editableNumber(value.abs(), precision: 6);
    final parts = raw.split(decimalSeparator);
    final integer = _aplicarSeparadorDeMilhar(parts.first);
    final fraction = parts.length == 1 ? '' : '$decimalSeparator${parts.last}';
    return "${value < 0 ? '-' : ''}$integer$fraction";
  }

  String formatInteger(num value) {
    final String normalized = value.round().toString();
    final bool negative = normalized.startsWith('-');
    final String integer = _aplicarSeparadorDeMilhar(
      normalized.replaceFirst('-', ''),
    );
    return '${negative ? '-' : ''}$integer';
  }

  String formatPercent(num value, {int decimalPlaces = 0}) {
    final int casasDecimais = decimalPlaces.clamp(0, 6).toInt();
    final parts = value.abs().toStringAsFixed(casasDecimais).split('.');
    final whole = _aplicarSeparadorDeMilhar(parts.first);
    final fraction = casasDecimais == 0 ? '' : '$decimalSeparator${parts.last}';
    return "${value < 0 ? '-' : ''}$whole$fraction%";
  }

  String formatCurrency(
    num value, {
    bool showCurrencyCode = false,
    bool showCurrencySymbol = true,
  }) {
    final String valor = formatDecimal(value);
    if (showCurrencyCode) {
      return currentFormatting.withCurrencySymbol(valor, currencyCode);
    }
    return showCurrencySymbol
        ? currentFormatting.withCurrencySymbol(valor, currencySymbol)
        : valor;
  }

  String formatCurrencyWithSymbol(num value) {
    return formatCurrency(value);
  }

  String stripCurrencyMarkers(String value, {String? code}) {
    return stripCurrencyMarkersForCode(value, code ?? currencyCode);
  }

  static String currencySymbolForCode(String code) {
    switch (code.trim().toUpperCase()) {
      case 'BRL':
        return 'R\$';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'ARS':
        return 'AR\$';
      case 'MXN':
        return 'MX\$';
      case 'PLN':
        return 'zł';
      default:
        return code.trim().toUpperCase();
    }
  }

  static String stripCurrencyMarkersForCode(String value, String code) {
    String cleaned = value;
    final Set<String> markers = <String>{
      code.trim(),
      code.trim().toUpperCase(),
      currencySymbolForCode(code),
      'BRL',
      'USD',
      'EUR',
      'ARS',
      'MXN',
      'PLN',
      'COP',
      'CLP',
      'R\$',
      '\$',
      '€',
      'AR\$',
      'MX\$',
      'zł',
    };

    final ordered = markers.where((m) => m.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final String marker in ordered) {
      cleaned = cleaned.replaceAll(
        RegExp(RegExp.escape(marker), caseSensitive: false),
        '',
      );
    }

    return cleaned.trim();
  }

  DateTime get nowInCompany => CompanyTime.fromInstant(_now(), timeZone);

  DateTime instantInCompany(DateTime value) =>
      CompanyTime.fromInstant(value, timeZone);

  /// Calendar components for form defaults and civil-date API fields.
  DateTime get calendarNow {
    final value = nowInCompany;
    return DateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
      value.second,
      value.millisecond,
      value.microsecond,
    );
  }

  DateTime dateTimeForDisplay(DateTime value) =>
      CompanyTime.forDisplay(value, timeZone);

  DateTime companyTimeToUtc(DateTime value) =>
      CompanyTime.toInstant(value, timeZone);

  String formatDateTime(DateTime value) =>
      '${formatDate(value)} ${formatTime(value)}';

  String formatDate(DateTime value) {
    value = CompanyTime.forDisplay(value, timeZone);
    final String day = _twoDigits(value.day);
    final String month = _twoDigits(value.month);
    final String year = value.year.toString().padLeft(4, '0');

    switch (dateFormat) {
      case 'MM/dd/yyyy':
        return '$month/$day/$year';
      case 'yyyy-MM-dd':
        return '$year-$month-$day';
      case 'dd-MM-yyyy':
        return '$day-$month-$year';
      case 'dd/MM/yyyy':
      default:
        return '$day/$month/$year';
    }
  }

  String formatTime(DateTime value) {
    value = CompanyTime.forDisplay(value, timeZone);
    if (timeFormat.toLowerCase() == '12h') {
      final bool afternoon = value.hour >= 12;
      final int hour12 = value.hour == 0
          ? 12
          : value.hour > 12
          ? value.hour - 12
          : value.hour;
      return '${_twoDigits(hour12)}:${_twoDigits(value.minute)} ${afternoon ? 'PM' : 'AM'}';
    }

    return '${_twoDigits(value.hour)}:${_twoDigits(value.minute)}';
  }

  Future<void> _loadTranslations(
    Locale locale, {
    bool force = false,
    bool alreadyLoading = false,
  }) async {
    final version = ++_translationVersion;
    final tag = locale.toLanguageTag();

    if (!alreadyLoading) {
      _i18nLoading = true;
      notifyListeners();
    }

    try {
      final messages = await _i18nApiClient.fetchMessages(tag, force: force);
      if (version != _translationVersion || currentLocale != locale) return;
      if (messages != null) {
        presentationRevision++;
        SixI18nStore.instance.setMessages(tag, messages);
        SixI18nStore.instance.keepOnly(tag);
      }
    } catch (error) {
      // Missing translation cache must not turn a successful company PUT into a failed save.
      debugPrint('Translation catalog unavailable: ${error.runtimeType}');
    } finally {
      if (!_closed && version == _translationVersion) {
        _i18nLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> clearUserOverride({bool loadTranslations = true}) async {
    _userOverrideLocale = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_languageCodeKey);
    await prefs.remove(_countryCodeKey);

    notifyListeners();

    if (loadTranslations) {
      await _loadTranslations(currentLocale, force: true);
    }
  }

  Future<void> _loadUserOverride() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_languageCodeKey);
    final countryCode = prefs.getString(_countryCodeKey);

    if (languageCode == null || languageCode.isEmpty) {
      _userOverrideLocale = null;
      return;
    }

    _userOverrideLocale = _sanitizeLocale(Locale(languageCode, countryCode));
  }

  Locale? _localeFromIdiomaDePreferencia(String? idiomaDePreferencia) {
    if (idiomaDePreferencia == null || idiomaDePreferencia.trim().isEmpty) {
      return null;
    }

    final normalized = idiomaDePreferencia.trim().replaceAll('_', '-');
    if (normalized.toUpperCase() == idiomaPreferenciaDefault) {
      return null;
    }

    if (normalized.toLowerCase().startsWith('en')) {
      return const Locale('en', 'US');
    }
    if (normalized.toLowerCase().startsWith('es')) {
      return const Locale('es', 'ES');
    }
    if (normalized.toLowerCase().startsWith('pt')) {
      return const Locale('pt', 'BR');
    }

    return null;
  }

  Locale _sanitizeLocale(Locale locale) {
    for (final supported in supportedLocales) {
      if (supported.languageCode == locale.languageCode &&
          supported.countryCode == locale.countryCode) {
        return supported;
      }
    }

    for (final supported in supportedLocales) {
      if (supported.languageCode == locale.languageCode) {
        return supported;
      }
    }

    return _systemFallbackLocale;
  }

  Locale _detectSystemLocale() {
    final locales = WidgetsBinding.instance.platformDispatcher.locales;
    for (final locale in locales) {
      for (final supported in supportedLocales) {
        if (supported.languageCode == locale.languageCode) {
          return supported;
        }
      }
    }

    return _systemFallbackLocale;
  }

  String _aplicarSeparadorDeMilhar(String value) {
    final buffer = StringBuffer();
    int contador = 0;

    for (int i = value.length - 1; i >= 0; i--) {
      if (contador > 0 && contador % 3 == 0) {
        buffer.write(thousandSeparator);
      }
      buffer.write(value[i]);
      contador++;
    }

    return buffer.toString().split('').reversed.join();
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _normalizarErro(Object error) {
    return error.toString().replaceAll('Exception: ', '');
  }
}

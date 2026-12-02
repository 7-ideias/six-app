import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/google_account_link_mobile_sheet.dart';
import 'package:sixpos/presentation/components/mobile/sixoapp_auth_mobile_kit.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';

import '../../design_system/components/auth/email_domain_suggestions.dart';
import '../../core/exceptions/google_auth_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/biometric_auth_service.dart';
import '../../core/services/google_auth_service.dart';
import '../../core/services/mobile_session_restoration_service.dart';
import 'create_account_mobile.dart';
import 'esqueceu_senha_mobile.dart';
import 'post_login_splash_mobile_page.dart';

class LoginPageMobile extends StatefulWidget {
  const LoginPageMobile({
    super.key,
    this.emailInicial,
    this.voltarAoConvite = false,
  });
  final String? emailInicial;
  final bool voltarAoConvite;

  @override
  State<LoginPageMobile> createState() => _LoginPageMobileState();
}

class _LoginPageMobileState extends State<LoginPageMobile> {
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();
  final GlobalKey _emailSectionKey = GlobalKey();
  final FocusNode _passwordFocusNode = FocusNode();
  final GlobalKey _submitButtonKey = GlobalKey();
  final AuthService _authService = AuthService();
  final BiometricAuthService _biometricAuthService = BiometricAuthService();
  final MobileSessionRestorationService _sessionRestorationService =
      MobileSessionRestorationService();

  bool _emailRevealScheduled = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _biometricEnabled = false;
  bool _hasProtectedSession = false;
  String? _loginErrorMessage;
  MobileBiometricAvailability _biometricAvailability =
      const MobileBiometricAvailability.unavailable();

  @override
  void initState() {
    super.initState();
    _loginController.text = widget.emailInicial ?? '';
    _emailFocusNode.addListener(_scheduleEmailReveal);
    _passwordFocusNode.addListener(_handlePasswordFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBiometricState();
    });
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode
      ..removeListener(_handlePasswordFocusChange)
      ..dispose();
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Listen above the Scaffold, which consumes the keyboard inset for its body.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) _scheduleEmailReveal();
  }

  void _scheduleEmailReveal() {
    if (!_emailFocusNode.hasFocus || _emailRevealScheduled) return;
    _emailRevealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _emailRevealScheduled = false;
      if (!mounted || !_emailFocusNode.hasFocus) return;
      final section = _emailSectionKey.currentContext;
      if (section == null || MediaQuery.viewInsetsOf(context).bottom == 0) {
        return;
      }
      Scrollable.ensureVisible(
        section,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _handlePasswordFocusChange() {
    if (!_passwordFocusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(
        const Duration(milliseconds: 280),
        _ensureSubmitButtonVisible,
      );
    });
  }

  Future<void> _ensureSubmitButtonVisible() async {
    if (!mounted || !_passwordFocusNode.hasFocus) return;
    final BuildContext? buttonContext = _submitButtonKey.currentContext;
    if (buttonContext == null || !buttonContext.mounted) return;
    await Scrollable.ensureVisible(
      buttonContext,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0.86,
    );
  }

  String get _languageTag => Localizations.localeOf(context).toLanguageTag();

  String _localized({
    required String pt,
    required String en,
    required String es,
  }) {
    return switch (Localizations.localeOf(context).languageCode) {
      'en' => en,
      'es' => es,
      _ => pt,
    };
  }

  String _biometricName([MobileBiometricAvailability? availability]) {
    final MobileBiometricAvailability current =
        availability ?? _biometricAvailability;
    return switch (current.kind) {
      MobileBiometricKind.faceId => 'Face ID',
      MobileBiometricKind.touchId => 'Touch ID',
      MobileBiometricKind.face => _localized(
        pt: 'reconhecimento facial',
        en: 'face recognition',
        es: 'reconocimiento facial',
      ),
      MobileBiometricKind.fingerprint => _localized(
        pt: 'impressão digital',
        en: 'fingerprint',
        es: 'huella digital',
      ),
      MobileBiometricKind.generic => _localized(
        pt: 'biometria',
        en: 'biometrics',
        es: 'biometría',
      ),
    };
  }

  IconData _biometricIcon([MobileBiometricAvailability? availability]) {
    final MobileBiometricAvailability current =
        availability ?? _biometricAvailability;
    return switch (current.kind) {
      MobileBiometricKind.fingerprint ||
      MobileBiometricKind.touchId => Icons.fingerprint_rounded,
      MobileBiometricKind.faceId ||
      MobileBiometricKind.face => Icons.face_retouching_natural_rounded,
      MobileBiometricKind.generic => Icons.shield_outlined,
    };
  }

  Future<void> _loadBiometricState() async {
    final MobileBiometricAvailability availability =
        await _biometricAuthService.availability();
    final String? userId = await _authService.getUserId();
    final bool enabled = await _biometricAuthService.isEnabled();
    final bool protectedSession =
        enabled &&
        await _biometricAuthService.hasProtectedSessionForUser(userId);

    if (!mounted) return;
    setState(() {
      _biometricAvailability = availability;
      _biometricEnabled = enabled;
      _hasProtectedSession = protectedSession;
    });
  }

  Future<void> _login() async {
    final String login = _loginController.text.trim();
    final String senha = _passwordController.text;
    if (login.isEmpty || senha.isEmpty) {
      _showSnack(
        context.t(
          'auth.loginRequiredFields',
          fallback: 'Por favor, preencha o e-mail e a senha.',
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loginErrorMessage = null;
      _isLoading = true;
    });
    try {
      await _authService.login(login, senha);
      if (!mounted) return;
      await _afterInteractiveLogin();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loginErrorMessage = _loginErrorText(error);
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _loginErrorText(Object error) {
    final String raw = error.toString().replaceAll('Exception: ', '').trim();
    if (RegExp(r'\(401\)|\b401\b').hasMatch(raw)) {
      return context.t(
        'auth.mobileLogin.invalidCredentialsError',
        fallback: 'E-mail ou senha inválidos. Verifique e tente novamente.',
      );
    }

    final String withoutStatusCode =
        raw
            .replaceAll(RegExp(r'\s*\(\d{3}\)'), '')
            .replaceAll(RegExp(r'\s+\d{3}\b'), '')
            .trim();
    final String withoutTrailingColon =
        withoutStatusCode.replaceFirst(RegExp(r':\s*$'), '').trim();

    if (withoutTrailingColon.isEmpty) {
      return context.t(
        'auth.mobileLogin.genericError',
        fallback: 'Não foi possível entrar agora. Tente novamente.',
      );
    }
    return withoutTrailingColon;
  }

  void _clearLoginError() {
    if (_loginErrorMessage == null) return;
    setState(() => _loginErrorMessage = null);
  }

  Future<void> _loginWithGoogle() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await _authService.loginWithGoogle(
        intent: GoogleAuthIntent.login,
        idioma: _languageTag,
      );
      if (!mounted) return;
      await _afterInteractiveLogin();
    } on GoogleAuthException catch (error) {
      if (!mounted) return;
      if (error.code == GoogleAuthErrorCode.cancelledByUser) return;
      if (error.code == GoogleAuthErrorCode.registrationRequired) {
        _openCreateAccount();
        return;
      }
      if (error.code == GoogleAuthErrorCode.linkRequired) {
        await _linkGoogleAccount();
        return;
      }
      _showSnack(_googleMessage(error));
    } catch (_) {
      if (mounted) {
        _showSnack(
          context.t(
            'auth.googleLoginError',
            fallback: 'Não foi possível concluir o login com Google.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginWithBiometrics() async {
    if (_isLoading || !_hasProtectedSession) return;

    setState(() => _isLoading = true);
    try {
      final String? userId = await _authService.getUserId();
      if (!await _biometricAuthService.hasProtectedSessionForUser(userId)) {
        await _loadBiometricState();
        if (mounted) {
          _showSnack(
            _localized(
              pt:
                  'A sessão biométrica não está mais disponível. Entre com sua senha.',
              en:
                  'The biometric session is no longer available. Sign in with your password.',
              es:
                  'La sesión biométrica ya no está disponible. Entra con tu contraseña.',
            ),
          );
        }
        return;
      }

      final bool authenticated = await _biometricAuthService.authenticate(
        localizedReason: _localized(
          pt: 'Confirme sua identidade para acessar o SixoApp.',
          en: 'Confirm your identity to access SixoApp.',
          es: 'Confirma tu identidad para acceder a SixoApp.',
        ),
      );
      if (!authenticated) return;

      final MobileSessionRestorationResult restoration =
          await _sessionRestorationService.restore();
      if (!mounted) return;

      switch (restoration.status) {
        case MobileSessionRestorationStatus.restored:
          _navigateToPostLoginSplash();
          return;
        case MobileSessionRestorationStatus.noStoredSession:
        case MobileSessionRestorationStatus.invalidSession:
          await _loadBiometricState();
          if (mounted) {
            _showSnack(
              _localized(
                pt: 'Sua sessão expirou. Entre novamente para continuar.',
                en: 'Your session expired. Sign in again to continue.',
                es: 'Tu sesión expiró. Vuelve a entrar para continuar.',
              ),
            );
          }
          return;
        case MobileSessionRestorationStatus.temporaryFailure:
          _showSnack(
            _localized(
              pt:
                  'Não foi possível validar sua sessão agora. Verifique sua conexão.',
              en:
                  'We could not validate your session right now. Check your connection.',
              es: 'No pudimos validar tu sesión ahora. Revisa tu conexión.',
            ),
          );
          return;
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _afterInteractiveLogin() async {
    final String? userId = await _authService.getUserId();
    await _biometricAuthService.reconcileAuthenticatedUser(userId);
    if (!mounted) return;

    await _maybeOfferBiometricEnrollment(userId);
    if (!mounted) return;
    _navigateToPostLoginSplash();
  }

  Future<void> _maybeOfferBiometricEnrollment(String? userId) async {
    final String normalizedUserId = userId?.trim() ?? '';
    if (normalizedUserId.isEmpty || await _biometricAuthService.isEnabled()) {
      return;
    }

    final MobileBiometricAvailability availability =
        await _biometricAuthService.availability();
    if (!availability.canAuthenticate || !mounted) {
      return;
    }

    final bool? wantsToEnable = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: SixMobilePalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (BuildContext sheetContext) {
        final String biometricName = _biometricName(availability);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: SixMobilePalette.softAccentSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    _biometricIcon(availability),
                    color: SixMobilePalette.accent,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _localized(
                    pt: 'Ativar $biometricName?',
                    en: 'Enable $biometricName?',
                    es: '¿Activar $biometricName?',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SixMobilePalette.titleText,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _localized(
                    pt:
                        'Na próxima abertura, você poderá acessar sua sessão sem digitar a senha. A biometria é validada somente pelo aparelho e não é enviada ao SixoApp.',
                    en:
                        'Next time you open the app, you can access your session without typing your password. Biometrics are validated only by your device and are never sent to SixoApp.',
                    es:
                        'La próxima vez que abras la app, podrás acceder a tu sesión sin escribir la contraseña. La biometría se valida solo en tu dispositivo y nunca se envía a SixoApp.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SixMobilePalette.mutedText,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    icon: Icon(_biometricIcon(availability), size: 20),
                    label: Text(
                      _localized(
                        pt: 'Ativar $biometricName',
                        en: 'Enable $biometricName',
                        es: 'Activar $biometricName',
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: SixMobilePalette.accent,
                      foregroundColor: SixMobilePalette.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: Text(
                    _localized(pt: 'Agora não', en: 'Not now', es: 'Ahora no'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (wantsToEnable != true || !mounted) {
      return;
    }

    final bool enabled = await _biometricAuthService.enableForUser(
      userId: normalizedUserId,
      localizedReason: _localized(
        pt: 'Confirme sua identidade para ativar o acesso biométrico ao SixoApp.',
        en: 'Confirm your identity to enable biometric access to SixoApp.',
        es: 'Confirma tu identidad para activar el acceso biométrico a SixoApp.',
      ),
    );

    if (!mounted) return;
    if (enabled) {
      _showSnack(
        _localized(
          pt: '${_biometricName(availability)} ativado neste aparelho.',
          en: '${_biometricName(availability)} enabled on this device.',
          es: '${_biometricName(availability)} activado en este dispositivo.',
        ),
      );
    } else {
      _showSnack(
        _localized(
          pt:
              'Não foi possível ativar a biometria. Você poderá tentar novamente depois.',
          en: 'Biometrics could not be enabled. You can try again later.',
          es:
              'No se pudo activar la biometría. Podrás intentarlo de nuevo más tarde.',
        ),
      );
    }
  }

  Future<void> _linkGoogleAccount() async {
    final String? password = await showGoogleAccountLinkMobileSheet(
      context,
      creatingAccount: false,
    );
    if (!mounted || password == null) return;

    setState(() => _isLoading = true);
    try {
      await _authService.linkPendingGoogleAccount(
        senha: password,
        intent: GoogleAuthIntent.login,
        aceiteTermos: false,
        idioma: _languageTag,
      );
      if (!mounted) return;
      await _afterInteractiveLogin();
    } on GoogleAuthException catch (error) {
      if (mounted) _showSnack(_googleMessage(error));
    }
  }

  String _googleMessage(GoogleAuthException error) {
    return switch (error.code) {
      GoogleAuthErrorCode.invalidExistingPassword => context.t(
        'auth.googleLink.invalidPassword',
        fallback: 'A senha atual informada não foi aceita.',
      ),
      GoogleAuthErrorCode.unavailable => context.t(
        'auth.googleUnavailable',
        fallback: 'O login com Google está temporariamente indisponível.',
      ),
      GoogleAuthErrorCode.network => context.t(
        'auth.googleNetworkError',
        fallback: 'Falha de conexão. Verifique sua internet e tente novamente.',
      ),
      _ => error.message,
    };
  }

  void _navigateToPostLoginSplash() {
    if (widget.voltarAoConvite) {
      Navigator.of(context).pop(true);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const PostLoginSplashMobilePage(),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _forgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const EsqueceuSenhaMobile()),
    );
  }

  void _openCreateAccount() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const CreateAccountMobile()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final NavigatorState navigator = Navigator.of(context);
    final bool canNavigateBack = navigator.canPop();
    final bool showBiometricLogin =
        _biometricEnabled &&
        _hasProtectedSession &&
        _biometricAvailability.canAuthenticate;

    final emailLabel = context.t('auth.email', fallback: 'E-mail');
    final passwordLabel = context.t('auth.password', fallback: 'Senha');
    final labelStyle = TextStyle(
      color: colors.titleText,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return _LoginSurface(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (canNavigateBack)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BackButton(onPressed: () => navigator.maybePop()),
                ),
              Row(
                children: [
                  Image.asset(
                    'assets/images/sixoapp_splash_symbol.png',
                    width: 44,
                    height: 44,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('SixoApp', style: labelStyle.copyWith(fontSize: 24)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  context.t(
                    'auth.mobileLogin.accessAccountTitle',
                    fallback: _localized(pt: 'Acesse sua conta', en: 'Access your account', es: 'Accede a tu cuenta'),
                  ),
                  style: labelStyle.copyWith(fontSize: 32, height: 1.12),
                ),
              ),
              const SizedBox(height: 28),
              if (showBiometricLogin) ...<Widget>[
                SixStaggeredEntry(
                  delay: const Duration(milliseconds: 35),
                  child: SixoAppAuthSecondaryButton(
                    label: _localized(
                      pt: 'Entrar com ${_biometricName()}',
                      en: 'Sign in with ${_biometricName()}',
                      es: 'Entrar con ${_biometricName()}',
                    ),
                    onPressed: _isLoading ? null : _loginWithBiometrics,
                    leading: Icon(
                      _biometricIcon(),
                      color: colors.titleText,
                      size: 21,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SixStaggeredEntry(
                delay: const Duration(milliseconds: 50),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: colors.titleText,
                    side: BorderSide(color: colors.strongBorder),
                    shape: buttonShape,
                  ),
                  label: Text(context.t(
                    'auth.mobileLogin.continueWithGoogle',
                    fallback: _localized(pt: 'Continuar com Google', en: 'Continue with Google', es: 'Continuar con Google'),
                  )),
                  onPressed: _isLoading ? null : _loginWithGoogle,
                  icon: const _GoogleGlyph(),
                ),
              ),
              const SizedBox(height: 18),
              SixoAppAuthDivider(
                label: context.t(
                  'auth.mobileLogin.or',
                  fallback: _localized(pt: 'ou', en: 'or', es: 'o'),
                ),
              ),
              const SizedBox(height: 18),
              Text(emailLabel, style: labelStyle),
              const SizedBox(height: 8),
              NotificationListener<SizeChangedLayoutNotification>(
                onNotification: (_) {
                  _scheduleEmailReveal();
                  return false;
                },
                child: SizeChangedLayoutNotifier(
                  child: Padding(
                    key: _emailSectionKey,
                    padding: const EdgeInsets.only(bottom: 14),
                    child: SixStaggeredEntry(
                      delay: const Duration(milliseconds: 80),
                      child: EmailDomainSuggestions(
                        controller: _loginController,
                        passwordFocus: _passwordFocusNode,
                        child: Semantics(
                          label: emailLabel,
                          child: TextField(
                            controller: _loginController,
                            focusNode: _emailFocusNode,
                            cursorColor: SixMobilePalette.brandBlue,
                            decoration: _fieldDecoration(colors).copyWith(
                              hintText: _localized(pt: 'seu@email.com', en: 'you@email.com', es: 'tu@email.com'),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const <String>[
                              AutofillHints.username,
                              AutofillHints.email,
                            ],
                            autocorrect: false,
                            onChanged: (_) => _clearLoginError(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.start,
                children: [
                  Text(passwordLabel, style: labelStyle),
                  TextButton(
                    onPressed: _forgotPassword,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.accent,
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(context.t('auth.forgotPassword', fallback: 'Esqueceu a senha?')),
                  ),
                ],
              ),
              SixStaggeredEntry(
                delay: const Duration(milliseconds: 110),
                child: Semantics(
                  label: passwordLabel,
                  child: TextField(
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    cursorColor: SixMobilePalette.brandBlue,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const <String>[AutofillHints.password],
                    enableSuggestions: false,
                    autocorrect: false,
                    onChanged: (_) => _clearLoginError(),
                    onSubmitted: (_) => _login(),
                    decoration: _fieldDecoration(colors).copyWith(
                      suffixIcon: IconButton(
                        tooltip: context.t(
                          _obscurePassword
                              ? 'auth.mobileLogin.showPassword'
                              : 'auth.mobileLogin.hidePassword',
                          fallback:
                              _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: colors.mutedText,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axisAlignment: -1,
                      child: child,
                    ),
                  );
                },
                child:
                    _loginErrorMessage == null
                        ? const SizedBox.shrink(key: ValueKey<String>('empty'))
                        : Padding(
                          key: const ValueKey<String>('login-error'),
                          padding: const EdgeInsets.only(top: 10),
                          child: _LoginErrorBanner(
                            message: _loginErrorMessage!,
                          ),
                        ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: _submitButtonKey,
                onPressed: _isLoading ? null : _login,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: SixMobilePalette.brandBlue,
                  foregroundColor: SixMobilePalette.onPrimary,
                  shape: buttonShape,
                ),
                child: _isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.t('auth.mobileLogin.submit', fallback: 'Entrar')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _isLoading ? null : _openCreateAccount,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: colors.titleText,
                  side: BorderSide(color: colors.accent),
                  shape: buttonShape,
                ),
                child: Text(context.t('auth.mobileEntry.createAction', fallback: 'Criar minha conta')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(SixMobileColorScheme colors) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.strongBorder),
    );
    return InputDecoration(
      filled: true,
      fillColor: colors.softSurface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.accent, width: 2)),
    );
  }
}

class _LoginSurface extends StatelessWidget {
  const _LoginSurface({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.sixMobileColors;
    final background = dark ? SixMobilePalette.brandNavyDeep : colors.background;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topRight,
              radius: 1.2,
              colors: [dark ? SixMobilePalette.brandNavyBright : colors.softAccentSurface, background],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: body,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginErrorBanner extends StatelessWidget {
  const _LoginErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;

    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.errorBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.error_outline_rounded, color: colors.error, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.error,
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
        <path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
        <path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
        <path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.28-3.14.76-4.59l-7.98-6.19A23.86 23.86 0 0 0 0 24c0 3.87.93 7.52 2.56 10.78l7.97-6.19z"/>
        <path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.91-5.8l-7.73-6c-2.15 1.45-4.92 2.3-8.18 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
      </svg>''',
      width: 20,
      height: 20,
      excludeFromSemantics: true,
    );
  }
}

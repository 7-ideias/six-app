import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:sixpos/core/utils/legal_links.dart';
import 'package:sixpos/core/utils/registration_email.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/google_account_link_mobile_sheet.dart';
import 'package:sixpos/presentation/components/mobile/sixoapp_auth_mobile_kit.dart';

import '../../core/exceptions/google_auth_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/google_auth_service.dart';
import '../../core/services/nova_empresa_service.dart';
import 'conta_criada_mobile.dart';
import 'login_mobile.dart';
import 'post_login_splash_mobile_page.dart';

class CreateAccountMobile extends StatefulWidget {
  const CreateAccountMobile({super.key});

  @override
  State<CreateAccountMobile> createState() => _CreateAccountMobileState();
}

class _CreateAccountMobileState extends State<CreateAccountMobile> {
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _loginFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();
  final GlobalKey _passwordFieldKey = GlobalKey();
  final GlobalKey _confirmPasswordFieldKey = GlobalKey();
  final GlobalKey _submitButtonKey = GlobalKey();
  final NovaEmpresaService _novaEmpresaService = NovaEmpresaService();
  final AuthService _authService = AuthService();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = false;
  bool _isLoading = false;
  bool _showTraditional = false;
  String? _passwordMismatchError;

  @override
  void initState() {
    super.initState();
    _loginFocusNode.addListener(_handleLoginFocusChange);
    _passwordFocusNode.addListener(_handlePasswordFocusChange);
    _confirmPasswordFocusNode.addListener(_handleConfirmPasswordFocusChange);
  }

  @override
  void dispose() {
    _loginFocusNode
      ..removeListener(_handleLoginFocusChange)
      ..dispose();
    _passwordFocusNode
      ..removeListener(_handlePasswordFocusChange)
      ..dispose();
    _confirmPasswordFocusNode
      ..removeListener(_handleConfirmPasswordFocusChange)
      ..dispose();
    _loginController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleLoginFocusChange() {
    if (!_loginFocusNode.hasFocus) return;
    _ensureVisibleAfterKeyboard(_passwordFieldKey, alignment: 0.72);
  }

  void _handlePasswordFocusChange() {
    if (!_passwordFocusNode.hasFocus) return;
    _ensureVisibleAfterKeyboard(_confirmPasswordFieldKey, alignment: 0.72);
  }

  void _handleConfirmPasswordFocusChange() {
    if (!_confirmPasswordFocusNode.hasFocus) return;
    _ensureVisibleAfterKeyboard(_submitButtonKey, alignment: 0.82);
  }

  void _ensureVisibleAfterKeyboard(GlobalKey key, {required double alignment}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(
        const Duration(milliseconds: 260),
        () => _ensureVisible(key, alignment: alignment),
      );
    });
  }

  Future<void> _ensureVisible(
    GlobalKey key, {
    required double alignment,
  }) async {
    if (!mounted) return;
    final BuildContext? targetContext = key.currentContext;
    if (targetContext == null || !targetContext.mounted) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: alignment,
    );
  }

  String get _languageTag => Localizations.localeOf(context).toLanguageTag();

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _validateTerms() {
    if (_agreeTerms) return true;
    _showSnack(
      context.t(
        'auth.mobileCreate.acceptTermsError',
        fallback:
            'Aceite os Termos e a Política de Privacidade para continuar.',
      ),
    );
    return false;
  }

  Future<void> _signUpWithGoogle() async {
    if (_isLoading || !_validateTerms()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await _authService.loginWithGoogle(
        intent: GoogleAuthIntent.registration,
        aceiteTermos: true,
        idioma: _languageTag,
      );
      if (!mounted) return;
      _navigateToPostLoginSplash();
    } on GoogleAuthException catch (error) {
      if (!mounted) return;
      if (error.code == GoogleAuthErrorCode.cancelledByUser) return;
      if (error.code == GoogleAuthErrorCode.linkRequired) {
        await _linkGoogleAccount();
        return;
      }
      _showSnack(_googleMessage(error));
    } catch (_) {
      if (mounted) {
        _showSnack(
          context.t(
            'auth.googleCreateError',
            fallback: 'Não foi possível criar sua conta com Google.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _linkGoogleAccount() async {
    final String? password = await showGoogleAccountLinkMobileSheet(
      context,
      creatingAccount: true,
    );
    if (!mounted || password == null) return;

    setState(() => _isLoading = true);
    try {
      await _authService.linkPendingGoogleAccount(
        senha: password,
        intent: GoogleAuthIntent.registration,
        aceiteTermos: true,
        idioma: _languageTag,
      );
      if (!mounted) return;
      _navigateToPostLoginSplash();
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
      GoogleAuthErrorCode.termsRequired => context.t(
        'auth.mobileCreate.acceptTermsError',
        fallback:
            'Aceite os Termos e a Política de Privacidade para continuar.',
      ),
      GoogleAuthErrorCode.unavailable => context.t(
        'auth.googleUnavailable',
        fallback: 'O cadastro com Google está temporariamente indisponível.',
      ),
      GoogleAuthErrorCode.network => context.t(
        'auth.googleNetworkError',
        fallback: 'Falha de conexão. Verifique sua internet e tente novamente.',
      ),
      _ => error.message,
    };
  }

  Future<void> _signUpTraditional() async {
    if (_isLoading || !_validateTerms()) return;

    final String login = _loginController.text.trim();
    final String password = _passwordController.text;
    final String confirmPassword = _confirmPasswordController.text;

    if (login.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showSnack(
        context.t(
          'auth.mobileCreate.requiredFieldsError',
          fallback: 'Preencha todos os campos.',
        ),
      );
      return;
    }
    if (!isRegistrationEmail(login)) {
      _showSnack(context.t('clientes.form.invalidEmail'));
      return;
    }

    if (password.length < 8) {
      _showSnack(
        context.t(
          'auth.mobileCreate.passwordLengthError',
          fallback: 'A senha precisa ter ao menos 8 caracteres.',
        ),
      );
      return;
    }
    if (password != confirmPassword) {
      setState(() {
        _passwordMismatchError = context.t(
          'auth.mobileCreate.passwordMismatchInline',
          fallback: 'As senhas não coincidem.',
        );
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _passwordMismatchError = null;
      _isLoading = true;
    });
    try {
      await _novaEmpresaService.criarNovaEmpresa(login: login, senha: password);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const ContaCriadaMobile()),
        (Route<dynamic> route) => false,
      );
    } catch (error) {
      _showSnack(error.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToPostLoginSplash() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const PostLoginSplashMobilePage(),
      ),
      (Route<dynamic> route) => false,
    );
  }

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginPageMobile()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return SixoAppAuthSurface(
      onBack: () => Navigator.of(context).maybePop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SixoAppAuthLogo(textColor: colors.titleText),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              _createCopy(context, 'auth.mobileCreate.accountHeading', 'Crie sua conta', 'Create your account', 'Crea tu cuenta'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.titleText, fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 32),
          _TermsAgreement(
            value: _agreeTerms,
            onChanged:
                _isLoading
                    ? null
                    : (bool value) => setState(() => _agreeTerms = value),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _isLoading ? null : _signUpWithGoogle,
            icon: _isLoading && !_showTraditional
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const SixoAppGoogleGlyph(),
            label: Text(_createCopy(context, 'auth.mobileLogin.continueWithGoogle', 'Continuar com Google', 'Continue with Google', 'Continuar con Google')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: colors.titleText,
              side: BorderSide(color: colors.strongBorder),
              shape: shape,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isLoading ? null : () => setState(() => _showTraditional = !_showTraditional),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: SixMobilePalette.brandBlue,
              foregroundColor: SixMobilePalette.onPrimary,
              shape: shape,
            ),
            child: Text(_showTraditional
                ? _createCopy(context, 'auth.mobileCreate.hideEmailForm', 'Ocultar formulário', 'Hide form', 'Ocultar formulario')
                : _createCopy(context, 'auth.mobileCreate.withEmail', 'Criar conta com e-mail', 'Create account with email', 'Crear cuenta con correo')),
          ),
          if (_showTraditional)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: AutofillGroup(child: _traditionalForm(colors)),
            ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: _isLoading ? null : _goToLogin,
              child: Text.rich(TextSpan(
                style: TextStyle(color: colors.titleText),
                children: [
                  TextSpan(text: _createCopy(context, 'auth.mobileCreate.existingAccount', 'Já tem conta?', 'Already have an account?', '¿Ya tienes cuenta?')),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: context.t('auth.mobileLogin.submit', fallback: 'Entrar'),
                    style: TextStyle(color: colors.accent, fontWeight: FontWeight.w700),
                  ),
                ],
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _traditionalForm(SixMobileColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SixoAppAuthField(
          controller: _loginController,
          focusNode: _loginFocusNode,
          label: context.t('auth.email', fallback: 'E-mail'),
          hint: _createCopy(context, 'auth.mobileCreate.emailExample', 'seu@email.com', 'you@email.com', 'tu@email.com'),
          keyboardType: TextInputType.emailAddress,
          icon: Icons.alternate_email_rounded,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) {
            _passwordFocusNode.requestFocus();
            _ensureVisibleAfterKeyboard(
              _confirmPasswordFieldKey,
              alignment: 0.72,
            );
          },
          autofillHints: const <String>[AutofillHints.newUsername],
          autocorrect: false,
        ),
        const SizedBox(height: 14),
        KeyedSubtree(
          key: _passwordFieldKey,
          child: SixoAppAuthField(
            controller: _passwordController,
            focusNode: _passwordFocusNode,
            label: context.t(
              'auth.mobileCreate.passwordLabel',
              fallback: 'Senha',
            ),
            hint: context.t(
              'auth.mobileCreate.passwordHint',
              fallback: 'Mínimo de 8 caracteres',
            ),
            icon: Icons.lock_outline_rounded,
            obscure: _obscurePassword,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_passwordMismatchError != null) {
                setState(() => _passwordMismatchError = null);
              }
              _ensureVisible(_confirmPasswordFieldKey, alignment: 0.72);
            },
            onSubmitted: (_) {
              _confirmPasswordFocusNode.requestFocus();
              _ensureVisibleAfterKeyboard(_submitButtonKey, alignment: 0.82);
            },
            autofillHints: const <String>[AutofillHints.newPassword],
            enableSuggestions: false,
            autocorrect: false,
            suffix: _PasswordVisibilityButton(
              obscure: _obscurePassword,
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        KeyedSubtree(
          key: _confirmPasswordFieldKey,
          child: SixoAppAuthField(
            controller: _confirmPasswordController,
            focusNode: _confirmPasswordFocusNode,
            label: context.t(
              'auth.mobileCreate.confirmPasswordLabel',
              fallback: 'Confirme a senha',
            ),
            hint: context.t(
              'auth.mobileCreate.confirmPasswordHint',
              fallback: 'Repita sua senha',
            ),
            icon: Icons.verified_user_outlined,
            obscure: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_passwordMismatchError != null) {
                setState(() => _passwordMismatchError = null);
              }
              _ensureVisible(_submitButtonKey, alignment: 0.82);
            },
            onSubmitted: (_) => _signUpTraditional(),
            autofillHints: const <String>[AutofillHints.newPassword],
            enableSuggestions: false,
            autocorrect: false,
            suffix: _PasswordVisibilityButton(
              obscure: _obscureConfirmPassword,
              onPressed: () {
                setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                );
              },
            ),
          ),
        ),
        if (_passwordMismatchError != null) ...<Widget>[
          const SizedBox(height: 7),
          Text(
            _passwordMismatchError!,
            style: TextStyle(
              color: colors.error,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 18),
        KeyedSubtree(
          key: _submitButtonKey,
          child: SixoAppAuthPrimaryButton(
            label: context.t(
              'auth.mobileCreate.submit',
              fallback: 'Criar conta com login e senha',
            ),
            onPressed: _signUpTraditional,
            isLoading: _isLoading,
          ),
        ),
      ],
    );
  }
}

String _createCopy(BuildContext context, String key, String pt, String en, String es) {
  return context.t(key, fallback: switch (Localizations.localeOf(context).languageCode) {
    'en' => en,
    'es' => es,
    _ => pt,
  });
}

class _TermsAgreement extends StatefulWidget {
  const _TermsAgreement({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  State<_TermsAgreement> createState() => _TermsAgreementState();
}

class _TermsAgreementState extends State<_TermsAgreement> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer =
        TapGestureRecognizer()..onTap = LegalLinks.openTermsOfService;
    _privacyRecognizer = TapGestureRecognizer()..onTap = LegalLinks.openPrivacyPolicy;
  }

  @override
  void dispose() {
    _privacyRecognizer.dispose();
    _termsRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final String prefix = context.t(
      'auth.termsAgreement.prefix',
      fallback: 'Concordo com os ',
    );
    final String terms = context.t(
      'auth.termsOfService',
      fallback: 'Termos de Serviço',
    );
    final linkStyle = TextStyle(
      color: colors.accent,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: colors.accent,
    );

    return Semantics(
      checked: widget.value,
      button: true,
      child: InkWell(
        onTap:
            widget.onChanged == null
                ? null
                : () => widget.onChanged!(!widget.value),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox.square(
                dimension: 32,
                child: Checkbox(
                  value: widget.value,
                  onChanged:
                      widget.onChanged == null
                          ? null
                          : (bool? checked) =>
                              widget.onChanged!(checked ?? false),
                  activeColor: SixMobilePalette.brandBlue,
                  checkColor: SixMobilePalette.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      color: colors.titleText,
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                    children: <InlineSpan>[
                      TextSpan(text: prefix),
                      TextSpan(
                        text: terms,
                        recognizer: _termsRecognizer,
                        style: linkStyle,
                      ),
                      TextSpan(text: _createCopy(context, 'auth.termsAgreement.connector', ' e a ', ' and ', ' y la ')),
                      TextSpan(
                        text: _createCopy(context, 'auth.privacyPolicy', 'Política de Privacidade', 'Privacy Policy', 'Política de Privacidad'),
                        recognizer: _privacyRecognizer,
                        style: linkStyle,
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordVisibilityButton extends StatelessWidget {
  const _PasswordVisibilityButton({
    required this.obscure,
    required this.onPressed,
  });

  final bool obscure;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return IconButton(
      tooltip: context.t(
        obscure
            ? 'auth.mobileLogin.showPassword'
            : 'auth.mobileLogin.hidePassword',
        fallback: obscure ? 'Mostrar senha' : 'Ocultar senha',
      ),
      onPressed: onPressed,
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: colors.mutedText,
        size: 20,
      ),
    );
  }
}

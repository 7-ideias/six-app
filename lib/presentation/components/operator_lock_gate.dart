import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/core/services/google_auth_service.dart';
import 'package:sixpos/core/services/push_navigation_service.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../theme/web_theme_tokens.dart';
import 'web_google_sign_in_button.dart';

final _lock = OperatorLock.instance;

class LockCashButton extends StatelessWidget {
  const LockCashButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.t('lock.action') + (kIsWeb ? '  Ctrl + Shift + L' : ''),
    icon: const Icon(Icons.lock_outline_rounded),
    onPressed: _lock.lock,
  );
}

class ChangeOperatorPin extends StatelessWidget {
  const ChangeOperatorPin({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.pin_outlined),
    title: Text(context.t('lock.manage')),
    subtitle: Text(context.t('lock.personal')),
    trailing: const Icon(Icons.chevron_right),
    onTap: _lock.changePin,
  );
}

class OperatorLockGate extends StatefulWidget {
  const OperatorLockGate({super.key, required this.child, required this.exit});
  final Widget child;
  final Future<void> Function() exit;

  @override
  State<OperatorLockGate> createState() => _OperatorLockGateState();
}

class _OperatorLockGateState extends State<OperatorLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addEarlyKeyEventHandler(_key);
    _lock.addListener(_changed);
  }

  void _changed() {
    if (_lock.blocked) {
      if (_lock.checking) FocusManager.instance.primaryFocus?.unfocus();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_lock.blocked) PushNavigationService().resumeAfterUnlock();
      });
    }
  }

  KeyEventResult _key(KeyEvent e) {
    if (!_lock.active || _lock.blocked) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      final keys = HardwareKeyboard.instance;
      if (kIsWeb && keys.isControlPressed && keys.isShiftPressed &&
          !keys.isMetaPressed && !keys.isAltPressed && e.logicalKey == LogicalKeyboardKey.keyL) {
        unawaited(_lock.lock());
        return KeyEventResult.handled;
      }
      _lock.activity();
    }
    return _lock.blocked ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _lock.resume();
    } else {
      _lock.persistClock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeEarlyKeyEventHandler(_key);
    _lock.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _lock,
    child: widget.child,
    builder: (context, child) {
      final blocked = _lock.blocked;
      return Stack(fit: StackFit.expand, children: [
        ExcludeFocus(excluding: blocked, child: ExcludeSemantics(
          excluding: blocked,
          child: AbsorbPointer(
            absorbing: blocked,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _lock.activity(),
              onPointerMove: (_) => _lock.activity(),
              onPointerSignal: (_) => _lock.activity(),
              child: ImageFiltered(
                enabled: blocked,
                imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: child!,
              ),
            ),
          ),
        )),
        if (blocked) HeroControllerScope.none(child: Navigator(
          key: ValueKey(_lock.generation),
          onGenerateRoute: (_) => PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, __, ___) => OperatorLockScreen(exit: widget.exit),
          ),
        )),
      ]);
    },
  );
}

class OperatorLockScreen extends StatefulWidget {
  const OperatorLockScreen({super.key, required this.exit});
  final Future<void> Function() exit;
  @override
  State<OperatorLockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<OperatorLockScreen> {
  final pin = TextEditingController();
  final repeat = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  StreamSubscription<dynamic>? google;
  bool recover = false;
  bool useGoogle = false;
  String? localError;

  @override
  void dispose() {
    google?.cancel();
    for (final field in [pin, repeat, email, password]) { field.dispose(); }
    super.dispose();
  }

  String t(String key) => context.t('lock.$key');

  bool get webPassword => kIsWeb && !_lock.protected && !_lock.changing;
  bool get confirmIdentity => reset || webPassword;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      AuthService().getUserEmail().then((value) {
        if (mounted && email.text.isEmpty && value != null) email.text = value;
      });
    }
  }

  bool get reset => (_lock.requiredSetup && _lock.challenge != null) ||
      (_lock.enrolled && (recover || _lock.changing || (_lock.protected && _lock.failures >= 5)));
  bool get creating => reset || !_lock.enrolled && (_lock.requiredSetup || _lock.changing);

  void _error(String key) {
    if (mounted) setState(() => localError = key);
  }

  bool _valid() {
    if (webPassword) return true;
    if (pin.text.length != 6 || (creating && pin.text != repeat.text)) {
      _error(creating ? 'invalid' : 'digits');
      return false;
    }
    return true;
  }

  Future<void> _submit({String? googleId}) async {
    if (!_valid() || _lock.busy) return;
    setState(() => localError = null);
    final action = webPassword ? 'desbloquear-web' : reset ? 'redefinir' : creating ? 'cadastrar' : 'desbloquear';
    final ok = await _lock.submit(action, {
      if (!webPassword) 'pin': pin.text,
      if (confirmIdentity && googleId == null) ...{'login': email.text.trim(), 'senha': password.text},
      if (googleId != null) 'googleId': googleId,
    });
    if (!mounted) return;
    password.clear();
    if (ok || action == 'desbloquear') {
      pin.clear();
      repeat.clear();
    }
    if (!ok) setState(() => useGoogle = false);
  }

  Future<void> _google() async {
    if (!_valid()) return;
    final provider = GoogleAuthService().googleSignIn;
    try {
      await google?.cancel();
      if (kIsWeb) GoogleAuthService().cancelWebSignIn();
      await provider.signOut();
      if (!mounted) return;
      if (kIsWeb) {
        google = provider.onCurrentUserChanged.listen((user) async {
          if (user == null || !mounted || !useGoogle) return;
          try {
            final id = (await user.authentication).idToken;
            if (id == null || id.isEmpty) throw StateError('Google');
            if (mounted && useGoogle) await _submit(googleId: id);
          } catch (_) { _error('identity'); }
        }, onError: (_) => _error('identity'));
        setState(() { useGoogle = true; localError = null; });
      } else {
        final user = await provider.signIn();
        if (user == null || !mounted) return;
        final id = (await user.authentication).idToken;
        if (id == null || id.isEmpty) throw StateError('Google');
        if (mounted) await _submit(googleId: id);
      }
    } catch (_) { _error('identity'); }
  }

  Widget _pin(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextField(
      controller: controller,
      enabled: !_lock.busy && !useGoogle,
      obscureText: true,
      keyboardType: TextInputType.number,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      decoration: InputDecoration(labelText: t(label), border: const OutlineInputBorder()),
      onSubmitted: !creating ? (_) => _submit() : null,
    ),
  );

  Widget _controls() {
    if (_lock.checking) return const Center(child: CircularProgressIndicator());
    if (_lock.offline) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t('failed')),
        FilledButton(onPressed: _lock.reload, child: Text(t('retry'))),
        TextButton(onPressed: widget.exit, child: Text(t('logout'))),
      ]);
    }
    final error = localError ?? _lock.error;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t(creating ? 'personal' : 'preserved'), textAlign: TextAlign.center),
      if (reset && _lock.failures < 5)
        Padding(padding: const EdgeInsets.only(top: 12), child: Text(t('limit'))),
      if (reset && _lock.failures >= 5)
        Padding(padding: const EdgeInsets.only(top: 14), child: Text(t('attempts'))),
      if (kIsWeb || _lock.protected || _lock.changing) ...[
        if (!webPassword) _pin(pin, creating ? 'new' : 'pin'),
        if (creating) _pin(repeat, 'repeat'),
        if (confirmIdentity && !useGoogle) ...[
          const SizedBox(height: 16),
          TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.email)], controller: email, enabled: !_lock.busy, keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: t('login'), border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.senha)], controller: password, enabled: !_lock.busy, obscureText: true,
            autofocus: webPassword,
            onSubmitted: webPassword ? (_) => _submit() : null,
            decoration: InputDecoration(labelText: t('password'), border: const OutlineInputBorder())),
        ],
        const SizedBox(height: 16),
        if (!useGoogle) FilledButton(
          onPressed: _lock.busy ? null : () => _submit(),
          child: Text(creating ? context.t('common.save') : t('unlock')),
        ),
        if (confirmIdentity && !useGoogle)
          TextButton(onPressed: _lock.busy ? null : _google, child: Text(t('google'))),
        if (useGoogle) ...[
          const Center(child: WebGoogleSignInButton()),
          TextButton(onPressed: _lock.busy ? null : () => setState(() => useGoogle = false),
            child: Text(context.t('common.back'))),
        ],
        if (_lock.changing || (!webPassword && _lock.enrolled && _lock.failures < 5 && !useGoogle))
          TextButton(
            onPressed: _lock.busy ? null : () {
              if (_lock.changing) { _lock.changePin(); return; }
              setState(() {
                recover = !recover;
                pin.clear();
                repeat.clear();
                password.clear();
                localError = null;
              });
            },
            child: Text(_lock.changing || recover ? context.t('common.cancel') : t('forgot')),
          ),
      ] else ...[
        const SizedBox(height: 20),
        _HoldToUnlock(label: t('hold')),
      ],
      if (_lock.busy) const LinearProgressIndicator(),
      if (error != null) Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(t(error), textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
      if (error == 'failed' && _lock.requiredSetup) TextButton(
        onPressed: widget.exit, child: Text(t('logout')),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _lock, builder: (context, _) {
    final title = t(_lock.checking ? 'checking' : creating ? 'manage' : 'locked');
    final theme = Theme.of(context);
    if (kIsWeb) {
      final colors = WebThemeTokens.of(context);
      return Material(
        color: colors.workspaceBackground.withValues(alpha: .96),
        child: Center(child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(color: colors.surfaceElevated,
              border: Border.all(color: colors.cardBorder), borderRadius: BorderRadius.circular(24)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(radius: 30, backgroundColor: colors.selectedBackground,
                child: Icon(Icons.lock_outline, color: colors.info, size: 30)),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.primaryText, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _controls(),
            ]),
          ),
        )),
      );
    }
    final colors = context.sixMobileColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline, color: colors.primary, size: 48),
          const SizedBox(height: 18),
          Text(title, style: theme.textTheme.headlineSmall?.copyWith(color: colors.titleText)),
          const SizedBox(height: 24),
          _controls(),
        ]),
      ))),
    );
  });
}

class _HoldToUnlock extends StatefulWidget {
  const _HoldToUnlock({required this.label});
  final String label;
  @override
  State<_HoldToUnlock> createState() => _HoldToUnlockState();
}

class _HoldToUnlockState extends State<_HoldToUnlock> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final progress = AnimationController(
    vsync: this, duration: const Duration(seconds: 2), animationBehavior: AnimationBehavior.preserve,
  );
  int? pointer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _stop() {
    pointer = null;
    progress.reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      if (_lock.busy || pointer != null || event.buttons != 1) return;
      pointer = event.pointer;
      progress.forward(from: 0).then((_) {
        if (mounted && pointer == event.pointer) {
          _stop();
          _lock.submit('desbloquear', {});
        }
      });
    },
    onPointerMove: (event) {
      if (pointer == event.pointer && !(Offset.zero & context.size!).contains(event.localPosition)) _stop();
    },
    onPointerUp: (event) { if (pointer == event.pointer) _stop(); },
    onPointerCancel: (event) { if (pointer == event.pointer) _stop(); },
    child: MouseRegion(cursor: SystemMouseCursors.click, onExit: (_) => _stop(),
      child: Column(children: [
        IgnorePointer(child: SizedBox(width: double.infinity,
          child: FilledButton.icon(onPressed: () {}, icon: const Icon(Icons.lock_open), label: Text(widget.label)))),
        AnimatedBuilder(animation: progress, builder: (_, __) => LinearProgressIndicator(value: progress.value)),
      ]),
    ),
    behavior: HitTestBehavior.opaque,
  );
}

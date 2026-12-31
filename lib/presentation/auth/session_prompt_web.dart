import 'dart:ui' show ImageFilter;
import '../theme/web_theme_tokens.dart';
import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';

class SessionPromptWeb extends StatefulWidget {
  const SessionPromptWeb({super.key, required this.confirm, required this.exit,
    required this.busy, required this.error});
  final Future<void> Function(String) confirm;
  final VoidCallback exit;
  final bool busy;
  final String? error;

  @override
  State<SessionPromptWeb> createState() => _SessionPromptWebState();
}

class _SessionPromptWebState extends State<SessionPromptWeb> {
  final password = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  void submit() {
    if (widget.busy || password.text.isEmpty) return;
    final input = password.text;
    password.clear();
    widget.confirm(input);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = WebThemeTokens.of(context);
    return Scaffold(
      backgroundColor: const Color(0xff101732),
      body: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              color: tokens.surface, borderRadius: BorderRadius.circular(24),
              child: Padding(padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TweenAnimationBuilder<double>(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero : const Duration(milliseconds: 280),
                    tween: Tween(begin: 0.85, end: 1.0),
                    builder: (_, value, child) => Transform.scale(scale: value, child: child),
                    child: Icon(Icons.lock_outline_rounded, size: 48, color: tokens.info),
                  ),
            const SizedBox(height: 20),
            Text(context.t('session.title'), style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(context.t('session.detail'), textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 24),
            TextField(
              controller: password, enabled: !widget.busy,
              obscureText: true, enableSuggestions: false, autocorrect: false,
              maxLength: 1024, textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: context.t('session.password'),
                counterText: '', border: const OutlineInputBorder()),
              onSubmitted: (_) => submit(),
            ),
            if (widget.error != null) Semantics(liveRegion: true, child: Text(
              context.t(widget.error!), style: TextStyle(color: colors.error))),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: widget.busy ? null : submit,
              child: widget.busy
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(context.t('session.resume')),
            ),
            TextButton(onPressed: widget.busy ? null : widget.exit,
              child: Text(context.t('session.other'), textAlign: TextAlign.center)),
          ]),
              ),
            ),
          ),
        )),
      ),
    );
  }
}

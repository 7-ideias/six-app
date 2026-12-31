import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';

class SessionPromptMobile extends StatefulWidget {
  const SessionPromptMobile({super.key, required this.confirm, required this.exit,
    required this.busy, required this.error});
  final Future<void> Function(String) confirm;
  final VoidCallback exit;
  final bool busy;
  final String? error;

  @override
  State<SessionPromptMobile> createState() => _SessionPromptMobileState();
}

class _SessionPromptMobileState extends State<SessionPromptMobile> {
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
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            CircleAvatar(radius: 40, backgroundColor: colors.primaryContainer,
              child: Icon(Icons.lock_outline_rounded, size: 38, color: colors.onPrimaryContainer)),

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
      ))),
    );
  }
}

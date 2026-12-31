import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../l10n/directory_text.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import 'directory_controls.dart';

class DirectoryCopyButton extends StatelessWidget {
  const DirectoryCopyButton(this.field, this.value, this.color, {super.key});

  final String field;
  final String value;
  final Color color;

  Future<void> _copy(BuildContext context) async {
    var message = 'copied';
    try {
      await Clipboard.setData(ClipboardData(text: value));
    } on PlatformException {
      message = 'copyFailed';
    } on MissingPluginException {
      message = 'copyFailed';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(directoryText(context, message))));
  }

  @override
  Widget build(BuildContext context) => IconButton(
    key: ValueKey('directory-copy-$field'),
    tooltip: '${context.t('common.copy')} · ${directoryText(context, field)}',
    color: color,
    iconSize: 19,
    constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
    onPressed: value.trim().isEmpty ? null : () => _copy(context),
    icon: const Icon(Icons.copy_rounded),
  );
}

/// Anuncia somente o valor final e formata o número no idioma do comércio.
class DirectoryCount extends StatelessWidget {
  const DirectoryCount(this.field, this.value, this.color, {super.key});

  final String field;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LocaleSettingsProvider>();
    String label(int n) =>
        '${directoryText(context, field)} · ${settings.formatInteger(n)}';
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return Semantics(
      label: label(value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: reduce ? value : 0, end: value),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (_, count, _) => DirectoryBadge(label(count), color),
      ),
    );
  }
}

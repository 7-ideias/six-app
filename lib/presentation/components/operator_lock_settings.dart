import 'package:flutter/material.dart';
import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../theme/web_theme_tokens.dart';

class OperatorLockSettings extends StatefulWidget {
  const OperatorLockSettings({super.key, this.mobile = false});
  final bool mobile;
  @override
  State<OperatorLockSettings> createState() => _OperatorLockSettingsState();
}

class _OperatorLockSettingsState extends State<OperatorLockSettings> {
  final lock = OperatorLock.instance;
  late bool pin = lock.policyPin;
  late int minutes = lock.minutes;
  String? feedback;

  Future<void> _save() async {
    final ok = await lock.submit('configurar', {'exigirPin': pin, 'minutos': minutes});
    if (mounted) setState(() => feedback = ok ? 'saved' : 'failed');
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => context.t('lock.$key');
    final options = Wrap(spacing: 8, runSpacing: 6, children: [
      for (final value in [0, 1, 3, 5, 10, 15])
        ChoiceChip(
          label: Text(value == 0 ? t('off') : '$value min'),
          selected: minutes == value,
          onSelected: (_) => setState(() { minutes = value; feedback = null; }),
        ),
    ]);
    final mode = SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(t('require')),
      subtitle: Text(t(pin ? 'personal' : widget.mobile ? 'simple' : 'webPassword')),
      value: pin,
      onChanged: (value) => setState(() { pin = value; feedback = null; }),
    );
    final save = ListenableBuilder(listenable: lock, builder: (ctx, _) => FilledButton.icon(
      onPressed: lock.busy || !lock.active ? null : _save,
      icon: const Icon(Icons.save_outlined),
      label: Text(ctx.t('common.save')),
    ));
    if (widget.mobile) {
      final colors = context.sixMobileColors;
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(title: Text(t('title'))),
        body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
          mode,
          Divider(color: colors.border),
          const SizedBox(height: 14),
          Text(t('timeout'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          options,
          const SizedBox(height: 24),
          save,
          if (feedback != null) Text(t(feedback!), textAlign: TextAlign.center),
        ])),
      );
    }
    final colors = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: colors.cardBackground, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          CircleAvatar(backgroundColor: colors.selectedBackground,
            child: Icon(Icons.lock_outline, color: colors.info)),
          const SizedBox(width: 14),
          Expanded(child: Text(t('title'), style: Theme.of(context).textTheme.titleLarge)),
        ]),
        mode,
        Divider(color: colors.divider),
        const SizedBox(height: 12),
        Text(t('timeout'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        options,
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12,
          children: [if (feedback != null) Text(t(feedback!)), save]),
      ]),
    );
  }
}

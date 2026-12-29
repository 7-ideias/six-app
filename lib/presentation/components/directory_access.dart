import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../core/services/admin_portal_service.dart';
import '../../data/models/billing_access.dart';
import '../../data/services/billing_access_api.dart';
import '../../l10n/directory_text.dart';
import '../../providers/locale_settings_provider.dart';
import 'web/six_web_animated_dialog.dart';

Future<bool> confirmLoss(BuildContext c, String name) async {
  Widget modal(BuildContext ctx) => AlertDialog(
    scrollable: true,
    icon: Icon(
      Icons.lock_outline,
      size: 44,
      color: Theme.of(ctx).colorScheme.error,
    ),
    title: Text(directoryText(ctx, 'warning')),
    content: Text('$name\n\n${directoryText(ctx, "impact")}'),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx, false),
        child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
      ),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(ctx).colorScheme.error,
          foregroundColor: Theme.of(ctx).colorScheme.onError,
        ),
        onPressed: () => Navigator.pop(ctx, true),
        child: Text(directoryText(ctx, 'revoke')),
      ),
    ],
  );
  return (await (kIsWeb
          ? showSixWebAnimatedDialog<bool>(context: c, builder: modal)
          : showDialog<bool>(context: c, builder: modal))) ==
      true;
}

String directoryDate(BuildContext c, DateTime? value) =>
    value == null
        ? directoryText(c, 'none')
        : c.watch<LocaleSettingsProvider>().formatDate(value.toLocal());
String untilDate(BuildContext c, DateTime? value) {
  if (value == null) return directoryText(c, 'none');
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final days = day(value.toLocal()).difference(day(DateTime.now())).inDays;
  final label = directoryText(c, switch (days) {
    0 => 'today',
    1 => 'tomorrow',
    -1 => 'yesterday',
    _ => days > 0 ? 'left' : 'late',
  });
  return '${directoryDate(c, value)}\n${label.replaceAll("{n}", days.abs().toString())}';
}

String accessLabel(BuildContext c, AdminCommerce a) {
  if (a.indefinite) return directoryText(c, 'manual');
  if (a.manual) {
    return '${directoryText(c, "temporary")} ${directoryDate(c, a.manualUntil)}';
  }
  if (a.trial) {
    return '${directoryText(c, "untilTrial")} ${directoryDate(c, a.trialUntil)}';
  }
  return directoryText(c, a.paid ? 'active' : 'blocked');
}

String planLabel(BuildContext c, AdminCommerce a) {
  final name = a.plan(Localizations.localeOf(c).toLanguageTag());
  return name.isEmpty ? directoryText(c, 'none') : name;
}

class AccessToggle extends StatefulWidget {
  const AccessToggle(this.account, this.refresh, {super.key, this.api});
  final AdminCommerce account;
  final Future<void> Function() refresh;
  final BillingAccessApi? api;
  @override
  State<AccessToggle> createState() => _ToggleState();
}

class _ToggleState extends State<AccessToggle> {
  bool busy = false;
  Future<void> change(bool enabled) async {
    if (busy) return;
    final a = widget.account;
    busy = true;
    final api = widget.api ?? BillingAccessApi();
    try {
      if (!enabled &&
          a.wouldBlock(DateTime.now()) &&
          !await confirmLoss(context, a.name)) {
        return;
      }
      if (!mounted || widget.account != a) return;
      setState(() {});
      final current = BillingAccess(
        companyId: a.id,
        status: a.manual ? 'MANUAL_RELEASE' : '',
        allowed: a.manual || a.paid || a.trial,
        manualRelease: a.manual,
        version: a.version,
      );
      await api.release(current, enabled, '');
      if (!mounted) return;
      await widget.refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(directoryText(context, 'changed'))),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(directoryText(context, 'failed'))));
      await widget.refresh();
    } finally {
      if (widget.api == null) api.close();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Tooltip(
    message: '${directoryText(c, "grant")} · ${widget.account.name}',
    child:
        busy
            ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
            : Switch.adaptive(
              value: widget.account.indefinite,
              onChanged: change,
            ),
  );
}

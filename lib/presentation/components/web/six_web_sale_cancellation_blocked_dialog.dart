import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';
import '../consulta_numero_venda.dart';
import 'six_web_modal_header.dart';

class SixWebSaleCancellationBlockedDialog extends StatelessWidget {
  const SixWebSaleCancellationBlockedDialog({
    super.key,
    required this.closed,
    required this.sale,
    required this.message,
    required this.actions,
    this.desk,
    this.received,
    this.outstanding,
  });

  final bool closed;
  final String sale;
  final String message;
  final String? desk;
  final String? received;
  final String? outstanding;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final typography = Theme.of(context).textTheme;
    final title = context.t(
      closed ? 'homeToday.cashClosed' : 'vendasAReceber.cancelFailed',
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    void close() => Navigator.pop(context);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Semantics(
          namesRoute: true,
          label: title,
          child: Dialog(
            backgroundColor: tokens.surfaceElevated,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: reduceMotion ? 1.0 : 0.90,
                            end: 1.0,
                          ),
                          duration: Duration(
                            milliseconds: reduceMotion ? 0 : 260,
                          ),
                          builder:
                              (_, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                          child: CircleAvatar(
                            backgroundColor: tokens.selectedBackground,
                            foregroundColor: tokens.info,
                            child: Icon(
                              closed
                                  ? Icons.lock_outline_rounded
                                  : Icons.receipt_long_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: typography.titleLarge?.copyWith(
                              color: tokens.primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SixWebModalClose(onPressed: close),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: typography.bodyMedium?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                    if (sale.isNotEmpty ||
                        desk?.isNotEmpty == true ||
                        received != null ||
                        outstanding != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: tokens.surfaceMuted,
                          border: Border.all(color: tokens.cardBorder),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (sale.isNotEmpty || desk?.isNotEmpty == true)
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (sale.isNotEmpty)
                                    NumeroVendaCopiavel(sale),
                                  if (desk?.isNotEmpty == true)
                                    Text(desk!, style: typography.labelMedium),
                                ],
                              ),
                            if (received != null || outstanding != null) ...[
                              if (sale.isNotEmpty || desk?.isNotEmpty == true)
                                Divider(color: tokens.cardBorder),
                              Wrap(
                                spacing: 40,
                                runSpacing: 10,
                                children: [
                                  for (final (label, value) in [
                                    ('agenda.periodSummary.received', received),
                                    ('agenda.periodSummary.open', outstanding),
                                  ])
                                    if (value != null)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            context.t(label),
                                            style: typography.labelMedium
                                                ?.copyWith(
                                                  color: tokens.secondaryText,
                                                ),
                                          ),
                                          Text(
                                            value,
                                            style: typography.titleMedium
                                                ?.copyWith(
                                                  color: tokens.primaryText,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: actions,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';

String cashAgeLabel(BuildContext context, int days, String formatted) => context
    .t(
      days == 0
          ? 'cashAge.today'
          : days == 1
          ? 'cashAge.yesterday'
          : 'cashAge.days',
    )
    .replaceAll('{n}', formatted);

class CashAge extends StatelessWidget {
  const CashAge(this.days, this.formatted, {super.key});
  final int days;
  final String formatted;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final color = days >= 2
        ? colors.error
        : days == 1
        ? (dark ? Colors.amber.shade200 : Colors.amber.shade900)
        : (dark ? Colors.teal.shade200 : Colors.teal.shade800);
    final label = cashAgeLabel(context, days, formatted);
    final hint = days > 0 ? '$label. ${context.t("cashAge.review")}' : label;
    final key = GlobalKey<TooltipState>();
    return Tooltip(
      key: key,
      message: hint,
      child: InkWell(
        onTap: () => key.currentState?.ensureTooltipVisible(),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class CashPages extends StatelessWidget {
  const CashPages(this.page, this.total, this.change, {super.key});
  final int page, total;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) {
    if (total <= 50 && page == 0) return const SizedBox.shrink();
    final labels = MaterialLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton(
          tooltip: labels.previousPageTooltip,
          onPressed: page > 0 ? () => change(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          '${labels.formatDecimal(page + 1)} / ${labels.formatDecimal((total / 50).ceil())}',
        ),
        IconButton(
          tooltip: labels.nextPageTooltip,
          onPressed: (page + 1) * 50 < total ? () => change(page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class CashEmpty extends StatelessWidget {
  const CashEmpty(
    this.count,
    this.formatted,
    this.today,
    this.clear, {
    super.key,
  });
  final int count;
  final String formatted;
  final bool today;
  final VoidCallback clear;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.t(
          count == 0
              ? 'cashAge.empty'
              : today
              ? 'caixa.operacoes.historyNoResultsToday'
              : 'caixa.operacoes.historyNoResultsFiltered',
        ),
      ),
      if (count > 0) ...[
        Text(context.t('cashAge.count').replaceAll('{n}', formatted)),
        TextButton(onPressed: clear, child: Text(context.t('cashAge.all'))),
      ],
    ],
  );
}

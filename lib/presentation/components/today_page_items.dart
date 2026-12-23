import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

/// Keep the full result for agenda totals, only build the visible page of cards.
class TodayPageItems extends StatefulWidget {
  const TodayPageItems({super.key, required this.items, required this.builder});

  final List<Map<String, dynamic>> items;
  final Widget Function(Map<String, dynamic>) builder;

  @override
  State<TodayPageItems> createState() => _TodayPageItemsState();
}

class _TodayPageItemsState extends State<TodayPageItems> {
  static const size = 25;
  int page = 0;
  bool reverse = false;

  @override
  void didUpdateWidget(TodayPageItems oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) page = 0;
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final pages = (widget.items.length / size).ceil();
    final rows = reverse ? widget.items.reversed : widget.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).previousPageTooltip,
              onPressed: page > 0 ? () => setState(() => page--) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '${locale.formatInteger(page + 1)} / ${locale.formatInteger(pages)}',
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).nextPageTooltip,
              onPressed: page + 1 < pages ? () => setState(() => page++) : null,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: context.t('produto.webList.sort.label'),
              onPressed:
                  () => setState(() {
                    reverse = !reverse;
                    page = 0;
                  }),
              icon: Icon(reverse ? Icons.arrow_upward : Icons.arrow_downward),
            ),
          ],
        ),
        ...rows.skip(page * size).take(size).map(widget.builder),
      ],
    );
  }
}

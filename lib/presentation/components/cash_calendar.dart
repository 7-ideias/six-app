import '../../domain/services/caixa/caixa_service.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/cash_history.dart';
import '../../providers/locale_settings_provider.dart';
import 'cash_history_widgets.dart';

/// Recalculate civil midnight instead of adding 24 hours across DST.
mixin CashCalendar<T extends StatefulWidget> on State<T> {
  Widget cashAge(String opened) {
    final locale = context.watch<LocaleSettingsProvider>();
    final instant = cashInstant(opened);
    if (instant == null) return const Text('—');
    final days = cashDays(instant, locale.nowInCompany, locale.timeZone);
    return CashAge(days, locale.formatInteger(days));
  }

  Timer? _midnight;
  String? _zone;
  CaixaService get historyService;
  CashHistoryQuery historyQuery(String zone);
  void applyHistory(CashHistoryPage data);
  void finishHistory() {}

  int _generation = 0;
  int historyIndex = 0;
  bool historyError = false;
  bool readingHistory = false;
  List<String> historySessions = [];
  CashHistoryPage? historyPage;

  void resetHistory() {
    _generation++;
    historySessions = [];
    historyPage = null;
    historyIndex = 0;
    historyError = readingHistory = false;
  }

  void onCashDateChanged() => changePage(0);

  void changePage(int index) {
    setState(() => historyIndex = index);
    readHistory();
  }

  Future<void> readHistory() async {
    final service = historyService;
    if (service is! PagedCaixaService || historySessions.isEmpty) return;
    final ticket = ++_generation;
    final zone = context.read<LocaleSettingsProvider>().timeZone;
    setState(() {
      readingHistory = true;
      historyError = false;
    });
    try {
      final data = await service.history(historyQuery(zone));
      if (!mounted || ticket != _generation) return;
      if (historyIndex > 0 && data.rows.isEmpty) {
        historyIndex = 0;
        await readHistory();
        return;
      }
      setState(() {
        historyPage = data;
        applyHistory(data);
      });
    } catch (_) {
      if (mounted && ticket == _generation) setState(() => historyError = true);
    } finally {
      if (mounted && ticket == _generation)
        setState(() {
          readingHistory = false;
          finishHistory();
        });
    }
  }

  void _schedule(LocaleSettingsProvider locale) {
    _midnight?.cancel();
    final now = locale.nowInCompany;
    final next = locale.companyTimeToUtc(
      DateTime(now.year, now.month, now.day + 1),
    );
    _midnight = Timer(
      next.difference(now).abs() + const Duration(milliseconds: 100),
      () {
        if (!mounted) return;
        _schedule(locale);
        onCashDateChanged();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Provider.of<LocaleSettingsProvider>(context);
    if (_zone == locale.timeZone) return;
    final changed = _zone != null;
    _zone = locale.timeZone;
    _schedule(locale);
    if (changed)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onCashDateChanged();
      });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }
}

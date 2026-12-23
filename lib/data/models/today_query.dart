import 'package:flutter/foundation.dart';
import 'workspace_home_model.dart';

/// Owned by one pushed route. Never stored in the user's filter preferences.
class TodayQuery extends ChangeNotifier {
  TodayQuery(this.section, this.indicator);

  final WorkspaceHomeSection section;
  String? indicator;
  int? count;
  int revision = 0;
  VoidCallback? reload;
  bool _disposed = false;

  bool get overdue => indicator?.startsWith('overdue') == true;
  bool get receivable =>
      indicator == 'receivableToday' || indicator == 'overdueReceivable';

  Set<WorkspaceHomeSection> get affected => {
    section,
    if (section == WorkspaceHomeSection.technicalServices ||
        section == WorkspaceHomeSection.reservations)
      WorkspaceHomeSection.financial,
    if (section == WorkspaceHomeSection.financial ||
        section == WorkspaceHomeSection.technicalServices)
      WorkspaceHomeSection.cash,
    if (section == WorkspaceHomeSection.reservations)
      WorkspaceHomeSection.stock,
  };

  bool acceptsPeriod(DateTime start, DateTime end, DateTime today) {
    if (overdue) return start.isBefore(today);
    return !start.isAfter(today) && !end.isBefore(today);
  }

  void refineStock(String filter) {
    if (filter == 'todos' || indicator == null) return;
    const matches = {
      'negative': 'estoqueNegativo',
      'withoutStock': 'semEstoque',
      'belowMinimum': 'estoqueBaixo',
    };
    if (matches[indicator] != filter) remove();
  }

  void refinePayment({required bool settled}) {
    if (settled && indicator == 'late') remove();
  }

  void report(int value) {
    final version = revision;
    Future.microtask(() {
      if (!_disposed && version == revision && value != count) {
        count = value;
        notifyListeners();
      }
    });
  }

  void remove({bool refresh = true}) {
    if (indicator == null || _disposed) return;
    indicator = null;
    count = null;
    revision++;
    notifyListeners();
    if (refresh) reload?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    reload = null;
    super.dispose();
  }
}

import 'package:flutter/foundation.dart';
import 'workspace_home_model.dart';

/// Owned by one module visit. Never stored in the user's filter preferences.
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

  String get stockFilter => switch (indicator) {
    'negative' => 'estoqueNegativo',
    'withoutStock' => 'semEstoque',
    'belowMinimum' => 'estoqueBaixo',
    _ => 'todos',
  };

  void refineStock(String filter) {
    if (stockFilter != filter) remove();
  }

  String get dueStatus => overdue ? 'Vencido' : 'Vence hoje';

  // A priority can span multiple workflow statuses. The server has already
  // applied it, so only real status keys should be matched against each row.
  static const priorityKey = 'today:priority';
  Set<String> get initialStatuses => indicator == null ? {} : {priorityKey};

  Set<String> selectStatuses(Set<String> keys, {required bool settled}) {
    final selected = {...keys};
    if (indicator != null &&
        (selected.length != 1 ||
            !selected.contains(priorityKey) ||
            (settled && indicator == 'late'))) {
      selected.remove(priorityKey);
      remove();
    }
    return selected;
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

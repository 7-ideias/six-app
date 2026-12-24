import 'workspace_home_model.dart';

typedef CashRow = Map<String, dynamic>;
List<CashRow> cashRows(dynamic value) =>
    value is List ? value.whereType<CashRow>().toList() : [];
CashRow? cashRow(dynamic value) => value is CashRow ? value : null;

class CashView {
  CashView(this.data, bool selected)
    : session =
          selected &&
          cashRows(data['sessions']).any((s) => s['closed'] == null);
  static CashView? from(WorkspaceHomeCash? cash, bool selected) =>
      cash?.dashboard == null ? null : CashView(cash!.dashboard!, selected);
  final CashRow data;
  final bool session;
  CashRow? get period => cashRow(data[session ? 'current' : 'today']);
  CashRow? get drawer => cashRow(data['drawer']);
  CashRow? get closing => cashRow(data['closing']);
  List<CashRow> get registers =>
      cashRows(
        data['sessions'],
      ).where((r) => !session || r['closed'] == null).toList();
  List<CashRow> get active =>
      registers.where((s) => s['closed'] == null).toList();
  List<CashRow> get alerts => cashRows(data['alerts']);
  List<String> get metrics => [
    if (period != null) ...['receipts', 'expenses'],
    if (drawer != null) 'expected',
    if (period != null) 'sales',
    if ((period?['reversed'] ?? 0) > 0) 'reversals',
  ];
  num? value(String key) =>
      key == 'expected' ? (drawer?['expected']) : (period?[key]);
  static const components = [
    'initial',
    'received',
    'supplies',
    'withdrawals',
    'payments',
    'reversed',
  ];
  List<CashRow> entries(String key, {String? id}) {
    final physical = components.contains(key);
    final source =
        physical
            ? cashRow(data['current'])
            : key == 'closing'
            ? cashRow(closing?['period'])
            : period;
    return cashRows(source?['entries']).where((e) {
      if (id != null && e['session'] != id) return false;
      if (physical && e['cash'] != true) return false;
      final kind = e['kind'];
      final receipt =
          e['income'] == true &&
          !['ABERTURA_CAIXA', 'SUPRIMENTO', 'ESTORNO'].contains(kind);
      final expense = e['income'] == false && kind != 'ESTORNO';
      return switch (key) {
        'initial' => kind == 'ABERTURA_CAIXA',
        'supplies' => kind == 'SUPRIMENTO',
        'withdrawals' => kind == 'SANGRIA',
        'payments' => expense && kind != 'SANGRIA',
        'received' || 'receipts' => receipt,
        'expenses' => expense,
        'sales' => kind == 'VENDA' && receipt,
        'reversals' || 'reversed' => kind == 'ESTORNO',
        _ => true,
      };
    }).toList();
  }

  Map<String, num> groups(String key) {
    final sums = <String, num>{};
    for (final e in entries(key)) {
      final name = (e[key == 'expenses' ? 'kind' : 'method'] ?? '—').toString();
      sums[name] = (sums[name] ?? 0) + (e['amount'] as num);
    }
    return sums;
  }
}

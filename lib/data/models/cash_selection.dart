import 'cash_view.dart';

class CashSelection {
  const CashSelection(this.key, {this.id, this.group});
  final String key;
  final String? id, group;
  String get title => switch (key) {
    'expected' => 'expected',
    'alerts' => 'alerts',
    'registers' => 'registers',
    _ => key,
  };
  List<CashRow> rows(CashView view) =>
      view
          .entries(key, id: id)
          .where(
            (e) =>
                group == null ||
                e[key == 'expenses' ? 'kind' : 'method'] == group,
          )
          .toList();
}

import 'caixa_models.dart';
import 'caixa_completo_movimentos_models.dart';
import '../../core/utils/company_time.dart';

DateTime? cashInstant(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return null;
  // The cash API persists UTC LocalDateTime without a suffix.
  return DateTime.tryParse(
    RegExp(r'(Z|[+-]\d\d:?\d\d)$', caseSensitive: false).hasMatch(text)
        ? text
        : '${text}Z',
  );
}

int cashDays(DateTime opened, DateTime now, String zone) {
  DateTime date(DateTime instant) {
    final d = CompanyTime.fromInstant(instant, zone);
    return DateTime.utc(d.year, d.month, d.day);
  }

  final days = date(now).difference(date(opened)).inDays;
  return days < 0 ? 0 : days;
}

class CashHistoryQuery {
  const CashHistoryQuery(
    this.sessions,
    this.zone, {
    this.page = 0,
    this.start,
    this.end,
    this.nature,
    this.status,
    this.type,
    this.method,
    this.movement,
  });
  final List<String> sessions;
  final String zone;
  final int page;
  final DateTime? start, end;
  final String? nature, status, type, method, movement;
  Map<String, dynamic> toJson() => {
    'sessoes': sessions,
    'pagina': page,
    if (start case final d?)
      'inicio': CompanyTime.toInstant(
        DateTime(d.year, d.month, d.day),
        zone,
      ).toIso8601String(),
    if (end case final d?)
      'fimExclusivo': CompanyTime.toInstant(
        DateTime(d.year, d.month, d.day + 1),
        zone,
      ).toIso8601String(),
    if (nature != null) 'natureza': nature,
    if (status != null) 'status': status,
    if (type != null) 'tipo': type,
    if (method != null) 'forma': method!.replaceFirst('codigo:', ''),
    if (movement != null) 'movimento': movement,
  };
}

class CashHistoryPage {
  CashHistoryPage.fromJson(Map<String, dynamic> json)
    : total = json['total'] as int,
      sessionTotal = json['totalSessao'] as int,
      rows = _rows(json['movimento']),
      options = _rows(json['opcoes']),
      summary = ResumoCaixa.fromJson(json['resumo'] as Map<String, dynamic>),
      methods = InformacoesCaixaComSomatorioResponse.fromJson(
        json['formas'] as Map<String, dynamic>,
      );
  final int total, sessionTotal;
  final List<MovimentoCaixa> rows, options;
  final ResumoCaixa summary;
  final InformacoesCaixaComSomatorioResponse methods;
  static List<MovimentoCaixa> _rows(dynamic list) => (list as List)
      .map((v) => MovimentoCaixa.fromJson(v as Map<String, dynamic>))
      .toList();
}

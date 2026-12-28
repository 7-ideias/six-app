import 'package:intl/intl.dart';

typedef SupportRow = Map<String, dynamic>;

class SupportMetrics {
  SupportMetrics(List<SupportRow> rows, DateTime now, int days, String locale) {
    final boundary = now.subtract(Duration(days: days));
    for (final r in rows) {
      final end = DateTime.tryParse(r['fim'] ?? '');
      if (end == null) continue;
      if (end.isBefore(boundary)) {
        previous.add(r);
        continue;
      }
      current.add(r);
      final start = DateTime.tryParse(r['inicio'] ?? '')?.toLocal();
      if (start != null) {
        final labels = switch (locale) {
          'es' => ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'],
          'en' => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
          _ => ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
        };
        count(
          'hours',
          '${labels[start.weekday - 1]} ${start.hour.toString().padLeft(2, "0")}h',
        );
      }
      count('client', r['empresa']);
      count('agent', r['atendente']);
      for (final entry
          in {
            'country': 'pais',
            'language': 'idioma',
            'platform': 'plataforma',
          }.entries) {
        count(entry.key, r['contexto']?[entry.value]);
      }
    }
    groups['client']?.removeWhere((_, count) => count < 2);
  }
  final current = <SupportRow>[], previous = <SupportRow>[];
  final groups = <String, Map<String, int>>{};
  void count(String field, String? value) {
    if (value == null || value.isEmpty) return;
    (groups[field] ??= {}).update(value, (n) => n + 1, ifAbsent: () => 1);
  }

  static Map<String, String> summary(List<SupportRow> rows, String locale) {
    String mean(Iterable<num> values, String unit) {
      final list = values.toList();
      if (list.isEmpty) return '—';
      return NumberFormat(
            '0.#',
            locale,
          ).format(list.fold<num>(0, (a, b) => a + b) / list.length) +
          unit;
    }

    Iterable<double> times(String key) sync* {
      for (final r in rows) {
        final t = DateTime.tryParse(r[key] ?? ''),
            start = DateTime.tryParse(r['inicio'] ?? '');
        if (t != null && start != null) {
          yield t.difference(start).inSeconds / 60;
        }
      }
    }

    return {
      'closed': '${rows.length}',
      'auto': '${rows.where((r) => r['automatico'] == true).length}',
      'wait': mean(times('resposta'), ' min'),
      'duration': mean(times('fim'), ' min'),
      'rating': mean(rows.map((r) => r['nota']).whereType<int>(), '/5'),
      'reopen':
          rows.isEmpty
              ? '—'
              : NumberFormat.percentPattern(locale).format(
                rows.where((r) => r['reaberto'] == true).length / rows.length,
              ),
    };
  }
}

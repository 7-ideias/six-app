import 'package:intl/intl.dart';
import '../../core/services/admin_planos_service.dart';
import '../../data/services/produtos/listagem_produtos_web.dart';
import '../../l10n/plan_texts.dart';

const planFields = [
  'name',
  'code',
  'MENSAL',
  'ANUAL',
  'other',
  'order',
  'status',
  'description',
];
const planFilters = ['all', 'PUBLICADO', 'RASCUNHO', 'ARQUIVADO'];

extension PlanRow on AdminPlanoPublico {
  AdminPlanoTraducao? translation(String lang) =>
      traducoes.entries
          .where((e) => e.key.split('-').first == lang)
          .firstOrNull
          ?.value ??
      traducoes['pt-BR'] ??
      traducoes.values.firstOrNull;
  String title(String lang) => translation(lang)?.nome ?? codigo;
  List<AdminPlanoPreco> rates(String key) =>
      precos
          .where(
            (p) =>
                key == 'other'
                    ? !['MENSAL', 'ANUAL'].contains(p.periodicidade)
                    : p.periodicidade == key,
          )
          .toList()
        ..sort((a, b) => a.currencyCode.compareTo(b.currencyCode));
  String display(String field, PlanTexts texts, String locale) {
    switch (field) {
      case 'name':
        return title(texts.language);
      case 'code':
        return codigo;
      case 'description':
        return translation(texts.language)?.descricao ?? '';
      case 'order':
        return ordemExibicao.toString();
      case 'status':
        return texts.statusLabel(status);
      default:
        return rates(field)
            .map((p) {
              if (p.periodicidade == 'GRATUITO') {
                return texts.periodicityLabel('GRATUITO');
              }
              final money = NumberFormat.simpleCurrency(
                locale: locale,
                name: p.currencyCode,
              ).format(p.valor);
              return field == 'other'
                  ? '${texts.periodicityLabel(p.periodicidade)} · $money'
                  : money;
            })
            .join('\n');
    }
  }
}

class PlanDirectory {
  String query = '', filter = 'all', sort = 'order';
  bool desc = false;
  Set<String> visible = defaults();
  static Set<String> defaults() =>
      planFields.where((f) => f != 'description').toSet();
  ListagemProdutosWeb? _prefs;
  bool _changed = false;
  void dispose() => _prefs?.dispose();
  Future<void> restore(String platform, void Function() update) async {
    if (_prefs != null) return;
    final prefs =
        _prefs = ListagemProdutosWeb(directoryPlatform: 'plans-$platform');
    try {
      await prefs.restore((data) {
        if (_changed || data['columns'] is! List) return;
        visible = {
          'name',
          ...planFields.where((data['columns'] as List).contains),
        };
        sort = visible.contains(data['sort']) ? data['sort'] : 'name';
        desc = data['desc'] == true;
        update();
      });
    } catch (_) {
      /* Keep current settings offline. */
    }
  }

  void columns(Set<String> value) {
    visible = {'name', ...planFields.where(value.contains)};
    if (!visible.contains(sort)) {
      sort = 'name';
      desc = false;
    }
    _save();
  }

  void order(String key) {
    desc = sort == key ? !desc : false;
    sort = key;
    _save();
  }

  Future<void> _save() async {
    _changed = true;
    try {
      await _prefs?.save({
        'columns': visible.toList(),
        'sort': sort,
        'desc': desc,
      });
    } catch (_) {
      /* Local preferences remain available. */
    }
  }

  List<AdminPlanoPublico> search(List<AdminPlanoPublico> list) {
    final q = query.trim().toLowerCase();
    return list
        .where(
          (p) =>
              q.isEmpty ||
              p.codigo.toLowerCase().contains(q) ||
              p.traducoes.values.any(
                (t) =>
                    t.nome.toLowerCase().contains(q) ||
                    t.descricao.toLowerCase().contains(q),
              ),
        )
        .toList();
  }

  List<AdminPlanoPublico> filtered(
    List<AdminPlanoPublico> matches,
    PlanTexts texts,
  ) {
    final result =
        matches.where((p) => filter == 'all' || p.status == filter).toList();
    result.sort((a, b) {
      int cmp;
      if (sort == 'order') {
        cmp = a.ordemExibicao.compareTo(b.ordemExibicao);
      } else if (['MENSAL', 'ANUAL', 'other'].contains(sort)) {
        final x = a.rates(sort).firstOrNull, y = b.rates(sort).firstOrNull;
        if (x == null || y == null) {
          return x == null && y == null
              ? a.codigo.compareTo(b.codigo)
              : x == null
              ? 1
              : -1;
        }
        cmp = x.currencyCode.compareTo(y.currencyCode);
        if (cmp == 0) cmp = x.valor.compareTo(y.valor);
      } else {
        cmp = a
            .display(sort, texts, 'en')
            .toLowerCase()
            .compareTo(b.display(sort, texts, 'en').toLowerCase());
      }
      return cmp == 0
          ? a.codigo.compareTo(b.codigo)
          : desc
          ? -cmp
          : cmp;
    });
    return result;
  }
}

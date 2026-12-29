import '../../core/services/admin_portal_service.dart';
import '../../data/services/produtos/listagem_produtos_web.dart';

typedef DirectoryUser = AdminUsuarioEmpresaAtiva;
const fields = [
  'name',
  'email',
  'total',
  'admins',
  'paid',
  'unpaid',
  'manual',
  'trial',
  'role',
  'last',
  'staff',
  'phone',
  'id',
];
const facets = [
  'all',
  'paid',
  'unpaid',
  'mixed',
  'manual',
  'trial',
  'admin',
  'other',
];

extension DirectoryCounts on DirectoryUser {
  bool get isAdmin =>
      hasAccounts
          ? admins.isNotEmpty
          : ['ADMIN', 'ADMINISTRADOR'].contains(papel.toUpperCase());
  int get paidCount =>
      hasAccounts
          ? admins.where((a) => a.paid).length
          : planoPago
          ? 1
          : 0;
  int get unpaidCount => hasAccounts ? admins.length - paidCount : 0;
  int get indefiniteCount => admins.where((a) => a.indefinite).length;
  int get trialCount => admins.where((a) => a.trial).length;
  bool matches(String key) => switch (key) {
    'all' => true,
    'admin' => isAdmin,
    'other' => !isAdmin,
    'mixed' => paidCount > 0 && unpaidCount > 0,
    'paid' => paidCount > 0,
    'unpaid' => unpaidCount > 0,
    'trial' => trialCount > 0,
    'manual' => indefiniteCount > 0,
    _ => false,
  };
  Object value(String key) => switch (key) {
    'name' => nomeExibicao,
    'email' => email,
    'phone' => celular,
    'id' => identificador,
    'total' => admins.length + staff,
    'admins' => admins.length,
    'staff' => staff,
    'paid' => paidCount,
    'unpaid' => unpaidCount,
    'manual' => indefiniteCount,
    'trial' => trialCount,
    'last' => ultimoLoginEm?.millisecondsSinceEpoch ?? -1,
    'role' => isAdmin ? 'admin' : 'other',
    _ => '',
  };
}

class SixoDirectory {
  final selected = <String>{};
  static Set<String> defaults() =>
      fields.where((f) => f != 'id' && f != 'trial').toSet();
  Set<String> visible = defaults();
  String sort = 'name';
  bool desc = false;
  ListagemProdutosWeb? _prefs;
  bool _changed = false;
  void toggle(String key) {
    if (key == 'all') {
      selected.clear();
      return;
    }
    if (selected.remove(key)) return;
    if (key == 'admin' || key == 'other') {
      selected.removeAll(['admin', 'other']);
    }
    selected.add(key);
  }

  List<DirectoryUser> results(
    List<DirectoryUser> users,
    String q, {
    bool filtered = true,
  }) {
    final term = q.trim().toLowerCase();
    final list =
        users
            .where(
              (u) =>
                  (!filtered || selected.every(u.matches)) &&
                  (term.isEmpty ||
                      [
                        u.nome,
                        u.email,
                        u.celular,
                        u.papel,
                        u.keycloakId,
                        u.idUnicoDoUsuario,
                        ...u.admins.map((a) => a.name),
                      ].any((s) => s.toLowerCase().contains(term))),
            )
            .toList();
    if (filtered) {
      list.sort((a, b) {
        final x = a.value(sort), y = b.value(sort);
        final order =
            x is int && y is int
                ? x.compareTo(y)
                : x.toString().toLowerCase().compareTo(
                  y.toString().toLowerCase(),
                );
        return order == 0
            ? a.identificador.compareTo(b.identificador)
            : desc
            ? -order
            : order;
      });
    }
    return list;
  }

  void order(String key) {
    desc = sort == key ? !desc : false;
    sort = key;
    save();
  }

  void columns(Set<String> keys) {
    visible = {'name', ...fields.where(keys.contains)};
    if (!visible.contains(sort)) {
      sort = 'name';
      desc = false;
    }
    save();
  }

  Future<void> restore(String platform, void Function() update) async {
    if (_prefs != null) return;
    final prefs = _prefs = ListagemProdutosWeb(directoryPlatform: platform);
    try {
      await prefs.restore((data) {
        if (_changed || data['columns'] is! List) return;
        visible = {'name', ...fields.where((data['columns'] as List).contains)};
        sort = visible.contains(data['sort']) ? data['sort'] : 'name';
        desc = data['desc'] == true;
        update();
      });
    } catch (_) {
      /* Keep local settings when sync is unavailable. */
    }
  }

  Future<void> save() async {
    _changed = true;
    try {
      await _prefs?.save({
        'columns': visible.toList(),
        'sort': sort,
        'desc': desc,
      });
    } catch (_) {
      /* Local cache survives a failed synchronization. */
    }
  }

  void dispose() => _prefs?.dispose();
}

import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/entrada_pessoa.dart';
import '../../../data/services/pessoas/pessoas_web_api.dart';
import '../../../l10n/pessoas_web.dart';
import '../../../providers/locale_settings_provider.dart';
import '../../theme/web_theme_tokens.dart';
import '../six_visual_asset_shimmer.dart';
import '../user_profile_avatar_image.dart';
import 'six_web_modal_route.dart';
import 'six_web_select_field.dart';

typedef ConsultaPessoas =
    Future<PessoaJson> Function(Map<String, String> filtros);

class PessoasTabelaWeb extends StatefulWidget {
  const PessoasTabelaWeb({
    super.key,
    required this.lista,
    required this.embedded,
    this.onBack,
    this.create,
    this.edit,
    this.delete,
    this.permissions,
    this.review,
    this.manage,
    this.consulta,
    this.onRows,
  });
  final String lista;
  final bool embedded;
  final VoidCallback? onBack, create, manage;
  final ValueChanged<PessoaJson>? edit, delete, review;
  final ValueChanged<List<PessoaJson>>? onRows;
  final Future<List<String>> Function(String id)? permissions;
  final ConsultaPessoas? consulta;
  @override
  PessoasTabelaState createState() => PessoasTabelaState();
}

class PessoasTabelaState extends State<PessoasTabelaWeb> with NomesAtuais<PessoasTabelaWeb> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if ((client && tipo != CadastroAlterado.colaborador) ||
        (staff && tipo != CadastroAlterado.cliente)) await reload();
  }

  final _text = TextEditingController();
  final _scroll = ScrollController();
  late final _api = PessoasWebApi(widget.lista);
  Timer? _timer;
  Future<void> _writing = Future.value();
  bool _refreshing = false;
  bool _ready = false, _loading = true, _error = false, _desc = false;
  int _version = 0, _page = 1, _size = 25;
  String _sort = 'name';
  final _filters = <String, String>{};
  late Set<String> _visible = _defaults;
  PessoaJson _data = {};
  bool get staff => widget.lista == 'colaboradores';
  bool get client => widget.lista == 'clientes';
  bool get supplier => widget.lista == 'fornecedores';
  bool get invites => _filters['status'] == 'invites';
  bool get reviews => _data['request'] == true || _data['approve'] == true;
  String get singular =>
      supplier
          ? 'fornecedor'
          : client
          ? 'cliente'
          : 'colaborador';
  List<String> get available => [
    'doc',
    if (supplier) 'type',
    'phone',
    'email',
    'status',
    if (client) 'credit',
    if (!staff) 'address',
    'date',
  ];
  Set<String> get _defaults => available.toSet()..remove('address');
  String t(String key) => context.pessoas(key);
  WebThemeTokens get tokens => WebThemeTokens.of(context);
  Color get accent => Theme.of(context).colorScheme.primary;
  LocaleSettingsProvider? get locale => context.read<LocaleSettingsProvider?>();
  bool get br =>
      (locale?.countryCode ?? Localizations.localeOf(context).countryCode) ==
      'BR';
  List<PessoaJson> get rows =>
      (_data['items'] as List? ?? []).cast<PessoaJson>();
  int get total => _data['total'] ?? 0;
  int get pages => math.max(1, (total / _size).ceil());
  int count(String k) => _data['counts']?[k] ?? 0;
  String number(int v) => locale?.formatInteger(v) ?? '$v';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      if (widget.consulta == null) {
        await _api.iniciar();
        final prefs = await _api.restaurar();
        if (!mounted) return;
        if ([10, 25, 50, 100].contains(prefs['size'])) _size = prefs['size'];
        if (available.contains(prefs['sort'])) _sort = prefs['sort'];
        _desc = prefs['desc'] == true;
        if (prefs['columns'] is List) {
          _visible =
              available.where((k) => prefs['columns'].contains(k)).toSet();
        }
      }
      _ready = true;
      await reload();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  void _save() {
    if (widget.consulta != null || !_ready) return;
    final prefs = {
      'size': _size,
      'sort': _sort,
      'desc': _desc,
      'columns': _visible.toList(),
    };
    _writing = _writing.then((_) => _api.salvar(prefs)).catchError((Object e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t('sync'))));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    _scroll.dispose();
    if (widget.consulta == null) _writing.whenComplete(_api.dispose);
    super.dispose();
  }

  Future<PessoaJson> _fetch(Map<String, String> q) =>
      widget.consulta?.call(q) ?? _api.consultar(q);
  Future<void> openId(String id) async {
    try {
      final data = await _fetch({'id': id});
      if (mounted && (data['items'] as List).isNotEmpty) {
        await _details(data['items'].first);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t('error'))));
      }
    }
  }

  Future<void> reload({int? page}) async {
    if (!_ready || !mounted) return;
    _timer?.cancel();
    final version = ++_version;
    if (page != null && _scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _refreshing = page == null && rows.isNotEmpty;
      _loading = !_refreshing;
      _error = false;
    });
    try {
      final result = await _fetch({
        ..._filters,
        'search': _text.text.trim(),
        'sort': _sort,
        'desc': '$_desc',
        'page': '${page ?? _page}',
        'size': '$_size',
      });
      if (!mounted || version != _version) return;
      setState(() {
        _data = result;
        _page = result['page'];
        _loading = false;
        _refreshing = false;
      });
      widget.onRows?.call(rows);
    } catch (_) {
      if (mounted && version == _version) {
        setState(() {
          _loading = false;
          _refreshing = false;
          _error = true;
        });
      }
    }
  }

  void _filter(String value) {
    if (value == 'clear') {
      _filters.clear();
      _text.clear();
    } else {
      final key = switch (value) {
        'PF' || 'PJ' => 'type',
        'allowed' || 'blocked' || 'disabled' => 'credit',
        'pending' || 'invited' => 'review',
        _ => 'status',
      };
      if (value == 'all' || _filters[key] == value) {
        _filters.remove(key);
      } else {
        _filters[key] = value;
      }
    }
    reload(page: 1);
  }

  void _search(String value) {
    _timer?.cancel();
    _version++;
    setState(() {});
    _timer = Timer(const Duration(milliseconds: 350), () => reload(page: 1));
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleSettingsProvider?>();
    final body = Material(
      color: tokens.surface,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final pad = c.maxWidth < 650 ? 12.0 : 28.0;
            final w = c.maxWidth - pad * 2;
            final cols = _columns(w);
            return Padding(
              padding: EdgeInsets.fromLTRB(pad, 16, pad, 6),
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (widget.onBack != null)
                                    BackButton(onPressed: widget.onBack),
                                  Text(
                                    t('people'),
                                    style: TextStyle(
                                      color: tokens.secondaryText,
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right, size: 17),
                                  Text(t(widget.lista)),
                                ],
                              ),
                              SizedBox(
                                width: w,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          supplier
                                              ? Icons.storefront_outlined
                                              : Icons.people_outline,
                                          color: accent,
                                          size: 28,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          t(widget.lista),
                                          style: TextStyle(
                                            fontSize: w < 550 ? 22 : 30,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        IconButton(
                                          tooltip:
                                              MaterialLocalizations.of(
                                                context,
                                              ).refreshIndicatorSemanticLabel,
                                          onPressed:
                                              _ready &&
                                                      !_loading &&
                                                      !_refreshing
                                                  ? reload
                                                  : null,
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                          ),
                                        ),
                                        if (widget.manage != null)
                                          IconButton(
                                            tooltip: t('permissions'),
                                            onPressed: widget.manage,
                                            icon: const Icon(
                                              Icons.manage_accounts_outlined,
                                            ),
                                          ),
                                        if (widget.create != null)
                                          FilledButton.icon(
                                            key: Key('$singular-novo'),
                                            onPressed: widget.create,
                                            icon: const Icon(Icons.add),
                                            label: Text(
                                              t('new${widget.lista}'),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              _metrics(w),
                              const SizedBox(height: 20),
                              _toolbar(w),
                              const SizedBox(height: 10),
                              _line(cols, null, w),
                              if (_refreshing)
                                const LinearProgressIndicator(minHeight: 1)
                              else
                                Divider(height: 1, color: tokens.divider),
                            ],
                          ),
                        ),
                        if (_loading)
                          SliverList.builder(
                            itemCount: 6,
                            itemBuilder:
                                (_, i) => const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: SixVisualAssetShimmer(
                                    height: 52,
                                    borderRadius: 8,
                                  ),
                                ),
                          )
                        else if (_error || rows.isEmpty)
                          SliverToBoxAdapter(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  children: [
                                    Text(t(_error ? 'error' : 'empty')),
                                    if (_error)
                                      TextButton(
                                        onPressed: _ready ? reload : _start,
                                        child: Text(t('retry')),
                                      )
                                    else if (_filters.isNotEmpty ||
                                        _text.text.isNotEmpty)
                                      TextButton(
                                        onPressed: () => _filter('clear'),
                                        child: Text(t('clear')),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          SliverList.builder(
                            itemCount: rows.length,
                            itemBuilder: (_, i) => _line(cols, rows[i], w),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: tokens.divider),
                  _footer(w),
                ],
              ),
            );
          },
        ),
      ),
    );
    return widget.embedded ? body : Scaffold(body: body);
  }

  Widget _metrics(double w) {
    final keys = [
      'all',
      'active',
      'inactive',
      if (client) 'allowed',
      if (client && reviews) 'pending',
      if (staff) 'invites',
      if (supplier) ...['PJ', 'PF'],
    ];
    final n =
        w >= keys.length * 185
            ? keys.length
            : w >= 590
            ? 3
            : w >= 330
            ? 2
            : 1;
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final k in keys)
          Builder(
            builder: (_) {
              final selected =
                  k == 'all' ? _filters.isEmpty : _filters.containsValue(k);
              final color = switch (k) {
                'all' => accent,
                'active' || 'allowed' => tokens.success,
                'inactive' => tokens.secondaryText,
                'PJ' => tokens.info,
                _ => tokens.warning,
              };
              final icon = switch (k) {
                'all' =>
                  supplier ? Icons.storefront_outlined : Icons.groups_outlined,
                'active' => Icons.person_outline,
                'inactive' => Icons.block,
                'PJ' => Icons.business,
                'PF' => Icons.person_outline,
                'invites' => Icons.mail_outline,
                'pending' => Icons.schedule,
                _ => Icons.payments_outlined,
              };
              return SizedBox(
                width: (w - 10 * (n - 1)) / n,
                child: Material(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: selected ? accent : tokens.cardBorder,
                    ),
                  ),
                  color:
                      selected ? accent.withValues(alpha: .07) : tokens.surface,
                  child: InkWell(
                    key: Key('metric-$k'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _filter(k == 'all' ? 'clear' : k),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: .12),
                            child: Icon(icon, color: color, size: 21),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(
                                  t(k == 'all' ? 'total${widget.lista}' : k),
                                ),
                                Text(
                                  _data.isEmpty ? '—' : number(count(k)),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _toolbar(double w) {
    final search = TextField(
      inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
      controller: _text,
      key: Key('$singular-busca'),
      onChanged: _search,
      onSubmitted: (_) => reload(page: 1),
      decoration: InputDecoration(
        isDense: true,
        border: const OutlineInputBorder(),
        hintText: t(
          staff
              ? 'staffSearch'
              : supplier
              ? 'supplierSearch'
              : 'search',
        ),
        prefixIcon: const Icon(Icons.search),
        suffixIcon:
            _text.text.isEmpty
                ? null
                : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _text.clear();
                    reload(page: 1);
                  },
                ),
      ),
    );
    final tabs = Wrap(
      spacing: 4,
      children: [
        for (final s in ['all', 'active', 'inactive'])
          ChoiceChip(
            showCheckmark: false,
            selectedColor: accent,
            labelStyle: TextStyle(
              color:
                  (_filters['status'] ?? 'all') == s
                      ? Theme.of(context).colorScheme.onPrimary
                      : tokens.primaryText,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
            selected: (_filters['status'] ?? 'all') == s,
            label: Text(t(s)),
            onSelected: (_) => _filter(s),
          ),
      ],
    );
    final extra =
        _filters.values
            .where((v) => !['active', 'inactive'].contains(v))
            .length;
    Widget menu(bool columns) {
      final options =
          columns
              ? [...available, 'reset']
              : [
                if (staff) 'invites' else ...['PF', 'PJ'],
                if (client) ...[
                  'allowed',
                  'blocked',
                  'disabled',
                  if (reviews) ...['pending', 'invited'],
                ],
                'clear',
              ];
      return PopupMenuButton<String>(
        tooltip: t(columns ? 'columns' : 'filters'),
        position: PopupMenuPosition.under,
        onSelected: (k) {
          if (!columns) {
            _filter(k);
            return;
          }
          setState(() {
            if (k == 'reset') {
              _visible = _defaults;
            } else if (!_visible.add(k)) {
              _visible.remove(k);
            }
            if (_sort != 'name' && !_visible.contains(_sort)) {
              _sort = 'name';
              _desc = false;
            }
          });
          _save();
          reload(page: 1);
        },
        itemBuilder:
            (_) => [
              for (final k in options)
                CheckedPopupMenuItem(
                  value: k,
                  checked:
                      columns
                          ? _visible.contains(k)
                          : _filters.containsValue(k),
                  child: Text(columns ? _title(k) : t(k)),
                ),
            ],
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.cardBorder),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(columns ? Icons.view_column_outlined : Icons.tune, size: 19),
              const SizedBox(width: 7),
              Text(
                columns
                    ? t('columns')
                    : '${t("filters")}${extra > 0 ? " ($extra)" : ""}',
              ),
            ],
          ),
        ),
      );
    }

    final controls = Wrap(
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [tabs, menu(false), menu(true)],
    );
    if (w < 1100 || MediaQuery.textScalerOf(context).scale(14) > 16) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [search, const SizedBox(height: 8), controls],
      );
    }
    return Row(
      children: [Expanded(child: search), const SizedBox(width: 18), controls],
    );
  }

  String _title(String k) => switch (k) {
    'name' => t(singular),
    'doc' =>
      staff
          ? t('id')
          : br
          ? 'CPF/CNPJ'
          : t('doc'),
    'status' when staff => t('access'),
    _ => t(k),
  };
  Map<String, int> _columns(double w) {
    final cols = {
      'name': 220,
      if (_visible.contains('doc')) 'doc': 188,
      if (_visible.contains('type')) 'type': 136,
      if (_visible.contains('phone') || _visible.contains('email'))
        'contact': 220,
      if (_visible.contains('address')) 'address': 170,
      if (_visible.contains('status')) 'status': 118,
      if (_visible.contains('credit')) 'credit': 175,
      if (_visible.contains('date')) 'date': 120,
    };
    for (final k in [
      'address',
      'date',
      'type',
      'credit',
      'doc',
      'contact',
      'status',
    ]) {
      if (cols.values.reduce((a, b) => a + b) + 100 <= w) break;
      cols.remove(k);
    }
    return cols;
  }

  Widget _label(String value, {bool bold = false, Color? color}) => Text(
    value.isEmpty ? '—' : value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: bold ? 15 : 13.5,
      fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
      color: color ?? tokens.primaryText,
    ),
  );
  Widget _line(Map<String, int> cols, PessoaJson? row, double w) {
    Widget header(String k) {
      final key =
          k == 'contact' ? (_visible.contains('phone') ? 'phone' : 'email') : k;
      final selected = key == _sort;
      final c = selected ? accent : tokens.primaryText;
      return InkWell(
        onTap: () {
          _desc = selected && !_desc;
          _sort = key;
          _save();
          reload(page: 1);
        },
        child: Row(
          children: [
            Flexible(child: _label(_title(k), bold: true, color: c)),
            Icon(
              selected
                  ? (_desc ? Icons.arrow_downward : Icons.arrow_upward)
                  : Icons.unfold_more,
              size: 17,
              color: c,
            ),
          ],
        ),
      );
    }

    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          for (final entry in cols.entries)
            Expanded(
              flex: entry.value,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child:
                    row == null ? header(entry.key) : _cell(entry.key, row, w),
              ),
            ),
          SizedBox(
            width: w < 350 ? 48 : 96,
            child:
                row == null
                    ? null
                    : Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (invites && widget.delete != null)
                          IconButton(
                            tooltip: t('delete'),
                            onPressed: () => widget.delete!(row),
                            icon: Icon(
                              Icons.delete_outline,
                              color: tokens.danger,
                              size: 20,
                            ),
                          )
                        else if (widget.edit != null)
                          IconButton(
                            tooltip: t('edit'),
                            onPressed: () => widget.edit!(row),
                            icon: Icon(
                              Icons.edit_outlined,
                              color: accent,
                              size: 20,
                            ),
                          ),
                        if (w >= 350)
                          IconButton(
                            tooltip: t('details'),
                            onPressed: () => _details(row),
                            icon: const Icon(Icons.chevron_right, size: 20),
                          ),
                      ],
                    ),
          ),
        ],
      ),
    );
    if (row == null) return SizedBox(height: 46, child: body);
    return InkWell(
      onTap: () => _details(row),
      hoverColor: tokens.hoverBackground,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.divider)),
        ),
        child: body,
      ),
    );
  }

  String _value(PessoaJson r, String k) => r[k]?.toString().trim() ?? '';
  String _document(PessoaJson r) =>
      staff
          ? _value(r, invites ? 'id' : 'idUnicoPessoal')
          : EntradaPessoa(
            CampoPessoa.documento,
            brasil: br,
            pj: r['tipoPessoa'] == 'PJ',
          ).inicial(_value(r, 'documento'));
  String _phone(PessoaJson r) => EntradaPessoa(
    CampoPessoa.telefone,
    brasil: br,
  ).inicial(_value(r, staff ? 'celularDeAcesso' : 'telefone'));
  String _address(PessoaJson r) => [
    for (final k in [
      'cidade',
      'uf',
      'logradouro',
      'numero',
      'complemento',
      'bairro',
      'cep',
      'pais',
    ])
      if (_value(r, k).isNotEmpty) _value(r, k),
  ].join(', ');
  String _date(dynamic v) {
    final d = DateTime.tryParse('$v');
    return d == null
        ? '—'
        : locale?.formatDate(d) ??
            MaterialLocalizations.of(context).formatCompactDate(d);
  }

  String _credit(PessoaJson r) =>
      r['bloqueadoFiado'] == true
          ? 'blocked'
          : r['permiteCompraFiado'] == true
          ? 'enabled'
          : 'disabled';
  String _money(dynamic v) =>
      v is num ? locale?.formatCurrency(v) ?? v.toStringAsFixed(2) : '—';
  String _limit(PessoaJson r) => [
    _money(r['limiteFiado']),
    if ((r['prazoPagamentoDias'] ?? 0) > 0)
      "${r['prazoPagamentoDias']} ${t('days')}",
  ].join(' · ');
  Widget _avatar(PessoaJson r) {
    final name = _value(r, 'nome');
    final words = name.split(RegExp(r'\s+'));
    final initials =
        name.isEmpty
            ? '?'
            : '${words.first.characters.first}${words.length > 1 ? words.last.characters.first : ""}'
                .toUpperCase();
    return CircleAvatar(
      radius: 20,
      backgroundColor: accent.withValues(alpha: .11),
      child:
          _value(r, 'foto').isEmpty
              ? Text(
                initials,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              )
              : UserProfileAvatarImage(
                imageValue: r['foto'],
                size: 40,
                circle: true,
                fallbackIcon: Icons.person_outline,
                fallbackColor: accent,
              ),
    );
  }

  Widget _cell(String k, PessoaJson r, double w) {
    switch (k) {
      case 'name':
        final review = _data['review']?[r['id']];
        final sub =
            staff
                ? _value(r, 'nomeDeGuerra')
                : supplier
                ? _value(r, 'contatoResponsavel')
                : t(_value(r, 'tipoPessoa'));
        return Row(
          children: [
            _avatar(r),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _label(_value(r, 'nome'), bold: true),
                  if (sub.isNotEmpty) _label(sub, color: tokens.secondaryText),
                  if (review != null) _label(t(review), color: tokens.warning),
                  if (invites && w < 760 && _visible.contains('email'))
                    _label(_value(r, 'email')),
                ],
              ),
            ),
          ],
        );
      case 'doc':
        return _CopyValue(_document(r), color: accent);
      case 'type':
        return _label(t(_value(r, 'tipoPessoa')));
      case 'contact':
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_visible.contains('phone') && !invites) _CopyValue(_phone(r)),
            if (_visible.contains('email') &&
                (w >= 990 || !_visible.contains('phone') || invites))
              _CopyValue(_value(r, 'email')),
          ],
        );
      case 'address':
        return _label(_address(r));
      case 'date':
        return _label(_date(r[staff ? 'dataCadastro' : 'criadoEm']));
      case 'credit':
        final key = _credit(r);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(
              t(key),
              bold: true,
              color:
                  key == 'enabled'
                      ? tokens.success
                      : key == 'blocked'
                      ? tokens.danger
                      : tokens.secondaryText,
            ),
            if (key == 'enabled') _label(_limit(r)),
          ],
        );
      default:
        final active = r['ativo'] != false;
        final color =
            invites
                ? tokens.warning
                : active
                ? tokens.success
                : tokens.secondaryText;
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            decoration: BoxDecoration(
              color: color.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: _label(
              '●  ${t(invites
                  ? "invite"
                  : active
                  ? "on"
                  : "off")}',
              color: color,
            ),
          ),
        );
    }
  }

  Future<void> _details(PessoaJson r) async {
    final permissions = invites ? null : widget.permissions?.call(_document(r));
    permissions?.ignore();
    final action = await showSixWebDialog<String>(
      context: context,
      builder: (ctx) {
        Widget field(String k, String v, {bool copy = false}) =>
            v.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title(k),
                        style: TextStyle(
                          color: tokens.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                      copy ? _CopyValue(v, always: true) : SelectableText(v),
                    ],
                  ),
                );
        final key = _credit(r);
        return Dialog(
          backgroundColor: tokens.surfaceElevated,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 740),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _avatar(r),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _value(r, 'nome'),
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      CloseButton(onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  _cell('status', r, 620),
                  const Divider(),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          field('doc', _document(r), copy: true),
                          if (!staff) field('type', t(_value(r, 'tipoPessoa'))),
                          if (supplier)
                            field(
                              'responsible',
                              _value(r, 'contatoResponsavel'),
                            ),
                          if (staff && !invites)
                            field('nickname', _value(r, 'nomeDeGuerra')),
                          field('phone', _phone(r), copy: true),
                          field('email', _value(r, 'email'), copy: true),
                          field('address', _address(r)),
                          if (client) ...[
                            field(
                              'credit',
                              key == 'enabled'
                                  ? '${t(key)} · ${_limit(r)}'
                                  : t(key),
                            ),
                            field('balance', _money(r['saldoFiado'])),
                          ],
                          if (permissions != null)
                            FutureBuilder<List<String>>(
                              future: permissions,
                              builder:
                                  (_, s) =>
                                      s.connectionState != ConnectionState.done
                                          ? const LinearProgressIndicator()
                                          : field(
                                            'permissions',
                                            s.hasError
                                                ? t('error')
                                                : s.data!.isEmpty
                                                ? '—'
                                                : s.data!.join(' · '),
                                          ),
                            ),
                          field('terms', _value(r, 'condicoesPagamento')),
                          field('notes', _value(r, 'observacoes')),
                          if (!invites)
                            field(
                              'date',
                              _date(r[staff ? 'dataCadastro' : 'criadoEm']),
                            ),
                          if (r['atualizadoEm'] != null)
                            field('updated', _date(r['atualizadoEm'])),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(t('close')),
                      ),
                      if (reviews && widget.review != null)
                        OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, 'review'),
                          child: Text(t('review')),
                        ),
                      if (!invites && widget.edit != null)
                        FilledButton.icon(
                          onPressed: () => Navigator.pop(ctx, 'edit'),
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(t('edit')),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (action == 'edit') widget.edit?.call(r);
    if (action == 'review') widget.review?.call(r);
  }

  Widget _footer(double w) {
    final start = math.max(1, math.min(_page - 2, pages - 4));
    final labels = MaterialLocalizations.of(context);
    Widget button(IconData icon, String label, int page, bool enabled) =>
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: label,
          onPressed: enabled ? () => reload(page: page) : null,
          icon: Icon(icon, size: 18),
        );
    return SizedBox(
      width: w,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${number(total == 0 ? 0 : (_page - 1) * _size + 1)}–${number(math.min(total, _page * _size))} ${t("of")} ${number(total)} ${t("records")}',
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(t('display')),
              SixWebSelectField(
                label: t('display'),
                width: 86,
                compact: true,
                showInlineLabel: false,
                value: '$_size',
                items: const ['10', '25', '50', '100'],
                onSelected: (s) {
                  _size = int.parse(s);
                  _save();
                  reload(page: 1);
                },
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  button(
                    Icons.first_page,
                    labels.firstPageTooltip,
                    1,
                    _page > 1,
                  ),
                  button(
                    Icons.chevron_left,
                    labels.previousPageTooltip,
                    _page - 1,
                    _page > 1,
                  ),
                  if (w >= 740)
                    for (int i = start; i <= math.min(pages, start + 4); i++)
                      SizedBox(
                        width: 42,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: i == _page ? accent : null,
                            foregroundColor:
                                i == _page
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : null,
                          ),
                          onPressed: () => reload(page: i),
                          child: Text(number(i)),
                        ),
                      )
                  else
                    Text('$_page/$pages'),
                  button(
                    Icons.chevron_right,
                    labels.nextPageTooltip,
                    _page + 1,
                    _page < pages,
                  ),
                  button(
                    Icons.last_page,
                    labels.lastPageTooltip,
                    pages,
                    _page < pages,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CopyValue extends StatefulWidget {
  const _CopyValue(this.value, {this.color, this.always = false});
  final String value;
  final Color? color;
  final bool always;
  @override
  State<_CopyValue> createState() => _CopyValueState();
}

class _CopyValueState extends State<_CopyValue> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    if (widget.value.isEmpty) return const Text('—');
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: Row(
        children: [
          Flexible(
            child: Tooltip(
              message: widget.value,
              child: Text(
                widget.value,
                maxLines: widget.always ? null : 1,
                overflow: widget.always ? null : TextOverflow.ellipsis,
                style: TextStyle(color: widget.color, fontSize: 14),
              ),
            ),
          ),
          Opacity(
            opacity: hover || widget.always ? 1 : 0,
            child: Tooltip(
              message: context.pessoas('copy'),
              child: InkWell(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: widget.value));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(context.pessoas('copied')),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  child: Icon(
                    Icons.copy_outlined,
                    size: 15,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

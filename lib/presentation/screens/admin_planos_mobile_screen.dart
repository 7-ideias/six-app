import '../../providers/locale_settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/admin_planos_service.dart';
import '../../core/utils/limite_entrada.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../l10n/plan_texts.dart';
import '../../l10n/directory_text.dart';
import '../../l10n/storage_texts.dart';
import '../../l10n/commerce_images_texts.dart';
import '../controllers/plan_directory.dart';
import '../controllers/plan_editor.dart';
import '../components/plan_controls.dart';
import '../components/directory_controls.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../images/image_plan_fields.dart';
import 'storage_plans_mobile_screen.dart';

class AdminPlanosMobileScreen extends StatefulWidget {
  const AdminPlanosMobileScreen({super.key});
  @override
  State<AdminPlanosMobileScreen> createState() => _PlansState();
}

class _PlansState extends State<AdminPlanosMobileScreen> {
  final api = AdminPlanosService();
  final directory = PlanDirectory();
  List<AdminPlanoPublico> plans = [];
  bool loading = false, failed = false, allowed = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final access =
        context.watch<ColaboradorAutorizacoesProvider>().ehSuperUsuario;
    if (access && !allowed) {
      allowed = true;
      directory.restore('mobile', changed);
      reload();
    }
    if (!access) {
      allowed = false;
      plans = [];
    }
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    directory.dispose();
    api.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    if (!mounted || !allowed || loading) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final result = await api.listar();
      if (mounted && allowed) plans = result;
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      changed();
    }
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> edit([AdminPlanoPublico? plan]) async {
    if (!allowed || loading) return;
    final t = PlanTexts.of(context);
    final images = ImagePlanDraft();
    final input = await Navigator.push(
      context,
      MaterialPageRoute<AdminPlanoSalvarInput>(
        builder: (_) => PlanMobileEditor(plano: plan, images: images, texts: t),
      ),
    );
    if (!mounted || !allowed || input == null) return;
    setState(() => loading = true);
    try {
      final saved = await api.salvar(id: plan?.id, input: input);
      try {
        await images.save(saved.id, t.language);
        message(plan == null ? t.created : t.updated);
      } catch (_) {
        if (mounted) message(imageWord(context, 'planPartial'));
      }
    } catch (_) {
      message(t.failed);
    } finally {
      loading = false;
      await reload();
    }
  }

  Future<void> archive(AdminPlanoPublico p) async {
    final t = PlanTexts.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (c) => AlertDialog(
            title: Text(t.archiveTitle),
            content: Text(t.archiveBody(p.codigo)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(t.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(t.archive),
              ),
            ],
          ),
    );
    if (ok != true || !mounted || !allowed || loading) return;
    setState(() => loading = true);
    try {
      await api.arquivar(p.id);
      message(t.archived);
    } catch (_) {
      message(t.failed);
    } finally {
      loading = false;
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors, t = PlanTexts.of(context);
    if (!allowed) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(t.superOnly)));
    }
    return SixMobilePageShell(
      title: t.title,
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      actions: [
        IconButton(
          tooltip: t.refresh,
          onPressed: loading ? null : reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
      bodyBuilder:
          (context, controller, inset) => RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, inset + 12, 16, 42),
              children: [
                FilledButton.icon(
                  onPressed: loading ? null : () => edit(),
                  icon: const Icon(Icons.add),
                  label: Text(t.newPlan),
                ),
                OutlinedButton.icon(
                  onPressed:
                      loading
                          ? null
                          : () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder:
                                    (_) => const StoragePlansMobileScreen(),
                              ),
                            );
                            await reload();
                          },
                  icon: const Icon(Icons.storage_outlined),
                  label: Text(storageText(context, 'managePlans')),
                ),
                const SizedBox(height: 12),
                if (loading)
                  const LinearProgressIndicator()
                else if (failed)
                  TextButton(
                    onPressed: reload,
                    child: Text('${t.failed} · ${t.retry}'),
                  )
                else
                  PlanMobileList(plans, directory, changed, edit, archive),
              ],
            ),
          ),
    );
  }
}

class PlanMobileList extends StatelessWidget {
  const PlanMobileList(
    this.plans,
    this.d,
    this.changed,
    this.edit,
    this.archive, {
    super.key,
  });
  final List<AdminPlanoPublico> plans;
  final PlanDirectory d;
  final VoidCallback changed;
  final ValueChanged<AdminPlanoPublico> edit, archive;
  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors, t = PlanTexts.of(context);
    final matches = d.search(plans), rows = d.filtered(matches, t);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          initialValue: d.query,
          inputFormatters: [const LimiteEntrada(120)],
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: t.search,
          ),
          onChanged: (q) {
            d.query = q;
            changed();
          },
        ),
        const SizedBox(height: 10),
        PlanFilters(d, matches, changed),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton.icon(
              icon: Icon(d.desc ? Icons.arrow_downward : Icons.arrow_upward),
              label: Text(t.field(d.sort)),
              onPressed: () async {
                final key = await showModalBottomSheet<String>(
                  context: context,
                  useSafeArea: true,
                  builder:
                      (c) => ListView(
                        shrinkWrap: true,
                        children: [
                          for (final f in planFields.where(d.visible.contains))
                            ListTile(
                              title: Text(t.field(f)),
                              selected: d.sort == f,
                              trailing:
                                  d.sort == f
                                      ? Icon(
                                        d.desc
                                            ? Icons.arrow_downward
                                            : Icons.arrow_upward,
                                      )
                                      : null,
                              onTap: () => Navigator.pop(c, f),
                            ),
                        ],
                      ),
                );
                if (context.mounted && key != null) {
                  d.order(key);
                  changed();
                }
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.view_column_outlined),
              label: Text(directoryText(context, 'columns')),
              onPressed: () async {
                final keys = await showModalBottomSheet<Set<String>>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder:
                      (_) => FractionallySizedBox(
                        heightFactor: .8,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: PlanColumns(d),
                          ),
                        ),
                      ),
                );
                if (context.mounted && keys != null) {
                  d.columns(keys);
                  changed();
                }
              },
            ),
          ],
        ),
        if (rows.isEmpty) Text(plans.isEmpty ? t.empty : t.none),
        for (final p in rows)
          Card(
            key: ValueKey(p.id),
            margin: const EdgeInsets.only(bottom: 12),
            color: colors.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: colors.border),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (p.destaque)
                        Icon(
                          Icons.star_rounded,
                          color: colors.accent,
                          semanticLabel: t.featured,
                        ),
                      Expanded(
                        child: Text(
                          p.title(t.language),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (d.visible.contains('status'))
                        DirectoryBadge(
                          t.statusLabel(p.status),
                          p.status == 'PUBLICADO'
                              ? colors.accent
                              : colors.mutedText,
                        ),
                    ],
                  ),
                  if (d.visible.contains('code'))
                    Text(p.codigo, style: TextStyle(color: colors.mutedText)),
                  if (d.visible.contains('description'))
                    Text(p.display('description', t, locale)),
                  const SizedBox(height: 10),
                  for (final f in [
                    'MENSAL',
                    'ANUAL',
                    'other',
                    'order',
                  ].where(d.visible.contains))
                    if (p.display(f, t, locale).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.field(f),
                                style: TextStyle(color: colors.mutedText),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                p.display(f, t, locale),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  const Divider(),
                  Wrap(
                    spacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => edit(p),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(t.edit),
                      ),
                      if (p.status != 'ARQUIVADO')
                        TextButton.icon(
                          onPressed: () => archive(p),
                          icon: const Icon(Icons.archive_outlined),
                          label: Text(t.archive),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class PlanMobileEditor extends PlanEditor {
  const PlanMobileEditor({
    super.key,
    required super.plano,
    required super.images,
    required super.texts,
  });
  @override
  State<PlanMobileEditor> createState() => _PlanMobileEditorState();
}

class _PlanMobileEditorState extends PlanEditorState<PlanMobileEditor> {
  Widget field(
    TextEditingController c,
    String label, {
    int max = 80,
    int lines = 1,
    bool numeric = false,
    String? currency,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      controller: c,
      maxLines: lines,
      inputFormatters: [LimiteEntrada(max)],
      keyboardType:
          numeric ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        prefixText:
            currency == null || currency.trim().length != 3
                ? null
                : '${LocaleSettingsProvider.currencySymbolForCode(currency)} ',
        fillColor: context.sixMobileColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
  Widget select(
    String label,
    String value,
    List<String> options,
    String Function(String) text,
    ValueChanged<String> change,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(text(value)),
    trailing: const Icon(Icons.expand_more),
    onTap: () async {
      final result = await showModalBottomSheet<String>(
        context: context,
        useSafeArea: true,
        builder:
            (c) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final o in options)
                    ListTile(
                      selected: o == value,
                      title: Text(text(o)),
                      trailing: o == value ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(c, o),
                    ),
                ],
              ),
            ),
      );
      if (mounted && result != null) {
        change(result);
        changed();
      }
    },
  );
  @override
  Future<bool?> confirmDiscard() {
    final t = widget.texts;
    return showDialog<bool>(
      context: context,
      builder:
          (c) => AlertDialog(
            title: Text(t.discardQuestion),
            content: Text(t.discardHelp),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(t.keepEditing),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(c).colorScheme.error,
                  foregroundColor: Theme.of(c).colorScheme.onError,
                ),
                child: Text(t.discard),
              ),
            ],
          ),
    );
  }

  Widget panel(List<Widget> children) => ListView(
    primary: false,
    padding: const EdgeInsets.all(16),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    children: children,
  );
  @override
  Widget build(BuildContext context) {
    final t = widget.texts, colors = context.sixMobileColors;
    final x = translations[language]!;
    final heading = widget.plano == null ? t.newPlan : t.editPlan;
    return PopScope<AdminPlanoSalvarInput>(
      canPop: !dirty,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) closeEditor();
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          leading: BackButton(onPressed: closeEditor),
          titleSpacing: 0,
          title: Text(
            planTitle.isEmpty ? heading : '$heading · $planTitle',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DirectoryBadge(
                t.statusLabel(selectedStatus),
                colors.accent,
              ),
            ),
          ],
          bottom: TabBar(
            controller: tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [for (final name in t.tabs) Tab(text: name)],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null || dirty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      error ?? t.pending,
                      style: TextStyle(
                        color: error == null ? colors.mutedText : colors.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Row(
                  children: [
                    TextButton(onPressed: closeEditor, child: Text(t.cancel)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: submit,
                        child: Text(t.saveChanges),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: TabBarView(
            controller: tabs,
            children: [
              panel([
                Row(
                  children: [
                    Expanded(flex: 2, child: field(code, t.code, max: 40)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: field(order, t.order, max: 10, numeric: true),
                    ),
                  ],
                ),
                select(
                  t.status,
                  selectedStatus,
                  status,
                  t.statusLabel,
                  (v) => selectedStatus = v,
                ),
                const Divider(),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.featured),
                  subtitle: Text(t.featuredHelp),
                  value: featured,
                  onChanged: (v) {
                    featured = v;
                    changed();
                  },
                ),
              ]),
              panel([
                for (final (i, p) in prices.indexed)
                  Card(
                    key: ObjectKey(p),
                    margin: const EdgeInsets.only(bottom: 12),
                    color: colors.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: field(p.currency, t.currency, max: 3),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: field(
                                  p.amount,
                                  t.amount,
                                  max: LimiteEntrada.valor,
                                  currency: p.currency.text,
                                  numeric: true,
                                ),
                              ),
                              IconButton(
                                tooltip: t.removePrice,
                                onPressed:
                                    prices.length == 1
                                        ? null
                                        : () => removePrice(i),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          select(
                            t.periodicity,
                            p.periodicity,
                            periodicities,
                            t.periodicityLabel,
                            (v) => p.periodicity = v,
                          ),
                        ],
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: addPrice,
                  icon: const Icon(Icons.add),
                  label: Text(t.addPrice),
                ),
              ]),
              panel([
                ImagePlanFields(
                  planId: widget.plano?.id,
                  draft: widget.images,
                  onChanged: changed,
                ),
              ]),
              panel([
                field(trialDays, t.trialDays, numeric: true, max: 10),
                field(userLimit, t.userLimit, numeric: true, max: 10),
                field(loyaltyMonths, t.loyaltyMonths, numeric: true, max: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.cancelAnytime),
                  value: cancelAnytime,
                  onChanged: (v) {
                    cancelAnytime = v;
                    changed();
                  },
                ),
              ]),
              panel([
                Wrap(
                  spacing: 6,
                  children: [
                    for (final l in locales)
                      ChoiceChip(
                        label: Text(languageName(l)),
                        selected: language == l,
                        onSelected: (_) => setState(() => language = l),
                      ),
                  ],
                ),
                field(x.name, t.name),
                field(x.cta, t.cta),
                field(x.description, t.description, max: 500, lines: 3),
                field(x.features, t.features, max: 4000, lines: 4),
                Text(t.featuresHelp),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

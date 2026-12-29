import '../../l10n/plan_texts.dart';
import '../controllers/plan_editor.dart';
import '../controllers/plan_directory.dart';
import '../components/plan_controls.dart';
import '../../l10n/directory_text.dart';
import '../../l10n/commerce_images_texts.dart';
import '../components/web_dashboard_widgets.dart';
import '../images/image_plan_fields.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/storage_texts.dart';
import 'storage_plans_web_page.dart';
import '../../core/services/admin_planos_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';

import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';
import '../admin/admin_portal_components.dart';

class AdminPlanosWebPage extends StatefulWidget {
  const AdminPlanosWebPage({super.key});

  @override
  State<AdminPlanosWebPage> createState() => _AdminPlanosWebPageState();
}

class _AdminPlanosWebPageState extends State<AdminPlanosWebPage> {
  final AdminPlanosService _service = AdminPlanosService();

  bool _carregando = true;
  String? _erro;
  bool _authorized = false;
  List<AdminPlanoPublico> _planos = const <AdminPlanoPublico>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed =
        context.watch<ColaboradorAutorizacoesProvider>().ehSuperUsuario;
    if (allowed && !_authorized) {
      _authorized = true;
      directory.restore('web', changed);
      _carregar();
    } else if (!allowed) {
      _authorized = false;
      _planos = const <AdminPlanoPublico>[];
    }
  }

  Future<void> _carregar() async {
    if (!_authorized) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final List<AdminPlanoPublico> planos = await _service.listar();
      if (!mounted || !_authorized) return;
      setState(() {
        _planos = planos;
        _carregando = false;
      });
    } catch (error) {
      if (!mounted) return;
      final String message = error.toString().replaceAll('Exception: ', '');
      if (_erroDeSessao(message)) {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
        return;
      }
      setState(() {
        _erro = message;
        _carregando = false;
      });
    }
  }

  Future<void> _editar({AdminPlanoPublico? plano}) async {
    if (!_authorized) return;
    final PlanTexts texts = PlanTexts.of(context);
    final images = ImagePlanDraft();
    final AdminPlanoSalvarInput? input =
        await showSixWebDialog<AdminPlanoSalvarInput>(
          context: context,
          barrierDismissible: false,
          builder:
              (BuildContext context) => _PlanoEditorDialog(
                plano: plano,
                texts: texts,
                images: images,
              ),
        );
    if (input == null || !mounted || !_authorized) return;

    try {
      final language = Localizations.localeOf(context).languageCode;
      final saved = await _service.salvar(id: plano?.id, input: input);
      try {
        await images.save(saved.id, language);
      } catch (_) {
        if (!mounted) return;
        _mostrarMensagem(imageWord(context, 'planPartial'), error: true);
        await _carregar();
        return;
      }
      if (!mounted) return;
      _mostrarMensagem(plano == null ? texts.created : texts.updated);
      await _carregar();
    } catch (error) {
      if (!mounted) return;
      _mostrarMensagem(
        error.toString().replaceAll('Exception: ', ''),
        error: true,
      );
    }
  }

  Future<void> _arquivar(AdminPlanoPublico plano) async {
    if (!_authorized) return;
    final PlanTexts texts = PlanTexts.of(context);
    final bool? confirmed = await showSixWebDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            title: SixWebAlertTitle(
              onClose: () => Navigator.of(context).pop(false),
              child: Text(texts.archiveTitle),
            ),
            content: Text(texts.archiveBody(plano.codigo)),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(texts.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(texts.archive),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted || !_authorized) return;
    try {
      await _service.arquivar(plano.id);
      if (!mounted) return;
      _mostrarMensagem(texts.archived);
      await _carregar();
    } catch (error) {
      if (!mounted) return;
      _mostrarMensagem(
        error.toString().replaceAll('Exception: ', ''),
        error: true,
      );
    }
  }

  void _mostrarMensagem(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            error
                ? Colors.red.shade800
                : WebThemeTokens.of(context).primaryText,
      ),
    );
  }

  bool _erroDeSessao(String message) {
    final String normalized = message.toLowerCase();
    return normalized.contains('sessão') ||
        normalized.contains('sessao') ||
        normalized.contains('faça login');
  }

  @override
  Widget build(BuildContext context) {
    final texts = PlanTexts.of(context);
    if (!context.watch<ColaboradorAutorizacoesProvider>().ehSuperUsuario) {
      return Center(child: Text(texts.superOnly));
    }
    return SixWebPageScrollArea(
      child: SingleChildScrollView(
        child: SixWebPageShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PlansSurface(
                child: LayoutBuilder(
                  builder: (c, b) {
                    final tokens = WebThemeTokens.of(context);
                    final heading = Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: tokens.selectedBackground,
                          foregroundColor: tokens.info,
                          child: const Icon(Icons.sell_outlined),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts.eyebrow,
                                style: Theme.of(
                                  c,
                                ).textTheme.labelMedium?.copyWith(
                                  color: tokens.secondaryText,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                texts.heading,
                                style: Theme.of(
                                  c,
                                ).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: tokens.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                    final actions = Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          tooltip: texts.refresh,
                          onPressed: _carregando ? null : _carregar,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await showStoragePlansWeb(context);
                            if (mounted) await _carregar();
                          },
                          icon: const Icon(Icons.storage_outlined),
                          label: Text(storageText(context, 'managePlans')),
                        ),
                        FilledButton.icon(
                          onPressed: _carregando ? null : () => _editar(),
                          icon: const Icon(Icons.add),
                          label: Text(texts.newPlan),
                        ),
                      ],
                    );
                    return b.maxWidth < 990
                        ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading,
                            const SizedBox(height: 16),
                            actions,
                          ],
                        )
                        : Row(children: [Expanded(child: heading), actions]);
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (_carregando)
                const _PlansLoading(key: ValueKey("plans-loading"))
              else if (_erro != null)
                _PlansError(
                  key: const ValueKey("plans-error"),
                  message: _erro!,
                  retry: texts.retry,
                  onRetry: _carregar,
                )
              else if (_planos.isEmpty)
                _PlansEmpty(texts: texts, onCreate: () => _editar())
              else
                PlanWebList(
                  _planos,
                  directory,
                  changed,
                  (p) => _editar(plano: p),
                  _arquivar,
                ),
            ],
          ),
        ),
      ),
    );
  }

  final directory = PlanDirectory();
  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    directory.dispose();
    _service.dispose();
    super.dispose();
  }
}

class PlanWebList extends StatelessWidget {
  const PlanWebList(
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
    final t = PlanTexts.of(context);
    final tokens = WebThemeTokens.of(context);
    final matches = d.search(plans), rows = d.filtered(matches, t);
    final fields = planFields.where(d.visible.contains).toList();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final total = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 108),
      child: SixWebKpiCard(
        icon: Icons.sell_outlined,
        label: t.title,
        value: plans.length.toDouble(),
        formatter: (n) => n.round().toString(),
      ),
    );
    final search = TextFormField(
      initialValue: d.query,
      inputFormatters: [LimiteEntrada(120)],
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: t.search,
      ),
      onChanged: (q) {
        d.query = q;
        changed();
      },
    );
    final columns = OutlinedButton.icon(
      icon: const Icon(Icons.view_column_outlined),
      label: Text(directoryText(context, 'columns')),
      onPressed: () async {
        final keys = await showSixWebDialog<Set<String>>(
          context: context,
          builder:
              (_) => Dialog(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                    maxHeight: 610,
                  ),
                  child: PlanColumns(d),
                ),
              ),
        );
        if (context.mounted && keys != null) {
          d.columns(keys);
          changed();
        }
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder:
              (_, b) =>
                  b.maxWidth < 740
                      ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          total,
                          const SizedBox(height: 12),
                          search,
                          const SizedBox(height: 8),
                          columns,
                        ],
                      )
                      : Row(
                        children: [
                          SizedBox(width: 230, child: total),
                          const SizedBox(width: 16),
                          Expanded(child: search),
                          const SizedBox(width: 16),
                          columns,
                        ],
                      ),
        ),
        const SizedBox(height: 12),
        PlanFilters(d, matches, changed),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          _PlansSurface(child: Center(child: Text(t.none)))
        else
          Material(
            color: tokens.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: tokens.cardBorder),
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder:
                  (c, b) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    primary: false,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: b.maxWidth),
                      child: DataTable(
                        headingRowColor: WidgetStatePropertyAll(
                          tokens.surfaceMuted,
                        ),
                        headingTextStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: tokens.primaryText,
                        ),
                        horizontalMargin: 18,
                        columnSpacing: 20,
                        dataRowMinHeight: 68,
                        dataRowMaxHeight: double.infinity,
                        sortColumnIndex: fields.indexOf(d.sort),
                        sortAscending: !d.desc,
                        columns: [
                          for (final f in fields)
                            DataColumn(
                              label: Text(t.field(f)),
                              onSort: (_, __) {
                                d.order(f);
                                changed();
                              },
                            ),
                          DataColumn(label: Text(t.actions)),
                        ],
                        rows: [
                          for (final p in rows)
                            DataRow(
                              key: ValueKey(p.id),
                              cells: [
                                for (final f in fields)
                                  DataCell(
                                    f == 'status'
                                        ? _StatusChip(
                                          status: p.status,
                                          texts: t,
                                        )
                                        : Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth:
                                                  f == 'description'
                                                      ? 300
                                                      : 190,
                                            ),
                                            child: Text.rich(
                                              TextSpan(
                                                children: [
                                                  if (f == 'name' && p.destaque)
                                                    WidgetSpan(
                                                      child: Icon(
                                                        Icons.star_rounded,
                                                        color: tokens.warning,
                                                        size: 18,
                                                        semanticLabel:
                                                            t.featured,
                                                      ),
                                                    ),
                                                  TextSpan(
                                                    text:
                                                        p
                                                                .display(
                                                                  f,
                                                                  t,
                                                                  locale,
                                                                )
                                                                .isEmpty
                                                            ? '—'
                                                            : p.display(
                                                              f,
                                                              t,
                                                              locale,
                                                            ),
                                                  ),
                                                ],
                                              ),
                                              style: TextStyle(
                                                color:
                                                    f == 'code'
                                                        ? tokens.secondaryText
                                                        : tokens.primaryText,
                                                fontWeight:
                                                    f == 'name'
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                  ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: t.edit,
                                        onPressed: () => edit(p),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      if (p.status != 'ARQUIVADO')
                                        IconButton(
                                          tooltip: t.archive,
                                          onPressed: () => archive(p),
                                          icon: const Icon(
                                            Icons.archive_outlined,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
            ),
          ),
      ],
    );
  }
}

class _PlansSurface extends StatelessWidget {
  const _PlansSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border.all(color: colors.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.texts});
  final String status;
  final PlanTexts texts;

  @override
  Widget build(BuildContext context) {
    final bool published = status == 'PUBLICADO';
    final bool archived = status == 'ARQUIVADO';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color:
            published
                ? WebThemeTokens.of(context).success.withValues(alpha: .15)
                : archived
                ? WebThemeTokens.of(context).surfaceMuted
                : WebThemeTokens.of(context).warning.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(AdminRadius.md),
      ),
      child: Text(
        texts.statusLabel(status),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _PlanoEditorDialog extends PlanEditor {
  const _PlanoEditorDialog({
    required super.plano,
    required super.texts,
    required super.images,
  });
  @override
  State<_PlanoEditorDialog> createState() => _PlanoEditorDialogState();
}

class _PlanoEditorDialogState extends PlanEditorState<_PlanoEditorDialog> {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920, maxHeight: 820),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 20, 18),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.plano == null
                              ? widget.texts.newPlan
                              : widget.texts.editPlan,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(widget.texts.editorSubtitle),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: widget.texts.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _sectionTitle(widget.texts.identification),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: <Widget>[
                        _field(code, widget.texts.code, width: 260),
                        _field(
                          order,
                          widget.texts.order,
                          width: 160,
                          numeric: true,
                        ),
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedStatus,
                            decoration: InputDecoration(
                              labelText: widget.texts.status,
                            ),
                            items: status
                                .map(
                                  (String value) => DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(
                                      widget.texts.statusLabel(value),
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (String? value) {
                              if (value != null) {
                                setState(() => selectedStatus = value);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: featured,
                      title: Text(widget.texts.featured),
                      subtitle: Text(widget.texts.featuredHelp),
                      onChanged:
                          (bool value) => setState(() => featured = value),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: <Widget>[
                        Expanded(child: _sectionTitle(widget.texts.prices)),
                        TextButton.icon(
                          onPressed: addPrice,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(widget.texts.addPrice),
                        ),
                      ],
                    ),
                    ...prices.asMap().entries.map((
                      MapEntry<int, PriceDraft> entry,
                    ) {
                      final PriceDraft price = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            _field(
                              price.currency,
                              widget.texts.currency,
                              width: 140,
                            ),
                            _field(
                              price.amount,
                              widget.texts.amount,
                              width: 180,
                              numeric: true,
                            ),
                            SizedBox(
                              width: 190,
                              child: DropdownButtonFormField<String>(
                                initialValue: price.periodicity,
                                decoration: InputDecoration(
                                  labelText: widget.texts.periodicity,
                                ),
                                items: periodicities
                                    .map(
                                      (String value) =>
                                          DropdownMenuItem<String>(
                                            value: value,
                                            child: Text(
                                              widget.texts.periodicityLabel(
                                                value,
                                              ),
                                            ),
                                          ),
                                    )
                                    .toList(growable: false),
                                onChanged: (String? value) {
                                  if (value != null) {
                                    setState(() => price.periodicity = value);
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: widget.texts.removePrice,
                              onPressed:
                                  prices.length == 1
                                      ? null
                                      : () => removePrice(entry.key),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 20),
                    _sectionTitle(widget.texts.conditions),
                    ImagePlanFields(
                      planId: widget.plano?.id,
                      draft: widget.images,
                    ),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: <Widget>[
                        _field(
                          trialDays,
                          widget.texts.trialDays,
                          width: 180,
                          numeric: true,
                        ),
                        _field(
                          userLimit,
                          widget.texts.userLimit,
                          width: 210,
                          numeric: true,
                        ),
                        _field(
                          loyaltyMonths,
                          widget.texts.loyaltyMonths,
                          width: 210,
                          numeric: true,
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: cancelAnytime,
                      title: Text(widget.texts.cancelAnytime),
                      onChanged:
                          (bool value) => setState(() => cancelAnytime = value),
                    ),
                    const SizedBox(height: 24),
                    _sectionTitle(widget.texts.translations),
                    DefaultTabController(
                      length: locales.length,
                      child: Column(
                        children: <Widget>[
                          TabBar(
                            tabs:
                                locales
                                    .map((String locale) => Tab(text: locale))
                                    .toList(),
                          ),
                          SizedBox(
                            height: 390,
                            child: TabBarView(
                              children: locales
                                  .map((String locale) {
                                    final TranslationDraft draft =
                                        translations[locale]!;
                                    return ListView(
                                      padding: const EdgeInsets.only(top: 18),
                                      children: <Widget>[
                                        TextField(
                                          maxLength: 80,
                                          maxLengthEnforcement:
                                              LimiteEntrada
                                                  .controlePorFormatador,
                                          inputFormatters: [
                                            const LimiteEntrada(80),
                                          ],
                                          controller: draft.name,
                                          decoration: InputDecoration(
                                            labelText: widget.texts.name,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        TextField(
                                          maxLength: 500,
                                          maxLengthEnforcement:
                                              LimiteEntrada
                                                  .controlePorFormatador,
                                          inputFormatters: [
                                            const LimiteEntrada(500),
                                          ],
                                          controller: draft.description,
                                          minLines: 2,
                                          maxLines: 3,
                                          decoration: InputDecoration(
                                            labelText: widget.texts.description,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        TextField(
                                          maxLength: 80,
                                          maxLengthEnforcement:
                                              LimiteEntrada
                                                  .controlePorFormatador,
                                          inputFormatters: [
                                            const LimiteEntrada(80),
                                          ],
                                          controller: draft.cta,
                                          decoration: InputDecoration(
                                            labelText: widget.texts.cta,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        TextField(
                                          maxLength: 4000,
                                          maxLengthEnforcement:
                                              LimiteEntrada
                                                  .controlePorFormatador,
                                          inputFormatters: [
                                            const LimiteEntrada(4000),
                                          ],
                                          controller: draft.features,
                                          minLines: 5,
                                          maxLines: 7,
                                          decoration: InputDecoration(
                                            labelText: widget.texts.features,
                                            helperText:
                                                widget.texts.featuresHelp,
                                            alignLabelWithHint: true,
                                          ),
                                        ),
                                      ],
                                    );
                                  })
                                  .toList(growable: false),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (error != null) ...<Widget>[
                      const SizedBox(height: 14),
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(widget.texts.cancel),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: submit,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(widget.texts.save),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required double width,
    bool numeric = false,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        inputFormatters: [LimiteEntrada(numeric ? LimiteEntrada.valor : 80)],
        controller: controller,
        keyboardType:
            numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _sectionTitle(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
      ),
    );
  }
}

class _PlansLoading extends StatelessWidget {
  const _PlansLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        AdminSkeletonCard(height: 190),
        SizedBox(height: 16),
        AdminSkeletonCard(height: 150),
        SizedBox(height: 16),
        AdminSkeletonCard(height: 150),
      ],
    );
  }
}

class _PlansError extends StatelessWidget {
  const _PlansError({
    super.key,
    required this.message,
    required this.retry,
    required this.onRetry,
  });
  final String message;
  final String retry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _PlansSurface(
      child: Column(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded, size: 42),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(retry)),
        ],
      ),
    );
  }
}

class _PlansEmpty extends StatelessWidget {
  const _PlansEmpty({required this.texts, required this.onCreate});
  final PlanTexts texts;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return _PlansSurface(
      child: Column(
        children: <Widget>[
          const Icon(Icons.sell_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            texts.empty,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: Text(texts.newPlan),
          ),
        ],
      ),
    );
  }
}

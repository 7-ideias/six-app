import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/chat_suporte_provider.dart';
import '../../providers/support_desk_controller.dart';
import '../../data/models/support_metrics.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../components/mobile/six_mobile_selection_sheet.dart';

Future<void> openMobileDesk(
  BuildContext context,
  ChatSuporteProvider chat, {
  bool conversation = false,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: SixMobileColorScheme.of(context).surface,
    builder:
        (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: .9,
            child: _MobileDesk(chat, conversation),
          ),
        ),
  );
}

class _MobileDesk extends StatefulWidget {
  const _MobileDesk(this.chat, this.conversation);
  final ChatSuporteProvider chat;
  final bool conversation;
  @override
  State<_MobileDesk> createState() => _DeskState();
}

class _DeskState extends State<_MobileDesk> {
  late final SupportDeskController d;
  ChatSuporteProvider get chat => widget.chat;
  String t(String key) => context.t('supportDesk.$key');
  @override
  void initState() {
    super.initState();
    d = SupportDeskController(chat, widget.conversation, chat.language)
      ..addListener(refresh);
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    d.dispose();
    super.dispose();
  }

  Widget select(
    String label,
    Map<String, String> values,
    String selected,
    ValueChanged<String> onSelect,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t(label)),
      subtitle: Text(values[selected] ?? '—'),
      trailing: const Icon(Icons.expand_more),
      onTap:
          d.busy
              ? null
              : () async {
                final value = await showSixMobileSelectionSheet<String>(
                  context: context,
                  title: t(label),
                  options: [
                    for (final e in values.entries)
                      SixMobileSelectionOption(value: e.key, title: e.value),
                  ],
                  selectedValue: selected,
                  emptyTitle: t('empty'),
                  searchHint: t('agent'),
                );
                if (mounted && value != null) onSelect(value);
              },
    );
  }

  Widget field(
    String label,
    String initial,
    ValueChanged<String> onChanged, {
    int max = 40,
    bool number = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextFormField(
      key: ValueKey(label == 'name' ? d.agent : label),
      initialValue: initial,
      enabled: !d.busy,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      maxLength: max,
      maxLines: max > 40 ? 2 : 1,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: t(label),
        counterText: number ? '' : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
  Widget title(String key) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(t(key), style: Theme.of(context).textTheme.titleMedium),
  );
  List<Widget> details() => [
    Text(d.item!.nomeEmpresa, style: Theme.of(context).textTheme.titleLarge),
    Text(d.item!.nomeSolicitante),
    if (d.canTransfer) ...[
      title('transfer'),
      select('target', d.targets(t('queue')), d.target, d.changeTarget),
      field('note', '', (v) => d.note = v, max: 500),
      FilledButton.icon(
        onPressed:
            d.busy
                ? null
                : () async {
                  if (await d.transfer() && mounted) {
                    Navigator.of(context).pop();
                  }
                },
        icon: const Icon(Icons.swap_horiz),
        label: Text(
          '${t("confirm")} · ${d.targets(t("queue"))[d.target] ?? "—"}',
        ),
      ),
    ],
    const Divider(),
    for (final e in d.info.entries)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(t(e.key))),
            Flexible(child: Text(e.value)),
          ],
        ),
      ),
    if (d.history.isNotEmpty)
      ExpansionTile(
        title: Text(t('history')),
        children: [
          for (final line in d.history)
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(line),
            ),
        ],
      ),
  ];
  List<Widget> team() => [
    if (!chat.gestor)
      SwitchListTile(
        title: Text(t('available')),
        value: d.available,
        onChanged: d.busy ? null : (v) => d.change({'disponivel': v}),
      )
    else ...[
      ListTile(
        leading: const Icon(Icons.check_circle_outline),
        title: Text(t('always')),
      ),
      ExpansionTile(
        title: Text(t('settings')),
        leading: const Icon(Icons.settings_outlined),
        children: [
          select('agent', d.agents, d.agent, d.select),
          field('name', d.display, (v) => d.display = v),
          title('intervals'),
          Wrap(
            spacing: 10,
            children: [
              for (final e
                  in [
                    'first',
                    'second',
                    'escalate',
                    'urgent',
                    'repeat',
                  ].asMap().entries)
                SizedBox(
                  width: double.infinity,
                  child: field(
                    e.value,
                    d.times[e.key],
                    (v) => d.times[e.key] = v,
                    max: 4,
                    number: true,
                  ),
                ),
            ],
          ),
          FilledButton(
            onPressed: d.busy ? null : d.save,
            child: Text(t('save')),
          ),
        ],
      ),
      title('dashboard'),
      Wrap(
        spacing: 6,
        children: [
          Chip(
            label: Text(
              '${t("queueCount")} · ${chat.total(ChatSuporteFiltro.aguardando)}',
            ),
          ),
          Chip(
            label: Text(
              '${t("active")} · ${chat.total(ChatSuporteFiltro.emCurso)}',
            ),
          ),
          Chip(label: Text('${t("late")} · ${chat.atrasados}')),
        ],
      ),
      Wrap(
        spacing: 6,
        children: [
          for (final days in [7, 30, 90])
            ChoiceChip(
              label: Text('$days ${t("days")}'),
              selected: days == d.days,
              onSelected:
                  d.busy
                      ? null
                      : (_) => d.run(() async {
                        d.days = days;
                        await d.loadMetrics();
                      }),
            ),
        ],
      ),
      select(
        'agent',
        {'': t('all'), ...d.agents},
        d.filter,
        (value) => d.run(() async {
          d.filter = value;
          await d.loadMetrics();
        }),
      ),
      if (d.metrics != null) ...metrics(d.metrics!),
    ],
  ];
  List<Widget> metrics(SupportMetrics m) {
    final current = SupportMetrics.summary(m.current, d.locale),
        prev = SupportMetrics.summary(m.previous, d.locale);
    return [
      title('period'),

      for (final e in current.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(t(e.key)),
              Text(
                '${e.value} / ${prev[e.key]}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),

      for (final group in m.groups.entries)
        ExpansionTile(
          title: Text(t(group.key)),
          children: [
            for (final e
                in (group.value.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value))))
              ListTile(
                title: Text(group.key == 'agent' ? chat.nome(e.key) : e.key),
                trailing: Text('${e.value}'),
                subtitle: LinearProgressIndicator(
                  value: e.value / m.current.length,
                ),
              ),
          ],
        ),
      ExpansionTile(
        title: Text(t('comments')),
        children: [
          for (final row in m.current.where((r) => r['nota'] != null))
            ListTile(
              title: Text('${row["empresa"]} · ${row["nota"]}/5'),
              subtitle: Text(row['comentario'] ?? ''),
            ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          title: Text(
            t(widget.conversation ? 'details' : 'team'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          trailing: const CloseButton(),
        ),
        if (d.busy) const LinearProgressIndicator(),
        if (d.notice.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: ListTile(
              title: Text(t(d.notice)),
              trailing:
                  d.notice == 'error'
                      ? IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: d.reload,
                      )
                      : null,
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: widget.conversation ? details() : team(),
          ),
        ),
      ],
    );
  }
}

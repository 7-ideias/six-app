import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/chat_suporte_provider.dart';
import '../../providers/support_desk_controller.dart';
import '../../data/models/support_metrics.dart';
import '../theme/web_theme_tokens.dart';
import '../components/web/six_web_select_field.dart';
import '../components/web/six_web_animated_dialog.dart';

Future<void> openWebDesk(
  BuildContext context,
  ChatSuporteProvider chat, {
  bool conversation = false,
}) async {
  await showSixWebAnimatedDialog<void>(
    context: context,
    barrierLabel: MaterialLocalizations.of(context).closeButtonTooltip,
    builder:
        (context) => Material(
          color: WebThemeTokens.of(context).surface,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: conversation ? 560 : 860,
              maxHeight: 760,
            ),
            child: _WebDesk(chat, conversation),
          ),
        ),
  );
}

class _WebDesk extends StatefulWidget {
  const _WebDesk(this.chat, this.conversation);
  final ChatSuporteProvider chat;
  final bool conversation;
  @override
  State<_WebDesk> createState() => _DeskState();
}

class _DeskState extends State<_WebDesk> {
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SixWebSelectField(
        label: t(label),
        items: values.keys.toList(),
        value: selected,
        itemLabel: (id) => values[id] ?? '—',
        displayValue: values[selected],
        enabled: !d.busy,
        onSelected: onSelect,
      ),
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
                  width: 240,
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

      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final e in current.entries)
            Container(
              width: 245,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: WebThemeTokens.of(context).surfaceMuted,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t(e.key)),
                  Text(
                    '${e.value} / ${prev[e.key]}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
        ],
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

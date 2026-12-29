import 'package:flutter/material.dart';
import '../../core/services/admin_planos_service.dart';
import '../../l10n/plan_texts.dart';
import '../../l10n/directory_text.dart';
import '../controllers/plan_directory.dart';

class PlanFilters extends StatelessWidget {
  const PlanFilters(this.directory, this.results, this.changed, {super.key});
  final PlanDirectory directory;
  final List<AdminPlanoPublico> results;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) {
    final t = PlanTexts.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final f in planFilters)
          FilterChip(
            avatar: Icon(switch (f) {
              'PUBLICADO' => Icons.check_circle_outline,
              'ARQUIVADO' => Icons.archive_outlined,
              'RASCUNHO' => Icons.edit_note,
              _ => Icons.sell_outlined,
            }, size: 17),
            label: Text(
              '${t.filter(f)}  ${f == "all" ? results.length : results.where((p) => p.status == f).length}',
            ),
            selected: directory.filter == f,
            showCheckmark: false,
            onSelected: (v) {
              directory.filter = v ? f : 'all';
              changed();
            },
          ),
      ],
    );
  }
}

class PlanColumns extends StatefulWidget {
  const PlanColumns(this.directory, {super.key});
  final PlanDirectory directory;
  @override
  State<PlanColumns> createState() => _ColumnsState();
}

class _ColumnsState extends State<PlanColumns> {
  late Set<String> value = {...widget.directory.visible};
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              directoryText(context, 'columns'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const CloseButton(),
        ],
      ),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final f in planFields)
              CheckboxListTile(
                title: Text(PlanTexts.of(context).field(f)),
                value: value.contains(f),
                onChanged:
                    f == 'name'
                        ? null
                        : (v) => setState(() {
                          if (v == true) {
                            value.add(f);
                          } else {
                            value.remove(f);
                          }
                        }),
              ),
          ],
        ),
      ),
      Wrap(
        spacing: 10,
        children: [
          TextButton(
            onPressed: () => setState(() => value = PlanDirectory.defaults()),
            child: Text(directoryText(context, 'reset')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, value),
            child: Text(directoryText(context, 'apply')),
          ),
        ],
      ),
    ],
  );
}

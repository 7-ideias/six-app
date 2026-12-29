import 'package:flutter/material.dart';
import '../../l10n/directory_text.dart';
import '../controllers/sixo_directory.dart';

class DirectoryFilters extends StatelessWidget {
  const DirectoryFilters(this.directory, this.users, this.changed, {super.key});
  final SixoDirectory directory;
  final List<DirectoryUser> users;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 5,
      children: [
        for (final key in facets)
          FilterChip(
            avatar: Icon(switch (key) {
              'manual' => Icons.key_outlined,
              'paid' => Icons.verified_outlined,
              'unpaid' => Icons.money_off,
              'mixed' => Icons.pie_chart_outline,
              'trial' => Icons.hourglass_empty,
              'admin' => Icons.admin_panel_settings_outlined,
              'other' => Icons.person_outline,
              _ => Icons.groups_outlined,
            }, size: 16),
            label: Text(
              '${directoryText(context, key)}  ${users.where((u) => u.matches(key)).length}',
            ),
            selected:
                key == 'all'
                    ? directory.selected.isEmpty
                    : directory.selected.contains(key),
            showCheckmark: false,
            selectedColor: colors.secondaryContainer,
            onSelected: (_) {
              directory.toggle(key);
              changed();
            },
          ),
      ],
    );
  }
}

class DirectoryColumns extends StatefulWidget {
  const DirectoryColumns(this.directory, {super.key});
  final SixoDirectory directory;
  @override
  State<DirectoryColumns> createState() => _Columns();
}

class _Columns extends State<DirectoryColumns> {
  late Set<String> selected = {...widget.directory.visible};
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
            for (final key in fields)
              CheckboxListTile(
                dense: true,
                title: Text(directoryText(context, key)),
                value: selected.contains(key),
                onChanged:
                    key == 'name'
                        ? null
                        : (v) => setState(() {
                          if (v == true) {
                            selected.add(key);
                          } else {
                            selected.remove(key);
                          }
                        }),
              ),
          ],
        ),
      ),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 10,
        children: [
          TextButton(
            onPressed:
                () => setState(() => selected = SixoDirectory.defaults()),
            child: Text(directoryText(context, 'reset')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, selected),
            child: Text(directoryText(context, 'apply')),
          ),
        ],
      ),
    ],
  );
}

class DirectoryBadge extends StatelessWidget {
  const DirectoryBadge(this.text, this.tone, {super.key});
  final String text;
  final Color tone;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink =
        Color.lerp(
          tone,
          dark ? Colors.white : Colors.black,
          dark ? 0.38 : .28,
        )!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: dark ? 0.19 : .09),
        border: Border.all(color: tone.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          text,
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../../l10n/directory_text.dart';
import '../../controllers/sixo_directory.dart';
import '../../theme/web_theme_tokens.dart';
import '../directory_controls.dart';
import '../ultimo_login_pill.dart';

class DirectoryTable extends StatefulWidget {
  const DirectoryTable(
    this.users,
    this.directory,
    this.open,
    this.changed, {
    super.key,
  });
  final List<DirectoryUser> users;
  final SixoDirectory directory;
  final ValueChanged<DirectoryUser> open;
  final VoidCallback changed;
  @override
  State<DirectoryTable> createState() => _Table();
}

class _Table extends State<DirectoryTable> {
  final horizontal = ScrollController();
  @override
  void dispose() {
    horizontal.dispose();
    super.dispose();
  }

  double width(String key) => switch (key) {
    'name' => 206,
    'last' => 285,
    'email' => 250,
    'id' => 325,
    'phone' => 165,
    'total' => 108,
    'role' => 146,
    'admins' => 146,
    'staff' => 132,
    'paid' => 130,
    'trial' => 120,
    _ => 165,
  };
  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final d = widget.directory;
    final keys = fields.where(d.visible.contains).toList();
    final total = keys.fold(0.0, (a, b) => a + width(b));
    return LayoutBuilder(
      builder: (ctx, box) {
        final extra =
            (box.maxWidth - total - 44).clamp(0.0, double.infinity) /
            keys.length;
        Widget row(DirectoryUser? u) => Row(
          children: [
            for (final key in keys)
              SizedBox(
                width: width(key) + extra,
                child:
                    u == null
                        ? InkWell(
                          onTap: () {
                            d.order(key);
                            widget.changed();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 16,
                            ),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    directoryText(context, key),
                                    style: TextStyle(
                                      color:
                                          d.sort == key
                                              ? tokens.info
                                              : tokens.primaryText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  d.sort != key
                                      ? Icons.unfold_more
                                      : d.desc
                                      ? Icons.arrow_downward
                                      : Icons.arrow_upward,
                                  size: 16,
                                  color:
                                      d.sort == key
                                          ? tokens.info
                                          : tokens.mutedText,
                                ),
                              ],
                            ),
                          ),
                        )
                        : Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 15,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: cell(u, key, tokens),
                          ),
                        ),
              ),
            SizedBox(
              width: 44,
              child:
                  u == null
                      ? null
                      : Icon(Icons.chevron_right, color: tokens.secondaryText),
            ),
          ],
        );
        return Material(
          color: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: tokens.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Scrollbar(
            controller: horizontal,
            thumbVisibility: true,
            notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: horizontal,
              child: SizedBox(
                width: total + 44 + extra * keys.length,
                child: Column(
                  children: [
                    ColoredBox(color: tokens.surfaceMuted, child: row(null)),
                    Expanded(
                      child: ListView.separated(
                        primary: false,
                        padding: const EdgeInsets.only(bottom: 14),
                        itemCount: widget.users.length,
                        separatorBuilder:
                            (_, _) => Divider(height: 1, color: tokens.divider),
                        itemBuilder:
                            (_, i) => InkWell(
                              hoverColor: tokens.hoverBackground,
                              onTap: () => widget.open(widget.users[i]),
                              child: row(widget.users[i]),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget cell(DirectoryUser u, String key, WebThemeTokens t) {
    if (key == 'last') {
      return UltimoLoginPill(
        ultimoLoginEm: u.ultimoLoginEm,
        hojeColor: t.success,
        recenteColor: t.info,
        antigoColor: t.warning,
        semRegistroColor: t.mutedText,
      );
    }
    if (key == 'role') {
      return DirectoryBadge(
        directoryText(context, u.isAdmin ? 'admin' : 'other'),
        u.isAdmin ? t.info : t.secondaryText,
      );
    }
    if (key == 'name') {
      return Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: t.selectedBackground,
            foregroundColor: t.primaryText,
            child: Text(
              u.nomeExibicao.characters.take(1).toString().toUpperCase(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: u.nomeExibicao,
              child: Text(
                u.nomeExibicao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: t.primaryText,
                ),
              ),
            ),
          ),
        ],
      );
    }
    final value = u.value(key);
    if (value is int && value > 0) {
      return DirectoryBadge('$value', switch (key) {
        'paid' => t.success,
        'unpaid' => t.danger,
        'trial' => t.warning,
        _ => t.info,
      });
    }
    return Tooltip(
      message: '$value',
      child: Text(
        '$value'.isEmpty ? '—' : '$value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: t.secondaryText),
      ),
    );
  }
}

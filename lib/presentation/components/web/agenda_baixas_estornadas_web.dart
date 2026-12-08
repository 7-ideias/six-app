import 'package:flutter/material.dart';

import '../../theme/web_theme_tokens.dart';

class AgendaBaixasEstornadasWeb extends StatefulWidget {
  const AgendaBaixasEstornadasWeb({
    super.key,
    required this.resumos,
    required this.detalhes,
  });

  final List<({String valor, String data, String forma})> resumos;
  final IndexedWidgetBuilder detalhes;

  @override
  State<AgendaBaixasEstornadasWeb> createState() =>
      _AgendaBaixasEstornadasWebState();
}

class _AgendaBaixasEstornadasWebState extends State<AgendaBaixasEstornadasWeb> {
  int? aberta;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final expansivel = widget.resumos.length > 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        children: [
          for (final (index, baixa) in widget.resumos.indexed) ...[
            if (index > 0) Divider(height: 1, color: tokens.cardBorder),
            Semantics(
              expanded: expansivel ? aberta == index : null,
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(Icons.undo_rounded, color: tokens.info),
                title: LayoutBuilder(
                  builder: (context, constraints) {
                    final valor = Text(
                      baixa.valor,
                      style: TextStyle(
                        color: tokens.primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                    final referencia = Text(
                      [
                        baixa.data,
                        baixa.forma,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    );
                    return constraints.maxWidth >= 420
                        ? Row(
                          children: [
                            Expanded(child: valor),
                            Flexible(child: referencia),
                          ],
                        )
                        : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [valor, referencia],
                        );
                  },
                ),
                trailing:
                    expansivel
                        ? Icon(
                          aberta == index
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: tokens.secondaryText,
                        )
                        : null,
                onTap:
                    expansivel
                        ? () => setState(
                          () => aberta = aberta == index ? null : index,
                        )
                        : null,
              ),
            ),
            AnimatedSize(
              alignment: Alignment.topCenter,
              duration:
                  MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
              child:
                  !expansivel || aberta == index
                      ? Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: widget.detalhes(context, index),
                      )
                      : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

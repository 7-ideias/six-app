import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';

import '../../../l10n/six_i18n.dart';
import '../../../l10n/storage_texts.dart';
import '../../theme/web_theme_tokens.dart';

enum GrupoConfiguracaoSix {
  empresa(Icons.storefront_outlined),
  operacao(Icons.settings_outlined),
  conta(Icons.person_outline_rounded);

  const GrupoConfiguracaoSix(this.icone);
  final IconData icone;
}

enum SecaoConfiguracaoSix {
  geral(GrupoConfiguracaoSix.empresa),
  perfilNegocio(GrupoConfiguracaoSix.empresa),
  regionalizacao(GrupoConfiguracaoSix.empresa),
  aparencia(GrupoConfiguracaoSix.empresa),
  comunicacao(GrupoConfiguracaoSix.empresa),
  frenteCaixa(GrupoConfiguracaoSix.operacao),
  formasRecebimento(GrupoConfiguracaoSix.operacao),
  documentos(GrupoConfiguracaoSix.operacao),
  procedimentos(GrupoConfiguracaoSix.operacao),
  operacao(GrupoConfiguracaoSix.operacao),
  preferenciasUsuario(GrupoConfiguracaoSix.conta),
  seguranca(GrupoConfiguracaoSix.conta),
  armazenamento(GrupoConfiguracaoSix.conta);

  const SecaoConfiguracaoSix(this.grupo);
  final GrupoConfiguracaoSix grupo;

  String titulo(BuildContext context) => switch (this) {
    SecaoConfiguracaoSix.armazenamento => storageText(context, 'title'),
    SecaoConfiguracaoSix.formasRecebimento => context.t('paymentSettings.title'),
    _ => context.t('settingsDirectory.section.$name'),
  };
}

class SettingsDirectory extends StatelessWidget {
  const SettingsDirectory({
    super.key,
    required this.busca,
    this.mostrarFrenteCaixa = false,
    required this.mostrarArmazenamento,
    required this.resumoRegional,
    required this.onSelected,
    this.onClose,
  });

  final TextEditingController busca;
  final bool mostrarFrenteCaixa;
  final bool mostrarArmazenamento;
  final String resumoRegional;
  final ValueChanged<SecaoConfiguracaoSix> onSelected;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    final title = Text(
      context.t('settingsDirectory.title'),
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700, color: tokens.primaryText,
      ),
    );
    final search = ValueListenableBuilder<TextEditingValue>(
      valueListenable: busca,
      builder: (context, value, _) {
        final active = value.text.trim().isNotEmpty;
        final alert = theme.colorScheme.errorContainer;
        final activeBorder = OutlineInputBorder(
          borderSide: BorderSide(color: tokens.warning),
        );
        return TextField(
          inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
          controller: busca,
          decoration: InputDecoration(
            hintText: context.t('settingsDirectory.search'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.t('common.clear'),
                    onPressed: busca.clear,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
            filled: active ? true : null,
            fillColor: active ? Color.alphaBlend(
              alert.withValues(alpha: 0.09), tokens.inputBackground,
            ) : null,
            border: const OutlineInputBorder(),
            enabledBorder: active ? activeBorder : null,
            focusedBorder: active
                ? activeBorder.copyWith(borderSide: BorderSide(color: tokens.warning, width: 2))
                : null,
            isDense: true,
          ),
        );
      },
    );
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 920 ? 3 : constraints.maxWidth >= 600 ? 2 : 1;
      const gap = 24.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: title),
            if (columns > 1) SizedBox(width: 250, child: search),
            if (onClose != null)
              IconButton(
                tooltip: context.t('common.close'),
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
          ]),
          if (columns == 1) ...[const SizedBox(height: 16), search],
          const SizedBox(height: 32),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: busca,
            builder: (context, value, _) {
              final query = value.text.trim().toLowerCase();
              final groups = <Widget>[];
              for (final grupo in GrupoConfiguracaoSix.values) {
                final groupName = context.t('settingsDirectory.group.${grupo.name}');
                final links = <Widget>[];
                for (final section in SecaoConfiguracaoSix.values) {
                  if (section.grupo != grupo) continue;
                  if (section == SecaoConfiguracaoSix.frenteCaixa && !mostrarFrenteCaixa) continue;
                  if (section == SecaoConfiguracaoSix.armazenamento && !mostrarArmazenamento) continue;
                  final name = section.titulo(context);
                  final summary = section == SecaoConfiguracaoSix.regionalizacao
                      ? resumoRegional
                      : context.t('settingsDirectory.hint.${section.name}');
                  final aliases = section == SecaoConfiguracaoSix.frenteCaixa
                      ? ['pos.date', 'pos.later', 'pos.partial', 'saleDate.settings'].map((key) => context.t(key)).join(' ') : '';
                  final searchable = '$groupName $name $summary $aliases'.toLowerCase();
                  if (!searchable.contains(query)) continue;
                  links.add(ListTile(
                    key: ValueKey(section),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    title: Text(name, style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700, color: tokens.primaryText,
                    )),
                    subtitle: Text(summary, style: theme.textTheme.bodySmall?.copyWith(color: tokens.secondaryText)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () => onSelected(section),
                  ));
                }
                if (links.isEmpty) continue;
                groups.add(SizedBox(width: width, child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Icon(grupo.icone, size: 23, color: tokens.primaryText),
                      const SizedBox(width: 10),
                      Expanded(child: Text(groupName, style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700, color: tokens.primaryText,
                      ))),
                    ]),
                    const SizedBox(height: 16),
                    for (final link in links) ...[const Divider(height: 1), link],
                  ],
                )));
              }
              if (groups.isEmpty) return Text(context.t('settingsDirectory.empty'));
              return Wrap(spacing: gap, runSpacing: 24, children: groups);
            },
          ),
        ],
      );
    });
  }
}

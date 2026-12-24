import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'l10n/storage_texts.dart';
import 'l10n/six_i18n.dart';
import 'presentation/screens/storage_usage_web_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/design_system/components/web/sub_painel_web_general.dart';
import 'package:sixpos/l10n/perfil_negocio_texts.dart';
import 'package:sixpos/presentation/screens/cores_fontes_web_page.dart';
import 'package:sixpos/presentation/screens/perfil_negocio_web_dialog.dart';
import 'package:sixpos/providers/theme_provider.dart';

class SubPainelConfiguracoes extends SubPainelWebGeneral {
  const SubPainelConfiguracoes({
    super.key,
    required super.body,
    required super.textoDaAppBar,
  });
}

void showSubPainelConfiguracoes(BuildContext context, String textoDaAppBar) {
  showSixWebDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withOpacity(0.5),
    builder: (BuildContext context) {
      return SubPainelConfiguracoes(
        textoDaAppBar: textoDaAppBar,
        body: const _ConfiguracoesRapidasWeb(),
      );
    },
  );
}

class _ConfiguracoesRapidasWeb extends StatelessWidget {
  const _ConfiguracoesRapidasWeb();

  Future<void> _abrirCoresFontes(BuildContext context) async {
    await showSixWebDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (BuildContext dialogContext) {
        final Size size = MediaQuery.of(dialogContext).size;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              width: size.width * 0.92,
              height: size.height * 0.90,
              child: CoresFontesWebPage(
                embedded: true,
                onBack: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            context.t('interface.configuracoes', fallback: 'Configurações'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ajustes rápidos do sistema. Abra Cores e Fontes para personalizar tema, densidade visual e paleta com preview.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          if (context.watch<ColaboradorAutorizacoesProvider>().podeConsultarPlanoEConsumo) ...[
            _ConfigTile(
              icon: Icons.cloud_outlined,
              title: storageText(context, 'title'),
              subtitle: storageText(context, 'subtitle'),
              onTap: () => showStorageUsageWeb(context),
            ),
            const SizedBox(height: 12),
          ],
          _ConfigTile(
            icon: Icons.storefront_outlined,
            title: perfilNegocioText(context, 'profile'),
            subtitle: perfilNegocioText(context, 'description'),
            badge: 'Empresa',
            onTap: () async {
              await showPerfilNegocioWebDialog(context);
            },
          ),
          const SizedBox(height: 12),
          _ConfigTile(
            icon: Icons.format_paint_rounded,
            title: 'Cores e Fontes',
            subtitle:
                'Tema, densidade visual, paleta do sistema e preview de telas antes de salvar.',
            badge: 'Overlay',
            onTap: () => _abrirCoresFontes(context),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.dark_mode_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('appearanceSettings.dark'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.t('appearanceSettings.personalThemeHint'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: Provider.of<ThemeProvider>(context).themeMode ==
                      ThemeMode.dark,
                  onChanged: (bool value) {
                    Provider.of<ThemeProvider>(context, listen: false)
                        .toggleTheme(value);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfigTile extends StatelessWidget {
  const _ConfigTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.chevron_right_rounded, color: theme.colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}


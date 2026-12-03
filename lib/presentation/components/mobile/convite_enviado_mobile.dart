import 'package:flutter/material.dart';

import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../design_system/themes/six_mobile_palette.dart';
import '../../../l10n/six_i18n.dart';

class ConviteEnviadoMobile extends StatelessWidget {
  const ConviteEnviadoMobile({
    super.key,
    required this.nome,
    required this.email,
    required this.onClose,
  });

  final String nome;
  final String email;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final theme = Theme.of(context);
    final success =
        theme.brightness == Brightness.dark
            ? SixMobilePalette.successDark
            : SixMobilePalette.successLight;
    final at = email.lastIndexOf('@');
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: success.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Icon(
                        Icons.mark_email_read_rounded,
                        size: 32,
                        color: success,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Semantics(
                  header: true,
                  child: Text(
                    context.t('colaborador.invite.sentTitle'),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.titleText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.t('colaborador.invite.sentNextStep'),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.mutedText,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    border: Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (nome.trim().isNotEmpty)
                        Text(
                          nome,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.titleText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Semantics(
                        label: email,
                        container: true,
                        excludeSemantics: true,
                        child: Wrap(
                          textDirection: TextDirection.ltr,
                          children: [
                            for (final part
                                in at > 0
                                    ? [
                                      email.substring(0, at),
                                      email.substring(at),
                                    ]
                                    : [email])
                              Text(
                                part,
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.mutedText,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Divider(height: 26),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 17,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.t(
                                'colaborador.invite.awaitingAcceptance',
                              ),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.titleText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onClose,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: Text(context.t('colaborador.invite.backToTeam')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import '../../../design_system/themes/six_mobile_palette.dart';
import 'package:flutter/material.dart';

import '../../../design_system/themes/six_mobile_color_scheme.dart';
import 'help_center.dart';
import 'ai_assistant_panel.dart';

class AiAssistantMobileScreen extends StatefulWidget {
  const AiAssistantMobileScreen({
    super.key,
    required this.modulo,
    required this.telaAtual,
    this.onOpenSupport,
    this.supportContentBuilder,
  });

  final String modulo;
  final String telaAtual;
  final VoidCallback? onOpenSupport;

  final WidgetBuilder? supportContentBuilder;
  @override
  State<AiAssistantMobileScreen> createState() => _MobileHelpState();
}

class _MobileHelpState extends State<AiAssistantMobileScreen> {
  late final center = HelpController(widget.supportContentBuilder != null);
  GlobalKey<AiAssistantConversationBodyState> get conversation =>
      GlobalObjectKey<AiAssistantConversationBodyState>(center.session);
  @override
  void dispose() {
    center.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AiAssistantMobileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    center.configure(widget.supportContentBuilder != null);
  }

  void support() {
    if (widget.supportContentBuilder == null) {
      widget.onOpenSupport?.call();
      return;
    }
    center.show(HelpView.support);
  }

  @override
  Widget build(BuildContext context) => HelpScope(
    controller: center,
    child: Builder(
      builder: (context) {
        final c = HelpScope.of(context)!;
        final t = helpText(context);
        final colors = context.sixMobileColors;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final teamColor =
            dark ? SixMobilePalette.successDark : SixMobilePalette.successLight;
        final hasSupport =
            widget.supportContentBuilder != null ||
            widget.onOpenSupport != null;
        final home = c.view == HelpView.home;
        return PopScope(
          canPop: home,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) c.show(HelpView.home);
          },
          child: Material(
            color: colors.surface,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      BackButton(
                        onPressed: () {
                          if (home) {
                            Navigator.pop(context);
                          } else {
                            c.show(HelpView.home);
                          }
                        },
                      ),
                      Expanded(
                        child: Text(
                          t.helpTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (!home)
                        CloseButton(onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  if (!home && hasSupport)
                    HelpTabs(teamColor: teamColor, openSupport: support),
                  Expanded(
                    child: IndexedStack(
                      key: ValueKey(c.session),
                      index: c.view.index,
                      children: [
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              t.helpWelcome,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 18),
                            HelpChoice(
                              team: false,
                              color: colors.accent,
                              foreground: colors.onAccent,
                              onTap: () => c.show(HelpView.ai),
                            ),
                            if (hasSupport) ...[
                              const SizedBox(height: 14),
                              HelpChoice(
                                team: true,
                                color: teamColor,
                                foreground:
                                    dark ? colors.onAccent : colors.onPrimary,
                                onTap: support,
                              ),
                            ],
                            RecentHelp(
                              onResume: (e) {
                                conversation.currentState?.resume(e);
                                c.show(HelpView.ai);
                              },
                            ),
                          ],
                        ),
                        HelpPane(
                          active: c.view == HelpView.ai,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom:
                                  c.view == HelpView.ai
                                      ? MediaQuery.viewInsetsOf(context).bottom
                                      : 0,
                            ),
                            child: AiAssistantConversationBody(
                              key: conversation,
                              modulo: widget.modulo,
                              telaAtual: widget.telaAtual,
                              isMobile: true,
                              onOpenSupport: hasSupport ? support : null,
                            ),
                          ),
                        ),
                        if (c.visited && widget.supportContentBuilder != null)
                          HelpPane(
                            active: c.view == HelpView.support,
                            child: widget.supportContentBuilder!(context),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

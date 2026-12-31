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
  final sheet = DraggableScrollableController();
  bool wasHome = true;
  double? measuredHeight;

  // Measure the laid-out content instead of guessing how many lines a
  // translation, a larger font or the conversation history will occupy.
  final homeBody = GlobalKey();
  void _measureHome(ScrollController scroll) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !sheet.isAttached ||
          !scroll.hasClients ||
          center.view != HelpView.home)
        return;
      final body = homeBody.currentContext?.size;
      if (body == null) return;
      final header = sheet.pixels - scroll.position.viewportDimension;
      final height = (body.height + header).ceilToDouble();
      if (measuredHeight == null || (measuredHeight! - height).abs() > 1) {
        setState(() => measuredHeight = height);
      }
    });
  }

  void _resetExtentOnNavigation() {
    final home = center.view == HelpView.home;
    if (wasHome == home) return;
    wasHome = home;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && sheet.isAttached) sheet.reset();
    });
  }

  @override
  void initState() {
    super.initState();
    center.addListener(_resetExtentOnNavigation);
  }

  late final center = HelpController(widget.supportContentBuilder != null);
  GlobalKey<AiAssistantConversationBodyState> get conversation =>
      GlobalObjectKey<AiAssistantConversationBodyState>(center.session);
  @override
  void dispose() {
    center.removeListener(_resetExtentOnNavigation);
    sheet.dispose();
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
        final teamColor = dark
            ? SixMobilePalette.successDark
            : SixMobilePalette.successLight;
        final hasSupport =
            widget.supportContentBuilder != null ||
            widget.onOpenSupport != null;
        final home = c.view == HelpView.home;
        return PopScope(
          canPop: home,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) c.show(HelpView.home);
          },
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: LayoutBuilder(
                builder: (context, box) {
                  final initial = home
                      ? ((measuredHeight ?? box.maxHeight * .82) /
                                box.maxHeight)
                            .clamp(.55, .94)
                      : .96;
                  return DraggableScrollableSheet(
                    controller: sheet,
                    expand: false,
                    minChildSize: .50,
                    initialChildSize: initial,
                    maxChildSize: .96,
                    builder: (context, scroll) {
                      if (home) _measureHome(scroll);
                      return Material(
                        key: const ValueKey('help-mobile-sheet'),
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(28),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            const SizedBox(height: 10),
                            Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colors.strongBorder,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                home ? 18 : 4,
                                8,
                                10,
                                8,
                              ),
                              child: Row(
                                children: [
                                  if (!home)
                                    BackButton(
                                      onPressed: () => c.show(HelpView.home),
                                    ),
                                  Expanded(
                                    child: Text(
                                      t.helpTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            color: colors.titleText,
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: MaterialLocalizations.of(
                                      context,
                                    ).closeButtonTooltip,
                                    onPressed: () => Navigator.pop(context),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: colors.border),
                            if (!home && hasSupport)
                              HelpTabs(
                                teamColor: teamColor,
                                openSupport: support,
                              ),
                            Expanded(
                              child: IndexedStack(
                                key: ValueKey(c.session),
                                index: c.view.index,
                                children: [
                                  SingleChildScrollView(
                                    controller: scroll,
                                    child: Padding(
                                      key: homeBody,
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        14,
                                        16,
                                        20,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            t.helpWelcome,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          const SizedBox(height: 18),
                                          HelpChoice(
                                            surface: colors.surface,
                                            team: false,
                                            color: colors.accent,
                                            foreground: colors.onAccent,
                                            onTap: () => c.show(HelpView.ai),
                                          ),
                                          if (hasSupport) ...[
                                            const SizedBox(height: 14),
                                            HelpChoice(
                                              surface: colors.surface,
                                              team: true,
                                              color: teamColor,
                                              foreground: dark
                                                  ? colors.onAccent
                                                  : colors.onPrimary,
                                              onTap: support,
                                            ),
                                          ],
                                          RecentHelp(
                                            onResume: (e) {
                                              conversation.currentState?.resume(
                                                e,
                                              );
                                              c.show(HelpView.ai);
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  HelpPane(
                                    active: c.view == HelpView.ai,
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        bottom: c.view == HelpView.ai
                                            ? MediaQuery.viewInsetsOf(
                                                context,
                                              ).bottom
                                            : 0,
                                      ),
                                      child: AiAssistantConversationBody(
                                        key: conversation,
                                        modulo: widget.modulo,
                                        telaAtual: widget.telaAtual,
                                        isMobile: true,
                                        onOpenSupport: hasSupport
                                            ? support
                                            : null,
                                      ),
                                    ),
                                  ),
                                  if (c.visited &&
                                      widget.supportContentBuilder != null)
                                    HelpPane(
                                      active: c.view == HelpView.support,
                                      child: widget.supportContentBuilder!(
                                        context,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    ),
  );
}

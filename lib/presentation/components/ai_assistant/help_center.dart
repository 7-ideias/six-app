import '../../../design_system/helpers/six_color_contrast.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/websocket_service.dart';
import '../../../data/models/ai_assistant_models.dart';
import '../../../data/models/help_summary.dart';
import '../../../data/services/chat_suporte/chat_suporte_api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations_pt.dart';

AppLocalizations helpText(BuildContext context) =>
    AppLocalizations.of(context) ?? AppLocalizationsPt();

String guideTitle(AppLocalizations t, String path) {
  final name = path
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.md$', caseSensitive: false), '');
  return switch (name) {
    'pdf-compartilhamento' => t.helpGuidePdf,
    'atendimento-tecnico' => t.helpGuideService,
    'produtos-servicos' => t.helpGuideProducts,
    'clientes' => t.helpGuideClients,
    'financeiro' => t.helpGuideFinance,
    'permissoes' => t.helpGuidePermissions,
    _ =>
      name.isEmpty
          ? t.helpGuide
          : '${t.helpGuide} · ${name.replaceAll(RegExp(r"[-_]"), " ")}',
  };
}

typedef Exchange = ({
  String question,
  AiAssistantResponseModel answer,
  DateTime time,
});

enum HelpView { home, ai, support }

class HelpController extends ChangeNotifier {
  HelpController(bool personal) {
    AuthService.operatorScope.addListener(_reset);
    if (AuthService.operatorScope.value != null) recent.addAll(_sessionHistory);
    _events = stompMessages.listen((event) {
      if (event['destination'] == 'support.chat' && _personal) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 300), refresh);
      }
    });
    configure(personal);
  }
  // No disk storage. A logout or a change of operator/company clears all excerpts.
  static final _sessionHistory = _createHistory();
  static List<Exchange> _createHistory() {
    final entries = <Exchange>[];
    AuthService.operatorScope.addListener(entries.clear);
    return entries;
  }

  late final StreamSubscription<Map<String, dynamic>> _events;
  Timer? _debounce;
  final _client = ChatSuporteApiClient();
  HelpSummary? summary;
  Timer? _timer;
  int _generation = 0;
  bool _busy = false;
  bool _personal = false;
  HelpView view = HelpView.home;
  bool visited = false;
  Object session = Object();
  Exchange? current;
  final recent = <Exchange>[];
  void configure(bool personal) {
    if (personal == _personal) return;
    _personal = personal;
    _timer?.cancel();
    _generation++;
    _busy = false;
    visited = false;
    summary = null;
    if (!personal) {
      view = HelpView.home;
      return;
    }
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  void _reset() {
    _generation++;
    session = Object();
    _busy = false;
    visited = false;
    summary = null;
    current = null;
    recent.clear();
    view = HelpView.home;
    notifyListeners();
    refresh();
  }

  Future<void> refresh() async {
    if (!_personal || _busy || view == HelpView.support) return;
    final generation = _generation;
    _busy = true;
    try {
      final result = await _client.resumo();
      if (generation == _generation) summary = result;
    } catch (_) {
      if (generation == _generation) summary = null;
    } finally {
      if (generation == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  void show(HelpView next) {
    FocusManager.instance.primaryFocus?.unfocus();
    final wasSupport = view == HelpView.support;
    view = next;
    if (next == HelpView.support) visited = true;
    if (wasSupport && next != HelpView.support) refresh();
    notifyListeners();
  }

  void record(String question, AiAssistantResponseModel answer) {
    current = (question: question, answer: answer, time: DateTime.now());
    recent.insert(0, current!);
    if (recent.length > 5) recent.removeLast();
    if (AuthService.operatorScope.value != null) {
      _sessionHistory
        ..clear()
        ..addAll(recent);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    AuthService.operatorScope.removeListener(_reset);
    _generation++;
    _timer?.cancel();
    _events.cancel();
    _debounce?.cancel();
    _client.dispose();
    super.dispose();
  }
}

class HelpScope extends InheritedNotifier<HelpController> {
  const HelpScope({
    super.key,
    required HelpController controller,
    required super.child,
  }) : super(notifier: controller);
  static HelpController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HelpScope>()?.notifier;
}

// Measure matching text slots at the actual width, locale and accessibility
// scale. This also works when the cards are stacked in a scrolling column.
class _ChoiceLabel extends StatelessWidget {
  const _ChoiceLabel(this.text, this.labels, this.style, {this.center = false});
  final String text;
  final List<String> labels;
  final TextStyle style;
  final bool center;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final effective = DefaultTextStyle.of(context).style.merge(style);
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      );
      double height = 0;
      for (final label in labels) {
        painter.text = TextSpan(text: label, style: effective);
        painter.layout(maxWidth: box.maxWidth);
        if (painter.height > height) height = painter.height;
      }
      painter.dispose();
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: height.ceilToDouble()),
        child: Align(
          alignment: center
              ? Alignment.center
              : AlignmentDirectional.topStart,
          child: Text(
            text,
            style: style,
            textAlign: center ? TextAlign.center : TextAlign.start,
          ),
        ),
      );
    },
  );
}

class HelpChoice extends StatelessWidget {
  const HelpChoice({
    super.key,
    required this.team,
    required this.onTap,
    required this.color,
    required this.foreground,
    required this.surface,
  });
  final bool team;
  final VoidCallback onTap;
  final Color color, foreground, surface;
  @override
  Widget build(BuildContext context) {
    final t = helpText(context);
    final state = HelpScope.of(context)!;
    final theme = Theme.of(context);
    final available = state.summary?.available;
    final status = available == null
        ? t.helpUnknown
        : available
        ? t.helpAvailable
        : t.helpAway;
    final background = Color.alphaBlend(
      color.withValues(alpha: theme.brightness == Brightness.dark ? .13 : .075),
      surface,
    );
    final accent = SixColorContrast.ensureForeground(color, background);
    final text = SixColorContrast.ensureForeground(
      theme.colorScheme.onSurface,
      background,
    );
    final muted = SixColorContrast.ensureForeground(
      theme.colorScheme.onSurfaceVariant,
      background,
    );
    final unread = state.summary?.unread ?? 0;
    return Material(
      key: ValueKey(team ? 'help-card-team' : 'help-card-ai'),
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: .22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Badge.count(
                    count: unread,
                    isLabelVisible: team && unread > 0,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        team
                            ? Icons.support_agent_rounded
                            : Icons.auto_awesome_rounded,
                        color: SixColorContrast.ensureForeground(
                          color,
                          surface,
                        ),
                        size: 25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ChoiceLabel(
                      team ? t.helpTeam : t.helpAi,
                      [t.helpAi, t.helpTeam],
                      theme.textTheme.titleMedium!.copyWith(
                        color: text,
                        fontSize: 18,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ChoiceLabel(
                team ? t.helpTeamInfo : t.helpAiInfo,
                [t.helpAiInfo, t.helpTeamInfo],
                theme.textTheme.bodyMedium!.copyWith(color: muted, height: 1.4),
              ),
              if (state._personal) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      team
                          ? (available == true
                                ? Icons.check_circle_outline_rounded
                                : Icons.schedule_rounded)
                          : Icons.bolt_rounded,
                      size: 16,
                      color: accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ChoiceLabel(
                        team ? status : t.helpAutomatic,
                        [
                          t.helpAutomatic,
                          t.helpAvailable,
                          t.helpAway,
                          t.helpUnknown,
                        ],
                        theme.textTheme.bodySmall!.copyWith(
                          color: accent,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: ValueKey(team ? 'help-action-team' : 'help-action-ai'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: foreground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onTap,
                child: Row(
                  children: [
                    const SizedBox(width: 24),
                    Expanded(
                      child: _ChoiceLabel(
                        team ? t.helpContact : t.helpAsk,
                        [t.helpAsk, t.helpContact],
                        theme.textTheme.labelLarge!.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                        ),
                        center: true,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HelpTabs extends StatelessWidget {
  const HelpTabs({
    super.key,
    required this.teamColor,
    required this.openSupport,
  });
  final Color teamColor;
  final VoidCallback openSupport;
  @override
  Widget build(BuildContext context) {
    final t = helpText(context);
    final c = HelpScope.of(context)!;
    final unread = c.summary?.unread ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: [
          for (final team in [false, true])
            Expanded(
              child: Builder(
                builder: (context) {
                  final selected =
                      c.view == (team ? HelpView.support : HelpView.ai);
                  final color = team
                      ? teamColor
                      : Theme.of(context).colorScheme.primary;
                  return Semantics(
                    selected: selected,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        backgroundColor: color.withValues(
                          alpha: selected ? 0.16 : 0.035,
                        ),
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: selected
                              ? BorderSide(color: color, width: 2)
                              : BorderSide.none,
                        ),
                      ),
                      onPressed: team ? openSupport : () => c.show(HelpView.ai),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Badge.count(
                            count: unread,
                            isLabelVisible: team && !selected && unread > 0,
                            child: Icon(
                              team ? Icons.support_agent : Icons.auto_awesome,
                              color: color,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              team ? t.helpTeam : t.helpAi,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class RecentHelp extends StatelessWidget {
  const RecentHelp({super.key, required this.onResume});
  final ValueChanged<Exchange> onResume;
  @override
  Widget build(BuildContext context) {
    final c = HelpScope.of(context)!;
    final t = helpText(context);
    final last = c.summary?.lastMessage;
    final entries = <({DateTime time, Exchange? exchange})>[
      if (last != null) (time: last.toLocal(), exchange: null),
      for (final e in c.recent) (time: e.time, exchange: e),
    ]..sort((a, b) => b.time.compareTo(a.time));
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text(
          t.helpRecent,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: Theme.of(context).dividerColor.withValues(alpha: .25),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                leading: Icon(
                  entry.exchange == null
                      ? Icons.support_agent
                      : Icons.auto_awesome,
                ),
                title: Text(
                  entry.exchange?.question ?? t.helpTeam,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${entry.exchange == null ? '' : '${t.helpAi} · '}${MaterialLocalizations.of(context).formatShortDate(entry.time)} · ${TimeOfDay.fromDateTime(entry.time).format(context)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => entry.exchange == null
                    ? c.show(HelpView.support)
                    : onResume(entry.exchange!),
              ),
            ),
          ),
      ],
    );
  }
}

class IncludeCida extends StatelessWidget {
  const IncludeCida(this.controller, {super.key});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) {
    final e = HelpScope.of(context)?.current;
    if (e == null) return const SizedBox.shrink();
    final t = helpText(context);
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        if (value.text.isNotEmpty) return const SizedBox.shrink();
        return TextButton.icon(
          icon: const Icon(Icons.add_comment_outlined),
          label: Text(t.helpShare),
          onPressed: () {
            final draft =
                '${t.helpMe}: ${e.question}\nCIDA: ${e.answer.resposta}';
            final text = draft.length <= 4000
                ? draft
                : '${draft.substring(0, (draft.codeUnitAt(3998) & 0xfc00) == 0xd800 ? 3998 : 3999)}…';
            controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
          },
        );
      },
    );
  }
}

class HelpPane extends StatelessWidget {
  const HelpPane({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  Widget build(BuildContext context) => TickerMode(
    enabled: active,
    child: ExcludeFocus(excluding: !active, child: child),
  );
}

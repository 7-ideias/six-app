import 'package:flutter/material.dart';

import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../l10n/six_i18n.dart';

Future<bool> showUsuarioSixoOnboardingMobileDialog({
  required BuildContext context,
  required String nomeUsuario,
  required bool valorAtual,
  required Future<void> Function(bool novoValor) onConfirm,
}) async {
  final reduceMotion =
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  var changed = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: false,
    barrierLabel: context.t('usuariosSixo.onboarding.dialogBarrier'),
    sheetAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
    backgroundColor: context.sixMobileColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => _OnboardingSheet(
          name: nomeUsuario,
          reset: valorAtual,
          onConfirm: () async {
            await onConfirm(!valorAtual);
            changed = true;
          },
        ),
  );
  return changed;
}

enum _Phase { review, processing, success, error }

class _OnboardingSheet extends StatefulWidget {
  const _OnboardingSheet({
    required this.name,
    required this.reset,
    required this.onConfirm,
  });

  final String name;
  final bool reset;
  final Future<void> Function() onConfirm;

  @override
  State<_OnboardingSheet> createState() => _OnboardingSheetState();
}

class _OnboardingSheetState extends State<_OnboardingSheet> {
  _Phase _phase = _Phase.review;

  Future<void> _confirm() async {
    if (_phase != _Phase.review && _phase != _Phase.error) return;
    setState(() => _phase = _Phase.processing);
    try {
      await widget.onConfirm();
      if (mounted) setState(() => _phase = _Phase.success);
    } catch (_) {
      if (mounted) setState(() => _phase = _Phase.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final processing = _phase == _Phase.processing;
    final success = _phase == _Phase.success;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final (title, message, icon, tone) = switch (_phase) {
      _Phase.review when widget.reset => (
        context.t('usuariosSixo.onboarding.resetTitle'),
        context.t('usuariosSixo.onboarding.resetMessage'),
        Icons.restart_alt_rounded,
        dark ? SixMobilePalette.warningDark : SixMobilePalette.warningLight,
      ),
      _Phase.review => (
        context.t('usuariosSixo.onboarding.completeTitle'),
        context.t('usuariosSixo.onboarding.completeMessage'),
        Icons.task_alt_rounded,
        colors.accent,
      ),
      _Phase.processing => (
        context.t('usuariosSixo.onboarding.processingTitle'),
        context.t('usuariosSixo.onboarding.processingMessage'),
        Icons.sync_rounded,
        colors.accent,
      ),
      _Phase.success => (
        context.t('usuariosSixo.onboarding.successTitle'),
        context.t('usuariosSixo.onboarding.successMessage'),
        Icons.check_circle_rounded,
        dark ? SixMobilePalette.successDark : SixMobilePalette.successLight,
      ),
      _Phase.error => (
        context.t('usuariosSixo.onboarding.errorTitle'),
        context.t('usuariosSixo.onboarding.errorMessage'),
        Icons.error_outline_rounded,
        colors.error,
      ),
    };
    final action = switch (_phase) {
      _Phase.success => context.t('common.close'),
      _Phase.error => context.t('common.tryAgain'),
      _ =>
        widget.reset
            ? context.t('usuariosSixo.onboarding.resetAction')
            : context.t('usuariosSixo.onboarding.completeAction'),
    };
    return PopScope<void>(
      canPop: !processing,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(icon, color: tone, size: 36),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.titleText,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: colors.softSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, color: colors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.name,
                        style: TextStyle(
                          color: colors.titleText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: TextStyle(
                  color:
                      _phase == _Phase.error ? colors.error : colors.titleText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              if (processing && !reduceMotion)
                LinearProgressIndicator(color: colors.accent)
              else if (!processing) ...[
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.onAccent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: success ? () => Navigator.pop(context) : _confirm,
                  child: Text(action, textAlign: TextAlign.center),
                ),
                if (!success) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.titleText,
                      backgroundColor: colors.softSurface,
                      side: BorderSide(color: colors.strongBorder),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      _phase == _Phase.error
                          ? context.t('common.close')
                          : context.t('common.cancel'),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

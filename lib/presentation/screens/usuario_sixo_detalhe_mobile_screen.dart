import '../../l10n/directory_text.dart';
import '../components/mobile/admin_account_card.dart';
import '../../l10n/admin_password_reset_texts.dart';
import '../components/mobile/six_mobile_password_reset_sheet.dart';
import '../../l10n/billing_texts.dart';
import 'billing_access_mobile_screen.dart';
import '../../l10n/storage_texts.dart';
import '../../data/models/storage_company.dart';
import 'storage_usage_mobile_screen.dart';

import 'package:flutter/material.dart';

import '../components/mobile/agenda_email_reenvio_mobile_button.dart';
import '../../core/services/admin_portal_service.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../l10n/six_i18n.dart';
import '../components/mobile/six_mobile_page_shell.dart';

class UsuarioSixoDetalheMobileScreen extends StatefulWidget {
  const UsuarioSixoDetalheMobileScreen({
    super.key,
    required this.usuario,
    this.service,
  });

  final AdminUsuarioEmpresaAtiva usuario;
  final AdminPortalService? service;

  @override
  State<UsuarioSixoDetalheMobileScreen> createState() =>
      _UsuarioSixoDetalheMobileScreenState();
}

class _UsuarioSixoDetalheMobileScreenState
    extends State<UsuarioSixoDetalheMobileScreen> {
  late final AdminPortalService _service =
      widget.service ?? AdminPortalService();

  AdminUsuarioDetalhe? _detail;
  bool _loading = true;
  bool _loadFailed = false;
  bool _updatingOnboarding = false;
  bool _resettingPassword = false;
  bool _defaultPasswordResetOpen = false;

  @override
  void initState() {
    super.initState();
    _load(refresh: false);
  }

  late List<AdminCommerce> accounts = widget.usuario.admins;
  Future<void> _refreshAccounts() async {
    if (!mounted) return;
    try {
      final users = await _service.listarUsuariosSixo();
      if (!mounted) return;
      setState(
        () =>
            accounts =
                users
                    .firstWhere(
                      (u) => u.identificador == widget.usuario.identificador,
                    )
                    .admins,
      );
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _load({bool refresh = true}) async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      if (refresh) await _refreshAccounts();
      if (!mounted) return;
      final AdminUsuarioDetalhe detail = await _service.buscarUsuarioSixo(
        widget.usuario.identificador,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _loading = false;
      });
    }
  }

  Future<void> _changeOnboarding() async {
    final AdminUsuarioDetalhe? detail = _detail;
    if (detail == null || _updatingOnboarding) return;
    final bool novoValor = !detail.fezOnboardingInicial;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: Icon(
            novoValor ? Icons.task_alt_rounded : Icons.restart_alt_rounded,
          ),
          title: Text(
            novoValor
                ? context.t(
                  'usuariosSixo.onboarding.completeTitle',
                  fallback: 'Marcar onboarding como concluído?',
                )
                : context.t(
                  'usuariosSixo.onboarding.resetTitle',
                  fallback: 'Solicitar novo onboarding?',
                ),
          ),
          content: Text(
            novoValor
                ? context.t(
                  'usuariosSixo.onboarding.completeMessage',
                  fallback:
                      'O usuário deixará de ver o onboarding inicial nos próximos acessos.',
                )
                : context.t(
                  'usuariosSixo.onboarding.resetMessage',
                  fallback:
                      'No próximo acesso, o usuário deverá confirmar novamente seus dados iniciais antes de entrar no sistema.',
                ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.t('common.cancel', fallback: 'Cancelar')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                novoValor
                    ? context.t(
                      'usuariosSixo.onboarding.completeAction',
                      fallback: 'Marcar como concluído',
                    )
                    : context.t(
                      'usuariosSixo.onboarding.resetAction',
                      fallback: 'Refazer onboarding',
                    ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _updatingOnboarding = true);
    try {
      final AdminUsuarioDetalhe updated = await _service
          .atualizarOnboardingInicial(
            idUsuario: detail.identificador,
            fezOnboardingInicial: novoValor,
          );
      if (!mounted) return;
      setState(() {
        _detail = updated;
        _updatingOnboarding = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              'usuariosSixo.onboarding.successMessage',
              fallback: 'A nova regra já valerá no próximo acesso do usuário.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _updatingOnboarding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              'usuariosSixo.onboarding.errorMessage',
              fallback: 'Não foi possível atualizar. Tente novamente.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _resetDefaultPassword() async {
    final detail = _detail;
    if (detail == null || _defaultPasswordResetOpen || _resettingPassword) {
      return;
    }
    setState(() => _defaultPasswordResetOpen = true);
    try {
      await showSixMobilePasswordResetSheet(
        context: context,
        userName: detail.nomeExibicao,
        userId: detail.identificador,
        onConfirm:
            () => _service.resetarSenhaPadraoUsuarioSixo(
              idUsuario: detail.identificador,
            ),
      );
    } finally {
      if (mounted) setState(() => _defaultPasswordResetOpen = false);
    }
  }

  Future<void> _resetPassword() async {
    final AdminUsuarioDetalhe? detail = _detail;
    if (detail == null || _resettingPassword || _defaultPasswordResetOpen) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.lock_reset_rounded),
          title: Text(
            context.t(
              'usuariosSixo.passwordReset.dialogTitle',
              fallback: 'Enviar instruções de recuperação?',
            ),
          ),
          content: Text(
            context.t(
              'usuariosSixo.passwordReset.dialogMessage',
              fallback:
                  'O titular receberá um código no e-mail cadastrado. A senha só será alterada após a confirmação do código pelo usuário.',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.t('common.cancel', fallback: 'Cancelar')),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.lock_reset_rounded),
              label: Text(
                context.t(
                  'usuariosSixo.passwordReset.action',
                  fallback: 'Enviar recuperação',
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _resettingPassword = true);
    try {
      await _service.resetarSenhaUsuarioSixo(idUsuario: detail.identificador);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              'usuariosSixo.passwordReset.successMessage',
              fallback:
                  'Solicitação de recuperação recebida. O envio será processado em instantes.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              'usuariosSixo.passwordReset.errorMessage',
              fallback:
                  'Não foi possível solicitar a recuperação. Confira o e-mail cadastrado e aguarde antes de tentar novamente.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SixMobilePageShell(
      title: context.t(
        'usuariosSixo.detail.title',
        fallback: 'Detalhes do usuário',
      ),
      backgroundColor: SixMobilePalette.backgroundLight,
      primaryColor: SixMobilePalette.primaryLight,
      secondaryColor: SixMobilePalette.secondaryLight,
      accentColor: SixMobilePalette.accentLight,
      actions: <Widget>[
        IconButton(
          onPressed: _loading ? null : _load,
          tooltip: context.t('common.refresh', fallback: 'Atualizar'),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bodyBuilder: (
        BuildContext context,
        ScrollController scrollController,
        double topInset,
      ) {
        return _buildBody(context, scrollController, topInset);
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ScrollController scrollController,
    double topInset,
  ) {
    if (_loading) {
      return ListView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
        children: const <Widget>[
          LinearProgressIndicator(),
          SizedBox(height: 18),
          _MobileDetailSkeleton(height: 144),
          SizedBox(height: 12),
          _MobileDetailSkeleton(height: 260),
        ],
      );
    }
    if (_loadFailed || _detail == null) {
      return ListView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
        children: <Widget>[
          _MobileDetailMessage(
            message: context.t(
              'usuariosSixo.detail.loadError',
              fallback: 'Não foi possível carregar os detalhes.',
            ),
            onRetry: _load,
          ),
        ],
      );
    }

    final AdminUsuarioDetalhe detail = _detail!;
    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
      children: <Widget>[
        _MobileUserHero(detail: detail),
        const SizedBox(height: 12),
        _MobileOnboardingCard(
          complete: detail.fezOnboardingInicial,
          loading: _updatingOnboarding,
          onPressed: _changeOnboarding,
        ),
        const SizedBox(height: 12),
        AgendaEmailReenvioMobileButton(
          service: _service,
          idUsuario: detail.identificador,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed:
              _defaultPasswordResetOpen || _resettingPassword
                  ? null
                  : _resetDefaultPassword,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: context.sixMobileColors.error,
            backgroundColor: context.sixMobileColors.softSurface,
            side: BorderSide(color: context.sixMobileColors.errorBorder),
          ),
          icon: const Icon(Icons.password_rounded),
          label: Text(adminPasswordResetText(context, 'action')),
        ),
        const SizedBox(height: 12),
        _MobilePasswordResetCard(
          loading: _resettingPassword,
          onPressed: _resetPassword,
        ),
        const SizedBox(height: 12),
        for (final company in StorageCompany.fromUser(detail))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.lock_open_outlined),
              label: Text('${billingText(context, 'title')} · ${company.name}'),
              onPressed:
                  () => Navigator.of(context)
                      .push(
                        MaterialPageRoute<void>(
                          builder:
                              (_) => BillingAccessMobileScreen(
                                companyId: company.id,
                                companyName: company.name,
                                admin: true,
                              ),
                        ),
                      )
                      .then((_) => _refreshAccounts()),
            ),
          ),
        for (final (index, company) in StorageCompany.fromUser(detail).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.sixMobileColors.accent,
                backgroundColor: context.sixMobileColors.softAccentSurface,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.cloud_outlined),
              label: Text(
                '${storageText(context, 'view')} · ${company.name.isEmpty ? '${storageText(context, 'company')} ${index + 1}' : company.name}',
              ),
              onPressed:
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => StorageUsageMobileScreen(
                            adminCompanyId: company.id,
                            companyLabel:
                                company.name.isEmpty
                                    ? '${storageText(context, 'company')} ${index + 1}'
                                    : company.name,
                          ),
                    ),
                  ),
            ),
          ),
        Text(
          directoryText(
            context,
            accounts.isEmpty ? 'noBusiness' : 'businesses',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        for (final account in accounts)
          AdminAccountCard(account, _refreshAccounts),
      ],
    );
  }
}

class _MobileUserHero extends StatelessWidget {
  const _MobileUserHero({required this.detail});

  final AdminUsuarioDetalhe detail;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[colors.primary, colors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            foregroundColor: colors.onPrimary,
            child: const Icon(Icons.person_rounded, size: 29),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  detail.nomeExibicao,
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  detail.identificador,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.heroSupportingText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileOnboardingCard extends StatelessWidget {
  const _MobileOnboardingCard({
    required this.complete,
    required this.loading,
    required this.onPressed,
  });

  final bool complete;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                complete ? Icons.check_circle_rounded : Icons.pending_rounded,
                color: complete ? colors.accent : const Color(0xFFD97706),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  complete
                      ? context.t(
                        'usuariosSixo.onboarding.completed',
                        fallback: 'Onboarding concluído',
                      )
                      : context.t(
                        'usuariosSixo.onboarding.pending',
                        fallback: 'Onboarding pendente',
                      ),
                  style: TextStyle(
                    color: colors.titleText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: loading ? null : onPressed,
              icon:
                  loading
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Icon(
                        complete
                            ? Icons.restart_alt_rounded
                            : Icons.task_alt_rounded,
                      ),
              label: Text(
                complete
                    ? context.t(
                      'usuariosSixo.onboarding.resetAction',
                      fallback: 'Refazer onboarding',
                    )
                    : context.t(
                      'usuariosSixo.onboarding.completeAction',
                      fallback: 'Marcar como concluído',
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobilePasswordResetCard extends StatelessWidget {
  const _MobilePasswordResetCard({
    required this.loading,
    required this.onPressed,
  });

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.softSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.errorBorder),
                ),
                child: Icon(
                  Icons.lock_reset_rounded,
                  color: colors.error,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t(
                        'usuariosSixo.passwordReset.title',
                        fallback: 'Enviar recuperação',
                      ),
                      style: TextStyle(
                        color: colors.titleText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      context.t(
                        'usuariosSixo.passwordReset.subtitle',
                        fallback:
                            'Envie instruções ao titular para que ele escolha uma nova senha.',
                      ),
                      style: TextStyle(
                        color: colors.mutedText,
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: loading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.errorBorder),
                backgroundColor: colors.softSurface,
              ),
              icon:
                  loading
                      ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.error,
                        ),
                      )
                      : Icon(Icons.lock_reset_rounded, color: colors.error),
              label: Text(
                context.t(
                  'usuariosSixo.passwordReset.action',
                  fallback: 'Enviar recuperação',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileDetailSkeleton extends StatelessWidget {
  const _MobileDetailSkeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.sixMobileColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.sixMobileColors.border),
      ),
    );
  }
}

class _MobileDetailMessage extends StatelessWidget {
  const _MobileDetailMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.sixMobileColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: <Widget>[
          const Icon(Icons.cloud_off_outlined, size: 34),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(
              context.t('common.tryAgain', fallback: 'Tentar novamente'),
            ),
          ),
        ],
      ),
    );
  }
}

import '../../l10n/directory_text.dart';
import '../components/web/admin_accounts_table.dart';
import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import '../../l10n/admin_password_reset_texts.dart';
import '../components/web/six_web_password_reset_dialog.dart';
import '../../l10n/billing_texts.dart';
import 'billing_access_web_page.dart';
import '../../l10n/storage_texts.dart';
import '../../data/models/storage_company.dart';
import 'storage_usage_web_page.dart';

import 'package:flutter/material.dart';

import '../../providers/agenda_email_reenvio_controller.dart';
import '../../l10n/agenda_email_texts.dart';
import '../components/web/six_web_agenda_email_dialog.dart';
import '../../core/services/admin_portal_service.dart';
import '../../l10n/six_i18n.dart';
import '../components/web_dashboard_widgets.dart';
import '../theme/web_theme_tokens.dart';
import 'usuario_sixo_onboarding_web_dialog.dart';

class UsuarioSixoDetalheWebPage extends StatefulWidget {
  const UsuarioSixoDetalheWebPage({
    super.key,
    required this.usuario,
    required this.onBack,
    required this.onChanged,
    this.service,
  });

  final AdminUsuarioEmpresaAtiva usuario;
  final VoidCallback onBack;
  final ValueChanged<AdminUsuarioDetalhe> onChanged;
  final AdminPortalService? service;

  @override
  State<UsuarioSixoDetalheWebPage> createState() =>
      _UsuarioSixoDetalheWebPageState();
}

class _UsuarioSixoDetalheWebPageState extends State<UsuarioSixoDetalheWebPage> {
  late final AdminPortalService _service =
      widget.service ?? AdminPortalService();

  AdminUsuarioDetalhe? _detail;
  bool _loading = true;
  bool _loadFailed = false;
  bool _resettingPassword = false;
  bool _defaultPasswordResetOpen = false;
  bool _reenvioAberto = false;

  String get _idUsuario =>
      widget.usuario.idUnicoDoUsuario.trim().isNotEmpty
          ? widget.usuario.idUnicoDoUsuario.trim()
          : widget.usuario.keycloakId.trim();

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
        _idUsuario,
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
    if (detail == null) return;
    final bool changed = await showUsuarioSixoOnboardingWebDialog(
      context: context,
      nomeUsuario: detail.nomeExibicao,
      valorAtual: detail.fezOnboardingInicial,
      onConfirm: (bool novoValor) async {
        final AdminUsuarioDetalhe updated = await _service
            .atualizarOnboardingInicial(
              idUsuario: detail.identificador,
              fezOnboardingInicial: novoValor,
            );
        if (!mounted) return;
        setState(() => _detail = updated);
        widget.onChanged(updated);
      },
    );
    if (changed && mounted) {
      setState(() {});
    }
  }

  Future<void> _reenviarAgenda() async {
    final detail = _detail;
    if (detail == null || _reenvioAberto) return;
    setState(() => _reenvioAberto = true);
    final controller = AgendaEmailReenvioController(
      _service,
      detail.identificador,
    );
    controller.carregar();
    try {
      await showAgendaEmailWebDialog(context, controller);
    } finally {
      controller.dispose();
      if (mounted) setState(() => _reenvioAberto = false);
    }
  }

  Future<void> _resetDefaultPassword() async {
    final detail = _detail;
    if (detail == null || _defaultPasswordResetOpen || _resettingPassword) {
      return;
    }
    setState(() => _defaultPasswordResetOpen = true);
    try {
      await showSixWebPasswordResetDialog(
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

    final bool? confirmed = await showSixWebDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.lock_reset_rounded),
          title: SixWebAlertTitle(
            onClose: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              context.t(
                'usuariosSixo.passwordReset.dialogTitle',
                fallback: 'Enviar instruções de recuperação?',
              ),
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
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Material(
      color: tokens.workspaceBackground,
      child: Column(
        children: <Widget>[
          SixWebDashboardHeader(
            icon: Icons.manage_accounts_outlined,
            title: context.t(
              'usuariosSixo.detail.title',
              fallback: 'Detalhes do usuário',
            ),
            subtitle: directoryText(context, 'businesses'),
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(context.t('common.back', fallback: 'Voltar')),
              ),
              IconButton(
                onPressed: _loading ? null : _load,
                tooltip: context.t('common.refresh', fallback: 'Atualizar'),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return SixWebPageScrollArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: const <Widget>[
            SixWebLoadingBlock(height: 150),
            SizedBox(height: 14),
            SixWebLoadingBlock(height: 260),
          ],
        ),
      );
    }
    if (_loadFailed || _detail == null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(
            context.t(
              'usuariosSixo.detail.loadError',
              fallback: 'Não foi possível carregar. Tentar novamente',
            ),
          ),
        ),
      );
    }

    final AdminUsuarioDetalhe detail = _detail!;
    return SixWebPageScrollArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _WebUserHero(
                  refresh: _refreshAccounts,
                  detail: detail,
                  onChangeOnboarding: _changeOnboarding,
                  onResetPassword: _resetPassword,
                  onResetDefaultPassword:
                      _defaultPasswordResetOpen || _resettingPassword
                          ? null
                          : _resetDefaultPassword,
                  resettingPassword: _resettingPassword,
                  onReenviarAgenda: _reenvioAberto ? null : _reenviarAgenda,
                ),
                const SizedBox(height: 16),
                AdminAccountsTable(accounts, _refreshAccounts),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WebUserHero extends StatelessWidget {
  final Future<void> Function() refresh;
  const _WebUserHero({
    required this.refresh,
    required this.detail,
    required this.onChangeOnboarding,
    required this.onResetPassword,
    required this.onResetDefaultPassword,
    required this.resettingPassword,
    required this.onReenviarAgenda,
  });

  final AdminUsuarioDetalhe detail;
  final VoidCallback onChangeOnboarding;
  final VoidCallback onResetPassword;
  final VoidCallback? onResetDefaultPassword;
  final bool resettingPassword;
  final VoidCallback? onReenviarAgenda;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool complete = detail.fezOnboardingInicial;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 30,
                backgroundColor: tokens.selectedBackground,
                foregroundColor: tokens.info,
                child: const Icon(Icons.person_rounded, size: 31),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      detail.nomeExibicao,
                      style: TextStyle(
                        color: tokens.primaryText,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      detail.identificador,
                      style: TextStyle(color: tokens.mutedText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: (complete ? tokens.success : tokens.warning)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      complete
                          ? Icons.check_circle_rounded
                          : Icons.pending_rounded,
                      size: 17,
                      color: complete ? tokens.success : tokens.warning,
                    ),
                    const SizedBox(width: 6),
                    Text(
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
                        color: complete ? tokens.success : tokens.warning,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onChangeOnboarding,
                icon: Icon(
                  complete ? Icons.restart_alt_rounded : Icons.task_alt_rounded,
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
              OutlinedButton.icon(
                onPressed: onReenviarAgenda,
                icon: const Icon(Icons.forward_to_inbox_outlined),
                label: Text(agendaEmailText(context, 'action')),
              ),
              OutlinedButton.icon(
                onPressed: resettingPassword ? null : onResetPassword,
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.danger,
                  side: BorderSide(
                    color: tokens.danger.withValues(alpha: 0.32),
                  ),
                  backgroundColor: tokens.surfaceMuted,
                ),
                icon:
                    resettingPassword
                        ? SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: tokens.danger,
                          ),
                        )
                        : Icon(Icons.lock_reset_rounded, color: tokens.danger),
                label: Text(
                  context.t(
                    'usuariosSixo.passwordReset.action',
                    fallback: 'Enviar recuperação',
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onResetDefaultPassword,
                icon: const Icon(Icons.password_rounded),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.danger,
                  backgroundColor: tokens.surfaceMuted,
                  side: BorderSide(
                    color: tokens.danger.withValues(alpha: 0.32),
                  ),
                ),
                label: Text(adminPasswordResetText(context, 'action')),
              ),
              for (final company in StorageCompany.fromUser(detail))
                OutlinedButton.icon(
                  icon: const Icon(Icons.lock_open_outlined),
                  label: Text(
                    '${billingText(context, 'title')} · ${company.name}',
                  ),
                  onPressed: () async {
                    await showBillingAccessWeb(
                      context,
                      company.id,
                      company.name,
                    );
                    await refresh();
                  },
                ),
              for (final (index, company)
                  in StorageCompany.fromUser(detail).indexed)
                OutlinedButton.icon(
                  icon: const Icon(Icons.cloud_outlined),
                  label: Text(
                    '${storageText(context, 'view')} · ${company.name.isEmpty ? '${storageText(context, 'company')} ${index + 1}' : company.name}',
                  ),
                  onPressed:
                      () => showStorageUsageWeb(
                        context,
                        companyId: company.id,
                        companyLabel:
                            company.name.isEmpty
                                ? '${storageText(context, 'company')} ${index + 1}'
                                : company.name,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

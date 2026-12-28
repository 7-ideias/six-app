import '../components/data_venda.dart';
import 'package:sixpos/presentation/components/campo_nome_de_guerra.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/operator_lock_gate.dart';
import 'meus_comercios_web.dart';
import '../../l10n/comercios_conta_texts.dart';
import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'esqueceu_senha_web.dart';
import '../../l10n/password_recovery_texts.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/user_profile_avatar_image.dart';
import 'package:sixpos/presentation/components/web/streak_summary_web_card.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/presentation/utils/profile_image_payload.dart';

import '../../data/models/usuario_model.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/streak_provider.dart';
import '../../providers/usuario_provider.dart';

void showMeuPerfilWebDialog(BuildContext context) {
  final bool reduceMotion =
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: Duration(milliseconds: reduceMotion ? 1 : 280),
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      final Size size = MediaQuery.sizeOf(dialogContext);
      final bool compact = size.width < 760;
      final WebThemeTokens tokens = WebThemeTokens.of(dialogContext);

      return Semantics(
        namesRoute: true,
        label: 'Meu Perfil',
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: 12,
                    sigmaY: 12,
                  ),
                  child: ColoredBox(
                    color: const Color(0xFF08111F).withValues(alpha: 0.76),
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 16 : 32,
                      vertical: compact ? 16 : 24,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 980,
                        maxHeight: size.height - (compact ? 32 : 48),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: tokens.cardBorder.withValues(alpha: 0.7),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: const Color(
                                0xFF020617,
                              ).withValues(alpha: 0.38),
                              blurRadius: 42,
                              offset: const Offset(0, 24),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: const MeuPerfilWebScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: AnimatedBuilder(
          animation: curved,
          child: child,
          builder: (BuildContext context, Widget? child) {
            final double progress = curved.value.clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(0, 26 * (1 - progress)),
              child: Transform.scale(
                scale: 0.96 + (0.04 * progress),
                child: child,
              ),
            );
          },
        ),
      );
    },
  );
}

class MeuPerfilWebScreen extends StatefulWidget {
  const MeuPerfilWebScreen({super.key});

  @override
  State<MeuPerfilWebScreen> createState() => _MeuPerfilWebScreenState();
}

class _MeuPerfilWebScreenState extends State<MeuPerfilWebScreen> {
  static const Duration _entryDuration = Duration(milliseconds: 420);
  static const Curve _entryCurve = Curves.easeOutCubic;

  final UsuarioProvider _usuarioProvider = UsuarioProvider();
  final UsuarioService _usuarioService = UsuarioService();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _sobrenomeController = TextEditingController();
  final TextEditingController _cpfController = TextEditingController();
  final TextEditingController _registroController = TextEditingController();
  final _apelidoKey = GlobalKey<FormFieldState<String>>();
  final TextEditingController _nomeDeGuerraController = TextEditingController();
  final TextEditingController _celularController = TextEditingController();
  final TextEditingController _rgController = TextEditingController();
  final TextEditingController _dataNascimentoController =
      TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _cepController = TextEditingController();
  final TextEditingController _logradouroController = TextEditingController();
  final TextEditingController _complementoController = TextEditingController();
  final TextEditingController _bairroController = TextEditingController();
  final TextEditingController _localidadeController = TextEditingController();
  final TextEditingController _ufController = TextEditingController();
  bool _preparandoFoto = false;
  String? _fotoSelecionada;
  String? _mensagem;
  bool _mensagemDeErro = false;

  void _mostrarMensagem(String mensagem, {bool erro = true}) {
    if (!mounted) return;
    setState(() {
      _mensagem = mensagem;
      _mensagemDeErro = erro;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _buscarDados();
      _carregarOfensiva();
    });
  }

  Future<void> _carregarOfensiva() async {
    if (!mounted) {
      return;
    }
    final String timezone = context.read<LocaleSettingsProvider>().timeZone;
    await context.read<StreakProvider>().load(timezone: timezone);
  }

  Future<void> _buscarDados() async {
    _usuarioProvider.setLoading(true);
    try {
      await _usuarioService.buscarDadosDoUsuario_atualizaProviders();
      _preencherControllers(_usuarioProvider.usuario);
    } catch (_) {
      if (mounted) {
        _mostrarMensagem(
          context.t(
            'perfil.web.loadError',
            fallback: 'Não foi possível carregar seus dados. Tente novamente.',
          ),
        );
      }
    } finally {
      _usuarioProvider.setLoading(false);
    }
  }

  void _preencherControllers(UsuarioModel? usuario) {
    if (usuario == null) {
      return;
    }

    _nomeController.text = usuario.nome;
    _sobrenomeController.text = usuario.sobrenome;
    _cpfController.text = usuario.cpf;
    _registroController.text = usuario.registroProfissional;
    _nomeDeGuerraController.text = usuario.nomeDeGuerra;
    _celularController.text = usuario.celular;
    _rgController.text = usuario.rg;
    _dataNascimentoController.text = usuario.dataNascimento;
    _emailController.text = usuario.email;

    final EnderecoModel? endereco = usuario.objEndereco;
    _cepController.text = endereco?.cep ?? '';
    _logradouroController.text = endereco?.logradouro ?? '';
    _complementoController.text = endereco?.complemento ?? '';
    _bairroController.text = endereco?.bairro ?? '';
    _localidadeController.text = endereco?.localidade ?? '';
    _ufController.text = endereco?.uf ?? '';
  }

  @override
  void dispose() {
    for (final TextEditingController controller in <TextEditingController>[
      _nomeController,
      _sobrenomeController,
      _cpfController,
      _registroController,
      _nomeDeGuerraController,
      _celularController,
      _rgController,
      _dataNascimentoController,
      _emailController,
      _cepController,
      _logradouroController,
      _complementoController,
      _bairroController,
      _localidadeController,
      _ufController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Color _panelBackground(WebThemeTokens tokens) {
    return Color.alphaBlend(
      Colors.white.withValues(alpha: 0.028),
      tokens.surface,
    );
  }

  Color _fieldBackground(WebThemeTokens tokens) {
    return Color.alphaBlend(
      Colors.white.withValues(alpha: 0.055),
      tokens.surfaceMuted,
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context,
    String label, {
    required IconData icon,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return InputDecoration(
      labelText: label,
      labelStyle: theme.textTheme.bodySmall?.copyWith(
        color: tokens.mutedText,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: theme.textTheme.bodySmall?.copyWith(
        color: tokens.secondaryText,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon, size: 20, color: tokens.secondaryText),
      prefixIconConstraints: const BoxConstraints(minWidth: 44),
      filled: true,
      fillColor:
          colorScheme.brightness == Brightness.dark
              ? _fieldBackground(tokens)
              : tokens.inputBackground,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: tokens.cardBorder.withValues(alpha: 0.72),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: colorScheme.primary.withValues(alpha: 0.88),
          width: 1.25,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: colorScheme.error.withValues(alpha: 0.70),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
    );
  }

  Widget _buildTextField({
    required int limite,
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool readOnly = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      inputFormatters: [LimiteEntrada(limite)],
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      decoration: _inputDecoration(context, label, icon: icon),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    required int order,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return _entry(
      order: order,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color:
              colorScheme.brightness == Brightness.dark
                  ? _panelBackground(tokens)
                  : tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tokens.cardBorder.withValues(alpha: 0.82)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF020617).withValues(
                alpha: colorScheme.brightness == Brightness.dark ? 0.20 : 0.06,
              ),
              blurRadius: colorScheme.brightness == Brightness.dark ? 24 : 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color:
                        colorScheme.brightness == Brightness.dark
                            ? colorScheme.primary.withValues(alpha: 0.10)
                            : colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: tokens.info.withValues(alpha: 0.92),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.secondaryText,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildFieldGrid({
    required List<_ProfileFormItem> items,
    int desktopColumns = 4,
  }) {
    const double spacing = 12;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxWidth = constraints.maxWidth;
        final int columns =
            maxWidth >= 820
                ? desktopColumns
                : maxWidth >= 560
                ? math.min(2, desktopColumns)
                : 1;
        final double columnWidth =
            (maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children:
              items.map((_ProfileFormItem item) {
                final int safeSpan =
                    item.span < 1
                        ? 1
                        : item.span > columns
                        ? columns
                        : item.span;
                final double width =
                    (columnWidth * safeSpan) + (spacing * (safeSpan - 1));
                return SizedBox(width: width, child: item.child);
              }).toList(),
        );
      },
    );
  }

  Future<void> _salvarPerfil() async {
    if (!NomeDeGuerra.valido(_nomeDeGuerraController.text)) {
      _apelidoKey.currentState?.validate();
      final campo = _apelidoKey.currentContext;
      if (campo != null) {
        await Scrollable.ensureVisible(campo, alignment: 0.4);
      }
      return;
    }
    final UsuarioModel? usuarioAtual = _usuarioProvider.usuario;
    if (usuarioAtual == null) {
      _mostrarMensagem(
        context.t(
          'perfil.mobile.userNotFound',
          fallback: 'Usuário não encontrado para atualização.',
        ),
      );
      return;
    }

    final UsuarioModel atualizado = UsuarioModel(
      nome: _nomeController.text,
      sobrenome: _sobrenomeController.text,
      cpf: _cpfController.text,
      registroProfissional: _registroController.text,
      email: usuarioAtual.email,
      foto: _fotoSelecionada ?? usuarioAtual.foto,
      nomeDeGuerra: NomeDeGuerra.normalizar(_nomeDeGuerraController.text),
      celular: _celularController.text,
      senha: usuarioAtual.senha,
      salt: usuarioAtual.salt,
      rg: _rgController.text,
      dataNascimento: _dataNascimentoController.text,
      objEndereco: EnderecoModel(
        cep: _cepController.text,
        logradouro: _logradouroController.text,
        complemento: _complementoController.text,
        bairro: _bairroController.text,
        localidade: _localidadeController.text,
        uf: _ufController.text,
      ),
      enviarPreferenciasIndividuaisDoUsuario: false,
      preferenciasIndividuaisDoUsuario:
          usuarioAtual.preferenciasIndividuaisDoUsuario,
    );

    _usuarioProvider.setLoading(true);
    try {
      await _usuarioService.atualizarDadosDoUsuario(atualizado);
      _fotoSelecionada = null;
      if (mounted) {
        _mostrarMensagem(
          context.t(
            'perfil.web.saveSuccess',
            fallback: 'Perfil atualizado com sucesso!',
          ),
          erro: false,
        );
      }
    } catch (_) {
      if (mounted) {
        _mostrarMensagem(
          context.t(
            'perfil.web.saveError',
            fallback: 'Não foi possível atualizar seu perfil. Tente novamente.',
          ),
        );
      }
    } finally {
      _usuarioProvider.setLoading(false);
    }
  }

  Future<void> _selecionarFotoPerfil() async {
    if (_preparandoFoto || _usuarioProvider.isLoading) {
      return;
    }

    setState(() {
      _preparandoFoto = true;
      _mensagem = null;
    });
    try {
      final XFile? selected = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 82,
      );
      if (selected == null || !mounted) return;
      final String foto = await buildProfileImageDataUrl(selected);
      if (mounted) setState(() => _fotoSelecionada = foto);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensagem(
        context.t(
          'perfil.web.photoSaveError',
          fallback:
              'Não foi possível atualizar a foto do perfil. Tente novamente.',
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _preparandoFoto = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Material(
      color:
          theme.colorScheme.brightness == Brightness.dark
              ? Color.alphaBlend(
                Colors.white.withValues(alpha: 0.02),
                tokens.surface,
              )
              : tokens.surfaceElevated,
      child: ListenableBuilder(
        listenable: _usuarioProvider,
        builder: (BuildContext context, _) {
          final Widget body =
              _usuarioProvider.isLoading
                  ? const KeyedSubtree(
                    key: ValueKey<String>('meu-perfil-loading'),
                    child: _MeuPerfilLoading(),
                  )
                  : KeyedSubtree(
                    key: const ValueKey<String>('meu-perfil-form'),
                    child: _buildFormContent(context),
                  );

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _buildHeader(context),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: _entryCurve,
                  switchOutCurve: Curves.easeInCubic,
                  child: body,
                ),
              ),
              if (_mensagem != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _mensagem!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color:
                            _mensagemDeErro
                                ? theme.colorScheme.error
                                : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              _buildFooter(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            colorScheme.primary.withValues(alpha: 0.11),
            tokens.surfaceMuted.withValues(alpha: 0.94),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: tokens.divider)),
      ),
      child: Row(
        children: <Widget>[
          _buildHeaderAvatar(context),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('interface.meuPerfil', fallback: 'Meu Perfil'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.t('interface.dadosDeAcessoContatoELocalizacaoDoUsuario', fallback: 'Dados de acesso, contato e localização do usuário.'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.secondaryText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filledTonal(
            onPressed:
                _usuarioProvider.isLoading || _preparandoFoto
                    ? null
                    : _selecionarFotoPerfil,
            tooltip: context.t(
              'perfil.web.changePhoto',
              fallback: 'Alterar foto',
            ),
            icon:
                _preparandoFoto
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.photo_camera_outlined),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: _usuarioProvider.isLoading ? null : _buscarDados,
            tooltip: context.t('common.refresh', fallback: 'Atualizar'),
            icon:
                _usuarioProvider.isLoading
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: context.t('common.close', fallback: 'Fechar'),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderAvatar(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final String imageValue =
        _fotoSelecionada ?? _usuarioProvider.usuario?.foto ?? '';

    return Semantics(
      button: true,
      label: context.t('perfil.web.changePhoto', fallback: 'Alterar foto'),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap:
            _usuarioProvider.isLoading || _preparandoFoto
                ? null
                : _selecionarFotoPerfil,
        child: Container(
          width: 52,
          height: 52,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                colorScheme.primary.withValues(alpha: 0.18),
                tokens.info.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.primary.withValues(alpha: 0.22),
            ),
          ),
          child:
              _preparandoFoto
                  ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                  : UserProfileAvatarImage(
                    imageValue: imageValue,
                    fallbackIcon: Icons.account_circle_outlined,
                    fallbackColor: colorScheme.primary,
                    size: 52,
                    fallbackIconSize: 28,
                  ),
        ),
      ),
    );
  }

  Widget _buildFormContent(BuildContext context) {
    final String emailDaConta = _usuarioProvider.usuario?.email.trim() ?? '';
    return SixWebPageScrollArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Column(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(comercioContaText(context, 'title')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog<void>(context: context, builder: (_) => const MeusComerciosWeb()),
          ),
          const ChangeOperatorPin(),
              ListTile(
                leading: const Icon(Icons.lock_outline),
            title: Text(passwordRecoveryText(context, 'change')),
            subtitle: Text(
              passwordRecoveryText(
                context,
                emailDaConta.isEmpty ? 'accountEmailUnavailable' : 'proof',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            enabled: emailDaConta.isNotEmpty,
            onTap:
                emailDaConta.isEmpty
                    ? null
                    : () => Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute<void>(
                        builder:
                            (_) => EsqueceuSenhaWeb.alterarSenha(
                              emailDaConta: emailDaConta,
                            ),
                      ),
                    ),
          ),

          const DataVenda(configuracao: true, somentePessoal: true),
          Consumer<StreakProvider>(
            builder: (BuildContext context, StreakProvider provider, _) {
              return StreakSummaryWebCard(
                streaks: provider.streaks,
                loading: provider.loading,
                hasError: provider.hasError,
                onRetry: _carregarOfensiva,
              );
            },
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            context: context,
            title: 'Dados pessoais',
            subtitle:
                'Atualize os dados principais usados em cadastros, vendas e atendimento.',
            icon: Icons.person_outline_rounded,
            order: 0,
            child: _buildFieldGrid(
              items: <_ProfileFormItem>[
                _ProfileFormItem(
                  span: 2,
                  child: _buildTextField(
                    limite: LimiteEntrada.nome,
                    context: context,
                    controller: _nomeController,
                    label: 'Primeiro nome',
                    icon: Icons.badge_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  span: 2,
                  child: _buildTextField(
                    limite: LimiteEntrada.nome,
                    context: context,
                    controller: _sobrenomeController,
                    label: 'Sobrenome',
                    icon: Icons.badge_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  span: 2,
                  child: CampoNomeDeGuerra(
                    controller: _nomeDeGuerraController,
                    decoration: _inputDecoration(context, context.t('nickname.label'), icon: Icons.account_circle_outlined),
                    fieldKey: _apelidoKey,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 32,
                    context: context,
                    controller: _cpfController,
                    label: 'CPF',
                    icon: Icons.credit_card_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 32,
                    context: context,
                    controller: _rgController,
                    label: 'RG',
                    icon: Icons.perm_identity_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: LimiteEntrada.data,
                    context: context,
                    controller: _dataNascimentoController,
                    label: 'Data de nascimento',
                    icon: Icons.cake_outlined,
                    keyboardType: TextInputType.datetime,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: LimiteEntrada.telefone,
                    context: context,
                    controller: _celularController,
                    label: 'Celular',
                    icon: Icons.phone_android_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                ),
                _ProfileFormItem(
                  span: 2,
                  child: _buildTextField(
                    limite: 64,
                    context: context,
                    controller: _registroController,
                    label: 'Registro profissional',
                    icon: Icons.assignment_ind_outlined,
                  ),
                ),
                _ProfileFormItem(
                  span: 4,
                  child: _buildTextField(
                    limite: LimiteEntrada.email,
                    context: context,
                    controller: _emailController,
                    label: context.t('perfil.email', fallback: 'E-mail'),
                    icon: Icons.lock_outline,
                    readOnly: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            context: context,
            title: 'Endereço',
            subtitle:
                'Dados de localização para contato, cadastro e documentos gerados pelo sistema.',
            icon: Icons.location_on_outlined,
            order: 1,
            child: _buildFieldGrid(
              items: <_ProfileFormItem>[
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 20,
                    context: context,
                    controller: _cepController,
                    label: 'CEP',
                    icon: Icons.pin_drop_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
                _ProfileFormItem(
                  span: 3,
                  child: _buildTextField(
                    limite: 200,
                    context: context,
                    controller: _logradouroController,
                    label: 'Logradouro',
                    icon: Icons.route_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  span: 2,
                  child: _buildTextField(
                    limite: 120,
                    context: context,
                    controller: _complementoController,
                    label: 'Complemento',
                    icon: Icons.add_home_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 100,
                    context: context,
                    controller: _bairroController,
                    label: 'Bairro',
                    icon: Icons.location_city_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 100,
                    context: context,
                    controller: _localidadeController,
                    label: 'Localidade',
                    icon: Icons.map_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                _ProfileFormItem(
                  child: _buildTextField(
                    limite: 80,
                    context: context,
                    controller: _ufController,
                    label: 'UF',
                    icon: Icons.flag_outlined,
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildFooter(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
        decoration: BoxDecoration(
          color:
              theme.colorScheme.brightness == Brightness.dark
                  ? Color.alphaBlend(
                    Colors.white.withValues(alpha: 0.03),
                    tokens.surface,
                  )
                  : tokens.surfaceElevated,
          border: Border(top: BorderSide(color: tokens.divider)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.t('interface.reviseOsDadosAntesDeSalvar', fallback: 'Revise os dados antes de salvar.'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed:
                  _usuarioProvider.isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
              child: Text(context.t('interface.cancelar', fallback: 'Cancelar')),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed:
                  _usuarioProvider.isLoading || _preparandoFoto
                      ? null
                      : _salvarPerfil,
              icon: const Icon(Icons.save_outlined),
              label: Text(context.t('interface.salvarMeuPerfil', fallback: 'Salvar meu perfil')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entry({required int order, required Widget child}) {
    final int stagger = order > 4 ? 4 : order;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: _entryDuration + Duration(milliseconds: stagger * 60),
      curve: _entryCurve,
      child: child,
      builder: (BuildContext context, double progress, Widget? child) {
        final double normalized = progress.clamp(0.0, 1.0).toDouble();
        return Opacity(
          opacity: normalized,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - normalized)),
            child: Transform.scale(
              alignment: Alignment.topCenter,
              scale: 0.988 + (0.012 * normalized),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _ProfileFormItem {
  const _ProfileFormItem({required this.child, this.span = 1});

  final Widget child;
  final int span;
}

class _MeuPerfilLoading extends StatelessWidget {
  const _MeuPerfilLoading();

  @override
  Widget build(BuildContext context) {
    return SixWebPageScrollArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Column(
        children: const <Widget>[
          _MeuPerfilSkeletonSection(rows: 3),
          SizedBox(height: 16),
          _MeuPerfilSkeletonSection(rows: 2),
        ],
      ),
    ));
  }
}

class _MeuPerfilSkeletonSection extends StatelessWidget {
  const _MeuPerfilSkeletonSection({required this.rows});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.86),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _skeletonBox(context, width: 44, height: 44, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _skeletonBox(context, width: 150, height: 14),
                    const SizedBox(height: 8),
                    _skeletonBox(context, width: 280, height: 10),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...List<Widget>.generate(rows, (int index) {
            return Padding(
              padding: EdgeInsets.only(bottom: index == rows - 1 ? 0 : 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _skeletonBox(context, height: 52, radius: 16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _skeletonBox(context, height: 52, radius: 16),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _skeletonBox(
    BuildContext context, {
    double? width,
    required double height,
    double radius = 999,
  }) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.55,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

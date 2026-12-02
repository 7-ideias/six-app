import 'package:flutter/material.dart';
import '../components/web/appearance_palette_preview.dart';
import '../components/web/appearance_palette_editor.dart';
import '../../providers/empresa_provider.dart';

import '../../data/services/aparencia/aparencia_api_client.dart';
import '../../design_system/helpers/six_theme_resolver.dart';
import '../../domain/models/aparencia_models.dart';
import '../../domain/services/aparencia/aparencia_service.dart';

class CoresFontesWebPage extends StatefulWidget {
  const CoresFontesWebPage({
    super.key,
    this.embedded = false,
    this.onBack,
  });

  final bool embedded;
  final VoidCallback? onBack;

  @override
  State<CoresFontesWebPage> createState() => _CoresFontesWebPageState();
}

class _CoresFontesWebPageState extends State<CoresFontesWebPage> {
  late final AparenciaService _aparenciaService;

  bool _carregando = true;
  bool _salvando = false;
  bool _possuiAlteracoes = false;
  bool _salvouComSucesso = false;

  String _temaSelecionado = 'Claro';
  String _densidadeSelecionada = 'Confortável';
  PaletaSistema _palette = SixThemeResolver().paleta;

  ConfiguracaoAparenciaSistema? _configOriginal;
  DensidadeVisualSistema? _densidadeOriginal;

  @override
  void initState() {
    super.initState();
    _aparenciaService = AparenciaService(apiClient: HttpAparenciaApiClient());
    _carregarAparencia();
  }

  @override
  void dispose() {
    if (!_salvouComSucesso) {
      final ConfiguracaoAparenciaSistema? original = _configOriginal;
      if (original != null) {
        SixThemeResolver().atualizarConfiguracao(original);
      }

      final DensidadeVisualSistema? densidade = _densidadeOriginal;
      if (densidade != null) {
        SixThemeResolver().atualizarDensidade(densidade);
      }
    }
    super.dispose();
  }

  Future<void> _carregarAparencia() async {
    setState(() => _carregando = true);
    try {
      final ConfiguracaoAparenciaSistema config =
          await _aparenciaService.buscarAparencia();
      final DensidadeVisualSistema densidade = SixThemeResolver().densidade;

      if (!mounted) return;
      _configOriginal = config;
      _densidadeOriginal = densidade;

      setState(() {
        _temaSelecionado = config.tema.label;
        _densidadeSelecionada = densidade.label;
        _palette = config.paleta;
      });
    } catch (e) {
      _mostrarSnack('Não foi possível carregar cores e fontes: $e', erro: true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _alterarTema(String? valor) {
    if (valor == null) return;
    setState(() {
      _temaSelecionado = valor;
      _possuiAlteracoes = true;
    });
    _aplicarPreviewGlobal();
  }

  void _alterarDensidade(String? valor) {
    if (valor == null) return;
    setState(() {
      _densidadeSelecionada = valor;
      _possuiAlteracoes = true;
    });
    _aplicarPreviewGlobal();
  }

  void _alterarCor(PaletaSistema palette) {
    setState(() {
      _palette = palette;
      _possuiAlteracoes = true;
    });
    _aplicarPreviewGlobal();
  }

  void _aplicarPreviewGlobal() {
    final ConfiguracaoAparenciaSistema preview = ConfiguracaoAparenciaSistema(
      tema: TemaSistema.fromLabel(_temaSelecionado),
      paleta: _palette,
    );

    SixThemeResolver().atualizarConfiguracao(preview);
    SixThemeResolver().atualizarDensidade(
      DensidadeVisualSistema.fromLabel(_densidadeSelecionada),
    );
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    setState(() => _salvando = true);

    try {
      final ConfiguracaoAparenciaSistema configuracao = ConfiguracaoAparenciaSistema(
        tema: TemaSistema.fromLabel(_temaSelecionado),
        paleta: _palette,
      );

      await _aparenciaService.salvarAparencia(configuracao);
      SixThemeResolver().atualizarConfiguracao(configuracao);
      SixThemeResolver().atualizarDensidade(
        DensidadeVisualSistema.fromLabel(_densidadeSelecionada),
      );

      _configOriginal = configuracao;
      _densidadeOriginal = DensidadeVisualSistema.fromLabel(_densidadeSelecionada);
      _salvouComSucesso = true;

      setState(() => _possuiAlteracoes = false);
      _mostrarSnack('Cores e fontes salvas com sucesso.');
    } catch (e) {
      _mostrarSnack('Erro ao salvar cores e fontes: $e', erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _restaurarPadrao() {
    final PaletaSistema padrao = PaletaSistema.defaultPalette();
    setState(() {
      _temaSelecionado = TemaSistema.claro.label;
      _densidadeSelecionada = DensidadeVisualSistema.confortavel.label;
      _palette = padrao;
      _possuiAlteracoes = true;
    });
    _aplicarPreviewGlobal();
  }

  void _fechar() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _mostrarSnack(String mensagem, {bool erro = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        behavior: SnackBarBehavior.floating,
        backgroundColor: erro ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget content = Container(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Column(
        children: <Widget>[
          _buildHeader(theme),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _carregando ? const Center(child: CircularProgressIndicator()) : _buildBody(theme),
            ),
          ),
          _buildActionBar(theme),
        ],
      ),
    );

    if (widget.embedded) return content;
    return Scaffold(body: SafeArea(child: content));
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 20, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: <Color>[_palette.primaria, _palette.secundaria]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.format_paint_rounded, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        'Cores e Fontes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (_possuiAlteracoes) ...<Widget>[
                      const SizedBox(width: 12),
                      _buildPill('Preview não salvo', _palette.alerta),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Tema, densidade visual e paleta do sistema com prévia em miniatura antes de salvar.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          IconButton.filledTonal(
            onPressed: _fechar,
            tooltip: 'Fechar',
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compacto = constraints.maxWidth < 1100;
        final Widget editor = _buildEditorPanel(theme);
        final preview = AppearancePalettePreview(palette: _palette, companyName: EmpresaProvider().empresa?.nomeFantasia ?? '');

        if (compacto) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: <Widget>[editor, const SizedBox(height: 20), preview]),
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 420,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: editor,
              ),
            ),
            VerticalDivider(width: 1, color: theme.colorScheme.outlineVariant),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: preview,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEditorPanel(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSectionCard(
          theme: theme,
          title: 'Tema e densidade visual',
          subtitle: 'Controle a leitura da interface em balcão, notebook e telas maiores.',
          child: Column(
            children: <Widget>[
              _buildDropdown(
                label: 'Tema do sistema',
                value: _temaSelecionado,
                items: const <String>['Claro', 'Escuro', 'Automático'],
                onChanged: _alterarTema,
              ),
              const SizedBox(height: 14),
              _buildDropdown(
                label: 'Densidade visual',
                value: _densidadeSelecionada,
                items: const <String>['Confortável', 'Compacta', 'Expandida'],
                onChanged: _alterarDensidade,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppearancePaletteEditor(palette: _palette, onChanged: _alterarCor),
      ],
    );
  }

  Widget _buildSectionCard({
    required ThemeData theme,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      ),
      items: items.map((String item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
    );
  }

  Widget _buildActionBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _possuiAlteracoes
                  ? 'Você está vendo uma prévia. Salve para aplicar definitivamente.'
                  : 'Tudo salvo. Você pode ajustar a paleta a qualquer momento.',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: _restaurarPadrao,
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Restaurar padrão'),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _salvando ? null : _salvar,
            icon: _salvando
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_rounded),
            label: Text(_salvando ? 'Salvando...' : 'Salvar'),
          ),
        ],
      ),
    );
  }

  Widget _buildPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12),
      ),
    );
  }

}

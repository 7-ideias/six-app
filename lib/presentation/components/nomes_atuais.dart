import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../core/services/alteracoes_pessoas.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';

export '../../core/services/alteracoes_pessoas.dart' show CadastroAlterado;

/// Reconsulta apenas a fonte da tela, respeitando filtros e permissões.
/// Uma rota coberta aguarda o retorno em vez de consultar em segundo plano.
mixin NomesAtuais<T extends StatefulWidget> on State<T> {
  late final StreamSubscription<Object?> _alteracoes;
  late final AppLifecycleListener _ciclo;
  bool _oculta = false;
  bool _visivel = false;
  bool _agendado = false;
  bool _executando = false;
  CadastroAlterado? _pendente;
  String? _empresaPendente;
  String? get _empresa =>
      context.read<ColaboradorAutorizacoesProvider?>()?.empresaIdCarregada;

  FutureOr<void> atualizarNomes(CadastroAlterado tipo);

  @override
  void initState() {
    super.initState();
    _alteracoes = AlteracoesPessoas.eventos.listen((evento) {
      if (!mounted) return;
      final empresa = _empresa;
      if (empresa != null && empresa != evento.empresa) return;
      _invalidar(evento.tipo, empresa);
    });
    _ciclo = AppLifecycleListener(
      onHide: () => _oculta = true,
      onResume: () {
        if (!_oculta) return;
        _oculta = false;
        _invalidar(CadastroAlterado.ambos);
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visivel =
        ModalRoute.isCurrentOf(context) != false &&
        TickerMode.valuesOf(context).enabled;
    _agendar();
  }

  void _invalidar(CadastroAlterado tipo, [String? empresa]) {
    if (_empresaPendente != null && _empresaPendente != empresa) {
      _pendente = null;
    }
    if (_pendente == null) _empresaPendente = empresa;
    _pendente =
        _pendente == null || _pendente == tipo ? tipo : CadastroAlterado.ambos;
    _agendar();
  }

  void _agendar() {
    if (!_visivel || _oculta || _executando || _agendado || _pendente == null) {
      return;
    }
    _agendado = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _agendado = false;
      if (!mounted || !_visivel || _oculta) return;
      final tipo = _pendente!;
      _pendente = null;
      final empresa = _empresaPendente;
      _empresaPendente = null;
      if (empresa != null && empresa != _empresa) return;
      _executando = true;
      try {
        await atualizarNomes(tipo);
      } on Exception {
        // O carregador da tela mantém seu tratamento de erro e a última leitura.
      } finally {
        _executando = false;
        if (mounted) _agendar();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _ciclo.dispose();
    unawaited(_alteracoes.cancel());
    super.dispose();
  }
}

/// Diálogos têm rota própria e não acompanham o rebuild da página de origem.
class DetalheComNomesAtuais<D> extends StatefulWidget {
  const DetalheComNomesAtuais({
    super.key,
    required this.inicial,
    required this.reler,
    required this.builder,
  });
  final D inicial;
  final Future<D?> Function(CadastroAlterado) reler;
  final Widget Function(BuildContext, D) builder;

  @override
  State<DetalheComNomesAtuais<D>> createState() => _DetalheState<D>();
}

class _DetalheState<D> extends State<DetalheComNomesAtuais<D>>
    with NomesAtuais<DetalheComNomesAtuais<D>> {
  late D _dados = widget.inicial;

  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    final empresa = _empresa;
    final dados = await widget.reler(tipo);
    if (mounted && dados != null && empresa == _empresa) {
      setState(() => _dados = dados);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _dados);
}

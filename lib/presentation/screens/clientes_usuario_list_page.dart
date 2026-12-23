import '../../providers/empresa_provider.dart';
import '../components/web/pessoas_tabela_web.dart';
import '../../core/services/customer_review_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import '../components/web/six_web_customer_review_dialog.dart';
import 'dart:async';
import '../../core/services/customer_invite.dart';
import '../../core/services/notificacao_service.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/cliente_usuario_model.dart';
import 'package:sixpos/data/services/cliente_usuario/cliente_usuario_api_client.dart';
import 'package:sixpos/presentation/screens/cliente_auto_cadastro_link_section.dart';
import 'package:sixpos/presentation/screens/cliente_usuario_cadastro_web_dialog.dart';

class ClientesUsuarioListPage extends StatefulWidget {
  const ClientesUsuarioListPage({
    super.key,
    this.embedded = false,
    this.onBack,
    this.apiClient,
    this.consulta,
  });

  final ConsultaPessoas? consulta;
  final bool embedded;
  final VoidCallback? onBack;
  final ClienteUsuarioApiClient? apiClient;

  @override
  State<ClientesUsuarioListPage> createState() =>
      _ClientesUsuarioListPageState();
}

class _ClientesUsuarioListPageState extends State<ClientesUsuarioListPage> {
  late final ClienteUsuarioApiClient _api;
  var _table = GlobalKey<PessoasTabelaState>();
  final _empresa = EmpresaProvider();
  late Object? _anterior;
  void _troca() {
    if (identical(_anterior, _empresa.empresa)) return;
    _anterior = _empresa.empresa;
    setState(() => _table = GlobalKey<PessoasTabelaState>());
  }

  Future<void> _reload() async {
    await _table.currentState?.reload();
  }

  late final StreamSubscription<String> _reviewUpdates;
  late final StreamSubscription<Object> _completions;
  @override
  void initState() {
    super.initState();
    _anterior = _empresa.empresa;
    _empresa.addListener(_troca);
    _api = widget.apiClient ?? HttpClienteUsuarioApiClient();
    if (widget.consulta == null) unawaited(ReviewIndex.sync());
    _reviewUpdates = ReviewIndex.changed.stream.listen((company) {
      if (mounted && company == NotificacaoService().inbox?.company) _reload();
    });
    _completions = CustomerCompletions.changes.stream.listen((event) {
      if (mounted && event.company == NotificacaoService().inbox?.company) {
        _reload();
      }
    });
  }

  @override
  void dispose() {
    _empresa.removeListener(_troca);
    _reviewUpdates.cancel();
    _completions.cancel();
    super.dispose();
  }

  void _openForm({ClienteUsuario? cliente}) {
    showClienteUsuarioCadastroWebDialog(
      context,
      cliente: cliente,
      apiClient: _api,
      onSaved: (_) async => _reload(),
    );
  }

  Future<void> _openCreateOptions() async {
    final action = await showCustomerJourney(context);
    if (!mounted) return;
    if (action == 'manual') {
      _openForm();
    } else {
      if (action != null) {
        await _reload();
        await _table.currentState?.openId(action);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ColaboradorAutorizacoesProvider?>();
    final canEdit =
        auth == null || auth.ehAdministrador || auth.podeEditarCliente;
    return PessoasTabelaWeb(
      key: _table,
      consulta: widget.consulta,
      lista: 'clientes',
      embedded: widget.embedded,
      onBack: widget.onBack,
      create: canEdit ? _openCreateOptions : null,
      edit:
          canEdit
              ? (r) => _openForm(cliente: ClienteUsuario.fromJson(r))
              : null,
      review: (r) => showWebCustomerReview(context, ClienteUsuario.fromJson(r)),
    );
  }
}

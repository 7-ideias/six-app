import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/core/utils/codigo_produto.dart';
import 'package:sixpos/l10n/six_i18n.dart';

mixin ValidacaoCodigoProduto<T extends StatefulWidget> on State<T> {
  TextEditingController get campoCodigo;
  ProdutoService get servicoCodigo;
  String get tipoCodigo;
  String? get codigoOriginal;
  void voltarAoCodigo();

  final focoCodigo = FocusNode();
  CodigoProdutoDuplicado? _conflito;
  Future<CodigoProdutoDuplicado?>? _pendente;
  String? _consultado;
  bool consultandoCodigo = false;
  bool _avancando = false;

  @override
  void initState() {
    super.initState();
    focoCodigo.addListener(_aoSair);
  }

  @override
  void dispose() {
    focoCodigo.dispose();
    super.dispose();
  }

  void _aoSair() {
    if (!focoCodigo.hasFocus && !_avancando) verificarCodigo();
  }

  void codigoAlterado(String _) {
    _pendente = null;
    _consultado = null;
    if (_conflito != null || consultandoCodigo) {
      setState(() {
        _conflito = null;
        consultandoCodigo = false;
      });
    }
  }

  String? get erroCodigo {
    final conflito = _conflito;
    if (conflito == null || _consultado != campoCodigo.text.trim()) return null;
    final nome = conflito.nomeProduto;
    return nome == null
        ? context.t('productCode.duplicate')
        : context.t('productCode.duplicateNamed').replaceAll('{nome}', nome);
  }

  Future<bool> verificarCodigo() async {
    final codigo = campoCodigo.text.trim();
    if (codigo.isEmpty || codigo == codigoOriginal?.trim() ||
        CodigoProduto.excedeLimite(codigo)) return true;
    if (_consultado == codigo && _conflito != null) return false;
    if (_consultado != codigo) _pendente = null;
    _consultado = codigo;
    if (_pendente == null) setState(() => consultandoCodigo = true);
    final consulta = _pendente ??= servicoCodigo
        .consultarCodigo(codigo, tipoCodigo)
        .timeout(const Duration(seconds: 4));
    CodigoProdutoDuplicado? resultado;
    try {
      resultado = await consulta;
    } on Exception {
      // Consulta preventiva indisponível. O salvamento revalida no servidor.
      if (mounted && identical(_pendente, consulta)) {
        _pendente = null;
        setState(() => consultandoCodigo = false);
      }
      return mounted && campoCodigo.text.trim() == codigo;
    }
    if (!mounted || !identical(_pendente, consulta) ||
        campoCodigo.text.trim() != codigo) return false;
    setState(() {
      consultandoCodigo = false;
      _conflito = resultado;
    });
    if(resultado?.restaurarId!=null) await oferecerRestauracao(resultado);
    return resultado == null;
  }

  Future<bool> validarAntesDeAvancar() async {
    if (_avancando) return false;
    _avancando = true;
    try {
      final livre = await verificarCodigo();
      if (!livre && mounted && _conflito != null) focoCodigo.requestFocus();
      return livre;
    } finally {
      _avancando = false;
    }
  }

  Future<void> oferecerRestauracao(CodigoProdutoDuplicado? erro) async {
    final id=erro?.restaurarId;
    if(id==null || !mounted)return;
    final ok=await showCatalogDialog<bool>(context:context,builder:(ctx)=>catalogDialog(
        icon: const Icon(Icons.restore_from_trash_outlined),
      title:Text(ctx.t('six.trash')),content:Text(erro?.nomeProduto??ctx.t('productCode.duplicate')),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(ctx.t('six.cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(ctx.t('six.restore'))),
      ]));
    if(ok!=true||!mounted)return;
    try {await servicoCodigo.catalogo('lixeira/$id/restaurar',metodo:'POST');}
    catch(_){if(mounted)await mostrarConflito(context.t('six.retry'));}
  }

  Future<void> corrigirConflito(CodigoProdutoDuplicado conflito) async {
    if (!mounted) return;
    _pendente = null;
    _consultado = campoCodigo.text.trim();
    consultandoCodigo = false;
    _conflito = conflito;
    await mostrarConflito(erroCodigo!);
    if (!mounted) return;
    setState(voltarAoCodigo);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      focoCodigo.requestFocus();
      campoCodigo.selection = TextSelection(
        baseOffset: 0,
        extentOffset: campoCodigo.text.length,
      );
      final alvo = focoCodigo.context;
      if (alvo != null) Scrollable.ensureVisible(alvo, alignment: 0.35);
    });
  }

  Future<void> mostrarConflito(String mensagem);
}

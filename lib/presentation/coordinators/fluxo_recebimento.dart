import 'package:sixpos/data/models/recebimento_forma_input.dart';
import 'package:sixpos/core/utils/print_receipt.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import 'package:sixpos/core/services/lote_vendas_service.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/di/caixa_module.dart';
import 'package:sixpos/core/services/controle_recebimento.dart';
import 'package:sixpos/core/services/perfil_negocio_service.dart';
import 'package:sixpos/core/services/visual_asset_sync_service.dart';
import 'package:sixpos/core/services/pdf_file_share_service.dart';
import 'package:sixpos/core/utils/pdf_download.dart';
import 'package:sixpos/data/models/atendimento_tecnico_models.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';

typedef MostrarAviso =
    Future<String?> Function(
      BuildContext context,
      String imagem,
      String titulo,
      String texto,
      List<String> acoes,
    );

class RevisarRecebimento implements Exception {
  const RevisarRecebimento({this.fechar = false, this.saldo});
  final bool fechar;
  final double? saldo;
}

class FluxoRecebimento {
  FluxoRecebimento(
    this.context,
    this.mostrar,
    this.abrir,
    this.suporte, {
    this.consultar,
  }) {
    ControleRecebimento.iniciar();
    origem = escopo;
  }
  final BuildContext context;
  final MostrarAviso mostrar;
  final Future<void> Function(BuildContext) abrir, suporte;
  final Future<String?> Function()? consultar;
  late final String origem;
  String? sessao;
  double? revisado;
  String? _referenciaRevisada;
  ColaboradorAutorizacoesProvider? get acesso =>
      context.read<ColaboradorAutorizacoesProvider?>();
  String get escopo => jsonEncode([
    acesso?.empresaIdCarregada,
    acesso?.idUnicoDoUsuarioCarregado,
  ]);
  bool get ativo => context.mounted && origem == escopo;
  String t(String k) => context.t('receiptFlow.$k');
  String valor(num v) =>
      context.read<LocaleSettingsProvider>().formatCurrency(v);
  String resumoFormas(List<RecebimentoFormaInput> formas, double troco) {
    final dinheiro = formas.where((f) => f.codigo == 'tipo1')
        .fold<int>(0, (s, f) => s + (f.valor * 100).round());
    return [
      for (final f in formas) '${f.descricao} · ${valor(f.valor)}',
      if (troco > 0 && dinheiro > 0) ...[
        '${t("tendered")} · ${valor((dinheiro + (troco * 100).round()) / 100)}',
        '${t("returned")} · ${valor(troco)}',
      ],
    ].join('\n');
  }

  Future<String?> aviso(
    String tipo,
    String titulo,
    String mensagem,
    List<String> botoes,
  ) async {
    if (!ativo) return null;
    final acao = await mostrar(context, tipo, titulo, mensagem, botoes);
    if (ativo && acao == 'help') await suporte(context);
    return acao;
  }

  Future<String?> _buscar(bool atualizar) async {
    final loader =
        consultar ??
        () async =>
            (await CaixaModule.caixaService.buscarSessaoAtual())?.idSessaoCaixa;
    return ControleRecebimento.sessoes.buscar(
      origem,
      loader,
      confirmar:
          atualizar ||
          acesso?.empresaIdCarregada == null ||
          acesso?.idUnicoDoUsuarioCarregado == null,
    );
  }

  Future<bool> preparar({bool confirmar = false}) async {
    try {
      var atual = await _buscar(confirmar);
      while (ativo && atual == null) {
        final permitido = acesso?.podeReceberVendaPdv == true;
        final acao = await aviso(
          permitido ? 'closed' : 'denied',
          t('closed'),
          t(permitido ? 'openInfo' : 'denied'),
          ['cancel', permitido ? 'open' : 'check'],
        );
        if (!ativo || acao == null || acao == 'cancel') return false;
        if (acao == 'open') {
          await abrir(context);
          ControleRecebimento.invalidar();
          if (!ativo) return false;
        }
        atual = await _buscar(true);
        if (acao == 'open' && atual == null) return false;
        if (ativo && atual != null)
          unawaited(context.read<WorkspaceHomeProvider?>()?.refreshCash());
      }
      if (!ativo || atual == null) return false;
      final mudou = sessao != null && sessao != atual;
      sessao = atual;
      if (mudou) {
        await aviso('changed', t('changed'), t('review'), ['done']);
        return false;
      }
      return true;
    } catch (_) {
      if (ativo) await aviso('closed', t('unavailable'), '', ['done']);
      return false;
    }
  }

  Future<void> executar({
    required String referencia,
    required double saldo,
    required Future<double?> Function() saldoAtual,
    required Future<void> Function(String) enviar,
  }) async {
    if (!ativo) throw const RevisarRecebimento(fechar: true);
    if (!await preparar(confirmar: true)) throw const RevisarRecebimento();
    try {
      if (_referenciaRevisada != referencia) revisado = null;
      _referenciaRevisada = referencia;
      saldo = revisado ?? saldo;
      final atual = await saldoAtual();
      if (!ativo) throw const RevisarRecebimento(fechar: true);
      if (atual == null) throw const FalhaFinanceira('CONSULTA');
      if ((atual * 100).round() != (saldo * 100).round()) {
        await aviso(
          atual <= 0 ? 'paid' : 'balance',
          t(atual <= 0 ? 'paid' : 'balance'),
          '${t("previous")} · ${valor(saldo)}\n${t("remaining")} · ${valor(atual)}',
          ['done'],
        );
        revisado = atual;
        throw RevisarRecebimento(fechar: atual <= 0, saldo: atual);
      }
      await ControleRecebimento.executar(
        referencia: referencia,
        sessao: sessao!,
        saldo: saldo,
        enviar: () => enviar(sessao!),
      );
    } on RevisarRecebimento {
      rethrow;
    } catch (e) {
      if (!ativo) throw const RevisarRecebimento(fechar: true);
      final falha =
          e is FalhaFinanceira ? e : const FalhaFinanceira('CONSULTA');
      if (falha.codigo == 'CAIXA_FECHADO') {
        ControleRecebimento.invalidar();
        await preparar(confirmar: true);
        throw const RevisarRecebimento();
      }
      final tipo = switch (falha.codigo) {
        'SALDO_ALTERADO' => 'balance',
        'VERIFICANDO' => 'uncertain',
        'CONFIRMADO' => 'paid',
        'REJEITADO' => 'refused',
        'CONSULTA' => 'unavailable',
        _ => 'error',
      };
      await aviso(
        tipo,
        t(tipo),
        falha.protocolo == null
            ? ''
            : '${t("protocol")} · SX-${falha.protocolo}',
        [if (tipo == 'uncertain' || tipo == 'error') 'help', 'done'],
      );
      throw RevisarRecebimento(
        fechar: const {'balance', 'uncertain', 'paid'}.contains(tipo),
      );
    }
  }

  Future<void> documento(
    Future<AtendimentoTecnicoPdfResponseModel> Function() gerar,
  ) async {
    final acao = await aviso('success', t('view'), '', [
      'view',
      'share',
      'printReceipt',
      'done',
    ]);
    if (!ativo || acao == null || acao == 'done') return;
    try {
      final doc = await gerar();
      if (!ativo) return;
      if (acao == 'printReceipt') {
        await printReceipt(base64Decode(doc.base64));
        return;
      }
      if (acao == 'view' &&
          iniciarDownloadPdf(
            bytes: base64Decode(doc.base64),
            nomeArquivo: doc.fileName,
            mimeType: doc.mimeType,
          ))
        return;
      final box = context.findRenderObject() as RenderBox?;
      await const PdfFileShareService().sharePdfResponse(
        doc,
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (ativo) await aviso('error', t('receiptError'), '', ['done']);
    }
  }

  Future<bool> sucesso(
    String cliente,
    double pago,
    double saldo,
    String forma,
    Future<AtendimentoTecnicoPdfResponseModel> Function() pdf, {
    bool entregar = false,
    LoteVendas? lote,
  }) async {
    if (!ativo) return false;
    unawaited(context.read<WorkspaceHomeProvider?>()?.reload());
    final resumo = [
      cliente,
      forma,
      '${t("amount")} · ${valor(pago)}',
      '${t("remaining")} · ${valor(saldo)}',
      if (entregar) t('ready'),
    ].where((x) => x.trim().isNotEmpty).join('\n');
    while (ativo) {
      final acao =
          await aviso(entregar ? 'ready' : 'success', t('success'), resumo, [
            'share',
            'view',
            'printReceipt',
            if (lote?.protocolo != null && lote!.agrupado) 'individual',
            'done',
            if (entregar) 'deliver',
          ]);
      if (!ativo ||
          !{'individual', 'share', 'view', 'printReceipt'}.contains(acao))
        return acao == 'deliver';
      try {
        if (acao == 'individual' && lote != null) {
          final partes = lote.distribuir((pago * 100).round());
          final v = await showDialog<String>(
            context: context,
            builder:
                (c) => SimpleDialog(
                  title: Text(t('individual')),
                  children: [
                    for (final item in lote.itens)
                      if (partes[item.idRecebimento]! > 0)
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(c, item.idRecebimento),
                          child: Text(
                            '${lote.rotulo(item)} · ${valor(partes[item.idRecebimento]! / 100)}',
                          ),
                        ),
                  ],
                ),
          );
          if (v != null && ativo)
            await documento(
              () => LoteVendasService.comprovante(lote.protocolo!, venda: v),
            );
          continue;
        }
        final arquivo = await pdf();
        if (ativo && acao == 'printReceipt') {
          await printReceipt(base64Decode(arquivo.base64));
          continue;
        }
        if (!ativo) return false;
        if (acao == 'view' &&
            iniciarDownloadPdf(
              bytes: base64Decode(arquivo.base64),
              nomeArquivo: arquivo.fileName,
              mimeType: arquivo.mimeType,
            ))
          continue;
        final box = context.findRenderObject() as RenderBox?;
        await const PdfFileShareService().sharePdfResponse(
          arquivo,
          sharePositionOrigin:
              box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        );
      } catch (_) {
        if (ativo) await aviso('success', t('receiptError'), '', ['done']);
      }
    }
    return false;
  }
}

class ArteRecebimento extends StatefulWidget {
  const ArteRecebimento(this.tipo, {super.key});
  final String tipo;
  @override
  State<ArteRecebimento> createState() => _ArteState();
}

class _ArteState extends State<ArteRecebimento> {
  StreamSubscription<void>? sub;
  String? url, empresa;
  int geracao = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id =
        context.watch<ColaboradorAutorizacoesProvider?>()?.empresaIdCarregada;
    if (id == empresa) return;
    empresa = id;
    url = null;
    geracao++;
    if (id == null) return;
    sub ??= VisualAssetSyncService.instance.changes.listen((_) => carregar());
    unawaited(VisualAssetSyncService.instance.initialize());
    carregar();
  }

  Future<void> carregar() async {
    final versao = ++geracao;
    if (empresa == null) return;
    try {
      final mapa = await PerfilNegocioService().imagensFrenteCaixa(empresa!);
      if (mounted && versao == geracao)
        setState(() => url = mapa['FLOW_${widget.tipo.toUpperCase()}']);
    } catch (_) {
      /* O ícone local mantém a ação disponível sem a ilustração. */
    }
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icone = Icon(
      switch (widget.tipo) {
        'success' || 'paid' || 'ready' => Icons.check_circle_outline,
        'denied' => Icons.lock_outline,
        'uncertain' => Icons.hourglass_top,
        _ => Icons.point_of_sale,
      },
      size: 54,
      color: Theme.of(context).colorScheme.primary,
    );
    return TweenAnimationBuilder<double>(
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
      tween: Tween(begin: .88, end: 1),
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: SizedBox(
        height: 88,
        width: 132,
        child:
            url == null
                ? icone
                : Image.network(
                  url!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => icone,
                ),
      ),
    );
  }
}

# CIDA — evidências de jornadas e compatibilidade no Flutter

Branch feature/20261230-evolucao-cida. Os procedimentos são empacotados no sixBack
e retornados pelo contrato existente. O chat permanece sem alteração de layout,
rotas, botões, permissões ou envio automático de comandos. Fontes internas ficam
traduzidas pelo mapeador já existente, incluindo variantes de locale.

## Etapa 4

- CASH_REVERSE: operacoes_caixa_web_page.dart / operacoes_caixa_mobile_screen.dart; FinanceiroPermissaoService.podeEstornarRecebimentos; escopo de estornos.
- SALE_CANCEL_PENDING: vendas_a_receber_web_widget.dart / vendas_nao_liquidadas_mobile_screen.dart; InformacoesBasicasParaMontarCaixaController.cancelarVendaNaoLiquidada; alcance recebimentos.
- SALE_LOSS: vendas_a_receber_web_widget.dart / vendas_nao_liquidadas_mobile_screen.dart; InformacoesBasicasParaMontarCaixaController; podeGerenciarPerdas.
- SALE_RETURN: devolucoes_produtos_web_page.dart / devolucoes_produtos_mobile_screen.dart; DevolucaoProdutoPermissaoService.podeFazerDevolucao.
- SERVICE_ASSIGN: atendimentos_tecnicos_lista_web_page.dart / atendimentos_tecnicos_mobile_screen.dart; AtendimentoTecnicoController PATCH responsavel; ATRIBUIR.
- SERVICE_CANCEL: AtendimentoTecnicoController pode-cancelar/cancelar; CANCELAR + consultar registro; lista de assistência Web/Mobile.
- SERVICE_RESTORE: AtendimentoTecnicoController GET canceladas/POST restaurar; RESTAURAR + consultar registro; lista assistência.
- SERVICE_PDF: AtendimentoTecnicoController GET /pdf, consultar registro; _compartilharPdfAtendimento mobile e lista web.
- STOCK_HISTORY: estoque_dashboard_web_page.dart / estoque_mobile_screen.dart; EstoquePermissaoService.podeAcessar.
- STOCK_ADJUST: stock_movement_web_dialog.dart / stock_movement_mobile_sheet.dart; ProdutoController movimentação; EstoquePermissaoService.
- SALE_LOSS_RECOVER: vendas_a_receber_web_widget.dart / vendas_nao_liquidadas_mobile_screen.dart; InformacoesBasicasParaMontarCaixaController perda exige PERDAS + RECEBER.
- SALE_REVIEW_PENDING: vendas_a_receber_web_widget.dart / vendas_nao_liquidadas_mobile_screen.dart; InformacoesBasicasParaMontarCaixaController.salvarItens.


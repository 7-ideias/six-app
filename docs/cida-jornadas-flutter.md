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

## Etapa 5

- CATEGORY_CREATE: categorias_produtos_servicos_web_page.dart / mobile_screen.dart; CategoriaProdutoServicoService CATEGORIA_CRIAR.
- PRODUCT_VARIANTS: produto_cadastrar_mobile_screen.dart _variacoes; sub_painel_cadastro_produto_web.dart; catálogo PRODUTO.
- PRODUCT_KIT: produto_cadastrar_mobile_screen.dart _estruturaProduto / sub_painel_cadastro_produto_web.dart; JornadaCatalogoController componentes/kits.
- PRODUCT_TRASH: gestao_catalogo_six.dart; JornadaCatalogoController /lixeira PRODUTO_RESTAURAR.
- PURCHASE_CREATE: compras_web_page.dart / compras_mobile_screen.dart; CompraPermissaoService.criar.
- PURCHASE_CONFIRM: compras_web_editor.dart / compras_mobile_screen.dart; CompraPermissaoService.confirmar.
- PURCHASE_RECEIVE: compras_web_editor.dart / compras_mobile_screen.dart; CompraPermissaoService.receber.
- RESERVATION_VIEW: web_navigation_registry operationsReservations; today_reservations_mobile.dart; CatalogoController reserva; acesso UI venda.
- FINANCE_RECURRING: agenda_financeira_lancamento_mobile_create_screen.dart / sub_painel_lancamento_agenda_financeira_web.dart; AgendaFinanceiraController + EspacoFinanceiroService.
- FINANCE_CARDS: cartoes_credito_web.dart / mobile_screen.dart; CartaoCreditoController + EspacoFinanceiroService.
- FINANCE_INVOICE: faturas_cartao_web.dart / faturas_cartao_mobile_screen.dart; FaturaCartaoController pagar + EspacoFinanceiroService.
- CUSTOMER_EDIT: clientes_usuario_list_page.dart / clientes_usuario_mobile_screen.dart; ClienteDoUsuarioService atualizar podeCadastrarCliente.
- CATALOG_PUBLISH: catalogo_publico_personalizacao_web.dart / catalogo_virtual_mobile_screen.dart; CatalogoController configuracao; guia conservador PRODUTO.
- PURCHASE_VIEW: compras_web_page.dart / compras_mobile_screen.dart; CompraPermissaoService.consultar.
- CATEGORY_EDIT: categorias_produtos_servicos_web_page.dart / mobile_screen.dart; CategoriaProdutoServicoService CATEGORIA_EDITAR.
- RESERVATION_CONVERT: catalogo_reservas_web.dart / today_reservations_mobile.dart; CatalogoController converter-em-venda; UI venda.

## Etapa 6

- SETTINGS_COMPANY: configuracoes_six_web_page.dart / empresa_configuracao_mobile.dart; DadosDaEmpresaController vinculo; guia conservador ADMIN.
- SETTINGS_REGION: regionalizacao_configuracao_content.dart / regionalizacao_mobile_screen.dart; ConfiguracaoRegionalizacaoService validar vínculo e fuso.
- SETTINGS_PAYMENT: formas_recebimento_configuracao_content.dart / mobile_screen.dart; TipoRecebimentoPermissaoService.podeEditar.
- SETTINGS_OS: regras_assistencia_web.dart / regras_assistencia_mobile.dart; RegrasAssistenciaController ADMIN.
- SETTINGS_NOTIFICATIONS: notificacoes_mobile_screen.dart / área de notificações web; NotificacaoEventoController; vinculo.
- DOCUMENT_MODEL: documentos_personalizados_web_content.dart / documento_editor_web_page.dart; gestao_mobile_screen maturity comingSoon; DocumentoModeloController.
- LABEL_PRINT: pagina_principal_web.dart _abrirEtiquetasDoCatalogo / etiqueta_impressao_web_page.dart; EtiquetaController validarAcesso.
- PRODUCT_REPORT: produto_lista_sub_painel_web.dart Imprimir PDF; ProdutoController /relatorio/listagem/pdf; guia conservador PRODUTO.
- SETTINGS_PREFERENCES: configuracoes_six_web_page.dart Preferências do usuário / preferencias_mobile_screen.dart; preferências do usuário autenticado.

## Etapa 7

- ACCOUNT_PASSWORD: esqueceu_senha_web.dart / mobile.dart; verificar_codigo_recuperacao_*; EsqueceuSenhaController.
- ACCOUNT_SWITCH: meus_comercios_web.dart / meus_comercios_mobile.dart; UsuarioEmpresaVinculoController; vínculo ativo.
- ACCOUNT_ONBOARDING: onboarding_inicial_web_page.dart / mobile_screen.dart; OnboardingInicialService podeConfigurarEmpresa.
- ACCOUNT_PROFILE: meu_perfil_web_screen.dart / mobile_screen.dart; DadosUnicosDoUsuarioController.
- ACCOUNT_PLAN: subscription_web_page.dart / mobile_screen.dart; SubscriptionBillingService canManage / podeConsultarPlanoEConsumo.
- SUPPORT_HUMAN: help_center.dart / chat_suporte_web_page.dart / mobile_screen.dart; ValidadorAcessoEmpresaDoUsuario.podeIniciarChatSuporte.
- SUPPORT_HISTORY: help_center.dart helpRecent / chat_suporte_web_page.dart / mobile_screen.dart; ChatSuporteService validarAcessoConversa.
- SUPER_PANEL: super_panel_web_page.dart / mobile_screen.dart; AdminPortalController; SuperUsuarioTokenService.possuiRoleSuper.
- ACCOUNT_LOGIN: login_page_web.dart / login_mobile.dart; LoginController / WebAuthController / MobileAuthController.
- SUPER_USERS: usuarios_sixo_web_page.dart / usuarios_sixo_mobile_screen.dart; AdminPortalController usuarios-sixo SUPER_USER.

## Auditoria

- 99 identificadores, 297 seções (PT/EN/ES), 13 famílias de fontes por idioma.
- A Central de Ajuda é a mesma. Teste de localização cobre os cinco locales do app
  (pt, pt-BR, en, en-US e es) e os caminhos das três bases.
- Modelos PDF e etiquetas foram verificados na Web; edição mobile de modelos é
  sinalizada em preparação. Relatórios gerais estão em rotas reservadas.
- Não foram reproduzidos fluxos em aparelhos físicos nem verificados todos os
  estados de todos os widgets. O inventário integral de arquivos e limites por
  jornada está no sixBack: docs/cida-auditoria-final.md.

# Revisão dos painéis sobrepostos do Six Web

Base analisada: `740bbbc4ff6f0477918ee29d786ff106dad8f905` (1.377.0). Inspeção estática. A captura fornecida cobre Vendas a receber no modo escuro. Aparência final, posição em pixels e navegação com teclado nas demais telas exigem validação no navegador.

## Fluxos prioritários

| Fluxo | Fundo | Fechamento e cores |
|---|---|---|
| Vendas a receber no PDV | showDialog sem filtro no ponto de abertura | O X divide a área flexível com Atualizar. O overlay de processamento também usa cores literais. |
| Produto e serviço, criação e edição | Barreira com opacidade por tema, sem blur | O X está no Wrap de favorito e catálogo. O tema local atribui tokens.info tanto à primária quanto à secundária. |
| Nova entrada e nova saída do estoque | Mesmo diálogo simples nas duas operações | X após título expandido, com tooltip e bloqueio ao enviar. Validar as duas operações com a paleta alterada. |
| Novo cliente e edição | Barreira por tema, sem blur | Formulário em etapas com Cancelar/Voltar no rodapé. Prever X persistente e preservar o retorno de etapa. O tema local iguala primária e secundária a tokens.info. |
| Novo fornecedor e consultar/editar fornecedor | Diálogo no desktop e folha modal no layout estreito | O editor tem X no fim da linha após título expandido. Validar as duas apresentações, incluindo permissões de fornecedores, que abrem separadamente. |
| Novo colaborador | Blur 12 explícito na entrada pela lista | O X está no cabeçalho compartilhado. Edição, alteração de acesso e entradas por orçamento/ordem de serviço seguem caminhos próprios. |
| Nova meta, editar meta e escolher participante | Aberturas com barreira colorida, sem filtro no ponto de abertura | O formulário e o seletor têm cabeçalhos próprios com X. Conferir também o seletor aberto de dentro do formulário. |

## Regra proposta para a skill de UI web

Quando um painel bloqueia a página anterior, aplicar uma única camada de fundo esmaecido com blur de referência 12 (faixa 10–14). Manter nítido o painel ativo. Reservar a extremidade superior direita do painel para o fechamento, inclusive em largura compacta, rolagem e títulos longos. As ações como Atualizar podem mudar de linha. O X continua acessível por teclado, com rótulo localizado, e respeita o bloqueio do fluxo durante processamento. Confirmar que Esc, X e clique externo respeitam as regras de descarte e de fechamento do fluxo. Cards comuns e menus ancorados conservam seu comportamento. Um painel aberto sobre outro precisa manter legível a camada ativa.

Os acentos vêm das preferências da empresa com contraste legível em claro e escuro. A primária identifica a ação principal, a secundária ações auxiliares, destaque identifica seleção ou ênfase, e alerta sinaliza atenção quando pertinente. Preservar semântica de falha, sucesso e valores financeiros, superfícies neutras e foco visível. Não exigir as quatro cores em cada painel. Registrar a regra na skill geral de UI Web e referenciar a de cores e a de diálogos de impacto.

## Verificação técnica

O SixThemeResolver já transporta primária, secundária, destaque e alerta para primary, secondary, tertiary e error, com ajuste de contraste. WebThemeTokens também define cores semânticas próprias. Produto e cliente sobrescrevem o esquema herdado. Conferir consumidores antes de alterar tokens globais. O SixWebDashboardHeader, em largura ampla, combina Expanded para o título e Flexible para as ações, com X dentro de um Wrap. No modo compacto o grupo inteiro vai para outra linha. Conferir as instâncias com onBack, incluindo as usadas em navegação normal.

Comparar no navegador tema claro e escuro, quatro cores de empresa visivelmente distintas, desktop largo e largura compacta, foco, rolagem e painel aninhado. Os pontos abaixo são superfícies de verificação: uma chamada direta pode conter um filtro próprio ou delegar a outro widget. Os números apontam para a revisão analisada.

## Entradas de diálogo, seletores e sobreposições

- [lib_sub_painel_cadastro_colaborador](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/lib_sub_painel_cadastro_colaborador.dart#L23) · linhas 23, 424, 438, 954, 980
- [mock_cadastros_store](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/mock_cadastros_store.dart#L273) · linhas 273, 349
- [pagina_principal_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/pagina_principal_web.dart#L778) · linhas 778, 1071, 1074, 1235, 1487, 1521, 1541, 1560, 1602, 1906, 2186, 2546, 2710, 2896, 3167
- [agenda_centro_custo_field](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/agenda_centro_custo_field.dart#L88) · linhas 88, 108
- [agenda_recorrencia_confirmacao](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/agenda_recorrencia_confirmacao.dart#L156) · linhas 156, 171
- [agenda_recorrencia_web_fields](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/agenda_recorrencia_web_fields.dart#L194) · linhas 194
- [ai_assistant_feedback_actions](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/ai_assistant/ai_assistant_feedback_actions.dart#L92) · linhas 92, 251
- [ai_assistant_host](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/ai_assistant/ai_assistant_host.dart#L77) · linhas 77
- [competencia_mes_ano_picker](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/competencia_mes_ano_picker.dart#L129) · linhas 129, 143
- [six_top_notice](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/six_top_notice.dart#L22) · linhas 22
- [unidade_editor](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/unidade_editor.dart#L13) · linhas 13
- [agenda_centro_custo_web_field](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/agenda_centro_custo_web_field.dart#L278) · linhas 278
- [agenda_filtros_avancados_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/agenda_filtros_avancados_web.dart#L31) · linhas 31
- [agenda_imposto_renda_web_fields](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/agenda_imposto_renda_web_fields.dart#L47) · linhas 47
- [compra_cartao_web_editor](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/compra_cartao_web_editor.dart#L193) · linhas 193, 411, 484
- [conta_financeira_web_field](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/conta_financeira_web_field.dart#L39) · linhas 39, 139, 167
- [destinos_recebimento_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/destinos_recebimento_web.dart#L27) · linhas 27, 189
- [financeiro_configuracao_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/financeiro_configuracao_web_dialog.dart#L7) · linhas 7, 11
- [instituicao_open_finance_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/instituicao_open_finance_web_dialog.dart#L19) · linhas 19
- [pagar_fatura_cartao_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/pagar_fatura_cartao_web.dart#L75) · linhas 75
- [performance_home_web_dashboard](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/performance_home_web_dashboard.dart#L277) · linhas 277
- [six_web_agenda_email_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_agenda_email_dialog.dart#L8) · linhas 8, 12
- [six_web_animated_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_animated_dialog.dart#L5) · linhas 5, 19
- [six_web_atendimento_date_filter_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_atendimento_date_filter_dialog.dart#L30) · linhas 30
- [six_web_atendimento_details_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_atendimento_details_dialog.dart#L39) · linhas 39
- [six_web_cash_movement_cancel_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_cash_movement_cancel_dialog.dart#L19) · linhas 19
- [six_web_cash_session_close_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_cash_session_close_dialog.dart#L17) · linhas 17
- [six_web_catalog_unpublish_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_catalog_unpublish_dialog.dart#L17) · linhas 17
- [six_web_centro_custo_rename_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_centro_custo_rename_dialog.dart#L17) · linhas 17
- [six_web_chat_support_close_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_chat_support_close_dialog.dart#L16) · linhas 16
- [six_web_customer_identification_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_customer_identification_dialog.dart#L33) · linhas 33, 168
- [six_web_delete_visual_asset_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_delete_visual_asset_dialog.dart#L13) · linhas 13
- [six_web_financial_launch_delete_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_financial_launch_delete_dialog.dart#L21) · linhas 21
- [six_web_label_pdf_generate_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_label_pdf_generate_dialog.dart#L19) · linhas 19
- [six_web_logout_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_logout_dialog.dart#L15) · linhas 15
- [six_web_operational_launch_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_operational_launch_dialog.dart#L43) · linhas 43
- [six_web_operational_procedure_execution_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_operational_procedure_execution_dialog.dart#L35) · linhas 35
- [six_web_password_reset_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_password_reset_dialog.dart#L13) · linhas 13
- [six_web_pdv_clear_sale_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_pdv_clear_sale_dialog.dart#L20) · linhas 20
- [six_web_pdv_quantity_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_pdv_quantity_dialog.dart#L18) · linhas 18
- [six_web_recebimento_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_recebimento_dialog.dart#L135) · linhas 135, 1532
- [six_web_settings_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_settings_dialog.dart#L16) · linhas 16
- [web_language_switcher](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web_root/web_language_switcher.dart#L60) · linhas 60
- [web_operational_procedure_presenter](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/presenters/web_operational_procedure_presenter.dart#L24) · linhas 24
- [admin_planos_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/admin_planos_web_page.dart#L76) · linhas 76, 102
- [admin_visual_assets_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/admin_visual_assets_web_page.dart#L156) · linhas 156, 198, 230, 2311, 2318, 2606, 2633, 2817, 2824
- [agenda_financeira_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/agenda_financeira_web.dart#L85) · linhas 85, 150, 459, 993, 1016, 1304, 1440, 2353
- [atendimento_tecnico_editar_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/atendimento_tecnico_editar_dialog.dart#L32) · linhas 32, 391, 431, 721, 839
- [atendimentos_tecnicos_lista_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/atendimentos_tecnicos_lista_web_page.dart#L266) · linhas 266, 1054, 1126, 1186, 1306, 1370
- [atendimentos_tecnicos_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/atendimentos_tecnicos_web_page.dart#L250) · linhas 250, 298, 311
- [billing_access_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/billing_access_web_page.dart#L22) · linhas 22
- [cartoes_credito_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/cartoes_credito_web.dart#L99) · linhas 99
- [catalogo_publico_personalizacao_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/catalogo_publico_personalizacao_web.dart#L37) · linhas 37, 129
- [catalogo_reservas_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/catalogo_reservas_web.dart#L160) · linhas 160, 234, 371, 402
- [categorias_produtos_servicos_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/categorias_produtos_servicos_web_page.dart#L139) · linhas 139, 183, 263
- [chat_suporte_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/chat_suporte_web_page.dart#L1170) · linhas 1170
- [cliente_auto_cadastro_link_section](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/cliente_auto_cadastro_link_section.dart#L17) · linhas 17
- [cliente_usuario_cadastro_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/cliente_usuario_cadastro_web_dialog.dart#L15) · linhas 15, 26
- [clientes_usuario_list_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/clientes_usuario_list_page.dart#L146) · linhas 146, 633
- [colaboradores_usuario_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/colaboradores_usuario_web_page.dart#L163) · linhas 163, 212, 276, 1022
- [compras_web_editor](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/compras/compras_web_editor.dart#L1890) · linhas 1890, 2010, 2060, 2234, 2361, 2549, 2705, 2894, 3028
- [compras_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/compras/compras_web_page.dart#L158) · linhas 158, 572, 578
- [configuracao_secao_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/configuracao_secao_web_page.dart#L49) · linhas 49
- [configuracoes_espaco_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/configuracoes_espaco_web.dart#L117) · linhas 117, 213
- [configuracoes_six_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/configuracoes_six_web_page.dart#L40) · linhas 40, 296, 886
- [consulta_vendas_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/consulta_vendas_web_page.dart#L44) · linhas 44, 86, 361, 700, 710
- [desempenho_colaborador_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/desempenho_colaborador_page.dart#L479) · linhas 479, 497, 534, 945
- [desempenho_colaborador_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/desempenho_colaborador_web_page.dart#L654) · linhas 654, 712, 1095
- [documentos_personalizados_web_content](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/documentos_personalizados_web_content.dart#L644) · linhas 644, 814
- [estoque_dashboard_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/estoque_dashboard_web_page.dart#L64) · linhas 64
- [etiqueta_impressao_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/etiqueta_impressao_web_page.dart#L660) · linhas 660
- [etiquetas_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/etiquetas_web_page.dart#L528) · linhas 528, 555, 616
- [faturas_cartao_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/faturas_cartao_web.dart#L52) · linhas 52, 87, 156
- [formas_recebimento_configuracao_content](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/formas_recebimento_configuracao_content.dart#L95) · linhas 95, 134
- [fornecedores_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/fornecedores_web_page.dart#L144) · linhas 144, 153, 179, 187
- [gastos_categorias_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/gastos_categorias_web.dart#L30) · linhas 30, 71
- [meu_perfil_web_screen](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/meu_perfil_web_screen.dart#L21) · linhas 21, 25
- [operacoes_caixa_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/operacoes_caixa_web_page.dart#L2295) · linhas 2295, 2616, 3081
- [operational_procedure_execution_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/operational_procedure_execution_web_dialog.dart#L7) · linhas 7
- [operational_procedures_web_content](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/operational_procedures_web_content.dart#L172) · linhas 172
- [ordem_servico_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/ordem_servico_web.dart#L399) · linhas 399, 427, 444, 480
- [pdv_page_web_orcamento](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/pdv_page_web_orcamento.dart#L284) · linhas 284, 307, 1340
- [pdv_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/pdv_web.dart#L60) · linhas 60, 153, 259, 477
- [perfil_negocio_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/perfil_negocio_web_dialog.dart#L9) · linhas 9, 10, 247
- [produto_lista_sub_painel_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/produto_lista_sub_painel_web.dart#L94) · linhas 94, 108
- [recebimento_pagamento_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/recebimento_pagamento_web.dart#L26) · linhas 26, 47, 797, 828
- [recebiveis_vendas_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/recebiveis_vendas_web.dart#L96) · linhas 96, 124
- [stock_movement_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/stock_movement_web_dialog.dart#L11) · linhas 11, 16
- [storage_plans_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/storage_plans_web_page.dart#L13) · linhas 13, 50
- [storage_usage_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/storage_usage_web_page.dart#L20) · linhas 20
- [subscription_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/subscription_web_page.dart#L20) · linhas 20, 21
- [usuario_sixo_detalhe_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/usuario_sixo_detalhe_web_page.dart#L86) · linhas 86, 116, 145
- [usuario_sixo_onboarding_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/usuario_sixo_onboarding_web_dialog.dart#L8) · linhas 8, 14
- [vendas_a_receber_web_widget](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/vendas_a_receber_web_widget.dart#L149) · linhas 149, 275
- [workspace_home_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/workspace_home_web.dart#L315) · linhas 315
- [sub_painel_cadastro_cliente](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/sub_painel_cadastro_cliente.dart#L108) · linhas 108, 393, 410, 746, 1075
- [sub_painel_cadastro_colaborador](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/sub_painel_cadastro_colaborador.dart#L18) · linhas 18
- [sub_painel_cadastro_produto_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/sub_painel_cadastro_produto_web.dart#L140) · linhas 140, 1089, 1120, 2769
- [sub_painel_configuracoes](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/sub_painel_configuracoes.dart#L21) · linhas 21, 38, 103
- [sub_painel_lancamento_agenda_financeira_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/sub_painel_lancamento_agenda_financeira_web.dart#L137) · linhas 137, 1054, 1228, 1935

## Consumidores do cabeçalho de dashboard

- [web_dashboard_widgets](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web_dashboard_widgets.dart#L7) · linhas 7
- [admin_push_campaigns_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/admin_push_campaigns_web_page.dart#L229) · linhas 229
- [cartoes_credito_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/cartoes_credito_web.dart#L175) · linhas 175
- [categorias_produtos_servicos_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/categorias_produtos_servicos_web_page.dart#L309) · linhas 309
- [chat_suporte_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/chat_suporte_web_page.dart#L104) · linhas 104
- [colaborador_convite_web_body](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/colaborador_convite_web_body.dart#L377) · linhas 377
- [configuracoes_espaco_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/configuracoes_espaco_web.dart#L268) · linhas 268
- [documento_editor_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/documento_editor_web_page.dart#L73) · linhas 73
- [etiqueta_editor_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/etiqueta_editor_web_page.dart#L159) · linhas 159
- [etiqueta_impressao_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/etiqueta_impressao_web_page.dart#L113) · linhas 113
- [faturas_cartao_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/faturas_cartao_web.dart#L134) · linhas 134
- [gastos_categorias_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/gastos_categorias_web.dart#L43) · linhas 43
- [operational_procedures_web_content](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/operational_procedures_web_content.dart#L102) · linhas 102
- [servico_dashboard_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/servico_dashboard_web_page.dart#L78) · linhas 78
- [storage_plans_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/storage_plans_web_page.dart#L74) · linhas 74
- [storage_usage_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/storage_usage_web_page.dart#L218) · linhas 218
- [super_panel_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/super_panel_web_page.dart#L63) · linhas 63
- [usuario_sixo_detalhe_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/usuario_sixo_detalhe_web_page.dart#L221) · linhas 221
- [vendas_a_receber_web_widget](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/vendas_a_receber_web_widget.dart#L365) · linhas 365

## Filtros implementados localmente, incluindo componentes de referência

- [app_modal_side_sheet](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/app_modal_side_sheet.dart#L289) · linhas 289
- [six_lottie_action_overlay](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/six_lottie_action_overlay.dart#L77) · linhas 77
- [six_web_agenda_email_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_agenda_email_dialog.dart#L68) · linhas 68
- [six_web_animated_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_animated_dialog.dart#L91) · linhas 91
- [six_web_atendimento_details_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_atendimento_details_dialog.dart#L648) · linhas 648
- [six_web_cash_movement_cancel_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_cash_movement_cancel_dialog.dart#L519) · linhas 519
- [six_web_cash_session_close_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_cash_session_close_dialog.dart#L554) · linhas 554
- [six_web_catalog_unpublish_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_catalog_unpublish_dialog.dart#L124) · linhas 124
- [six_web_centro_custo_rename_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_centro_custo_rename_dialog.dart#L134) · linhas 134
- [six_web_chat_support_close_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_chat_support_close_dialog.dart#L396) · linhas 396
- [six_web_financial_launch_delete_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_financial_launch_delete_dialog.dart#L533) · linhas 533
- [six_web_label_pdf_generate_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_label_pdf_generate_dialog.dart#L670) · linhas 670
- [six_web_logout_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_logout_dialog.dart#L456) · linhas 456
- [six_web_operational_launch_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_operational_launch_dialog.dart#L1121) · linhas 1121
- [six_web_operational_procedure_execution_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_operational_procedure_execution_dialog.dart#L1271) · linhas 1271
- [six_web_pdv_clear_sale_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_pdv_clear_sale_dialog.dart#L456) · linhas 456
- [six_web_pdv_quantity_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_pdv_quantity_dialog.dart#L594) · linhas 594
- [six_web_recebimento_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_recebimento_dialog.dart#L2091) · linhas 2091
- [six_web_settings_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web/six_web_settings_dialog.dart#L114) · linhas 114
- [web_auth_shell](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/components/web_auth_shell.dart#L220) · linhas 220, 386
- [catalogo_publico_personalizacao_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/catalogo_publico_personalizacao_web.dart#L167) · linhas 167
- [consulta_vendas_web_page](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/consulta_vendas_web_page.dart#L2770) · linhas 2770
- [meu_perfil_web_screen](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/meu_perfil_web_screen.dart#L49) · linhas 49
- [recebimento_pagamento_web](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/recebimento_pagamento_web.dart#L1957) · linhas 1957
- [usuario_sixo_onboarding_web_dialog](https://github.com/7-ideias/six-app/blob/740bbbc4ff6f0477918ee29d786ff106dad8f905/lib/presentation/screens/usuario_sixo_onboarding_web_dialog.dart#L90) · linhas 90

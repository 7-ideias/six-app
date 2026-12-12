---
name: sixapp-web-ui
description: Use ao criar, reformular ou revisar interfaces Flutter Web do SixApp, incluindo telas desktop, subpainéis, formulários Web, dashboards, tabelas, filtros, modais, menus, cards, navegação, responsividade de navegador e modernização visual. Acione também quando a mudança Web envolver textos, moedas, datas, números, percentuais, mensagens ou configurações vindas do backend para combinar com `sixapp-regionalization`. Não use para tarefas exclusivamente mobile, backend puro, integrações sem impacto visual, banco de dados, refatorações técnicas sem UI ou documentação administrativa.
---

# UI Web do SixApp

Para cadastro e edição de clientes, colaboradores ou fornecedores, consulte e aplique o [padrão de limites, contadores, máscaras e navegação por etapas](../sixapp-regionalization/references/campos-de-cadastro.md).

Use esta Skill para manter a experiência Flutter Web do SixApp consistente com o Design System real do projeto e semanticamente alinhada com Mobile e backend.

Quando a alteração Web também envolver textos, moeda, datas, números, percentuais ou configurações do comércio, use também `sixapp-regionalization`. Quando envolver endpoint, contrato, parsing, autenticação, tenant, service ou ApiClient compartilhado, use também `sixapp-shared-backend-integration`.

Regra arquitetural obrigatória: telas Web não devem ser implementadas reaproveitando tela/conteúdo principal Mobile, e telas Mobile não devem nascer de wrappers sobre conteúdo Web. Compartilhe integração, domínio, models, services, mappers, providers sem responsabilidade visual e helpers; mantenha arquivos e composição de UI próprios por plataforma.

Antes de qualquer ajuste, implementação ou refactor Web, valide explicitamente se a mudança criaria ou manteria reaproveitamento indevido de UI entre Web e Mobile. Se encontrar tela/conteúdo principal compartilhado, wrapper, parâmetro `embedded`/`compact`/`platform`/`isMobile`/`isWeb` ou import cruzado de tela, trate como risco arquitetural e proponha composição Web própria antes de editar.

## Leituras Mínimas

Para tarefa visual Web, leia:

- `AGENTS.md`;
- [Cores Web](../sixapp-web-colors/SKILL.md) para toda alteração visual, inclusive em uma tela ou modal novo;
- `.junie/AGENTS.md`, se existir no workspace;
- a tela, componente ou subpainel alvo;
- providers, controllers, services, DTOs e clients consumidos pelo fluxo;
- uma ou duas implementações Web semelhantes;
- `references/web-design-system.md`.

Leia também `references/web-page-layout-patterns.md` quando a tarefa envolver criação, atualização, adequação ou revisão visual de página Web, modal, side sheet, cadastro, edição, visualização, resumo, dashboard, listagem ou cabeçalho.

Leia `sixapp-regionalization/references/frontend-localization.md` e `sixapp-regionalization/references/backend-configuration-contract.md` quando houver conteúdo de usuário, i18n, moeda, data, hora, número, percentual, medidas ou configuração do backend.

## Fluxo Obrigatório

1. Identifique se o escopo é Web, Mobile ou compartilhado.
2. Leia o arquivo citado pelo usuário e localize componentes, controllers/providers e services relacionados.
3. Antes de editar, valide se os arquivos-alvo importam, renderizam ou embrulham tela/conteúdo principal Mobile; se sim, separe a composição Web em arquivo próprio e mantenha apenas integração/domínio compartilhados.
4. Inspecione implementações Web semelhantes antes de criar componente, layout ou padrão novo.
5. Verifique padrões visuais existentes de cores, tipografia, espaçamento, elevação, bordas, ícones, estados e motion.
6. Mapeie textos e dados regionalizáveis afetados.
7. Verifique endpoint, contrato, DTO/modelo, service e persistência quando o conteúdo vier do backend ou precisar ser configurável.
8. Classifique conteúdos com `sixapp-regionalization`: texto estático, texto configurável por tenant, texto/mensagem dinâmica de domínio ou dado regionalizável.
9. Defina impacto em Web, Mobile, código compartilhado, backend, persistência, traduções e testes.
10. Apresente plano curto antes da implementação quando houver impacto relevante em mais de uma camada.
11. Implemente a mudança completa dentro do escopo, sem transformar ajuste visual em refatoração ampla.
12. Valide formatação, análise estática, testes aplicáveis, ausência de wrapper UI Web/Mobile e diff.
13. Informe claramente o que foi alterado em cada camada.

## Escopo Web

Para pedidos somente Web:

- preserve arquivos `*_mobile_screen.dart` e `lib/presentation/components/mobile/`;
- não importe nem renderize telas/conteúdos Mobile dentro de telas Web;
- não crie conteúdo visual principal compartilhado entre Web e Mobile com parâmetro `embedded`, `compact`, `platform`, `isMobile` ou similar;
- não altere `SixMobilePalette`, `SixMobilePageShell`, `SixMobileTypography`, `NavBarMobile` ou `mobile_motion.dart`;
- não copie literalmente padrões mobile para desktop;
- não altere tema global, `main.dart` ou providers compartilhados sem necessidade técnica comprovada;
- quando código compartilhado ou backend forem indispensáveis, explique o impacto antes de editar.

Para pedidos compartilhados, telas Web e Mobile devem ter composições próprias e arquivos de tela próprios, reutilizando a mesma regra de negócio, client, DTO/modelo, mapper, service e interpretação de resposta sempre que consumirem o mesmo recurso. Não use `embedded`, `isMobile`, `isWeb`, wrappers ou condicionais de plataforma para transformar a mesma árvore visual em duas experiências.

## Design System Web

Use `Theme.of(context).colorScheme`, `AppTheme`, `SixThemeResolver` e componentes Web existentes antes de introduzir cores, raios, sombras ou padrões locais. Preserve compatibilidade com aparências configuráveis pelo comércio.

Procure primeiro por:

- `SixWebDashboardHeader`, `SixWebEntry`, `SixWebKpiCard`, `SixWebSectionCard`, `SixWebNoData` e `SixWebLoadingBlock`;
- `SixBackendLoading` para carregamento de mensagens, eventos ou configurações do backend;
- `AppModalSideSheet` para painéis laterais responsivos;
- `SubPainelWebGeneral` e subpainéis existentes para fluxos modais Web;
- telas recentes equivalentes de configuração, catálogo, dashboard e atendimento.

Evite listas cruas com `ListTile` simples em subpainéis importantes. Prefira card superior de contexto, área organizada de busca/filtros, cards compactos com hierarquia clara e barra inferior discreta para contagem, atualização e ações secundárias.

## Estrutura Superior De Páginas E Modais

A tela Web `Produtos`, implementada principalmente em `lib/presentation/screens/produto_dashboard_web_page.dart` e consolidada pelos componentes de `lib/presentation/components/web_dashboard_widgets.dart`, é a referência preferencial para a estrutura superior de páginas e modais Web do SixApp.

Use essa referência como linguagem visual, hierarquia, composição, espaçamento e tratamento de ações, não como cópia literal dos cards, KPIs ou gráficos de Produtos. Antes de modificar outra página, inspecione a implementação atual e estável dessa referência e reutilize tokens, componentes e padrões existentes.

Para detalhes obrigatórios de anatomia, variantes por tipo de página, regras de ação, responsividade, padrões proibidos e checklist, leia `references/web-page-layout-patterns.md`.

## Responsividade E Estados

Valide mentalmente desktop largo, notebook, tablet e largura compacta. Use `LayoutBuilder`, `Wrap`, `Expanded`, `Flexible`, `ConstrainedBox`, `SingleChildScrollView`, `GridView` responsivo e `TextOverflow.ellipsis` para impedir overflow em português, inglês e espanhol.

Trate carregamento, vazio, erro, sucesso, bloqueio e falta de permissão. Em telas dependentes do backend, prefira skeleton estrutural ou `SixBackendLoading` a spinner central quando a estrutura da tela já for conhecida.

Use motion funcional e curto: entrada progressiva com `fade + leve deslocamento`, `AnimatedSwitcher`, `TweenAnimationBuilder`, `AnimatedContainer`, `FadeTransition` ou `SlideTransition`. Dashboards e gráficos podem animar entrada e atualização; evite animação contínua decorativa.

Em KPIs, cards de resumo, totalizadores e dashboards Web, valores numéricos importantes devem animar na entrada e quando o valor mudar, especialmente valores monetários, saldos, totais, quantidades e percentuais. Para valores monetários, mantenha o valor bruto como `num`/`double` durante a animação e aplique `LocaleSettingsProvider.formatCurrency` ou helper regionalizado equivalente apenas no render do `TweenAnimationBuilder<double>`, usando chave estável baseada no identificador do indicador e no valor final. Não passe moeda já formatada como string para componentes que precisam animar, recalcular ou reagir a filtros.

### Primeiro quadro de telas com consulta assíncrona

- Enquanto a primeira consulta estiver pendente, mostre o cabeçalho estável (incluindo fechar ou voltar) e um skeleton neutro. Aplique a condição também às ações do cabeçalho. Aguarde inclusive a restauração assíncrona de preferências que precede a consulta.
- Exiba o convite ao primeiro cadastro somente após uma consulta bem-sucedida à coleção completa. Use a ação permitida ao perfil. Uma falha deve mostrar o erro e oferecer nova tentativa.
- Exiba filtros, contadores, exportação e paginação quando houver dados para operá-los. Se uma busca, um período ou uma página vier sem resultados, mantenha os controles para alterar a consulta. Preserve ações independentes da listagem e os dados já confirmados durante a atualização.
- Valide o primeiro quadro com uma resposta controlada por `Completer` em teste de widget ou com rede lenta no navegador. Antes de concluir a resposta, confira que nenhum controle de lista, contador zero ou convite ao cadastro aparece por um instante. Confira sucesso vazio, sucesso com itens, filtro sem resultados e erro com nova tentativa. Em formulários que começam com um modelo local pronto, apresente o formulário imediatamente.

## Formulários, Tabelas E Filtros

Formulários Web devem preservar leitura, validação clara, labels/placeholder via i18n quando forem texto do app, botões proporcionais e layout que degrade bem em largura compacta.

Ao criar ou editar um filtro com opções, campo de seleção ou combobox, siga o [padrão de seleção](../sixapp-dropdown-pattern/SKILL.md). Para confirmações críticas ou encerramentos com feedback de operação, consulte também [diálogos de impacto](../six-web-impact-dialogs/SKILL.md).

Tabelas, filtros e listas devem favorecer escaneabilidade: busca e filtros agrupados, chips discretos de metadados, ações alinhadas, valores importantes em blocos compactos e layout alternativo em telas estreitas.

Modais e side sheets devem preservar foco, escape/fechamento previsível, tamanho responsivo, conteúdo rolável, botões acessíveis e estados de envio/erro.

## Acessibilidade E Internacionalização

Preserve contraste, foco de teclado, ordem de leitura, `tooltip`/labels em ações de ícone, semântica de estado e suporte a texto longo.

Não deixe novas strings visíveis espalhadas em widgets. Use o mecanismo de internacionalização atual do projeto e classifique o conteúdo com `sixapp-regionalization` antes de decidir se ele pertence ao frontend, backend ou payload configurável.

Não hardcode `R$`, `BRL`, `pt_BR`, separador decimal, data `dd/MM/yyyy`, timezone brasileiro ou percentuais formatados manualmente em UI Web. Use `LocaleSettingsProvider` ou helper centralizado que delegue para ele.

## Proibições

Nunca, em tarefa visual Web:

- duplicar client HTTP, request, response, parser, mapper ou service;
- adaptar payload diretamente na tela;
- mover regra de negócio para widget;
- introduzir novo gerenciador de estado sem autorização;
- modificar autenticação, tenant, permissões ou contratos sem relação direta com o pedido;
- alterar fluxo mobile quando o pedido disser somente Web;
- consolidar como regra permanente um hash de commit, arquivo temporário ou workaround recente sem validar contra a arquitetura.

## Painéis modais sobre a página Web

- Ao abrir um formulário, consulta ou painel que bloqueia a página anterior, esmaecer o fundo com uma camada translúcida e blur entre 10 e 14. Usar o diálogo animado existente quando aplicável. Em aberturas aninhadas, aplicar o efeito uma vez por camada e manter nítido o painel ativo.
- Nos painéis que permitem fechamento, reservar o canto superior direito do painel para o X, inclusive durante rolagem e em largura compacta. Separar o X do grupo de ações que pode quebrar linha. Usar rótulo localizado, foco visível e a mesma lógica de descarte ou bloqueio do fluxo para X e teclado.
- Aplicar a paleta definida em Aparência conforme o papel de cada elemento: primária para a ação principal, secundária para ações auxiliares, destaque para seleção ou ênfase e alerta para atenção. Usar as variantes de contraste do tema e manter distinguíveis erro, sucesso e estados financeiros.
- Validar nos temas claro e escuro com uma paleta personalizada, em largura ampla e compacta. Conferir fundo, posição do X e cor das ações ao abrir pelos diferentes pontos de entrada.

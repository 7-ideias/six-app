# Evolução do cadastro de produtos — 30 decisões (31/12/2026)

Registro de escopo para ambos os repositórios. A implementação está em andamento. Nenhuma linha parcial ou existente equivale a homologação completa. Não abrir PR nem mesclar antes da homologação solicitada. Não recriar permissões, contratos, armazenamento, geração de imagens, rascunhos ou precificação existentes. Web, Android e iOS: composições próprias, domínio compartilhado, português/inglês/espanhol, regras da empresa, isolamento de tenant.

| Decisão | Requisito aprovado | Situação nesta entrega inicial |
|---|---|---|
| 01 C | Seções livres, dados preservados | parcial: âncoras mantêm formulário inteiro montado, sem separar páginas |
| 02 B | Sete seções especializadas | parcial: sete âncoras e títulos, composição reaproveitada |
| 03 B | Cadastro direto, preço e código não obrigatórios salvo regra | existente, não homologado |
| 04 C | Identificação, códigos, preço e custo segundo autorização | parcial: identificação possui indicador; preço/custo permanecem no comercial |
| 05 C | Margem, markup e lucro sincronizados | parcial: indicador nas duas seções com mesmos controllers e permissão CUSTO_VER |
| 06 C | Navegação híbrida mobile: bottom sheet, anterior/próxima, salvar | parcial: navegação por âncoras, seleção explícita; falta homologar |
| 07 C | Indicadores contextuais por seção | parcial: nome, preço não informado, fotos, dados preenchidos e herança de regras nos seletores; falta homologação |
| 08 C | Menu lateral web adaptável | parcial: menu lateral recolhível e seletor compacto; preferência não persistida |
| 09 C | Campos opcionais progressivos e preenchidos visíveis | parcial: expansão inicial dos detalhes já preenchidos; revisão campo a campo pendente |
| 10 C | Validação contextual e primeira pendência | parcial: saltos para nome/GTIN, estoque, categoria, marca, kit, campos adicionais e comissão; demais validações existentes |
| 11 C | Foto principal, gerenciar galeria e geração via API existente | pendente da reformulação de atalhos; fluxos existentes preservados |
| 12 C | Editor progressivo não destrutivo, preservar original | parcial: editor existente preservado, otimização limitada |
| 13 C | Compactação automática, preservar alpha/original, limites | parcial: limite de prévia e recorte assegurado no front; teste escrito; API de imagens sugeridas/geradas ainda requer auditoria |
| 14 C | Calculadora integrada bidirecional | calculadora existente preservada; evolução pendente |
| 15 C | Autorização contextual preço | pendente; fluxo existente preservado |
| 16 C | Histórico comercial sob demanda | pendente |
| 17 C | Estoque por modalidade e configurações | parcial: controles existentes agrupados com saldo, sem mudar regra |
| 18 C | Atalhos de movimentação, operação independente | existente em _saldoAtual; não homologado |
| 19 C | Herdar política estoque, exceção autorizada | existente parcialmente em CatalogoEscrita; auditar exceções |
| 20 C | Variações híbridas, lote e preservação do histórico | existente parcialmente, não homologado |
| 21 C | Kits visuais, custo, disponibilidade, composição | existente parcialmente, não homologado |
| 22 C | Entrega digital contextual e segura | existente parcialmente, não homologado |
| 23 C | Fiscal contextual por país, sem motor tributário | pendente |
| 24 C | Arquitetura integração externa extensível sem publicar | pendente |
| 25 C | Rascunhos automáticos, retorno e conflitos | rascunhos existentes, autosave pendente |
| 26 C | Edição consolidada, revisão de alterações e conflitos | fluxo existente, revisão completa pendente |
| 27 C | Conclusão contextual por origem | fluxo existente parcialmente; revisão pendente |
| 28 C | Duplicação seletiva em rascunho | pendente |
| 29 C | Adaptação, acessibilidade, temas e preferências | parcial: semântica de títulos, movimento reduzido, seletor responsivo; testes pendentes |
| 30 C | Configuração empresa + usuário e CIDA trilingue | parcial: documentação CIDA atualizada só para navegação disponível; novas preferências pendentes |

## Etapa complementar (31/12/2026)

- 11: atalho de identificação para seção Fotos; API/galeria existentes preservadas, sem homologação.
- 16: consulta sob demanda de preço/custo; filtro no backend e na interface de acordo com CUSTO_VER.
- 23: campos fiscais brasileiros vazios não aparecem em empresas de outros países; dados legados não são ocultados quando preenchidos.
- 25: rascunho automático a cada 15 segundos para cadastro normal de produto com nome e alterações, sem salvar produto definitivo; restauração da seção, sinalização de sucesso/falha e descarte explícito. Backend não reabre rascunhos excluídos. Revisão otimista por rascunho (sem migration) impede sobrescrever uma revisão mais recente por clientes atualizados; conflito mantém a versão remota e permite salvar manualmente nova cópia. Ainda falta homologar concorrência real e cadastros especiais. Clientes antigos continuam compatíveis, mas não enviam revisão.
- 26: revisão existente também no final do formulário progressivo mobile; revisão diferencial integral pendente.
- 28: duplicação seletiva a partir de produto existente com identidade nova, sem copiar códigos, estoque, custo, autorização, publicação, arquivos ou links digitais; seleção de comercial (preço), características e fiscal brasileiro. Fotos e composição de kits/variações não são copiadas nesta implementação; teste de exclusões incluído.
- Testes escritos: filtro de histórico comercial, traduções e renderização de campos autorizados. Não executados neste ambiente.
- UX aplicada nesta etapa: Jakob (fluxos existentes), Fitts (atalho Fotos), Tesler (rascunho separado de cadastro definitivo), Hick e divulgação progressiva (histórico sob demanda, fiscal regional), prevenção de erros e feedback de salvamento. Aplicação não implica conformidade comprovada.

## Validação

- Flutter: teste de prévia/recorte, traduções, navegação nos dois layouts, dados mantidos ao trocar seção, permissões, temas claro/escuro, teclado e tamanhos de tela.
- Backend: testes de limite do original, contratos, escopo de empresa e permissões, depois Maven verify.
- Ambiente desta entrega: acesso por conector GitHub; sem Flutter/Dart/Maven e sem clone autenticado. Testes criados mas não executados. Não considerar a branch pronta para merge.

## UX

A navegação por âncoras reaproveita o Form existente para manter validadores e dados montados (Jakob, Miller, boa continuidade). Menu lateral/seletor permite acesso direto (Hick, Fitts); título semanticamente marcado e redução de movimento (acessibilidade). Otimização preserva original e alpha e limita bytes derivados (Doherty, Tesler). Validação de temas, leitores de tela e responsividade ainda pendente.

## Revisão após integração da main

- Branches sincronizadas por merge, sem arquivos conflitantes; árvore conferida contra ambas as origens.
- Decisão 08/30: o menu web recolhido/expandido agora é persistido por usuário e comércio via preferências individuais, chave própria, cache e evento simples existente. O mobile mantém o seletor específico da plataforma.
- Decisão 14: o diálogo de precificação oferece direção preço → margem/markup/lucro bruto além de margem/markup → preço. O valor só é aplicado explicitamente ao formulário; entrada direta regional e limitada.
- Corrigida a sintaxe condicional fiscal encontrada na primeira análise Flutter.
- CIDA: guias PRODUCT, PRODUCT_EDIT e PRODUCT_DRAFT atualizados nos três idiomas apenas para funções verificadas no código.
- Homologação isolada por push na feature (sem deploy) adicionada nos dois repositórios. A primeira revisão backend passou Maven verify; a primeira revisão Flutter falhou na análise fiscal (corrigida). Não considerar revisões posteriores aprovadas antes dos respectivos resultados.
- Ainda requer auditoria funcional de autorização contextual fora do fluxo atual, integrações externas, duplicação de arquivos e estruturas, revisão diferencial completa, e configurações do comércio. Não tratar as 30 decisões como integralmente entregues.

- Decisão 26: revisão de edição indica seções com alterações e abre os respectivos campos; não expõe valores históricos de custo, não substitui validações nem comparação de concorrência.
- Decisão 28: seleção opcional de fotos e composição de kit; IDs dos registros, saldo, códigos, custo, aprovações e publicação continuam excluídos. O hash de conteúdo original da imagem e referências a componentes válidos no mesmo tenant podem ser reutilizados, verificações do backend preservadas. A cópia integral de grades de variações continua pendente.

# Onboarding progressivo — web e mobile

O novo fluxo é selecionado exclusivamente pelo estado recebido do backend.
O idioma é sugerido pelo dispositivo, confirmado num seletor web ou bottom
sheet mobile e salvo pela regionalização da empresa. A seleção de segmentos
e especialidades é múltipla; o principal pode ser revisado. As atividades
são sugeridas pelo catálogo e confirmadas pelo administrador.

O fluxo salva o rascunho após avançar/voltar e antes da conclusão. Permite
revisar os dados ou concluir diretamente. Não apresenta uma etapa de seleção
de funcionalidades. Para novo comércio de ADMIN já identificado, não repete
os dados pessoais, e permite copiar perfil/regionalização de outro comércio
autorizado para revisão. Essa cópia não inclui permissões ou dados de negócio.

O SUPER tem configuração de rollout, métricas agregadas e edição de catálogo.
A CIDA está acessível por ação explícita, utilizando a implementação existente
e contexto da etapa, sem partir automaticamente para o chat.

Na web, a jornada usa /app/onboarding/{language,identity,business,activities,
region,review,success}. A etapa é restaurada do servidor, não da URL. Ao
concluir, volta para /app. O mobile usa navegação interna.

## Personalização e continuidade

- Composições web/mobile próprias com estado e campos comuns.
- 14 slots de imagem administrados pelo painel visual SUPER, com atualização
  pelo serviço de sincronização e exibição pelo cache de imagens existente.
  Se a imagem não estiver configurada, o fluxo continua sem ilustração.
- A tela final oferece conhecer planos sem bloquear o acesso à Home.
- Política de lembretes no SUPER, opt-out do ADMIN na jornada e em
  Configurações. A configuração não é uma etapa obrigatória.
- Preferências opcionais para ocultar os atalhos Nova venda e Nova assistência
  na Home. Não altera menus, permissões, dados ou recebimentos pendentes.
  A CIDA apresenta sugestões determinísticas nas preferências, com base na
  abertura de atalhos e mediante decisão explícita do ADMIN. O SUPER recebe
  sugestão agregada para revisar etapas com cinco ou mais rascunhos em aberto
  e segmentos com especialidades personalizadas em cinco ou mais empresas.
  Não exibe textos livres nem altera o catálogo automaticamente.

## Estado da validação

- Análise Dart direcionada, inclusive aos novos testes: sem erros nos arquivos
  novos; a configuração web existente depende de image_picker ausente no
  ambiente. A resolução completa de dependências offline continua bloqueada.
- Validar os testes Flutter, navegação real, imagens em ambas plataformas,
  retomada após interrupção, leitura do plano e entrega/abertura de push em
  dispositivos reais antes de habilitar a jornada.
- O rollout permanece desativado por padrão; nenhuma alteração de permissão.

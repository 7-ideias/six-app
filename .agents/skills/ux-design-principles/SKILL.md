---
name: ux-design-principles
description: Consulte antes de implementar, corrigir, refatorar ou revisar qualquer interface do Six em Flutter Web, Android ou iOS. Abrange telas, componentes compartilhados, textos, temas, navegação, acessibilidade, estados e mudanças de comportamento visível. Aplique as 20 leis de UX em conjunto com os padrões da plataforma.
---

# 20 leis de UX do Six

## Antes de editar

1. Identifique a tarefa, quem a realiza, o comércio ativo, as permissões e o resultado esperado. Percorra o fluxo atual da entrada até a saída. Para um componente compartilhado, localize também os consumidores afetados.
2. Leia os 20 critérios abaixo. Selecione os relevantes e anote no plano de trabalho o risco concreto, a decisão proposta e como observar o resultado. Uma correção pequena pode caber em uma frase. Não é preciso produzir um documento separado.
3. Consulte as demais linhas aplicáveis do [AGENTS.md](../../../AGENTS.md). Use os componentes, cores e regras regionais do projeto. Mantenha composições próprias para Web e Mobile, com as mesmas regras de negócio e permissões.
4. Se os princípios apontarem em direções diferentes, preserve primeiro a exatidão dos dados, a autorização, a acessibilidade e a possibilidade de corrigir erros. Compare o esforço da tarefa inteira. Trate os princípios como hipóteses verificáveis, sem impor quantidades fixas de opções ou prazos universais.

## Escolha, movimento e resposta

1. **Fitts** — Verifique a área acionável real, a distância e a separação entre alvos. Permita tocar no rótulo de uma opção. Afaste ações destrutivas das frequentes.
2. **Hick–Hyman** — Diferencie alternativas pela intenção. Compare o custo de escolher diretamente com o de atravessar menus. Verifique se o usuário distingue receber tudo de receber parte.
3. **Jakob** — Siga convenções conhecidas da plataforma e do Six. Ao voltar de um detalhe, confira se busca, filtros e posição continuam onde o usuário espera.
4. **Miller** — Agrupe dados por significado e mantenha referências necessárias no ponto de decisão. Evite exigir que alguém memorize o saldo ao mudar de etapa.
5. **Tesler** — Automatize cálculos e conferências determinísticas. Deixe o operador decidir valores e exceções. Mostre a consequência de editar uma parcela.
6. **Postel** — Aceite variações inequívocas ao digitar ou colar. Preserve zeros de códigos, respeite a convenção regional e esclareça valores ambíguos antes de gravar. Mantenha as validações do domínio.
7. **Weber** — Uma pequena mudança de intensidade pode passar despercebida. Identifique mudanças importantes também por texto e semântica acessível. Confira em escala de cinza.
8. **Limiar de Doherty** — Reconheça a ação prontamente. Diferencie processamento, sucesso, falha e resultado incerto. Evite reenvios duplicados e saltos de layout durante a carga.

## Atenção, memória e prioridade

9. **Von Restorff** — Reserve a diferença visual para a prioridade do momento. Verifique se uma pendência urgente ainda se distingue quando todos os cartões têm dados.
10. **Estética–usabilidade** — Confira hierarquia, legibilidade e consistência. Avalie separadamente se a pessoa consegue concluir a tarefa e corrigir um erro.
11. **Pico e fim** — Identifique o momento de maior tensão. Encerre com resultado verificável e próximo passo. Separe uma falha de envio do comprovante do sucesso do pagamento.
12. **Posição serial** — Reapresente informações críticas na conferência final. Preserve ordenações previsíveis em listas pesquisáveis. Evite depender da lembrança dos itens intermediários.
13. **Gradiente de meta** — Mostre o que falta para concluir e o que já foi salvo. Diferencie etapas opcionais de exigências e esperas externas. Evite percentuais fictícios.
14. **Pareto** — Priorize tarefas frequentes por perfil com evidência de uso, quando disponível. Mantenha ações raras de alto impacto localizáveis e protegidas. Não presuma uma divisão 80/20.
15. **Navalha de Occam** — Remova escolhas redundantes após conferir as exceções. Preserve informações de conferência, confirmações necessárias e caminhos de recuperação.

## Organização visual da Gestalt

16. **Proximidade** — Mantenha rótulo, campo e erro mais próximos entre si que do próximo grupo. Confira com mensagens de várias linhas.
17. **Semelhança** — Use o mesmo tratamento para funções equivalentes. Diferencie indicador estático, filtro selecionável e ação também na árvore de acessibilidade.
18. **Região comum** — Agrupe cada item com os comandos que o afetam. Deixe o total geral fora das regiões individuais. Verifique o alcance de cada ação.
19. **Boa continuidade** — Alinhe valores comparáveis e ordene eventos de modo que o olhar acompanhe a sequência. Confira unidades, nomes longos e quebra de linha.
20. **Fechamento** — Use contornos incompletos apenas quando a forma continuar reconhecível. Preserve valores, sinais, unidades e estados explícitos. Uma moldura de câmera sugere onde mirar, mas a leitura exige confirmação.

## Como aplicar em uma decisão

Em uma dívida de R$ 120,00, o cliente quer abater R$ 50,00 e entrega R$ 100,00 em dinheiro. Hick e Occam sugerem retirar uma seleção duplicada. Tesler e região comum justificam manter distintos o abatimento e o dinheiro entregue. Confira a previsão de R$ 50,00 de troco e R$ 70,00 em aberto. Se a resposta se perder, verifique o estado da operação antes de permitir nova cobrança. Use os valores apenas como cenário de teste.

## Antes de entregar

- Percorra o caminho principal e as exceções afetadas, incluindo quando pertinentes carga, vazio, erro, retomada, falta de permissão e acionamento repetido. Confira ADMIN e colaborador sem ampliar acesso.
- Na Web, confira largura reduzida, zoom, teclado, ordem e visibilidade do foco. Em Android e iOS, confira toque, teclado aberto, áreas seguras, retorno e fonte ampliada. Teste as plataformas afetadas pelo componente.
- Confira temas claro e escuro, traduções longas, formatos regionais, contraste e nomes acessíveis. Use testes existentes, inspeção visual ou testes de widget conforme o escopo. Diferencie o que foi observado do que foi apenas inferido no código.
- Resuma as decisões relevantes, a verificação realizada e as lacunas. Exemplo de registro após teste: “Agrupei o erro com o campo por proximidade. O teste de widget confirmou a associação em tema escuro. Falta validar com leitor de tela no aparelho.”

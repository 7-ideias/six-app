---
name: six-cida-knowledge
description: Manter a orientação da CIDA coerente com os fluxos disponíveis no SixoApp, nos três idiomas, sem inventar telas, acessos, valores ou ações.
---

# Conhecimento da CIDA

Antes de editar, reproduza o caminho pelo código da plataforma afetada. Leia também as orientações de UX, regionalização e autorização que se aplicarem.

1. Identifique a tarefa do usuário, a tela de entrada, os rótulos visíveis, o resultado e a versão. Diferencie Web e Mobile quando houver divergência. Confira no six-app os widgets, as chaves de tradução e o registro de navegação. Recursos reservados, ocultos por plano ou em desenvolvimento não são evidência de disponibilidade.
2. Confira no sixBack o vínculo do operador, a permissão específica, configurações do comércio e preferência individual. Nunca deduza permissões de texto livre ou do perfil enviado pelo Flutter. Não consulte nem envie dados de outro comércio.
3. Compare com `sixBack/src/main/resources/knowledge-base/{pt-BR,en-US,es-ES}`. Para mudar um procedimento, atualize as três seções com o mesmo identificador. Use os nomes dos botões publicados e explique onde o usuário pode desfazer uma escolha. Se a alteração não impactar orientações, registre o motivo na revisão.
4. Para um novo assunto, registre o caminho em `CidaGuides`, a intenção em `CidaIntent` e o título traduzido em `six-app/lib/presentation/components/ai_assistant/cida_guide_title.dart`. Coloque um título de arquivo na primeira linha e seções com `## IDENTIFICADOR` seguidas de instruções verificadas. Nunca use um guia de outro assunto como fonte. Se faltar conteúdo local, esclareça a limitação ou ofereça suporte humano.
5. Separe “como fazer”, “por que está indisponível” e “quero mudar uma preferência”. Perguntas informativas não devem alterar dados. Para comandos, confirme intenção, revalide sessão, comércio e autorização antes de gravar e informe sucesso somente após a gravação. Ações financeiras permanecem nos fluxos oficiais.
6. Cubra os três idiomas com perguntas naturais, variações sem acentos, uma dúvida ambígua, uma negativa, um caso sem acesso e outro fora da base. Teste o exemplo real relatado pelo usuário. Confira a fonte exata e a ausência de ações indevidas. Não salve perguntas reais com dados pessoais nos testes.

## Validação

- Backend: `mvn -Dtest=AiAssistantServiceTest,CidaGuidesTest,AiPromptBuilderTest test`.
- App: `flutter test test/presentation/components/cida_guide_title_test.dart test/presentation/components/help_center_test.dart test/presentation/components/ai_assistant_panel_support_test.dart test/data_venda_test.dart`.
- Revise a compatibilidade entre versões e documente no PR as jornadas cobertas, lacunas e evidência dos testes. Se um repositório não estiver disponível, sinalize a dependência sem criar um destino fictício.

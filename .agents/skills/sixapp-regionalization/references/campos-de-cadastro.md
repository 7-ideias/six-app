# Campos de cadastro de pessoas

Aplique na criação e edição de clientes, colaboradores e fornecedores, inclusive no autocadastro de clientes. Os formulários Web e Mobile conservam composições próprias e compartilham as regras de entrada.

## Implementação

- Consulte o contrato da API e os dados já armazenados antes de definir limites. Centralize cada campo em `CampoPessoa` e `EntradaPessoa`, em `lib/core/utils/entrada_pessoa.dart`. Use um limite de interface compatível com a API. Registre novas exceções aqui.
- Para cada campo textual editável, use `maxLength: entrada.limite`, `inputFormatters: [entrada]` e `buildCounter: EntradaPessoa.contador`. Não oculte o contador com `counterText`. Campos de consulta, busca e valores escolhidos por seletor têm tratamento próprio.
- Mostre a contagem sob o campo, à direita, desde o estado vazio. Siga o formato da assistência técnica e acrescente o saldo, como em “12/120 · restam 108”. Conte grafemas visíveis, inclusive pontuação da máscara. Localize o saldo em português, inglês e espanhol. Mantenha a informação legível com teclado aberto e nos dois temas.
- Nome ou razão social admite 200 caracteres, nome de guerra obrigatório de 2 a 10, e-mail 254, contato responsável 120, telefone 32, condições comerciais 500 e observações 1.000. Para os demais campos, consulte a enumeração. Um limite de texto inclui caracteres de formatação.
- Use o país do cadastro ou, na ausência dele, a região configurada do comércio. No Brasil, aplique CPF de pessoa física, CNPJ de pessoa jurídica com suporte alfanumérico, CEP, UF e telefone com ou sem +55. Preserve identificadores e códigos postais internacionais. Não determine o país apenas pelo idioma.
- Para e-mail, use teclado de e-mail, desative sugestões e autocorreção, preserve aliases com + e valide com `emailCadastroValido`. Campo opcional vazio é válido. Exiba o erro na digitação e impeça avanço ou envio com e-mail inválido. Preserve e-mails bloqueados para edição.
- Use `inicial` ao hidratar dados e `paraApi` ao montar a requisição. Preserve o original quando não houver alteração. Não trunque valores legados ao abrir o formulário. Aplique as regras também ao colar e ao editar no meio do texto.
- Em jornadas com várias etapas, inclusive na edição de fornecedor, exiba Continuar até a última etapa e Voltar a partir da segunda. Reserve Salvar para a etapa final. Cadastro simples de etapa única salva diretamente. Mantenha atalhos de seção e valide também campos de etapas ocultas antes do envio.

## Verificação

Execute `flutter test test/entrada_pessoa_test.dart test/presentation/screens/fornecedor_jornada_test.dart` e os testes do domínio afetado. Confira colagem acima do limite, caracteres compostos, edição de registros existentes, retorno entre etapas, documentos internacionais, mensagens de validação e valor enviado à API.

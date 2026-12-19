# 01.01 · Notas do professor

## Respostas
- **Pare e pense:** se a aplicação for invadida ou tiver um bug, o estrago é a conta inteira. Princípio do menor privilégio (boss do módulo, 01.07).
- **Checkpoint 3:** não. Usuário recém-criado não tem permissão nenhuma (*implicit deny*). Vamos provar isso na 01.03.
- **Passo 4:** o segredo não aparece no `list-access-keys`. A AWS não guarda o segredo de forma recuperável: se perdeu, cria outra chave. Assim, nem quem lê a listagem consegue roubar o segredo.
- **Quebre:** `EntityAlreadyExists` e `NoSuchEntity`.
- **P1:** poder irrestrito e impossível de limitar; se vazar, perde-se a conta. Usa-se só para tarefas que exigem root (ex.: fechar a conta), com MFA.
- **P2:** com grupos, 1 comando (`add-user-to-group`); sem grupos, um `attach` por policy, e cada pessoa vira um caso especial.
- **P3:** ver passo 4.

## Escada de dicas
- Passo 5 `NoSuchEntity`: o ID foi copiado errado (espaços, faltou um caractere).
- Se o aluno quiser deixar a chave criada: tudo bem, mas lembre que na 01.03 ele cria outra (limite 2).

## Notas
- Na AWS real o `AccessKeyId` de usuário começa com `AKIA` (chave de longo prazo); credencial temporária começa com `ASIA` (01.05).
- Desafio 🟡: `aws iam add-user-to-group --user-name rafa --group-name produtores`. O verificar não exige o desafio.
- O box do SSO é importante para a vida real: no trabalho, ele vai usar `aws sso login` / perfis SSO.

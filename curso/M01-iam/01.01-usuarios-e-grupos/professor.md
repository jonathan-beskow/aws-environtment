# 01.01 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Toda chamada passa por **duas** perguntas, nesta ordem: autenticação (quem é você? a assinatura bate?) e autorização (você pode? as policies deixam?). Erros diferentes para cada uma.
- **Principal** é quem faz a chamada (usuário, role, serviço). **Grupo não é principal**: é só um jeito de entregar policies a vários usuários.
- Access key = ID (viaja, identifica) + segredo (nunca viaja, assina). Credencial de **longo prazo**; o segredo só aparece na criação. IAM é global (ARN sem região).

**Pergunta 1 (previsão):** "O Rafa está no grupo `devs`, que ainda não tem policy nenhuma, e roda um comando com a access key dele, certinha. A chamada falha na autenticação ou na autorização?"
- Esperado: na **autorização** (`AccessDenied`). A autenticação passa: a chave é válida e a AWS sabe que é o `user/rafa`.
- Erro provável: "na autenticação, ele não tem permissão para entrar". Se errar, volte aos passos 2 e 3 do "Como funciona por baixo" e peça para ele dizer o que cada passo checa.

**Pergunta 2 (lacuna):** "Complete: o ____ viaja em toda requisição e diz quem é. O ____ nunca viaja: ele serve para ____ a requisição."
- Esperado: `AccessKeyId`; `SecretAccessKey`; **assinar** (SigV4).
- Erro provável: achar que o segredo é enviado como uma senha (aí ele não entende por que vazar o segredo é grave mesmo com HTTPS), ou chamar a chave de "certificado" (confusão da 00.06, está na pilha).

## Respostas
- **Checkpoint 3:** não. Usuário recém-criado não tem permissão nenhuma (*implicit deny*). Vamos provar isso na 01.03. Puxe a ligação com a leitura: ele **autentica**, mas não é **autorizado**.
- **Passo 4:** o segredo não aparece no `list-access-keys`. Nenhuma API devolve o segredo depois da criação: se perdeu, cria outra chave. Assim, nem quem lê a listagem consegue roubar o segredo.
- **Quebre:** `EntityAlreadyExists` e `NoSuchEntity`.
- **P1 (reformulada):** não dá no mesmo. Com o `rafa` admin dá para: **limitar** (somar um Deny, tirar a policy), **revogar/trocar** só a chave dele, **apagar** o usuário, e o log mostra `user/rafa`. O root não se limita com policy do IAM, não se apaga, e se vazar perde-se a conta. Root só para tarefas que exigem root (ex.: fechar a conta), com MFA. Basta uma coisa concreta; se ele disser "o admin é mais seguro" sem dizer por quê, cobre o exemplo.
- **P2:** com grupos, 1 comando (`add-user-to-group`); sem grupos, um `attach` por policy, e cada pessoa vira um caso especial.
- **P3 (reformulada):** não basta: qualquer um que viu (ou um bot do Slack, ou o histórico/notificação) tem o segredo, e o segredo não "expira". Tratar como vazada: `create-access-key` nova (o limite de 2 permite ter as duas durante a troca), trocar onde ela é usada, `delete-access-key` da antiga. Na vida real, olhar no CloudTrail o que foi feito com ela. Ligue ao passo 4: o segredo aparece uma vez justamente para ele ser tratado como algo que não circula.
- (O antigo "Pare e pense" sobre o usuário `emulator` virou texto no "O problema" da leitura. Se sobrar tempo: se a BoraShow usasse um admin e a chave vazasse, o estrago seria a conta inteira; menor privilégio é o boss do módulo, 01.07.)

## Escada de dicas
- Passo 5 `NoSuchEntity`: o ID foi copiado errado (espaços, faltou um caractere).
- Se o aluno quiser deixar a chave criada: tudo bem, mas lembre que na 01.03 ele cria outra (limite 2).

## Notas
- Na AWS real o `AccessKeyId` de usuário começa com `AKIA` (chave de longo prazo); credencial temporária começa com `ASIA` (01.05).
- Desafio 🟡: `aws iam add-user-to-group --user-name rafa --group-name produtores`. O verificar não exige o desafio.
- O box do SSO é importante para a vida real: no trabalho, ele vai usar `aws sso login` / perfis SSO.

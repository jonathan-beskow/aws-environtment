# 01.05 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Role não tem credencial própria: alguém a **assume** via STS e recebe um trio **temporário** (`AccessKeyId`, `SecretAccessKey`, `SessionToken`) com `Expiration`.
- **Trust** = quem pode assumir (tem `Principal`); **permission** = o que a sessão faz. Durante a sessão vale **só** a permission da role (não soma com a do chamador).
- Por que temporária é melhor que fixa: se vazar, morre sozinha; nada para guardar nem rotacionar; a sessão tem nome na auditoria.

**Pergunta 1 (lacuna):** "Complete: a trust policy diz ____ pode assumir a role; a permission policy diz ____ a sessão pode fazer. Só a ____ tem `Principal`."
- Esperado: **quem** / **o que** / **trust**.
- Erro provável: inverter as duas, ou achar que a trust tem `Resource`. Se inverter, pergunte "onde aparece o ARN do Rafa?".

**Pergunta 2 (previsão):** "Uma access key fixa e um crachá do STS vazam no mesmo commit. Por que, uma semana depois, o crachá já não serve para nada e a chave fixa sim?"
- Esperado: o crachá tem `Expiration` (~1 h) embutido e morreu sozinho; a fixa vale até alguém apagá-la.
- Erro provável: resposta genérica ("porque é temporária"). Cobre o mecanismo: o prazo vem **dentro** da credencial; ninguém precisou revogar.

## Gabarito: borashow-app-s3.json
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject"],
      "Resource": "arn:aws:s3:::bora-banners/*"
    }
  ]
}
```

## Respostas
- **Passo 5:** três partes (AccessKeyId, SecretAccessKey, SessionToken); `Expiration` ~1 hora à frente.
- **Checkpoint passo 6:** `arn:aws:sts::000000000000:assumed-role/borashow-app/rafa`. `assumed-role` = é uma sessão de role; `borashow-app` = qual role; `rafa` = o nome da sessão (`--role-session-name`), que aparece nos logs de auditoria para saber quem estava com o crachá.
- **Passo 7:** upload funciona; `rb` → AccessDenied em `s3:DeleteBucket`.
- **Quebre:** AccessDenied em `sts:AssumeRole`. Quem barrou foi a **trust policy**: `user/emulator` não está no `Principal`. Mesmo sendo administrador. (Isso prepara a 01.06, em que a aplicação, rodando como `user/emulator`, vai precisar entrar na trust.)
- **🟡:** AccessDenied: a permission policy da role só fala de S3 em `bora-banners/*`. Quem assume a role fica **só** com as permissões dela (não soma as do Rafa).
- **🔴:** `Expiration` ~15 min. Crachá curto = se vazar, vale por pouco tempo.
- **P1:** trust = quem pode assumir; permission = o que a sessão pode fazer.
- **P2:** `"Principal": {"Service": "lambda.amazonaws.com"}`.
- **P3 (aplicação):** **sim**, até o `Expiration` (10h00). A trust só é consultada no momento do `AssumeRole`; o crachá já emitido carrega as permissões da role e vale até expirar. O que muda: às 10h ele não consegue pedir outro. Na AWS real existe o botão "Revoke active sessions" da role, que anexa um Deny para sessões emitidas antes de um horário (condição `aws:TokenIssueTime`): é a saída de emergência quando um crachá vaza. Erro provável: "não, perdeu na hora" (achar que a trust é reavaliada a cada chamada). Pergunta de apoio: "em que momento o STS olha a trust?". (Pergunta de raciocínio: não demonstre no emulador.)

## Notas técnicas
- Na AWS real, na mesma conta, quando a trust policy cita o **ARN exato** do usuário, isso basta; o usuário não precisa de policy de identidade com `sts:AssumeRole`. Se a trust citasse a conta (`:root`), precisaria das duas. (O emulador diverge no caso `:root`: deixa assumir só com a trust. Por isso a aula usa o ARN exato.)
- `RoleSessionName` precisa ter pelo menos 2 caracteres.
- Limite de 2 access keys por usuário: se estourar, ver `referencia/bash-de-bolso.md`.
- O gabarito não cria access keys.

## Erros comuns
| Sintoma | Causa |
|---|---|
| `MalformedPolicyDocument` no create-role | trust sem `Principal`, ou com `Resource` |
| `app aws ...` responde como `user/emulator` | variáveis vazias: o `read` falhou (veja se o assume-role deu erro) |
| `InvalidClientTokenId` | faltou o `AWS_SESSION_TOKEN` |

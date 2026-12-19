# 01.05 · Notas do professor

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
- **P3:** AccessKeyId (na AWS real começa com `ASIA`, contra `AKIA` da chave fixa), SecretAccessKey e SessionToken.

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

# 01.04 · Notas do professor

## Respostas
- **Pare e pense:** `publico/...` continua permitido (o Deny não casa); `rascunhos/...` fica negado (o Deny casa e vence o Allow).
- **Passo 1:** `allowed` (o vazamento).
- **Passo 3:** `aws iam create-policy-version --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura --policy-document file://infra/iam/produtores-leitura.json --set-as-default`
- **Checkpoint:** rascunhos → `explicitDeny`; publico → `allowed`. explicit = um Deny escrito casou; implicit = nenhum Allow casou.
- **Passo 5:** AccessDenied com "with an explicit deny".
- **🟡:** `aws iam list-policy-versions --policy-arn ...` e `aws iam delete-policy-version --policy-arn ... --version-id v1`. A padrão não pode ser apagada porque é a que está valendo: a policy ficaria sem conteúdo.
- **🔴:** sim. O Deny vem de uma policy que passaria a valer para ele (via grupo), e Deny explícito vence qualquer Allow de qualquer policy.
- **P1:** Deny explícito casa → nega; senão Allow casa → permite; senão → nega (implícito).
- **P2:** o Deny protege mesmo que no futuro alguém adicione um Allow amplo (ex.: `s3:*`). É uma garantia, não uma ausência.
- **P3:** identificar o statement (documentação, logs, revisão).

## Gabarito: produtores-leitura.json (v3)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {"Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/*"},
    {"Effect": "Allow", "Action": "s3:ListBucket", "Resource": "arn:aws:s3:::bora-banners"},
    {"Sid": "NadaDeRascunhos", "Effect": "Deny", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/rascunhos/*"}
  ]
}
```

## Notas
- A Dona Cida ainda **lista** os nomes em `rascunhos/` (o ListBucket permite). Se o aluno notar, elogie: restringir listagem por prefixo usa `Condition` com `s3:prefix`, assunto do módulo de S3.
- Na AWS real ainda existem SCPs (Organizations), permission boundaries e policies de recurso na avaliação. Mencione só se ele perguntar; a regra do Deny vale para todas.
- Limite de 5 versões por policy: se o aluno criar muitas, `LimitExceeded`; apagar versões antigas (desafio 🟡).

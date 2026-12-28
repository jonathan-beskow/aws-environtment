# 01.04 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- A lógica: começa em implicit deny → se algum `Deny` casa, `explicitDeny` e fim → senão, se algum `Allow` casa, `allowed` → senão, `implicitDeny`. A ordem dos statements não importa (diferente do `authorizeHttpRequests`, onde a primeira regra vence).
- Statement que não casa não participa: um Deny estreito só fecha o que ele casa.
- `implicitDeny` (ninguém permitiu; resolve-se com um Allow) × `explicitDeny` (alguém proibiu; nenhum Allow resolve). Deny existe para guardrails, os "nunca" do requisito.

**Pergunta 1 (previsão):** "A Dona Cida tem `Allow s3:GetObject` em `bora-banners/*`. Você soma um `Deny s3:GetObject` em `bora-banners/rascunhos/*`. O que o simulador responde para `publico/banner-rock.txt`? Por quê?"
- Esperado: `allowed`. O Deny **não casa** com `publico/...` (o Resource dele é só `rascunhos/*`), então não participa; o Allow casa (passo 4).
- Erro provável: achar que o Deny "contamina" a action inteira e `publico/` também fica negado. Cobre o porquê com a palavra **casar**.

**Pergunta 2 (lacuna):** "Complete: toda requisição começa ____. Se um Allow e um Deny casam com o mesmo pedido, ganha o ____, não importa a ____ dos statements."
- Esperado: **negada** (implicit deny); **Deny**; **ordem** (ou posição/arquivo).
- Erro provável: pensar em "primeira regra que casa" (hábito do Spring Security). Se ele hesitar na terceira lacuna, use a ponte do `authorizeHttpRequests`.

## Respostas
- **Passo 1:** `allowed` (o vazamento).
- **Passo 3:** `aws iam create-policy-version --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura --policy-document file://infra/iam/produtores-leitura.json --set-as-default`
- **Checkpoint:** rascunhos → `explicitDeny`; publico → `allowed`. explicit = um Deny escrito casou; implicit = nenhum Allow casou.
- **Passo 5:** AccessDenied com "with an explicit deny".
- **🟡:** `aws iam list-policy-versions --policy-arn ...` e `aws iam delete-policy-version --policy-arn ... --version-id v1`. A padrão não pode ser apagada porque é a que está valendo: a policy ficaria sem conteúdo.
- **🔴:** sim. O Deny vem de uma policy que passaria a valer para ele (via grupo), e Deny explícito vence qualquer Allow de qualquer policy.
- **P1 (reformulada):** `implicitDeny`. Nenhum Deny casa (foi apagado) e nenhum Allow casa (o `ListBucket` é outra action, em outro recurso), então fica o ponto de partida. Não é `explicitDeny` porque não existe proibição escrita. Lição: tirar o Allow fecha **hoje**, mas qualquer Allow futuro reabre.
- **P2 (reformulada como previsão):** com o Deny, `rascunhos/` continua `explicitDeny`: o novo `s3:*` é só mais um Allow, e Deny vence qualquer Allow. Só encolhendo o Allow, o `s3:*` novo **reabre** `rascunhos/` (`allowed`): a proteção era uma ausência e foi preenchida. Moral: Deny é uma garantia, não uma ausência. Cobre as duas metades (ele costuma responder só a primeira).
- **P3 (reformulada):** algo como `{"Sid": "ProdutoresNuncaApagamBanners", "Effect": "Deny", "Action": "s3:DeleteObject", "Resource": "arn:aws:s3:::bora-banners/*"}`. Cobre: `Effect` **Deny** (não "não dar Allow"), Resource de **objeto** (com `/*`; o ARN do bucket não casa com `DeleteObject`), e um `Sid` que diga a intenção (o `Sid` não muda a decisão; serve para quem lê, em revisão e em logs). Aceite `s3:Delete*` se ele justificar (pega também `DeleteObjectVersion`).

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
- Na AWS real ainda existem SCPs (Organizations), permission boundaries e policies de recurso na avaliação. A aula cita em uma linha; aprofunde só se ele perguntar. A regra do Deny vale para todas.
- Limite de 5 versões por policy: se o aluno criar muitas, `LimitExceeded`; apagar versões antigas (desafio 🟡).

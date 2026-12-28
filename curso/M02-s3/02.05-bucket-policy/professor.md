# 02.05 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Identity-based mora na identidade ("o que **eu** posso"); resource-based mora no recurso ("**quem** pode mexer em mim") e por isso **precisa** de `Principal`.
- A decisão junta as duas: Deny em qualquer uma vence; na mesma conta, Allow em qualquer uma basta; entre contas, precisa das duas.
- Block Public Access é uma trava **acima** das policies (4 configurações, conta × bucket, vale a mais restritiva): recusa gravar policy pública, até para o admin.

**Pergunta 1 (lacuna; era o "Relâmpago" da versão antiga).** "No M01 você já escreveu uma resource-based policy sem saber: a ____ da role `borashow-app`. O recurso dela é ____, e o `Principal` diz ____."
- Esperado: **trust policy** (01.05); a própria **role**; **quem pode assumir** a role.
- Erro provável: "a `borashow-app-s3`" (essa é identity-based, anexada à role, e não tem `Principal`). Dica: "onde você escreveu quem pode **entrar** na role?".

**Pergunta 2 (previsão, uma parte; era o "Pare e pense").** "A role tem `Allow s3:GetObject` em `bora-banners/*`. A bucket policy tem `Deny s3:GetObject` em `bora-banners/rascunhos/*` para a role. Preveja: a role consegue ler `publico/banner-rock.txt`?"
- Esperado: **sim**. O `Deny` só casa com `rascunhos/*`; em `publico/` nada nega, e o `Allow` da role vale. (O caso do line-up, negado, ele já deduz da regra da 01.04; o passo 7 prova os dois.)
- Erro provável: "não", achando que a bucket policy "fecha o bucket" ou que também precisaria de um `Allow` nela. Pergunte: "o `Resource` do Deny pega `publico/`?".

## Respostas
- **Passo 1:** `arn:aws:sts::000000000000:assumed-role/borashow-app/cambista-robo`. O nome da sessão aparece nas mensagens de erro e na auditoria (bom para o humor e para fixar a 01.05).
- **Passo 2:** imprime `line-up secreto 2028`. A policy `borashow-app-s3` (01.05) dá Get em `bora-banners/*`, e `*` inclui `rascunhos/`.
- **Passo 3:** `BlockPublicAcls`, `IgnorePublicAcls`, `BlockPublicPolicy`, `RestrictPublicBuckets`, todas `true`.
- **💥:** `AccessDenied ... user/emulator is not authorized to perform: s3:PutBucketPolicy on resource: "arn:aws:s3:::bora-banners" because public policies are prevented by the BlockPublicPolicy setting in S3 Block Public Access.` Quem tentou: o admin. Ação: `s3:PutBucketPolicy`. Quem barrou: a trava `BlockPublicPolicy`. Ponto forte: **nem o admin** consegue abrir o bucket sem antes desligar a trava, de propósito, num passo separado (que dá para proibir na conta inteira).
- **Por que é bom** (a fala do Rafa resume; a P3 cobra): bucket aberto por engano é uma das causas mais comuns de vazamento de dados (dados de clientes, backups, chaves). A trava transforma um erro silencioso num erro barulhento.
- **Passo 7:**
  1. `publico/banner-rock.txt` → imprime o texto (a role continua lendo o público: o Deny é cirúrgico);
  2. `get-object` no line-up → `... with an explicit deny in a resource-based policy`;
  3. `ls rascunhos/` → `ListBucket ... with an explicit deny in a resource-based policy`;
  4. `ls publico/` → `ListBucket ... because no identity-based policy allows the s3:ListBucket action`.
- **Checkpoint 7:** 2 e 3 = a bucket policy (Deny). 4 = a role não tem Allow de `ListBucket` (implicitDeny; o `Condition` não casou com `publico/`, então a bucket policy nem entrou na conta). Ótimo momento para lembrar da 00.04: a mensagem diz **quem** barrou.
- **Passo 8:** sem `--resource-policy` → `allowed`; com → `explicitDeny`.
  Por que o 1º não negou: `simulate-principal-policy` simula **as policies do principal**; ele não vai buscar a bucket policy sozinho. Cuidado no trabalho: simulador sem a resource policy dá **falso "allowed"**. Quando houver bucket policy (ou policy de fila, de chave KMS...), entregue-a com `--resource-policy`.
- **🟡 (simulador e `Condition`):** `s3:prefix=rascunhos/` → `explicitDeny` (o Deny casou); `s3:prefix=publico/` → `implicitDeny` (o Deny não casou e a role não tem Allow de `ListBucket` em lugar nenhum). Nenhum é `allowed` porque ninguém deu `ListBucket` à role: a bucket policy só **nega**. Se o aluno esquecer o `--context-entries`, o `ListBucket` dá `implicitDeny` (o Deny com Condition não casa sem o valor): "o simulador não adivinha o prefixo".
- **🟡 (grupo no Principal):** `MalformedPolicy: Invalid principal in policy` (igual à AWS real). Grupo não é identidade que faz requisição: ninguém "é" o grupo; o pedido chega assinado por um usuário ou por uma sessão de role. Grupo serve só para **carregar policies de identidade**. Para pegar todos os produtores na bucket policy, listaríamos os usuários (ou, melhor, daríamos uma role a eles).
- **🔴:** com o Allow extra: `ls publico/` funciona; `ls rascunhos/` → explicit deny; mas `ls s3://bora-banners --recursive` (e até `ls s3://bora-banners/`) mostra `rascunhos/` e o **nome** `lineup-secreto.txt`. O `Condition` olha o **pedido** (o prefixo pedido), não a **resposta**: um pedido sem prefixo não casa com `rascunhos/*`. O conteúdo continua protegido (GetObject negado), mas o nome vaza. Acrescentar `"rascunhos"` (sem barra) à lista **não** resolve: qualquer prefixo mais curto (`r`, `ras`) também não casa e lista o line-up (o `--prefix publ` da 02.02 ensinou isso). Conserto robusto: **inverter a lógica**, negar `ListBucket` **a menos que** o prefixo seja `publico/*`: `"Condition": { "StringNotLike": { "s3:prefix": "publico/*" } }`. Com operador **negado**, chave ausente (listagem sem prefixo) conta como "não casa com `publico/*`", e o Deny vale. Testado no emulador em 2026-12-21 (com Allow de `ListBucket` na bucket policy): `publico/` lista; `r`, `ras`, `rascunhos`, `rascunhos/`, sem prefixo e `--recursive` dão `explicit deny`. Com `StringLike ["rascunhos", "rascunhos/*"]`, o `--prefix ras` ainda listava o line-up. Verificar: o aluno precisa ter tirado o statement extra? Não é obrigatório para o verificar, mas peça (o 02.08 parte do gabarito).
- **P1:** amanhã alguém pode alargar a policy da role (ou anexar outra, ou um dev esperto trocar `rascunhos/` por `*`); o Deny no bucket continua valendo, porque mora **no recurso**, fora do alcance de quem mexe na role, e Deny vence. Precisa de `Principal` porque a bucket policy não está "presa" a nenhuma identidade: tem que dizer **a quem** ela se aplica. (Identity-based mora no usuário/grupo/role e responde "o que eu posso"; resource-based mora no recurso e responde "quem pode mexer em mim".)
- **P2 (aplicação, outra conta):** **não** consegue ainda. Entre contas, a requisição precisa de `Allow` dos **dois** lados: a bucket policy da BoraShow deixa entrar (feito), mas a **agência** precisa dar à própria role uma policy de identidade com `s3:GetObject` em `arn:aws:s3:::bora-banners/publico/*` (deixar sair). Quem faz: a agência, na conta dela; a BoraShow não tem como mexer lá. Contraste com o 🔴 de hoje (mesma conta: o `Allow` na bucket policy bastou). Erro provável: "consegue, a bucket policy liberou" (aplicar a regra da mesma conta) ou responder sem o **quem**.
- **P3:** evita que um erro (ou um pedido "prático") exponha o bucket para a internet inteira; mesmo o admin precisa desligar a trava conscientemente. Banner público: URL temporária (02.04) ou, na vida real, CloudFront na frente do bucket fechado.

## Gabarito: infra/s3/bora-banners-policy.json
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AppNaoLeRascunhos",
      "Effect": "Deny",
      "Principal": { "AWS": "arn:aws:iam::000000000000:role/borashow-app" },
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::bora-banners/rascunhos/*"
    },
    {
      "Sid": "AppNaoListaRascunhos",
      "Effect": "Deny",
      "Principal": { "AWS": "arn:aws:iam::000000000000:role/borashow-app" },
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::bora-banners",
      "Condition": { "StringLike": { "s3:prefix": "rascunhos/*" } }
    }
  ]
}
```

## Escada de dicas
- **Leitura, pergunta 2 (antigo Pare e pense):** 1. "Qual regra da 01.04 decide entre Allow e Deny?" 2. "Importa em **qual** policy o Deny está escrito?" 3. Deny explícito casou → negado, venha de onde vier.
- **Passo 1 (assume-role):** 1. "Que `Arn` apareceu?" 2. "Rode só o `aws sts assume-role ...` sem o `read`: deu erro?" 3. Se der `AccessDenied` em `sts:AssumeRole`, a trust não tem o `user/emulator` (a 01.06 colocou): `bash scripts/restaurar.sh 02.05` reaplica.
- **Passo 5 (lacunas):** 1. "Que ação é 'listar'? Qual ARN ela usa?" 2. "Volte no `produtores-leitura.json` da 01.03." 3. `"Action": "s3:ListBucket"`, `"Resource": "arn:aws:s3:::bora-banners"` (sem `/*`).
- **Passo 6 (`MalformedPolicy`):** 1. "O que a mensagem diz exatamente?" 2. `python -m json.tool infra/s3/bora-banners-policy.json` (no Mac pode ser `python3`) 3. Suspeitos: vírgula entre statements, `Resource` com `/*` no `ListBucket` (`Action does not apply to any resource(s) in statement`), `Principal` com typo no ARN (`Invalid principal`).
- **Passo 7 (checkpoint):** 1. "Leia só o **final** de cada erro, depois do `with`/`because`." 2. "`resource-based policy` é qual das duas que você conhece?" 3. "Quem não tem Allow nenhum para `ListBucket`?"
- **Passo 8:** 1. "O que o simulador simula: as policies de **quem**?" 2. "Onde mora a bucket policy? Ele foi buscar lá?"

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `AccessDenied ... BlockPublicPolicy` no passo 6 | o arquivo ainda tem o `"Principal": "*"` do 💥 | faltou trocar o `Principal` no passo 4 (confira com o JSON da aula) |
| `MalformedPolicy: Invalid principal in policy` | ARN da role com typo, ou grupo/role que não existe | conferir com `aws iam get-role --role-name borashow-app` |
| `MalformedPolicy: Missing required field Principal` | copiou um statement da 01.04 (identity-based não tem `Principal`) | acrescentar o `Principal` |
| `app aws ...` lê o line-up mesmo após o passo 6 | `app` está como `user/emulator` (variáveis vazias) **ou** policy não aplicada | `app aws sts get-caller-identity`; `get-bucket-policy` |
| `NoSuchBucketPolicy` no `get-bucket-policy` | o `put` falhou e passou batido | reler a saída do passo 6 |
| `InvalidClientTokenId` / `ExpiredToken` em `app` | emulador religou ou crachá expirou (1 h) | refazer o passo 1 |
| `MalformedPolicy: This policy contains invalid Json` | vírgula sobrando/faltando | `python -m json.tool infra/s3/bora-banners-policy.json` |
| `MalformedPolicy: Action does not apply to any resource(s) in statement` | `ListBucket` com `Resource` `bora-banners/*` (ARN de objeto) | `ListBucket` usa o ARN do **bucket** |
| `MalformedPolicy: Policy has invalid resource` | `Resource` de outro bucket (bucket policy só fala do próprio bucket) | conferir o nome no ARN |
| (no 🔴) `app aws s3 ls s3://bora-banners/rascunhos` sem a barra final é permitido | prefixo `rascunhos` não casa com `rascunhos/*` | explique; acrescentar `"rascunhos"` não resolve (`ras` ainda vaza). Na vida real: lógica invertida, `StringNotLike` `s3:prefix` `publico/*` |

## Fatos do emulador (testados em 2026-12-21)
- `put-bucket-policy` com `"Principal": "*"` → `AccessDenied ... BlockPublicPolicy` (igual à AWS).
- Bucket policy é **aplicada**: Deny para a role vale para todas as sessões dela (`assumed-role/borashow-app/<qualquer>`), com a mensagem `explicit deny in a resource-based policy`. Allow na bucket policy, mesma conta, libera mesmo sem Allow na role.
- `Principal` = grupo → `MalformedPolicy: Invalid principal in policy`. Role inexistente → mesma mensagem. Sem `Principal` → `Missing required field Principal`. Igual à AWS.
- `simulate-principal-policy --resource-policy file://... --context-entries ContextKeyName=s3:prefix,...` funciona (`explicitDeny`). Sem `--resource-policy`, ignora a bucket policy.
- O `Condition` olha o prefixo **pedido**: listagem sem prefixo (`ls s3://bora-banners/`, `--recursive`) não casa com `rascunhos/*` (comportamento igual ao da AWS).
- `StringNotLike` com a chave ausente conta como verdadeiro (o Deny vale), igual à AWS: é o que faz a lógica invertida do 🔴 funcionar.

## Vida real (se o aluno perguntar)
- Por que o Principal é só a role, e não `"*"`? Um Deny para `"*"` em `rascunhos/` trancaria todo mundo, inclusive os admins e a própria Dona Cida, que precisa ler os rascunhos para aprovar. O padrão de mercado: `Deny` para `"*"` **com** `Condition` `ArnNotLike aws:PrincipalArn` listando as roles autorizadas ("todo mundo, menos estes").
- A AWS guarda o `Principal` de role pelo **ID interno** (`AROA...`). Se a role for apagada e recriada com o mesmo nome, a bucket policy passa a mostrar o ID antigo e **não vale** para a role nova: precisa reaplicar.
- Bucket policies servem também para dar acesso a **outra conta** (aí precisa Allow dos dois lados: bucket policy + policy de identidade da outra conta) e para exigir HTTPS (`aws:SecureTransport`).
- CloudFront acessa bucket fechado via **Origin Access Control** (uma bucket policy com `Principal: {"Service": "cloudfront.amazonaws.com"}` + Condition). Só mencionar.

## Notas
- Tempo: o passo 8 ficou só com o par sem/com `--resource-policy` (a lição do falso "allowed"); o `--context-entries` virou 🟡. Se sobrar tempo e o aluno estiver voando, ofereça.
- Ticket BORA-21 (sequência do M01: 01.07 = BORA-16).
- O 💥 é a primeira versão do arquivo: o mesmo arquivo vira a policy certa no passo 4. Se o aluno preferir guardar a pública como lembrança, tudo bem, num arquivo `infra/s3/publica-recusada.json` (o verificar não olha).
- Se o aluno quiser saber como "abrir de verdade": `put-public-access-block` com tudo `false`. Não faça no `bora-banners`. Se ele insistir, num bucket de teste, e apague o bucket depois.
- O 02.08 (boss) parte desta bucket policy: ela precisa terminar só com os 2 statements.

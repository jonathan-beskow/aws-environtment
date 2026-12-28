# 02.05 · Block Public Access e bucket policy

> ⏱️ ~30 min (≈7 de leitura + ≈23 de prática) · 🎯 Colocar a regra de segurança no próprio bucket (resource-based policy) e ver o Block Public Access barrar um bucket público

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.05`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-21** · de: Rafa 🚨
>
> "Pesadelo: o **Cambista Robô** achou um bug na nossa aplicação e está pedindo arquivos ao S3 **através dela**. E a role `borashow-app` lê `bora-banners/*`... inclusive `rascunhos/`! Quero a proteção **no próprio bucket**: não importa que policy alguém dê para a role amanhã, o line-up secreto não sai."
>
> **PS da Dona Cida:** "E já que está mexendo aí, deixa a pasta `publico/` aberta pra todo mundo? Seria tão prático! 🙏"

## 📖 Base teórica

### O problema
Até aqui, toda permissão morou **na identidade**: no usuário, no grupo, na role. Mas quem mexe na role amanhã pode alargá-la sem perceber. O Rafa quer uma regra que mora **no recurso** e vale para quem chegar nele, com a policy que tiver.

### Dois lugares para escrever permissão
| | Identity-based (o M01 inteiro) | Resource-based (hoje) |
|---|---|---|
| Onde mora | no usuário, grupo ou role | no **recurso** (bucket, fila, chave KMS, role...) |
| Pergunta que responde | "o que **eu** posso fazer?" | "**quem** pode mexer **em mim**?" |
| Tem `Principal`? | não: o principal é quem carrega a policy | **sim, obrigatório** |
| Exemplo | `produtores-leitura` | a **bucket policy** do `bora-banners` |

O `Principal` diz **de quem** é a requisição que a regra pega: uma conta, um usuário, uma role, um serviço da AWS, ou `"*"` (todo mundo, inclusive anônimo). É sempre **quem faz** a requisição (o anônimo não assina nada).

🎸 **Na língua da BoraShow:** identity-based é o **crachá** ("entro nas salas A e B"). Resource-based é a **lista colada na porta** ("o crachá da app NÃO entra aqui"). O segurança confere os dois.

### Como a AWS junta as duas
A cada requisição, o S3 avalia **juntas** as policies da identidade e a do bucket, com a regra da 01.04: um `Deny` que casa, venha de onde vier, vence; sem `Deny`, precisa de um `Allow`. A parte nova é **onde** o `Allow` pode estar:
- **Mesma conta:** um `Allow` em **qualquer** lado basta (só na role, ou só na bucket policy).
- **Contas diferentes:** precisa de `Allow` dos **dois** lados: a conta do bucket deixa entrar (bucket policy) **e** a conta de quem chega deixa sair (policy de identidade).

### `Condition`: o `if` do statement
O `Condition` compara uma **chave de contexto** da requisição com um valor. A de hoje: `"StringLike": { "s3:prefix": "rascunhos/*" }`. O `s3:prefix` é o `--prefix` que o pedido de listagem **mandou** (02.02), não o que vem na resposta. Se a requisição nem traz a chave, um operador como `StringLike` não casa.

### Block Public Access: a trava acima das policies
- `BlockPublicPolicy`: recusa **gravar** uma bucket policy pública (a que interessa hoje). "Pública" = dá acesso a `"*"` sem um `Condition` que restrinja.
- As outras 3 (`BlockPublicAcls`, `IgnorePublicAcls`, `RestrictPublicBuckets`) tratam as ACLs (o jeito antigo de abrir arquivo) e as policies públicas que já existam. Elas existem na **conta** e em cada **bucket**, e vale a mais restritiva. Desde 2023, todo bucket nasce com as 4 ligadas.

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| Bucket policy | a resource-based do S3: uma por bucket, em JSON | ACL: o mecanismo antigo, objeto a objeto |
| `Principal` | **de quem** é a requisição | `Resource`: **em que** ela mexe |
| Chave de contexto | dado da **requisição** (`s3:prefix`, `aws:SourceIp`...) | dado da resposta ou do objeto |
| Block Public Access | uma trava que recusa o "público" | uma policy: ele não dá permissão a ninguém |

### O que costuma dar errado
- `MalformedPolicy` citando o `Principal` → ou faltou o campo (statement copiado de uma identity-based), ou o valor não é algo que **faz** requisições (ARN com erro, ou um tipo de identidade que não pode ser `Principal`).
- `MalformedPolicy` citando `Action` × `Resource` → a ação não combina com o tipo de ARN (ação de **bucket** com ARN de **objeto**, ou o contrário; lembra da 01.03?).
- `AccessDenied` → a mensagem termina dizendo **que tipo de policy** decidiu. Leia sempre o final antes de mexer em qualquer coisa.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. Vire a aplicação.** Você não vai explorar bug nenhum: vai usar o crachá da app **direto no terminal**, que é exatamente o poder que o Cambista teria explorando o bug. Você, o admin `user/emulator`, está na trust da role desde a 01.06:

```bash
read -r ROLE_ID ROLE_SECRET ROLE_TOKEN <<< "$(aws sts assume-role \
  --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name cambista-robo \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)"
app() { AWS_ACCESS_KEY_ID=$ROLE_ID AWS_SECRET_ACCESS_KEY=$ROLE_SECRET AWS_SESSION_TOKEN=$ROLE_TOKEN "$@"; }
app aws sts get-caller-identity
```

> 🐚 É o mesmo `app()` da 02.04: o crachá vale **só na linha** que começa com `app`; `aws ...` sem ele continua sendo você, o admin. Só mudou o `--role-session-name`.

> ✋ Apareceu `assumed-role/borashow-app/cambista-robo`? Se apareceu `user/emulator`, as variáveis ficaram vazias: refaça o passo 1.

**2. O vazamento:**

```bash
app aws s3 cp s3://bora-banners/rascunhos/lineup-secreto.txt -
```

😱 A role lê. Deixe este terminal aberto: você vai repetir o comando no fim.

**3. Conheça o guarda da porta**, o **Block Public Access**:

```bash
aws s3api get-public-access-block --bucket bora-banners
```

Quatro travas, todas `true`: as 4 da Base teórica. Repare que esta é a configuração **do bucket**; a da conta fica num lugar à parte, e vale a mais restritiva das duas.

## 💥 Quebre de propósito: o pedido da Dona Cida

Crie a pasta `infra/s3/` e, dentro dela, o arquivo `bora-banners-policy.json` com o que a Dona Cida pediu. "Todo mundo" se escreve `"Principal": "*"`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "TodoMundoLePublico",
      "Effect": "Allow",
      "Principal": "*",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::bora-banners/publico/*"
    }
  ]
}
```

Bucket policy se aplica no bucket, pelo `s3api`:

```bash
aws s3api put-bucket-policy --bucket bora-banners --policy file://infra/s3/bora-banners-policy.json
```

Leia a mensagem até o fim: **quem** tentou, **qual ação** e **qual configuração** barrou.

> 💸 **Rafa:** "Viu, Cida? Nem o admin abre sem desligar a trava de propósito. E quem desligar vai explicar na segunda por que a nossa logo está no jornal. Multa de vazamento custa mais que dez anos de fatura do S3."

Para mostrar banner ao público sem abrir o bucket, você já tem a URL temporária da 02.04. Na vida real, site público vai pelo **CloudFront** (a CDN da AWS), na frente de um bucket **fechado**.

## 🔧 A policy de verdade

**4. Edite o mesmo arquivo**, trocando 4 campos do statement:

- `Sid` → `AppNaoLeRascunhos`
- `Effect` → `Deny`
- `Principal` → `{ "AWS": "arn:aws:iam::000000000000:role/borashow-app" }` (sai o "todo mundo", entra um principal de verdade)
- `Resource` → `arn:aws:s3:::bora-banners/rascunhos/*`

Confira com o resultado:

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
    }
  ]
}
```

**5. O segundo statement é seu.** A app também não pode **listar** `rascunhos/`. Lembra da 01.03? Listar é `s3:ListBucket`, e o recurso dele é o **bucket**, não os arquivos. Mas negar `ListBucket` no bucket inteiro é exagero. Aqui entra a peça nova, o **`Condition`**: o statement só vale **se** o pedido de listagem for para o prefixo `rascunhos/`.

Acrescente no array `Statement` (vírgula entre os dois!) e complete as lacunas:

```json
{
  "Sid": "AppNaoListaRascunhos",
  "Effect": "Deny",
  "Principal": { "AWS": "arn:aws:iam::000000000000:role/borashow-app" },
  "Action": "____",
  "Resource": "____",
  "Condition": { "StringLike": { "s3:prefix": "rascunhos/*" } }
}
```

Leia o `Condition` como um `if`: **se** o `s3:prefix` do pedido casar (`StringLike`, aceita `*`) com `rascunhos/*`, **então** o Deny vale.

**6. Aplique e confira** (como você, o admin, sem `app`: a role não pode mexer em policy, e nem deveria):

```bash
aws s3api put-bucket-policy --bucket bora-banners --policy file://infra/s3/bora-banners-policy.json
aws s3api get-bucket-policy --bucket bora-banners --query Policy --output text
```

## 🧪 A prova

**7. Na prática,** com o crachá do passo 1 (se fechou o terminal, refaça o passo 1). Preveja antes de rodar:

```bash
app aws s3 cp s3://bora-banners/publico/banner-rock.txt -
app aws s3api get-object --bucket bora-banners --key rascunhos/lineup-secreto.txt saida.txt
app aws s3 ls s3://bora-banners/rascunhos/
app aws s3 ls s3://bora-banners/publico/
```

> ✋ **Checkpoint:** compare o **final** das três mensagens de erro. Duas terminam em `with an explicit deny in a resource-based policy`; uma termina em `because no identity-based policy allows`. Quem barrou cada uma: a bucket policy ou a falta de Allow na role?

**8. No simulador.** Preveja: com a bucket policy já aplicada, o que o simulador diz sobre a app ler o line-up? Rode sem e com `--resource-policy`:

```bash
APP=arn:aws:iam::000000000000:role/borashow-app
SEGREDO=arn:aws:s3:::bora-banners/rascunhos/lineup-secreto.txt
aws iam simulate-principal-policy --policy-source-arn $APP --action-names s3:GetObject \
  --resource-arns $SEGREDO --query "EvaluationResults[0].EvalDecision" --output text
aws iam simulate-principal-policy --policy-source-arn $APP --action-names s3:GetObject \
  --resource-arns $SEGREDO --resource-policy file://infra/s3/bora-banners-policy.json \
  --query "EvaluationResults[0].EvalDecision" --output text
```

> ✋ **Checkpoint:** por que o primeiro **não** deu `explicitDeny`, se a bucket policy já estava aplicada? Que cuidado isso pede quando você usar o simulador no trabalho?

## 🏆 Desafio

- 🟡 A Dona Cida pergunta: "dá para pôr o grupo `produtores` no `Principal` de uma bucket policy?" Crie `infra/s3/teste-grupo.json` igual ao do passo 4, mas com `"AWS": "arn:aws:iam::000000000000:group/produtores"`, e tente aplicar no `bora-banners`. Leia o erro (nada muda no bucket) e responda: por que grupo não pode ser `Principal`? Depois apague o arquivo de teste (`rm infra/s3/teste-grupo.json`).
- 🟡 **O simulador e o `Condition`:** o simulador não sabe que prefixo você "pediu"; você conta para ele com `--context-entries`. Rode, depois troque `rascunhos/` por `publico/` e rode de novo. Por que os resultados são diferentes, e por que nenhum dos dois é `allowed`?

  ```bash
  aws iam simulate-principal-policy --policy-source-arn $APP --action-names s3:ListBucket \
    --resource-arns arn:aws:s3:::bora-banners --resource-policy file://infra/s3/bora-banners-policy.json \
    --context-entries ContextKeyName=s3:prefix,ContextKeyValues=rascunhos/,ContextKeyType=string \
    --query "EvaluationResults[0].EvalDecision" --output text
  ```
- 🔴 O Cambista Robô é paciente. Imagine que amanhã a role ganha `s3:ListBucket`. Simule isso acrescentando à bucket policy um terceiro statement `Allow` de `s3:ListBucket` no bucket para a role (na mesma conta, um Allow na bucket policy basta), aplique e rode: `app aws s3 ls s3://bora-banners/publico/`, `app aws s3 ls s3://bora-banners/rascunhos/` e `app aws s3 ls s3://bora-banners --recursive`. 😱 O que o `Condition` deixou escapar, e por quê? Ao terminar, **tire o terceiro statement e reaplique**.

## ✅ Verificar

```bash
bash scripts/verificar.sh 02.05
```

## 🧠 3 perguntas

1. O Rafa quis a regra **no bucket**, e não só na policy da role. Que ameaça a bucket policy segura que a policy da role não segura? E por que ela **precisa** de `Principal`?
2. A Dona Cida fechou parceria com uma agência de marketing, que tem a **própria conta AWS**. O Rafa acrescenta à bucket policy um `Allow s3:GetObject` em `publico/*` para a role da agência e avisa: "pronto, liberado". Preveja: a agência consegue ler? Se não, o que falta, e **quem** (BoraShow ou agência) tem que fazer?
3. O Block Public Access recusou a policy da Dona Cida. Por que isso protege a BoraShow, e como ela mostra banners ao público **sem** bucket aberto?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.05: bucket policy e Block Public Access"
```

> 🔜 **Próxima aula:** protegido contra **ler**. E contra **apagar sem querer**? A Dona Cida vai descobrir do pior jeito. 😬

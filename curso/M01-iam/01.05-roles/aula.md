# 01.05 · Roles: o crachá temporário

> ⏱️ ~30 min (≈6 de leitura + ≈24 de prática) · 🎯 Criar uma role, dizer quem pode assumi-la (trust policy) e usar credenciais temporárias

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.05`.

## 🎫 O ticket

> **BORA-14** · de: Rafa
>
> "A aplicação BoraShow vai precisar enviar banners para o S3. Access key fixa dentro da aplicação? Nem pensar: se vazar, vale para sempre (e a fatura de um vazamento é coisa de tirar o sono). Quero **crachá de visitante**: vale por pouco tempo e só abre as portas certas. E o melhor: o STS que emite o crachá não cobra nada."

## 📖 Base teórica

### O problema: chave fixa é senha que não expira
A access key de usuário (a da 01.03) vale até alguém lembrar de apagá-la. Vazou num log, num commit ou num `.env`? Quem achou entra como você, hoje ou daqui a um ano. A **role** troca "segredo eterno guardado em algum lugar" por "segredo curto, emitido na hora, para quem tem direito".

### Como funciona por baixo
Role é uma **identidade sem credencial própria**: não tem senha nem access key, ninguém faz login nela. Alguém a **assume**, numa chamada `AssumeRole` ao **STS** (Security Token Service, o mesmo do `get-caller-identity`):

1. O chamador (ex.: `user/rafa`) manda ao STS uma requisição assinada com a **chave dele**: "quero a role X, sessão chamada Y".
2. O STS lê a **trust policy** da role: o chamador está no `Principal`, com `sts:AssumeRole`? Se não, `AccessDenied` e fim.
3. O STS gera um trio **novo**: `AccessKeyId`, `SecretAccessKey` e `SessionToken`, mais um `Expiration` (padrão: 1 hora).
4. Requisições assinadas com esse trio chegam como `assumed-role/<role>/<sessão>`, e o IAM avalia **só a permission policy da role**. As permissões do Rafa **não somam**.
5. Passou o `Expiration`, o trio morre sozinho. Ninguém precisa revogar nada.

O `SessionToken` vai em todo pedido (header `X-Amz-Security-Token`) e é por ele que a AWS reconhece a sessão. Sem ele, o par ID + secret do crachá não vale nada.

☕ **Ponte Java:** é o `sudo` (ou o "logar como" de um painel admin): você se identifica como você, mas por um tempo age **só** com as permissões do papel. Também lembra um JWT de vida curta: um servidor confere quem pediu, emite, e o token vale até o `exp`. ⚠️ Lembrete da 01.01: role do IAM **não** é a role do Spring Security.

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| Trust policy | **Quem** pode assumir a role. Tem `Principal`, não tem `Resource` (o recurso é a própria role) | permission policy |
| Permission policy | **O que** a sessão pode fazer. Mesma anatomia da 01.02 | trust policy |
| STS | Emite credenciais temporárias. Não cobra nada | IAM, que guarda as definições (users, roles, policies) |
| Sessão | Uma "vestida" da role; o nome (`--role-session-name`) aparece na auditoria | a role em si, que é permanente |
| Credencial temporária | `AccessKeyId` + `SecretAccessKey` + `SessionToken`, com prazo. Na AWS real a chave começa com `ASIA` | chave fixa de usuário: `AKIA`, duas partes, sem prazo. (No emulador, as duas começam com `EMULATOR`) |

### As duas pontas
Assumir uma role é um aperto de mão: a **trust** precisa aceitar o chamador **e**, em alguns casos, o chamador precisa de `Allow sts:AssumeRole` na policy **dele**. Quando a trust cita o **ARN exato** de um usuário da mesma conta (como hoje), ela basta. Quando cita a **conta inteira** (`arn:aws:iam::123456789012:root`) ou outra conta, as duas pontas são exigidas. (O emulador diverge no caso `:root`: deixa assumir só com a trust. Por isso a aula usa o ARN exato.)

### O que costuma dar errado
| Sintoma | Causa |
|---|---|
| `AccessDenied` ao assumir | algum lado do aperto de mão recusou (veja "As duas pontas") |
| `MalformedPolicyDocument` ao criar a role | trust sem `Principal`, ou com `Resource` |
| erro de "token inválido" usando o crachá | o trio chegou incompleto: sem uma das partes, a AWS não reconhece a sessão |
| "com o crachá" responde `user/emulator` | as variáveis ficaram vazias e a cadeia de credenciais (00.06) caiu no arquivo do emulador |

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. A trust policy** em `infra/iam/borashow-app-trust.json` (só o Rafa pode assumir, por enquanto):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "AWS": "arn:aws:iam::000000000000:user/rafa" },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

Repare: tem `Principal` (quem) e não tem `Resource`. O recurso é a própria role.

**2. Crie a role:**

```bash
aws iam create-role --role-name borashow-app \
  --assume-role-policy-document file://infra/iam/borashow-app-trust.json
```

Neste ponto a role existe, mas não pode nada: sem permission policy, tudo é `implicitDeny`.

**3. As permissões** em `infra/iam/borashow-app-s3.json`: **escreva você** uma policy que permita `s3:GetObject` e `s3:PutObject` em `arn:aws:s3:::bora-banners/*`. (Dica: `Action` aceita uma lista: `["s3:GetObject", "s3:PutObject"]`.)

```bash
aws iam create-policy --policy-name borashow-app-s3 \
  --policy-document file://infra/iam/borashow-app-s3.json
aws iam attach-role-policy --role-name borashow-app \
  --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3
```

**4. Vire o Rafa** (o mesmo truque da 01.03; o trecho também está em `referencia/bash-de-bolso.md`):

```bash
read -r RAFA_ID RAFA_SECRET <<< "$(aws iam create-access-key --user-name rafa \
  --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)"
rafa() { AWS_ACCESS_KEY_ID=$RAFA_ID AWS_SECRET_ACCESS_KEY=$RAFA_SECRET "$@"; }
rafa aws sts get-caller-identity
```

Tem que aparecer `user/rafa`.

**5. O Rafa pede o crachá.** Primeiro, veja a resposta inteira:

```bash
rafa aws sts assume-role --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name rafa
```

> ✋ Olhe o bloco `Credentials`: quantas partes tem? E o que diz o `Expiration`?

São as três partes que você viu na Base teórica.

**6. Guarde o crachá em variáveis** e crie o atalho `app`:

```bash
read -r ROLE_ID ROLE_SECRET ROLE_TOKEN <<< "$(rafa aws sts assume-role \
  --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name rafa \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)"
app() { AWS_ACCESS_KEY_ID=$ROLE_ID AWS_SECRET_ACCESS_KEY=$ROLE_SECRET AWS_SESSION_TOKEN=$ROLE_TOKEN "$@"; }
app aws sts get-caller-identity
```

> ✋ **Checkpoint:** apareceu `assumed-role/borashow-app/rafa`? O que é cada um dos três pedaços? (Se apareceu `user/emulator`, as variáveis ficaram vazias: refaça o passo 6.)

**7. Use o crachá.** Preveja antes de rodar:

```bash
echo "novo banner" | app aws s3 cp - s3://bora-banners/app/banner-novo.txt
app aws s3 rb s3://bora-banners
```

## 💥 Quebre de propósito

Agora é o **admin** (você, o `user/emulator`, que pode tudo) que tenta pegar o crachá:

```bash
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name admin
```

Quem barrou: a trust policy ou a permission policy?

> 🏭 **Como isso aparece na vida real:** para Lambda e ECS, o `Principal` da trust é um **serviço**, não uma pessoa:
> ```json
> "Principal": { "Service": "lambda.amazonaws.com" }
> ```
> Ninguém tem chave nenhuma: a AWS assume a role e entrega o crachá para a sua função. Você vai fazer isso no módulo de Lambda.

## 🏆 Desafio

- 🟡 Com o crachá da `borashow-app`, tente `app aws iam list-users`. O que acontece, e por quê?
- 🔴 Peça um crachá que dure só 15 minutos (`--duration-seconds 900`) e confira o `Expiration`. Por que crachás curtos são melhores?

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.05
```

## 🧠 3 perguntas

1. Qual a diferença entre a trust policy e a permission policy de uma role?
2. A Lambda de envio de e-mails da BoraShow precisa ler uma fila. Quem você coloca no `Principal` da trust policy da role dela?
3. O Rafa assumiu a role às 9h00 (crachá de 1 hora). Às 9h40, a Dona Cida tira o Rafa da trust policy. O crachá que ele **já tem** ainda funciona às 9h45?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.05: roles e credenciais temporárias"
```

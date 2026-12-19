# 01.05 · Roles: o crachá temporário

> ⏱️ ~20 min · 🎯 Criar uma role, dizer quem pode assumi-la (trust policy) e usar credenciais temporárias

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.05`.

## 🎫 O ticket

> **BORA-14** · de: Rafa
>
> "A aplicação BoraShow vai precisar enviar banners para o S3. Access key fixa dentro da aplicação? Nem pensar: se vazar, vale para sempre (e a fatura de um vazamento é coisa de tirar o sono). Quero **crachá de visitante**: vale por pouco tempo e só abre as portas certas. E o melhor: o STS que emite o crachá não cobra nada."

## 🎟️ Role em 3 ideias

- **Role** é uma identidade **sem senha**: ninguém faz login nela. Alguém **assume** a role e recebe credenciais **temporárias** (expiram, em geral, em 1 hora).
- Toda role tem duas policies:
  - **Trust policy**: **quem** pode assumir (o "porteiro").
  - **Permission policy**: **o que** a role pode fazer depois de assumida.
- Quem entrega as credenciais temporárias é o **STS** (Security Token Service), o mesmo do `get-caller-identity`.

☕ **Ponte Java:** é como `sudo` ou "logar como" num sistema: você continua sendo você, mas por um tempo age com as permissões de outro papel.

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

Credencial temporária tem **três** partes. A terceira, o `SessionToken`, prova que é um crachá válido e emitido pelo STS.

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

Quem barrou: a trust policy ou a permission policy? Nem o admin entra se não estiver no `Principal`.

> 🏭 **Como isso aparece na vida real:** para Lambda e ECS, o `Principal` da trust é um **serviço**, não uma pessoa:
> ```json
> "Principal": { "Service": "lambda.amazonaws.com" }
> ```
> Ninguém tem chave nenhuma: a AWS assume a role e entrega o crachá para a sua função. Você vai fazer isso no módulo de Lambda.
>
> E quando a trust cita a **conta inteira** (`arn:aws:iam::123456789012:root`) ou outra conta, vira um aperto de mão: quem assume **também** precisa de um `Allow sts:AssumeRole` na própria policy. Citando o ARN exato do usuário, na mesma conta, como hoje, a trust basta.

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
3. Quais são as três partes de uma credencial temporária?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.05: roles e credenciais temporárias"
```

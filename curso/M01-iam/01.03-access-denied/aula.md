# 01.03 · AccessDenied de verdade

> ⏱️ ~20 min · 🎯 Agir como outro usuário, tomar um AccessDenied real e corrigir a policy com uma nova versão

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.03`.

## 🎫 O ticket

> **BORA-12** · de: Dona Cida
>
> "Simulador é bonito, mas eu quero **usar**! E aliás, eu não sei o nome dos arquivos de cor... preciso pelo menos **ver a lista** dos banners."

## ⌨️ Mão na massa

**1. Como admin, crie o bucket e dois arquivos** (S3 tem módulo próprio; por enquanto é só um "HD na nuvem"):

```bash
aws s3 mb s3://bora-banners
echo "banner do Rock in Bora" | aws s3 cp - s3://bora-banners/publico/banner-rock.txt
echo "line-up secreto 2028" | aws s3 cp - s3://bora-banners/rascunhos/lineup-secreto.txt
```

O `-` no `cp` significa "leia da entrada", que aqui é o texto do `echo`.

**2. Crie uma access key para a Dona Cida e vire ela.** Desta vez a chave vai **só para variáveis do terminal**, nunca para a tela ou para um arquivo:

```bash
read -r CIDA_ID CIDA_SECRET <<< "$(aws iam create-access-key --user-name dona-cida \
  --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)"
cida() { AWS_ACCESS_KEY_ID=$CIDA_ID AWS_SECRET_ACCESS_KEY=$CIDA_SECRET "$@"; }
cida aws sts get-caller-identity
```

> 🐚 **Bash de bolso** (tem mais em `referencia/bash-de-bolso.md`):
> - `read -r A B <<< "texto"` separa o texto em duas variáveis, `A` e `B`.
> - `VAR=valor comando` cria a variável **só para aquele comando**.
> - `cida() { ...; "$@"; }` é uma função: `cida aws s3 ls` vira `AWS_ACCESS_KEY_ID=... aws s3 ls`. O `"$@"` repassa tudo o que veio depois de `cida`.

☕ **Por que as variáveis vencem o arquivo de credenciais do emulador?** É a cadeia de credenciais da 00.06: **variáveis de ambiente vêm antes do arquivo**.

> ✋ **Checkpoint obrigatório:** o `Arn` mostrou `user/dona-cida`? Se mostrou `user/emulator`, as variáveis ficaram vazias e você está como **admin**: refaça o passo 2 antes de continuar.
>
> E pense: se o **Cambista Robô** pegasse essa chave, o que ele conseguiria fazer hoje? (Resposta: só o que a policy da Dona Cida permite. É por isso que permissão mínima importa.)

**3. Preveja cada resultado antes de rodar:**

```bash
cida aws s3 cp s3://bora-banners/publico/banner-rock.txt -
cida aws s3 ls
echo "hackeado" | cida aws s3 cp - s3://bora-banners/publico/banner-rock.txt
cida aws s3 ls s3://bora-banners/publico/
```

Leia cada `AccessDenied` com calma: **quem** tentou, **qual ação** e em **qual recurso**.

> ✋ Baixar funcionou, mas **listar** o bucket não. Qual ação apareceu na mensagem? Por que a policy não cobre?

## 🔧 Corrigindo: versões de policy

Listar é a ação `s3:ListBucket`, e o recurso dela é o **bucket** (`arn:aws:s3:::bora-banners`), não os arquivos (`bora-banners/*`).

**4.** Edite `infra/iam/produtores-leitura.json` e acrescente um **segundo statement** no array `Statement` (atenção à vírgula entre os dois):

```json
{
  "Effect": "Allow",
  "Action": "s3:ListBucket",
  "Resource": "arn:aws:s3:::bora-banners"
}
```

**5.** Uma policy *customer managed* não é editada: ganha **versões** (como commits; a AWS guarda até 5):

```bash
aws iam create-policy-version \
  --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura \
  --policy-document file://infra/iam/produtores-leitura.json --set-as-default
```

**6.** Teste de novo:

```bash
cida aws s3 ls s3://bora-banners/publico/
```

## 🏆 Desafio

- 🟡 Liste as versões da policy (`list-policy-versions`). Qual é a padrão?
- 🔴 A Dona Cida consegue listar a pasta `rascunhos/`? E **ler** o line-up secreto? Teste. 😱 (Guarde o susto: a próxima aula resolve isso.)

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.03
```

## 🧠 3 perguntas

1. Por que `s3:ListBucket` usa o ARN do bucket e `s3:GetObject` usa `bucket/*`?
2. Seu colega salvou a access key num `config.txt` "para não perder" e deu commit. O que pode acontecer, e o que você faz agora?
3. Por que a AWS cria versões de policy em vez de deixar editar a policy direto?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.03: AccessDenied e versões de policy"
```

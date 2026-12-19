# 00.02 · Seu primeiro comando AWS

> ⏱️ ~20 min · 🎯 Entender a anatomia de um comando, ler um ARN e guardar configuração no Parameter Store

**Antes de começar:** `bash scripts/emulador.sh` e `source scripts/ambiente.sh`.

## 🎫 O ticket

> **BORA-1** · de: Dona Cida
>
> "O Rafa disse que a configuração do site (mensagem de boas-vindas, cidade do show...) não pode ficar escondida no código. Tem um tal de 'Parameter Store'. Consegue guardar a mensagem de boas-vindas lá?"

## ☕ Ponte Java

O **SSM Parameter Store** é um `application.properties` na nuvem: chave → valor, organizado em "pastas" (`/borashow/...`) e com histórico de versões.

## 📐 A anatomia de todo comando

```
aws  <serviço>  <operação>         --parâmetro valor
aws  sts        get-caller-identity
aws  ssm        put-parameter      --name /borashow/boas-vindas --value "..."
```

O serviço é a "API" e a operação é o "endpoint". Aprendeu esse formato, aprendeu a usar qualquer serviço da AWS.

## ⌨️ Mão na massa

**1. Quem sou eu, em 3 formatos:**

```bash
aws sts get-caller-identity
aws sts get-caller-identity --output table
aws sts get-caller-identity --output text
```

**2. Leia o ARN** (Amazon Resource Name, o "nome completo" de qualquer recurso):

```
arn : aws : iam :          : 000000000000 : user/emulator
      ^     ^      ^ vazio    ^ conta        ^ recurso
      |     serviço (IAM)
      partição
```

A região está vazia porque o IAM é um serviço **global**: um usuário vale em todas as regiões.

**3. Guarde a mensagem de boas-vindas:**

```bash
aws ssm put-parameter --name /borashow/boas-vindas --value "Bora pro show!" --type String
```

**4. Leia de volta:**

```bash
aws ssm get-parameter --name /borashow/boas-vindas
```

> ✋ **Checkpoint:** olhe o `ARN` do parâmetro na resposta. O que apareceu nele que **não** apareceu no ARN do usuário? Por quê?

**5. A Dona Cida mudou de ideia** e agora quer "Bora pro show! 🎸". Tente gravar de novo com o mesmo comando do passo 3, só trocando o valor... e leia o erro.

Para sobrescrever de propósito, acrescente `--overwrite`:

```bash
aws ssm put-parameter --name /borashow/boas-vindas --value "Bora pro show! 🎸" --type String --overwrite
aws ssm get-parameter --name /borashow/boas-vindas
```

Repare no campo `Version`.

## 🏆 Desafio

- 🟢 Crie `/borashow/cidade` com o valor `Sao Paulo` e `/borashow/artista` com `Os Paralamas da Nuvem`.
- 🟡 Liste tudo que existe debaixo de `/borashow` com **um** comando. Dica: procure uma operação com "by-path" em `aws ssm help` (aperte `q` para sair da ajuda).
- 🔴 Guarde um segredo do jeito certo: crie `/borashow/segredo-teste` com `--type SecureString`. Leia com `get-parameter` normal e depois acrescentando `--with-decryption`. Qual a diferença?

## ✅ Verificar

```bash
bash scripts/verificar.sh 00.02
```

## 🧠 3 perguntas

1. Num ARN, o que significam o 4º e o 5º campos?
2. Por que a AWS não deixa você sobrescrever um parâmetro sem o `--overwrite`?
3. Que tipo de coisa da BoraShow você guardaria no Parameter Store? E o que **não** guardaria lá como `String` simples?

## 📦 Commit

Escreva sua linha no `DIARIO.md` e:

```bash
git add -A && git commit -m "aula 00.02: primeiro comando e Parameter Store"
```

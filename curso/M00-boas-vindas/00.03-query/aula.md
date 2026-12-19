# 00.03 · Filtrando respostas com `--query`

> ⏱️ ~20 min · 🎯 Extrair do JSON da AWS só o que interessa e guardar em variáveis

**Antes de começar:** emulador ligado, `source scripts/ambiente.sh` e, se religou o emulador, `bash scripts/restaurar.sh 00.03`.

## 🎫 O ticket

> **BORA-2** · de: Rafa (CTO)
>
> "Vou automatizar umas coisas em script. Não quero ler JSON gigante: quero **só o valor**. Me mostra como?"

## ☕ Ponte Java

`--query` usa uma linguagem chamada **JMESPath**. Pense num `stream()` aplicado ao JSON da resposta:

| Java Stream | JMESPath |
|---|---|
| `obj.getParameter().getValue()` | `Parameter.Value` |
| `lista.stream().map(p -> p.getName())` | `Parameters[].Name` |
| `.filter(p -> p.getName().equals("x"))` | `Parameters[?Name=='x']` |
| `lista.size()` | `length(Parameters)` |

## ⌨️ Mão na massa

**1. Só um campo:**

```bash
aws sts get-caller-identity --query Account
aws sts get-caller-identity --query Account --output text
```

> ✋ Qual a diferença entre as duas saídas? Qual é melhor para um script?

**2. Campo aninhado:**

```bash
aws ssm get-parameter --name /borashow/boas-vindas --query Parameter.Value --output text
```

**3. Listas: o `[]` "passa por todos os itens":**

```bash
aws ssm get-parameters-by-path --path /borashow --query "Parameters[].Name"
aws ssm get-parameters-by-path --path /borashow --query "Parameters[].[Name,Value]" --output table
```

Repare: o `by-path` traz só o **primeiro nível** debaixo de `/borashow`. Para descer em todas as "subpastas", acrescente `--recursive`.

**4. Filtro:**

```bash
aws ssm get-parameters-by-path --path /borashow --query "Parameters[?Name=='/borashow/cidade'].Value" --output text
```

Repare nas aspas: duplas por fora (para o terminal) e simples por dentro (para o JMESPath).

**5. Guardando numa variável** (é aqui que o `--query` brilha):

```bash
CONTA=$(aws sts get-caller-identity --query Account --output text)
echo "Estou trabalhando na conta $CONTA"
```

🐚 **Bash de bolso:** `$(comando)` roda o comando e "cola" a saída dele ali. E em `CONTA=...` **não pode ter espaço** em volta do `=` (com espaço, o bash acha que `CONTA` é um comando). A variável vale só neste terminal.

> ✋ **Checkpoint:** por que esse hábito (conferir a conta) é importante quando você tem acesso a várias contas AWS no trabalho?

## 🏆 Desafio

A Dona Cida quer os preços dos setores no Parameter Store:

- 🟢 Crie `/borashow/setores/pista` = `250`, `/borashow/setores/premium` = `480` e `/borashow/setores/camarote` = `900`.
- 🟡 Com **um** comando, mostre quantos setores existem (dica: `length(...)` com `--path /borashow/setores`).
- 🔴 Mostre só os **nomes** dos setores, em ordem alfabética (dica: procure `sort_by` ou `sort` no JMESPath).

## ✅ Verificar

```bash
bash scripts/verificar.sh 00.03
```

## 🧠 3 perguntas

1. Para que serve o `[]` em `Parameters[].Name`?
2. Por que `--output text` é o formato preferido dentro de scripts?
3. Escreva de cabeça um `--query` que pegue o `Arn` da resposta do `get-caller-identity`.

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.03: --query e variáveis"
```
(não esqueça sua linha no `DIARIO.md`)

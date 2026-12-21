# 00.04 · Lendo erros como um sênior

> ⏱️ ~20 min · 🎯 Diagnosticar os erros mais comuns da AWS em segundos

**Antes de começar:** emulador ligado + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 00.04`.

## 🎫 O ticket

> **BORA-3** · de: Rafa
>
> "Dev bom não é o que não erra: é o que lê a mensagem de erro e sabe onde olhar. Hoje é dia de quebrar coisas. 🔨"

## 🔬 A anatomia de um erro da AWS

```
An error occurred (ParameterNotFound) when calling the GetParameter operation: ...
                   ^ código do erro               ^ operação chamada         ^ detalhes
```

Os erros vêm de três lugares diferentes, e saber qual é metade do diagnóstico:

| Onde nasceu | Exemplo | Significa |
|---|---|---|
| 🖥️ No próprio CLI | `(ParamValidation)`, `Invalid choice`, `the following arguments are required` | o comando está errado; nem chegou na AWS |
| 🔌 Na conexão | `Could not connect to the endpoint URL` | ninguém respondeu (emulador desligado? internet?) |
| ☁️ Na AWS | `(ParameterNotFound) when calling the GetParameter operation` | a AWS recebeu, entendeu e recusou |

🔎 **A pista que não falha:** tem `when calling the XYZ operation`? A requisição chegou e a AWS respondeu (☁️). Não tem, e no fim aparece o bloco `usage: aws ...`? O CLI barrou antes de sair (🖥️). Cuidado: o CLI novo também põe um código entre parênteses nos erros dele, como `(ParamValidation)`, então os parênteses sozinhos não provam nada.

## ⌨️ Mão na massa: preveja, rode, leia

Para cada comando: **1)** diga em voz alta o que vai acontecer **2)** rode **3)** classifique (🖥️, 🔌 ou ☁️).

```bash
aws stss get-caller-identity
```

```bash
aws ssm get-parameter
```

```bash
aws ssm get-parameter --name /borashow/nao-existe
```

```bash
aws ssm put-parameter --name /borashow/cidade --value "Rio" --type String
```

**Raio-X do que o CLI faz de verdade:**

```bash
aws sts get-caller-identity --debug 2>&1 | grep -i "https://127"
```

🐚 O `--debug` escreve um log enorme na saída de **erro**. O `2>&1` junta a saída de erro com a normal, e o `| grep` filtra só as linhas que interessam.

> ✋ **Checkpoint:** o que essa saída prova sobre o "tudo é API" da aula 00.01?

**O erro mais perigoso é o que não aparece.** Vamos simular um terminal sem credenciais, **sem sair do emulador**: apague só a variável das credenciais, e só para este comando:

```bash
AWS_SHARED_CREDENTIALS_FILE= aws sts get-caller-identity
```

🐚 `VAR= comando` zera a variável **só para aquele comando**. O endpoint continua sendo o emulador, então é seguro.

Resultado: `(NoCredentials) Unable to locate credentials`. Sem chave, o CLI não consegue assinar (SigV4) a requisição, e ela nem sai (🖥️).

Agora o perigo de verdade: num terminal **sem** o `ambiente.sh`, numa máquina com credenciais reais (como um Mac de trabalho), **não aparece erro nenhum**. O comando funciona, na conta da empresa. Por isso todo comando do curso começa com `source scripts/ambiente.sh`, e a conta certa é sempre `000000000000`.

> ⚠️ Nunca abra um terminal sem `ambiente.sh` "só para ver o erro". Para simular falta de configuração, apague a variável no próprio comando, como acima.

## 🏆 Desafio: comece sua colinha de erros

Crie o arquivo `referencia/meus-erros.md` com uma tabela dos erros de hoje. Você vai aumentá-la o curso inteiro:

```markdown
| Erro | Onde nasceu | Causa | Como resolver |
|---|---|---|---|
| ParameterNotFound | ☁️ AWS | ... | ... |
```

- 🟢 Pelo menos 3 linhas (incluindo `ParameterNotFound`).
- 🟡 Inclua também estes dois, que você **ainda vai encontrar** (deduza a causa):
  - `Could not connect to the endpoint URL: "https://127.0.0.1:9297/"`
  - `The security token included in the request is invalid` (dica: o que muda toda vez que o emulador religa?)

## ✅ Verificar

```bash
bash scripts/verificar.sh 00.04
```

## 🧠 3 perguntas

1. O erro `the following arguments are required: --name` chegou a ir para a AWS? Como você sabe?
2. Para que serve o `--debug`?
3. Qual o primeiro comando que você roda antes de criar ou apagar qualquer coisa? Por quê?

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.04: lendo erros da AWS"
```

# 01.02 · Sua primeira policy

> ⏱️ ~20 min · 🎯 Escrever uma policy em JSON, dar a um grupo e testar no simulador

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.02`.

## 🎫 O ticket

> **BORA-11** · de: Dona Cida
>
> "Eu preciso baixar os banners dos shows que ficam no bucket `bora-banners`. Só baixar! Não quero nem chance de apagar nada sem querer."

## 📜 Anatomia de uma policy

Uma **policy** é um documento JSON que diz o que pode e o que não pode:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::bora-banners/*"
    }
  ]
}
```

| Campo | Pergunta que responde |
|---|---|
| `Effect` | permite (`Allow`) ou nega (`Deny`)? |
| `Action` | qual operação da API? (`serviço:Operação`) |
| `Resource` | em qual recurso (ARN)? `bora-banners/*` = todos os arquivos do bucket |
| `Version` | versão da *linguagem* de policy. É sempre `2012-10-17` (não é data sua!) |

☕ **Ponte Java:** é como `@PreAuthorize("hasPermission(#arquivo, 's3:GetObject')")`: **ação e recurso**, os dois. Só que declarado fora do código e aplicado pela AWS em toda requisição.

**Três tipos de policy que você vai ver por aí:**
- **Customer managed:** você cria, reaproveita em vários usuários/grupos e tem versões. É a de hoje.
- **AWS managed:** prontas, mantidas pela AWS (ex.: `ReadOnlyAccess`, `AdministratorAccess`). Práticas, mas costumam dar permissão demais.
- **Inline:** grudada numa única identidade, sem reaproveitamento nem versões. Use pouco.

## ⌨️ Mão na massa

**1. Crie o arquivo** `infra/iam/produtores-leitura.json` (crie as pastas `infra/iam/` na raiz do repositório) com o JSON acima.

**2. Crie a policy na AWS:**

```bash
aws iam create-policy --policy-name produtores-leitura \
  --policy-document file://infra/iam/produtores-leitura.json
```

O `file://` faz o CLI ler o JSON do arquivo (caminho relativo à pasta onde você está).

**3. Dê a policy ao grupo:**

```bash
aws iam attach-group-policy --group-name produtores \
  --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura
```

> ✋ **Checkpoint:** a policy foi dada ao **grupo**. A Dona Cida tem essa permissão? Por quê?

**4. Teste no simulador** (pergunta para a AWS "se a Dona Cida tentasse X, podia?" sem fazer nada de verdade):

```bash
CIDA=arn:aws:iam::000000000000:user/dona-cida

aws iam simulate-principal-policy --policy-source-arn $CIDA \
  --action-names s3:GetObject --resource-arns arn:aws:s3:::bora-banners/publico/banner.png \
  --query "EvaluationResults[].[EvalActionName,EvalDecision]" --output table
```

Agora troque a ação para `s3:PutObject` (enviar arquivo) e rode de novo.

> ✋ Que resultado veio? O que significa `implicitDeny`?

Curiosidade: o bucket `bora-banners` **nem existe** ainda! O IAM não se importa: a policy fala de ARNs, e o simulador só avalia as regras.

## 🏆 Desafio

- 🟢 Simule `s3:GetObject` num **outro** bucket (`arn:aws:s3:::bora-financeiro/planilha.xlsx`). Explique o resultado.
- 🟡 Simule `s3:DeleteObject` e `s3:GetObject` **num único comando** (dica: `--action-names` aceita mais de uma ação separada por espaço).

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.02
```

## 🧠 3 perguntas

1. O que significa `bora-banners/*` no `Resource`?
2. Qual a diferença entre `implicitDeny` e um `Deny` escrito na policy? (Chute; a resposta completa vem na 01.04.)
3. Por que guardar a policy num arquivo do repositório em vez de colar o JSON direto no terminal?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.02: primeira policy IAM"
```

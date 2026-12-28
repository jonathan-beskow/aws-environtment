# 01.02 · Sua primeira policy

> ⏱️ ~30 min (≈6 de leitura + ≈22 de prática) · 🎯 Escrever uma policy em JSON, dar a um grupo e testar no simulador

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.02`.

## 🎫 O ticket

> **BORA-11** · de: Dona Cida
>
> "Eu preciso baixar os banners dos shows que ficam no bucket `bora-banners`. Só baixar! Não quero nem chance de apagar nada sem querer."

## 📖 Base teórica

### O problema

A Dona Cida já existe e já está no grupo `produtores`, mas não pode nada (a 01.01). Falta escrever **o que** ela pode, num formato que a AWS consiga avaliar sozinha, em toda requisição, sem ninguém do time no meio. Esse formato é a **policy**: um documento JSON, guardado no IAM como um objeto com ARN próprio.
☕ **Ponte Java:** é um `@PreAuthorize("hasPermission(#arquivo, 's3:GetObject')")`: **ação e recurso**, os dois. Só que declarado fora do código e aplicado pela AWS em toda requisição.

### Anatomia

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
| `Version` | versão da **linguagem** de policy. É sempre `2012-10-17` (não é data sua!) |
| `Statement` | lista de regras; cada uma é avaliada sozinha |
| `Effect` | permite (`Allow`) ou nega (`Deny`, a 01.04)? |
| `Action` | qual operação da API? `serviço:Operação`; aceita `*` (`s3:Get*`) |
| `Resource` | em qual recurso (ARN)? `bora-banners/*` = todo objeto do bucket |
| `Condition` | opcional: **quando** vale (IP, MFA, prefixo...). Aparece no módulo de S3 |

### Como funciona por baixo

1. `create-policy` guarda o documento como um objeto: `arn:aws:iam::000000000000:policy/produtores-leitura`. Sozinha, ela não vale para ninguém.
2. `attach-group-policy` cria um **vínculo** (não uma cópia) entre a policy e o grupo, como uma tabela de junção N:N no JPA. Uma mesma policy pode estar ligada a vários grupos, usuários e roles.
3. Numa requisição da Dona Cida, a AWS junta as policies **dela** e as de **cada grupo** dela, e procura um statement cujo `Action` e `Resource` casem com o pedido.
4. O simulador (`simulate-principal-policy`) roda essa mesma avaliação **sem executar** a ação: não chama o S3, nem precisa que o recurso exista. É o jeito seguro de testar uma policy antes de alguém tomar um erro em produção.

### Vocabulário: tipos de policy

Todas as de hoje são **identity-based**: presas a um usuário, grupo ou role. A outra família, **resource-based** (presa no próprio recurso, como um bucket), vem no módulo de S3.

| Tipo | Quem mantém | Quando usar |
|---|---|---|
| **AWS managed** | a AWS (`ReadOnlyAccess`, `AdministratorAccess`) | prática, mas costuma dar permissão demais, e a AWS atualiza o conteúdo quando quer |
| **Customer managed** | você; reaproveitável e com versões | o padrão no dia a dia. A de hoje |
| **Inline** | grudada numa única identidade, sem versões | raramente: some junto com a identidade e não é reaproveitada por ninguém |

### O que costuma dar errado

- **Erro de formato × erro de conteúdo**: JSON inválido (vírgula sobrando, aspas curvas, arquivo salvo com BOM) é recusado já no `create-policy`. Uma policy válida mas errada é aceita em silêncio: o IAM não sabe o que você **quis** dizer, e o problema só aparece na hora de usar (ou no simulador).
- **Casamento literal**: `Action` e `Resource` casam por texto, com `*` como curinga, não por intenção. `s3:GetObject` não cobre `s3:GetObjectVersion`, e um ARN com uma letra trocada é outro recurso. Quando a decisão surpreender, compare letra por letra.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. Crie o arquivo** `infra/iam/produtores-leitura.json` (crie as pastas `infra/iam/` na raiz do repositório) com o JSON acima.

**2. Crie a policy na AWS:**

```bash
aws iam create-policy --policy-name produtores-leitura \
  --policy-document file://infra/iam/produtores-leitura.json
```

O `file://` faz o CLI ler o JSON do arquivo (caminho relativo à pasta onde você está).

Repare no `Arn` da policy na resposta: a policy agora existe como objeto, mas ainda não vale para ninguém. É esse ARN que você usa no passo 3.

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

1. Com `Resource: arn:aws:s3:::bora-banners/*`, o que o simulador responde para `s3:GetObject` em `arn:aws:s3:::bora-banners/publico/banner.png`? E em `arn:aws:s3:::bora-banners` (o bucket, sem barra)? Por quê?
2. Qual a diferença entre `implicitDeny` e um `Deny` escrito na policy? (Chute; a resposta completa vem na 01.04.)
3. Por que guardar a policy num arquivo do repositório em vez de colar o JSON direto no terminal?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.02: primeira policy IAM"
```

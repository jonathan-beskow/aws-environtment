# 01.04 · Deny sempre vence

> ⏱️ ~20 min · 🎯 Entender como a AWS decide "pode ou não pode" e usar um Deny explícito

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.04`.

## 🎫 O ticket

> **BORA-13** · de: Rafa (urgente 🚨)
>
> "O line-up secreto de 2028 vazou no grupo da família da Dona Cida! Ninguém de produção pode ler **nada** em `rascunhos/`. E não quero depender de alguém lembrar de tirar permissão depois."

## ⚖️ Como a AWS decide

Em toda requisição, a AWS junta **todas** as policies que valem para quem está pedindo (do usuário, dos grupos dele...) e decide assim:

```
1. Algum statement com "Deny" casa com o pedido?   → NEGADO (explicitDeny). Fim.
2. Algum statement com "Allow" casa com o pedido?  → PERMITIDO (allowed).
3. Nenhum dos dois?                                → NEGADO (implicitDeny, o padrão).
```

**Deny explícito vence qualquer Allow**, venha de onde vier.

> Na vida real entram mais camadas nessa conta (SCPs da organização, permission boundaries, policies do próprio recurso). A regra "Deny explícito vence" vale em todas elas.

☕ **Ponte Java:** é como uma regra de segurança que roda antes de todas as outras e diz "aqui não, e ponto". Nenhum `permitAll()` vence ela.

> ✋ **Pare e pense:** a Dona Cida tem `Allow s3:GetObject` em `bora-banners/*`. Se você colocar um `Deny s3:GetObject` em `bora-banners/rascunhos/*`, o que acontece com `publico/banner-rock.txt`? E com `rascunhos/lineup-secreto.txt`?

## ⌨️ Mão na massa

**1. Antes:** confirme o vazamento no simulador:

```bash
CIDA=arn:aws:iam::000000000000:user/dona-cida
aws iam simulate-principal-policy --policy-source-arn $CIDA --action-names s3:GetObject \
  --resource-arns arn:aws:s3:::bora-banners/rascunhos/lineup-secreto.txt \
  --query "EvaluationResults[0].EvalDecision" --output text
```

**2.** Acrescente em `infra/iam/produtores-leitura.json` um terceiro statement, agora com `"Sid"` (um nome para o statement, ótimo para documentar):

```json
{
  "Sid": "NadaDeRascunhos",
  "Effect": "Deny",
  "Action": "s3:GetObject",
  "Resource": "arn:aws:s3:::bora-banners/rascunhos/*"
}
```

**3.** Publique como nova versão padrão (você já sabe o comando da aula passada 😉).

**4. Depois:** rode o simulador do passo 1 de novo. E também para `publico/banner-rock.txt`.

> ✋ **Checkpoint:** quais as duas decisões? Qual a diferença entre `explicitDeny` e `implicitDeny`?

**5. Na prática.** Se o terminal não tem mais as variáveis da aula passada (fechou o terminal ou religou o emulador), recrie a chave e o atalho como na 01.03 (o trecho pronto está em `referencia/bash-de-bolso.md`) e confira com `cida aws sts get-caller-identity`. Depois:

```bash
cida aws s3 cp s3://bora-banners/rascunhos/lineup-secreto.txt -
cida aws s3api get-object --bucket bora-banners --key rascunhos/lineup-secreto.txt saida.txt
```

O `s3 cp` mostra só um `403 Forbidden` seco (ele faz uma checagem antes, sem detalhes). O `s3api get-object` chama a API "crua" e mostra a mensagem completa: procure as palavras **explicit deny**. (Se fosse permitido, o arquivo seria salvo em `saida.txt`, que o git ignora.)

## 🏆 Desafio

- 🟡 Viajou no tempo: liste as versões da policy e **apague a v1** (`delete-policy-version`). Por que a AWS não deixa apagar a versão padrão?
- 🔴 Pense: se o Rafa entrar no grupo `produtores`, ele perde o acesso a `rascunhos/` mesmo que tenha um Allow de admin em outra policy? Justifique com a regra de decisão.

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.04
```

## 🧠 3 perguntas

1. Recite a regra de decisão da AWS em três passos.
2. Por que um Deny explícito é mais seguro que "só não dar Allow" no caso do ticket?
3. Para que serve o `Sid`?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.04: Deny explícito e lógica de avaliação"
```

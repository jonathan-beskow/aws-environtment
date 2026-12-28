# 01.04 · Deny sempre vence

> ⏱️ ~30 min (≈6 de leitura + ≈22 de prática) · 🎯 Entender como a AWS decide "pode ou não pode" e usar um Deny explícito

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.04`.

## 🎫 O ticket

> **BORA-13** · de: Rafa (urgente 🚨)
>
> "O line-up secreto de 2028 vazou no grupo da família da Dona Cida! Ninguém de produção pode ler **nada** em `rascunhos/`. E não quero depender de alguém lembrar de tirar permissão depois."

## 📖 Base teórica

### O problema

Hoje o `Allow s3:GetObject` em `bora-banners/*` inclui `rascunhos/`. Dá para "encolher" o Allow, listando só os prefixos permitidos, e isso resolve **hoje**. Mas o Rafa pediu outra coisa: uma proteção que não dependa de ninguém lembrar de nada daqui a seis meses. Isso não é uma ausência de permissão; é uma **proibição escrita**, um `Deny`.

### Como funciona por baixo: a lógica de avaliação

1. Toda requisição começa **negada** (o implicit deny é o ponto de partida, não um resultado especial).
2. A AWS junta **todas** as policies que valem para o principal: do usuário e de cada grupo dele.
3. Algum statement com `Deny` casa com o pedido? Resultado `explicitDeny`. **Fim**: nenhum Allow é considerado.
4. Senão, algum `Allow` casa? Resultado `allowed`.
5. Senão, fica o ponto de partida: `implicitDeny`.

"Casar" é o mesmo da 01.02: `Action` **e** `Resource` (e `Condition`, se houver) batem com o pedido. Um statement que não casa não participa da decisão, seja Allow ou Deny.

A **ordem** dos statements e das policies não importa. ☕ **Ponte Spring Security:** no `authorizeHttpRequests` a **primeira** regra que casa decide, e a ordem é tudo. No IAM não existe "primeira": qualquer `Deny` que case vence, esteja onde estiver. Nenhum `permitAll()` passa por cima dele.

> Na AWS real entram mais camadas na conta (SCPs da organização, permission boundaries, policies do próprio recurso). A regra "Deny explícito vence" vale em todas.

### Por que desenharam assim

Numa empresa, quem escreve policies são várias pessoas, em momentos diferentes. O time de segurança escreve alguns `Deny` como **guardrails** ("ninguém apaga os logs de auditoria", "ninguém cria recurso fora da região X", muitas vezes com `Condition`). Os times de produto escrevem os `Allow` do dia a dia. Como Deny vence, nenhum Allow escrito depois, por engano ou por pressa, fura um guardrail. ☕ É como um filtro de segurança que roda antes de qualquer controller e que nenhuma anotação no método consegue desligar.

No dia a dia, Deny é a exceção: a maioria das policies só tem Allow. Ele aparece quando o requisito tem um **"nunca"**, como no ticket de hoje.

### Vocabulário

| Termo | O que é | Não confundir com |
|---|---|---|
| `implicitDeny` | nenhum Allow casou | uma proibição: ninguém proibiu, só ninguém permitiu |
| `explicitDeny` | um `Deny` escrito casou | `implicitDeny`: este **não** se resolve com mais Allow |
| `Sid` | um nome opcional para o statement | algo que muda a decisão (não muda nada) |
| Guardrail | um Deny que protege a conta contra Allows futuros | uma permissão: ele só tira, nunca dá |

### O que costuma dar errado

- **Deny largo demais**: um Deny não tem exceção. Tudo o que o `Resource` dele casar fica fechado, inclusive o que outro statement libera. Escreva o Resource do Deny tão estreito quanto o problema.
- **Versão criada, mas não ativada**: o JSON está certo e a decisão não muda. Confira qual é a default (01.03).
- **Erro sem mensagem**: alguns comandos do `aws s3` fazem um `HEAD` antes, e resposta de `HEAD` não tem corpo. Para ler o motivo, chame a API crua (`s3api`).

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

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

Repare: você não tirou nada dos dois `Allow`; só **somou** um `Deny`. Pela lógica de avaliação, isso basta.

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

1. Você apaga o statement `NadaDeRascunhos` **e** o Allow de `GetObject`, deixando só o do `ListBucket`. O que o simulador responde para `rascunhos/lineup-secreto.txt`: `allowed`, `implicitDeny` ou `explicitDeny`? Por quê?
2. Daqui a 6 meses alguém dá `s3:*` em `bora-banners/*` ao grupo `produtores`. Com o seu Deny, o que acontece com `rascunhos/`? E se, em vez do Deny, você só tivesse encolhido o Allow para `publico/*`?
3. Escreva um statement, com um `Sid` que se explique sozinho daqui a um ano, que proíba a Dona Cida de apagar qualquer coisa em `bora-banners`.

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.04: Deny explícito e lógica de avaliação"
```

# 02.06 · Versionamento: o banner apagado sem querer

> ⏱️ ~20 min · 🎯 Ligar o versionamento, entender o delete marker e recuperar um arquivo apagado (e uma versão antiga)

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.06`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000` (o primeiro comando da aula **apaga** um arquivo).

## 🎫 O ticket

> **BORA-22** · de: Dona Cida (em pânico 😭)
>
> "APAGARAM O BANNER DO ROCK IN BORA!!! Tá bom, fui eu. Estava 'faxinando' o bucket e agora o app mostra imagem quebrada. Tem lixeira? Ctrl+Z? Reza braba? Qualquer coisa??"

## ⌨️ Mão na massa

**1. Reproduza o acidente** (exatamente o que a Dona Cida fez):

```bash
aws s3 ls s3://bora-banners/publico/
aws s3 rm s3://bora-banners/publico/rock-in-bora.svg
aws s3 ls s3://bora-banners/publico/
```

**2. Procure a lixeira:**

```bash
aws s3api get-bucket-versioning --bucket bora-banners
aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg
```

O primeiro não imprime **nada**: o versionamento nunca foi ligado neste bucket. O segundo volta sem nenhuma versão. Sem versionamento, `rm` é **para sempre**. O S3 não tem lixeira.

> ✋ **Pare e pense:** sorte que o original está no repositório (`infra/banners/rock-in-bora.svg`, da 02.02). E se não estivesse? Onde mais esse arquivo poderia existir, e você apostaria a BoraShow nisso?

**3. Ligue a rede de proteção** e reponha o banner com o mesmo `cp` da 02.02 (os dois metadados!):

```bash
aws s3api put-bucket-versioning --bucket bora-banners --versioning-configuration Status=Enabled
aws s3api get-bucket-versioning --bucket bora-banners
aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/rock-in-bora.svg \
  --content-type image/svg+xml --metadata evento=rock-in-bora,artista=paralamas-da-nuvem
```

**4. O designer mandou uma versão nova:** abra `infra/banners/rock-in-bora.svg` no editor, troque o fundo `midnightblue` por `darkred` e salve. Envie de novo com **o mesmo `cp`** do passo 3 (seta para cima no terminal 😉). Depois:

```bash
aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg \
  --query "Versions[].[VersionId,IsLatest,LastModified]" --output table
```

> ✋ **Checkpoint:** quantas versões? Qual é a atual (`IsLatest`)? Mesma chave, dois arquivos guardados.

☕ **Ponte Java:** sem versionamento, o bucket é um `Map.put` que sobrescreve. Com versionamento, cada chave vira uma **lista** de versões, e o `get` normal devolve a mais recente. Parece o `@Audited` do Hibernate Envers: toda mudança gera uma revisão.

**5. O acidente, agora com rede:**

```bash
aws s3 rm s3://bora-banners/publico/rock-in-bora.svg
aws s3 ls s3://bora-banners/publico/
aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg
```

Leia o JSON cru: ache a lista `Versions` e a lista `DeleteMarkers`. Quantos itens tem cada uma, e qual item está com `IsLatest: true`?

O `ls` diz que sumiu, mas as duas versões continuam lá. O `rm` só colocou por cima um **delete marker**: uma "versão" vazia que significa "este arquivo foi apagado". Como ele é o `IsLatest`, quem pede o arquivo recebe 404.

☕ É o **soft delete** que você já fez em JPA (`deleted = true` + `@SQLRestriction`): a linha continua no banco, só some das consultas normais.

**6. Desfaça: apague o marcador** (apagar o "apagado").

```bash
MARCADOR=$(aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg \
  --query "DeleteMarkers[?IsLatest].VersionId" --output text)
echo $MARCADOR
aws s3api delete-object --bucket bora-banners --key publico/rock-in-bora.svg --version-id $MARCADOR
aws s3 ls s3://bora-banners/publico/
```

O `[?IsLatest]` é o filtro da 00.03, só que com um campo que já é `true`/`false`: sobra só o marcador que está por cima.

> ✋ **Checkpoint:** o banner voltou?

🌳 **Se preferir git:** versionamento é o `git log` de **um arquivo**. O `s3 rm` é um commit "deleted file" (o histórico fica); `get-object --version-id` é o `git show <sha>:arquivo`; apagar o marcador é desfazer aquele commit. Já o `delete-object --version-id` numa versão **com conteúdo** é um `push --force` que reescreve a história: perda definitiva.

**7. "O azul era mais bonito"** (Dona Cida, claro). Na tabela do passo 4, copie o `VersionId` da linha com `IsLatest` = `False` e baixe aquela versão:

```bash
ANTIGA=COLE_O_VERSION_ID
aws s3api get-object --bucket bora-banners --key publico/rock-in-bora.svg \
  --version-id $ANTIGA saida-antiga.svg
```

Abra o `saida-antiga.svg` no navegador (o git ignora arquivos `saida*`): é o banner azul, de antes da troca. 🎉

## 💥 Quebre de propósito

> **Rafa:** "Peraí. Cada upload vira uma versão nova, e **cada versão é cobrada como um arquivo inteiro**? Desliga isso já!"

```bash
aws s3api put-bucket-versioning --bucket bora-banners --versioning-configuration Status=Disabled
```

Leia o erro. `Disabled` nem é uma opção válida: depois de ligado, o versionamento **nunca mais desliga**. O máximo é **suspender**:

```bash
aws s3api put-bucket-versioning --bucket bora-banners --versioning-configuration Status=Suspended
```

Suspenso, as versões antigas **continuam lá (e continuam sendo cobradas)**; só os próximos uploads param de criar versão. Não resolve o problema do Rafa e ainda tira a rede da Dona Cida. **Religue:**

```bash
aws s3api put-bucket-versioning --bucket bora-banners --versioning-configuration Status=Enabled
```

## 🏆 Desafio

- 🟡 Deixe a versão azul como a atual **sem baixar nada**, usando `copy-object` com `--copy-source "bora-banners/publico/rock-in-bora.svg?versionId=$ANTIGA"`. Quantas versões existem agora? A azul "voltou para o topo" ou virou outra coisa? E o `ContentType` e os metadados, sobreviveram?
- 🔴 Quem, na BoraShow, deveria poder rodar `delete-object --version-id`? Descubra o nome da ação IAM que controla isso (dica: **não** é `s3:DeleteObject`) e escreva, só no papel, o statement de Deny que você colocaria na bucket policy da 02.05. Bônus: o que são **MFA Delete** e **Object Lock**?

## ✅ Verificar

```bash
bash scripts/verificar.sh 02.06
```

## 🧠 3 perguntas

1. `aws s3 rm` **com** e **sem** versionamento: o que acontece com os bytes em cada caso, e como você desfaz o primeiro?
2. **Versionamento não é backup.** Descreva um jeito de perder o banner **mesmo** com o versionamento ligado.
3. Por que o Rafa não consegue "desligar" o versionamento, e qual é o problema de custo que ele tem razão em levantar?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.06: versionamento e delete marker"
```

> 🔜 **Próxima aula:** a rede de proteção funciona. Mas como controlar o custo das versões velhas **sem** perder a rede da Dona Cida? O Rafa vai abrir a fatura... 💸

# 02.06 · Versionamento: o banner apagado sem querer

> ⏱️ ~28 min (≈6 de leitura + ≈22 de prática) · 🎯 Ligar o versionamento, entender o delete marker e recuperar um arquivo apagado (e uma versão antiga)

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.06`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000` (o primeiro comando da aula **apaga** um arquivo).

## 🎫 O ticket

> **BORA-22** · de: Dona Cida (em pânico 😭)
>
> "APAGARAM O BANNER DO ROCK IN BORA!!! Tá bom, fui eu. Estava 'faxinando' o bucket e agora o app mostra imagem quebrada. Tem lixeira? Ctrl+Z? Reza braba? Qualquer coisa??"

## 📖 Base teórica

### O problema
Por padrão, um bucket guarda **uma** versão por chave: gravar de novo **sobrescreve**, e `rm` apaga os bytes. Não existe lixeira. O versionamento muda o modelo: cada chave passa a guardar uma **pilha** de versões.

☕ **Ponte Java:** sem versionamento, o bucket é um `Map<String, byte[]>`, e o `put` sobrescreve. Com versionamento, vira um `Map<String, Deque<Versao>>`, e o `get` normal faz um `peek()` na mais recente.

### Os 3 estados do bucket
| Estado | Upload na mesma chave | `rm` (sem dizer a versão) |
|---|---|---|
| Nunca ligado (o padrão) | sobrescreve | apaga de vez |
| `Enabled` | empilha uma versão nova, com `VersionId` próprio | empilha um **delete marker** |
| `Suspended` | grava com `VersionId` `null`, substituindo a `null` anterior | empilha um delete marker `null` |

Depois de ligado, **nunca volta** a "nunca ligado": a API só aceita `Enabled` e `Suspended`. Suspender não apaga as versões que já existem (nem a fatura delas).

### Como funciona por baixo
1. Cada `PUT` empilha uma versão, que vira a **atual** (`IsLatest`). As anteriores viram **não atuais** (*noncurrent*), intactas.
2. `GET` sem `versionId` devolve a atual; com `versionId`, devolve aquela versão, mesmo antiga.
3. `DELETE` **sem** `versionId` não apaga byte nenhum: empilha um **delete marker**, uma "versão" vazia que quer dizer "apagado". Como ele fica no topo, `GET` e `HEAD` dão **404** e o `ls` esconde a chave.
4. `DELETE` **com** `versionId` remove **aquela** versão de verdade. Se ela for o marker, a de baixo volta a ser a atual ("desapaga"). Se for uma versão com conteúdo, é **definitivo**, e por isso exige uma permissão IAM separada da do `DELETE` normal.
5. Objeto que já existia antes de ligar fica com `VersionId` `null`. Ligar não é retroativo: o que foi apagado antes, se foi.

Exemplo: a chave `contratos/artista.pdf`, num bucket versionado, recebeu 2 uploads e depois um `rm`. A pilha fica assim:

| Posição | `VersionId` | O que é | `IsLatest` |
|---|---|---|---|
| topo | `3Qw9...` | delete marker (o `rm`) | `true` |
| meio | `bT41...` | 2º upload, com conteúdo | `false` |
| base | `Zp0c...` | 1º upload, com conteúdo | `false` |

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| `VersionId` | ID opaco de cada versão, gerado pelo S3 | número sequencial (`v1`, `v2`): não é |
| `IsLatest` | marca o topo da pilha | "a última com conteúdo": pode ser um marker |
| Delete marker | versão vazia que esconde a chave | apagar bytes: eles continuam lá, e pagando |
| Noncurrent | toda versão que não está no topo | versão apagada |

### Por que não é backup
As versões moram no **mesmo bucket**, na mesma conta e região, sob as mesmas permissões. Quem pode apagar versões (ou uma credencial roubada que pode) leva o histórico junto; quem apaga o bucket leva tudo; uma regra de lifecycle (02.07) pode expirar as antigas. Backup de verdade é uma **cópia em outro lugar** (outra conta, outra região) ou um cofre com retenção que nem o admin apaga. Versionamento é o **Ctrl+Z** contra o erro do dia a dia.

### O que costuma dar errado
- "Sumiu" depois de um `rm` com versionamento ligado → olhe a **pilha** (`list-object-versions`), não o `ls`: o `ls` só mostra o topo.
- Erro de argumento no `--version-id` → a variável do terminal que deveria guardar o ID ficou vazia (terminal novo, ou a consulta não achou nada).
- Apagou a versão errada com `--version-id` → não tem Ctrl+Z do Ctrl+Z: confira **qual** ID você está passando antes de rodar.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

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

> ✋ **Checkpoint:** quantas versões? Qual é a atual (`IsLatest`)? Mesma chave, dois arquivos guardados: a pilha do `Deque` da Base teórica, ao vivo.

**5. O acidente, agora com rede:**

```bash
aws s3 rm s3://bora-banners/publico/rock-in-bora.svg
aws s3 ls s3://bora-banners/publico/
aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg
```

Leia o JSON cru: ache a lista `Versions` e a lista `DeleteMarkers`. Quantos itens tem cada uma, e qual item está com `IsLatest: true`?

O `ls` diz que sumiu, mas as duas versões continuam lá, embaixo do delete marker (visto na Base teórica). Confirme o 404 que o app da Dona Cida está recebendo (o `head-object` da 02.02):

```bash
aws s3api head-object --bucket bora-banners --key publico/rock-in-bora.svg
```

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

1. Na faxina de sexta, a Dona Cida roda `aws s3 rm s3://bora-banners/publico/ --recursive` (50 arquivos, versionamento ligado). Preveja: quantos bytes saem do S3, o que o app mostra, e qual é o plano para desfazer os 50 (em palavras, sem comando exato)?
2. O time de dados quer usar o versionamento do `bora-banners` como "backup" para o pior dia: a chave do **admin** da conta vazou. Preveja: as versões salvam a BoraShow nesse dia? Por quê, e onde uma cópia de verdade deveria morar?
3. O designer reenvia o banner de 5 MB a cada ajuste: 20 vezes por dia, durante 30 dias. Quanto o S3 guarda dessa chave no fim do mês? E se o Rafa **suspender** o versionamento no dia 31 para "zerar a conta", o que acontece com o que já está guardado e com os próximos uploads?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.06: versionamento e delete marker"
```

> 🔜 **Próxima aula:** a rede de proteção funciona. Mas como controlar o custo das versões velhas **sem** perder a rede da Dona Cida? O Rafa vai abrir a fatura... 💸

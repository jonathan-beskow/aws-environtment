# 02.06 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Com versionamento, cada chave é uma **pilha**: `PUT` empilha, `GET` sem versão lê o topo. Estados: nunca ligado → `Enabled` ⇄ `Suspended`; nunca volta ao começo.
- `DELETE` sem versão **não apaga bytes**: empilha um delete marker (por isso 404). `DELETE` com versão é **definitivo**; se for o marker, "desapaga".
- Versionamento **não é backup**: mesmo bucket, mesmas permissões. É o Ctrl+Z do erro comum, e cada versão é cobrada inteira.

**Pergunta 1 (previsão, uma parte).** "Bucket versionado, banner com 2 versões. A Dona Cida roda `aws s3 rm` no banner. Preveja: quantos bytes saem do S3?"
- Esperado: **nenhum**. O `rm` sem versão só empilha um delete marker; as 2 versões continuam lá (e pagando).
- Erro provável: "o banner inteiro" ou "a versão mais nova" (confundir `rm` sem versão com `delete-object --version-id`). Pergunte: "o `rm` disse qual `VersionId`?".

**Pergunta 2 (lacuna).** "Complete: para desfazer o `rm`, eu apago o ____ usando `--version-id`. Se, em vez disso, eu passar o `--version-id` de uma versão **com conteúdo**, ela ____. E o Rafa, se quiser 'desligar' o versionamento, só consegue ____."
- Esperado: o **delete marker**; some **para sempre** (definitivo); **suspender** (`Suspended`; `Disabled` não existe).
- Erro provável: "desligar com `Disabled`" (o 💥 mostra o `MalformedXML`). Se errar a segunda lacuna, use o `push --force` da ponte git (passo 6).

## Respostas
- **Passo 1:** o `ls` mostra `rock-in-bora.svg` (e `banner-rock.txt`, `eventos/`...); depois do `rm`, o SVG sumiu.
- **Passo 2:** `get-bucket-versioning` não imprime nada (bucket que nunca teve versionamento não tem `Status`). `list-object-versions` volta só `Prefix`/`RequestCharged`, sem `Versions`: o arquivo se foi.
  - Se aparecer `"Status": "Enabled"` e um `DeleteMarkers`, o versionamento já estava ligado (aluno retomando a aula, ou rodou o `restaurar.sh` com aula posterior). Sem drama: o `rm` virou delete marker; pule para o passo 3 e siga. A lição do passo 2 fica na conversa.
- **Pare e pense:** no computador do designer, num e-mail, no cache de um navegador... ninguém garante. Lição: a proteção tem que existir **antes** do acidente; versionamento não é retroativo.
- **Passo 3:** `{"Status": "Enabled"}`.
- **Checkpoint 4:** 2 versões; a do `darkred` é `IsLatest: True`. Se o aluno esqueceu de salvar o arquivo, as duas versões têm o mesmo conteúdo (mesmo `Size`); não tem problema para a aula, mas o passo 7 perde a graça (o "azul" seria igual).
- **Passo 5:** `ls` sem o SVG; no JSON cru, `Versions` com 2 itens, ambos `"IsLatest": false`; `DeleteMarkers` com 1, `"IsLatest": true`. Ler JSON cru é de propósito (o aluno ainda trava em JMESPath; o filtro `[?IsLatest]` do passo 6 já é a novidade da aula). Se ele se perder no JSON: "procure a palavra `DeleteMarkers`; o que vem logo abaixo?".
- **Passo 5 (`head-object`, observação nova):** `An error occurred (404) when calling the HeadObject operation: Not Found` (testado no emulador). É o 404 que o app recebe: o topo da pilha é o marker. (O `head-object` não tem corpo, por isso a mensagem é só `Not Found`; um `get-object` mostraria `NoSuchKey`.)
- **Passo 6:** o `delete-object` responde `"DeleteMarker": true` e o `VersionId` do marcador. O `ls` mostra o banner de novo (o `darkred`, que era a versão atual antes do `rm`).
- **Passo 7:** `get-object` imprime os cabeçalhos (`VersionId`, `ContentType`, `Metadata`) e grava `saida-antiga.svg` com o fundo `midnightblue`.
- **Ponte git (depois do passo 6):** reforce o perigo. `delete-object --version-id` numa versão com conteúdo não tem volta, como um `push --force`. Se o aluno perguntar "e se eu fizer isso sem querer?", é o 🔴 (`s3:DeleteObjectVersion`).
- **💥:** `MalformedXML: The XML you provided was not well-formed or did not validate against our published schema`. Os únicos valores são `Enabled` e `Suspended`. Religar com `Enabled` (o verificar cobra). Se quiser ver o estado suspenso, `get-bucket-versioning` mostra `"Status": "Suspended"` (a aula pulou para economizar tempo).
- **Teaser da próxima aula** (custo sem perder a rede): lifecycle (02.07): expirar **versões não-atuais** depois de N dias (`NoncurrentVersionExpiration`), e/ou mandá-las para uma classe mais barata. A rede continua, mas só por um tempo. Não precisa responder agora.
- **🟡:** `copy-object` com `?versionId=` cria uma **3ª versão** (nova, `IsLatest: True`) com o conteúdo da azul. A azul original continua lá, não-atual: nada "sobe", tudo é novo por cima (histórico imutável, como `git revert` em vez de `git reset`). `ContentType` e os dois metadados sobrevivem (o padrão do `copy-object` é `--metadata-directive COPY`). Testado no emulador.
- **🔴:** `s3:DeleteObjectVersion` (e `s3:PutBucketVersioning` para suspender). Statement de exemplo para a bucket policy:
  ```json
  {
    "Sid": "AppNaoApagaVersoes",
    "Effect": "Deny",
    "Principal": { "AWS": "arn:aws:iam::000000000000:role/borashow-app" },
    "Action": "s3:DeleteObjectVersion",
    "Resource": "arn:aws:s3:::bora-banners/*"
  }
  ```
  MFA Delete: exige código MFA do usuário root para apagar versão ou mudar o versionamento (só configurável pelo root, via CLI). Object Lock: modo WORM (*write once, read many*), impede apagar/sobrescrever versões até uma data, nem o admin apaga no modo *compliance*. Usado em dados regulados e contra ransomware.
- **P1 (aplicação, `rm --recursive`):** **nenhum** byte sai: cada um dos 50 arquivos ganha um delete marker no topo. O app passa a receber 404 em todos (o `ls` mostra a pasta vazia). Plano: listar as versões com `--prefix publico/`, pegar os delete markers com `IsLatest = true` e apagar **cada marcador** com `--version-id` (um script/laço, ou o mesmo `[?IsLatest]` da aula). Errado: "reenviar do repositório" (só serve se o original existir; a rede está no próprio bucket) ou apagar versões com conteúdo. Cobre as três partes (bytes, app, plano).
- **P2 (aplicação, chave do admin vazou):** **não salvam**: as versões moram no mesmo bucket, na mesma conta, e o admin pode apagar versões (`s3:DeleteObjectVersion`), suspender o versionamento e até apagar o bucket. Com a chave do admin, o atacante faz tudo isso. A cópia de verdade mora **em outra conta** (de preferência só de backup, com credenciais separadas) e/ou outra região, via replicação ou AWS Backup, idealmente com **Object Lock** (retenção que nem o admin apaga) e MFA Delete. Erro provável: "salvam, o versionamento guarda tudo". Pergunte: "quem pode apagar uma versão? E o admin pode?".
- **P3 (aplicação, custo):** 20 × 30 = **600 versões** × 5 MB ≈ **3 GB** guardados por uma chave que, no `ls`, parece um arquivo de 5 MB. Suspender no dia 31: as 600 versões **continuam lá e cobrando** (suspender não apaga nada); os próximos uploads gravam com `VersionId` `null` e se sobrescrevem, então a conta para de crescer, mas não diminui, e a Dona Cida perde a rede para os uploads novos. Saída: lifecycle (`NoncurrentVersionExpiration`, próxima aula). Erro provável: "suspender apaga as antigas" ou esquecer a conta. Cobre os dois momentos (o que já existe × os próximos uploads).

## Escada de dicas
- **Passo 4 (não criou versão nova):** 1. "Quantas linhas a tabela mostra?" 2. "O versionamento estava `Enabled` **antes** do segundo `cp`?" 3. `get-bucket-versioning`; se vazio, refaça o passo 3.
- **Passo 6 (`MARCADOR` vazio):** 1. "O que o `echo $MARCADOR` mostrou?" 2. "Rode o `list-object-versions` do passo 5: tem algum `DeleteMarkers` com `true`?" 3. Se não tem, o banner nem está apagado (`aws s3 ls` confirma) ou o aluno já apagou o marcador. Se o `--version-id` reclamar `expected one argument`, a variável está vazia.
- **Passo 7 (`NoSuchVersion` ou `InvalidArgument`):** o `COLE_O_VERSION_ID` ficou literal, ou copiou com espaço/aspas. Peça para colar só o ID.
- **💥 (esqueceu de religar):** o verificar mostra ❌ no primeiro item. "O que o `get-bucket-versioning` diz agora?"

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `get-bucket-versioning` não imprime nada | nunca foi ligado (normal no passo 2) | é a resposta certa: sem `Status` |
| `argument --version-id: expected one argument` | `$MARCADOR`/`$ANTIGA` vazio (terminal novo, ou query sem resultado) | refazer a linha que preenche a variável |
| `delete-object` apagou a versão errada | passou o ID de uma versão de conteúdo, não do marcador | perda definitiva daquela versão; mostre que a outra versão ainda existe e reenvie do repo |
| `MalformedXML` | `Status=Disabled` (o 💥) ou typo (`enabled` minúsculo também falha) | `Enabled` / `Suspended`, com maiúscula |
| verificar: ❌ Content-Type/metadado | o `cp` do passo 3/4 foi sem `--content-type`/`--metadata` | reenviar com o `cp` completo (vira mais uma versão, tudo bem) |
| `saida-antiga.svg` apareceu no `git status` | não deveria: `.gitignore` tem `saida*` | confira se o nome começa com `saida` |

## Fatos do emulador (testados em 2026-12-21)
- `get-bucket-versioning` em bucket nunca versionado: saída vazia. `Status=Disabled` → `MalformedXML` (igual à AWS).
- `aws s3 rm` com versionamento → delete marker (`DeleteMarkers[].IsLatest = true`); `head-object` dá 404; `s3 ls` some.
- `delete-object --version-id <marcador>` traz o objeto de volta; `get-object --version-id` baixa a antiga com `ContentType` e `Metadata` originais.
- Objeto criado **antes** de ligar o versionamento ganha `VersionId` `null` (aparece assim na lista). No fluxo da aula isso não aparece, porque o banner foi apagado antes de ligar. Se aparecer (aluno ligou antes de apagar), explique: "`null` = a versão de antes do versionamento existir".
- Suspenso: uploads novos ganham `VersionId` `null` (e sobrescrevem a `null` anterior); as versões com ID continuam.
- `copy-object --copy-source "bucket/chave?versionId=ID"` cria nova versão com o conteúdo antigo.

## Notas
- Ticket BORA-22.
- O passo 4 muda o arquivo do repositório (`midnightblue` → `darkred`): vai no commit, e está tudo bem (o verificar da 02.02 olha só "Paralamas da Nuvem").
- O gabarito liga o versionamento, reenvia o banner se houver delete marker por cima e garante pelo menos 2 versões (usa o `infra/banners/rock-in-bora.svg` se existir; senão, um SVG embutido com fundo `darkred`).
- O versionamento do `bora-banners` fica ligado para o resto do curso (não dá para desligar). O 02.07 usa isso (lifecycle de versões não-atuais) e o 02.08 recupera uma versão apagada.
- Custo, para o Rafa: na AWS real, versões são cobradas como objetos normais (GB/mês da classe em que estão). Delete marker é quase de graça (só a chave), mas muitos deles deixam listagens lentas.

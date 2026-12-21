# 02.06 · Notas do professor

## Respostas
- **Passo 1:** o `ls` mostra `rock-in-bora.svg` (e `banner-rock.txt`, `eventos/`...); depois do `rm`, o SVG sumiu.
- **Passo 2:** `get-bucket-versioning` não imprime nada (bucket que nunca teve versionamento não tem `Status`). `list-object-versions` volta só `Prefix`/`RequestCharged`, sem `Versions`: o arquivo se foi.
  - Se aparecer `"Status": "Enabled"` e um `DeleteMarkers`, o versionamento já estava ligado (aluno retomando a aula, ou rodou o `restaurar.sh` com aula posterior). Sem drama: o `rm` virou delete marker; pule para o passo 3 e siga. A lição do passo 2 fica na conversa.
- **Pare e pense:** no computador do designer, num e-mail, no cache de um navegador... ninguém garante. Lição: a proteção tem que existir **antes** do acidente; versionamento não é retroativo.
- **Passo 3:** `{"Status": "Enabled"}`.
- **Checkpoint 4:** 2 versões; a do `darkred` é `IsLatest: True`. Se o aluno esqueceu de salvar o arquivo, as duas versões têm o mesmo conteúdo (mesmo `Size`); não tem problema para a aula, mas o passo 7 perde a graça (o "azul" seria igual).
- **Passo 5:** `ls` sem o SVG; no JSON cru, `Versions` com 2 itens, ambos `"IsLatest": false`; `DeleteMarkers` com 1, `"IsLatest": true`. Ler JSON cru é de propósito (o aluno ainda trava em JMESPath; o filtro `[?IsLatest]` do passo 6 já é a novidade da aula). Se ele se perder no JSON: "procure a palavra `DeleteMarkers`; o que vem logo abaixo?".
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
- **P1:** com versionamento: os bytes ficam; o `rm` só põe um delete marker por cima (as versões continuam, e são cobradas). Desfaz apagando o marcador (`delete-object --version-id <id-do-marcador>`). Sem versionamento: os bytes somem para sempre. Se sobrar tempo: versão antiga específica = `get-object --version-id` (baixar) ou `copy-object` com `?versionId=` (torná-la a atual).
- **P2:** `delete-object --version-id` na versão com conteúdo (o `push --force` do passo 6); alguém com `s3:DeleteObjectVersion` (ou uma credencial roubada com ela); apagar o bucket inteiro; uma regra de lifecycle expirando as versões não-atuais (02.07) antes de alguém perceber; suspender o versionamento e sobrescrever (a versão `null` é substituída). Por isso existem Deny de `s3:DeleteObjectVersion`, MFA Delete, Object Lock e réplica em outra conta/região. Aceite qualquer um bem explicado.
- **P3:** depois de ligado, só dá para suspender (`Disabled` é inválido). O custo: cada versão é um objeto inteiro armazenado; um banner reenviado 100 vezes ocupa 100 vezes o espaço. Solução: lifecycle (próxima aula).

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

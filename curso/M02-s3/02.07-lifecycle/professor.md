# 02.07 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Classe = trade-off entre **guardar** barato e **ler** caro/lento; as frias têm duração mínima (30/90/180 dias), tamanho mínimo de 128 KB (IA, Glacier IR) e, no Glacier/Deep Archive, exigem `restore` antes de ler.
- Lifecycle = regras (filtro + ações) que a AWS roda **sozinha, ~1x por dia, de forma assíncrona**; a escada só desce; o `put` substitui **todas** as regras.
- Multipart pela metade cobra e é invisível no `ls`: só uma regra (`AbortIncompleteMultipartUpload`) ou um `abort` limpa.

**Pergunta 1 (previsão, uma parte; vem do antigo "Pare e pense").** "Os contratos dos artistas de 2019 precisam ser guardados por 5 anos, por lei, e quase ninguém abre. Que classe você daria, e **por quê**?"
- Esperado: `DEEP_ARCHIVE`: o mais barato para guardar; ler é raro e pode esperar ~12 h; 5 anos passa fácil dos 180 dias mínimos.
- Erro provável: `GLACIER` (aceite e pergunte "precisa abrir em minutos ou pode esperar meio dia?") ou responder só a classe, sem o porquê. Se sobrar tempo, os outros dois casos antigos viram conversa: banner da semana que vem → `STANDARD`; rascunhos que ninguém abre depois de um mês → `STANDARD_IA` (ou `INTELLIGENT_TIERING`, que saiu da tabela por densidade, se ninguém sabe o padrão de acesso).

**Pergunta 2 (lacuna).** "Complete: a AWS roda as regras de lifecycle ____ (quando?). A escada de classes só ____. E um novo `put-bucket-lifecycle-configuration` ____ as regras que já existiam."
- Esperado: cerca de 1 vez por dia, de forma assíncrona (não na hora); desce (Standard → IA → Glacier...); **substitui** (todas).
- Erro provável: "na hora em que o objeto completa N dias" ou "o `put` acrescenta a regra". Prepara a P2 final, o 💥 e a linha "Sumiram regras" dos erros comuns.

## Gabarito: infra/s3/bora-banners-lifecycle.json
```json
{
  "Rules": [
    {
      "ID": "limpa-upload-pela-metade",
      "Status": "Enabled",
      "Filter": {},
      "AbortIncompleteMultipartUpload": { "DaysAfterInitiation": 7 }
    },
    {
      "ID": "apaga-versoes-antigas",
      "Status": "Enabled",
      "Filter": {},
      "NoncurrentVersionExpiration": { "NoncurrentDays": 30 }
    },
    {
      "ID": "rascunhos-esfriam",
      "Status": "Enabled",
      "Filter": { "Prefix": "rascunhos/" },
      "Transitions": [ { "Days": 30, "StorageClass": "STANDARD_IA" } ]
    }
  ]
}
```
Juntar regras é válido (ex.: `AbortIncompleteMultipartUpload` e `NoncurrentVersionExpiration` numa regra só com `Filter: {}`). O verificar aceita, desde que a regra de versões e a de multipart valham para o bucket inteiro (sem `Prefix`). Elogie quem separou: uma regra por intenção é mais fácil de ler e de desligar (`"Status": "Disabled"`).

## Respostas
- **Pare e pense (a/b/c das classes):** saiu da aula; virou a pergunta 1 da Leitura (respostas lá em cima).
- **Passo 1:** a tabela mostra o setlist como `STANDARD_IA` e o resto como `STANDARD` (enviados sem `--storage-class`). Curiosidade, se ele perguntar: num objeto `STANDARD`, o `head-object` omite o campo `StorageClass`. O setlist novo é um trocadilho com Paralamas ("Meu Erro", "Lanterna dos Afogados", "Vital e Sua Moto").
- **Passo 2 (freezer):** `InvalidObjectState`, "The operation is not valid for the object's storage class" (o `s3api get-object` mostra também `StorageClass: GLACIER`). Depois do `restore-object` a aula **não** mostra o `head-object` de propósito: no emulador, o `Restore` já aparece como `ongoing-request="false"` em ~3 s, e o aluno acharia que errou. Na AWS real, o `head-object --query "[StorageClass,Restore]"` mostraria `ongoing-request="true"` por horas. Restauração na AWS real: Expedited 1 a 5 min (mais cara), Standard 3 a 5 h, Bulk 5 a 12 h. No Deep Archive: Standard até 12 h, Bulk até 48 h. A restauração cria uma **cópia temporária** (por `Days`); o original continua no Glacier. `GLACIER_IR` (Instant Retrieval) **não** precisa de restore.
- **Passo 3:** o `s3 ls` não mostra nada; o `list-multipart-uploads` mostra o `videos/aftermovie.mp4`. As partes enviadas são cobradas como Standard até alguém completar ou abortar.
- **✋ dos 30 dias (passo 4):** 30 dias contados a partir do momento em que a versão deixou de ser a atual (o apagão ou o novo upload). Com `1`, a rede da 02.06 viraria de 24 h: um apagão na sexta, descoberto na segunda, estaria perdido. O número equilibra **custo** (Rafa) e **janela de resgate** (Dona Cida): é decisão de negócio, não técnica. Prepara o quiz 3 do boss.
- **Passo 5 (`TransitionDefaultMinimumObjectSize`):** desde set/2024, por padrão, objetos **menores que 128 KB não mudam de classe** pelo lifecycle (o custo de transição e o mínimo de 128 KB do IA tornariam a mudança mais cara).
- **Checkpoint do passo 5 (setlist):** **gastou.** O IA cobra cada objeto como se tivesse 128 KB (≈2.000 vezes o tamanho real do setlist), mais os 30 dias mínimos e a taxa por leitura. Classe fria é para arquivo **grande** e pouco lido; para arquivinho, o que pesa é a **quantidade** (de objetos e de versões). O passo 1 foi de propósito: o "ahá" é perceber o erro sozinho.
- **💥:** o emulador responde `InvalidArgument: 'Days' in the 'Transition' action for StorageClass 'GLACIER_IR' for filter '(prefix=rascunhos/)' must be greater than 'Days' in the 'Transition' action for StorageClass 'STANDARD_IA' ...`. A AWS real recusa igual. Como o `put` falhou, **nada mudou** no bucket (a configuração anterior continua): bom ponto para comentar.
- **Divergência (IA em 10 dias):** saiu da aula (era peculiaridade do emulador, não conceito); a aula só diz que a AWS real recusa. Testado: o emulador aceita. Na AWS real: `InvalidArgument`, com mensagem do tipo "'Days' in Transition action must be greater than or equal to 30 for storageClass 'STANDARD_IA'". O mínimo de 30 dias vale para transições para `STANDARD_IA` e `ONEZONE_IA`. Se o aluno esquecer de voltar para 30, o verificar acusa.
- **🟡:** `Transitions: [{"Days":30,"StorageClass":"STANDARD_IA"},{"Days":365,"StorageClass":"DEEP_ARCHIVE"}]` (testado, o emulador aceita). Pergunta para a Dona Cida: "alguém vai precisar desse rascunho com urgência depois de 1 ano? Esperar 12 horas é aceitável?". Lembre também dos 180 dias mínimos do Deep Archive.
- **🔴:** `"Expiration": { "ExpiredObjectDeleteMarker": true }` e `"NoncurrentVersionExpiration": { "NoncurrentDays": 30, "NewerNoncurrentVersions": 3 }` (testado, aceita os dois na mesma regra da versão). `ExpiredObjectDeleteMarker` não pode ir junto com `Expiration.Days` na mesma regra.
- **P1:** ler sai caro e demora (restore de até 12 h + taxa por GB), e existe mínimo de 180 dias. Banner do show de amanhã no Deep Archive = site sem imagem.
- **P2 (aplicação, AWS real):** os **PDFs de 5 MB** (6 meses, já passaram dos 30 dias) mudam para `STANDARD_IA` em até ~1 a 2 dias: o lifecycle roda ~1 vez por dia, de forma assíncrona, então "um dia depois" pode ser cedo demais para julgar. Os **`.txt` de 2 KB** **nunca** mudam: abaixo de 128 KB, o lifecycle não faz transição (padrão `TransitionDefaultMinimumObjectSize` desde set/2024), e ainda bem: no IA eles seriam cobrados como 128 KB (o setlist do passo 5). Resposta do Rafa: "a regra funciona; só não vale a pena para arquivinho". Erro provável: "tudo muda na hora" ou esquecer o mínimo de 128 KB. Cobre os dois tipos.
- **P3 (aplicação, uploads de vídeo):** sem a regra, as partes de cada upload que caiu ficam guardadas e cobradas (como Standard) **para sempre**: ~10% dos uploads × o pedaço que chegou a subir (até 3 GB cada), acumulando mês a mês. Ninguém percebe porque upload incompleto **não é objeto**: não aparece no `ls` nem na listagem comum do console; só no `list-multipart-uploads` (ou em relatórios como o Storage Lens). Com a regra de 7 dias, o lixo máximo é o dos uploads que falharam nos **últimos ~7 dias** (mais o atraso de ~1 dia da avaliação). Erro provável: "o S3 apaga sozinho quando a conexão cai". Cobre as três partes (fatura, por que invisível, limite com a regra).

## Escada de dicas
**Passo 4 (terceira regra):**
1. "Qual das regras do esqueleto se parece mais com o que você quer? O que muda?"
2. "Olhe o `Filter` (para valer só em `rascunhos/`) e o nome da ação, `Transitions`, que é uma lista."
3. `"Filter": { "Prefix": "rascunhos/" }` e `"Transitions": [ { "Days": 30, "StorageClass": "STANDARD_IA" } ]`.
4. Esqueleto: `{ "ID": "rascunhos-esfriam", "Status": "Enabled", "Filter": { "Prefix": "____" }, "Transitions": [ { "Days": __, "StorageClass": "____" } ] }`.

**Passo 2 (freezer):** se o aluno travar no erro: "qual palavra do erro fala de *storage class*? Que classe você escolheu no upload?".

**Passo 4 (✋ dos 30 dias):** 1. "Quando a Dona Cida apaga, a versão com o banner vira atual ou não atual?" 2. "A regra conta os dias a partir de quando?" 3. "Se o apagão for na sexta e alguém perceber na segunda, com `1` dia, sobra o quê?"

**Passo 5 (setlist, 128K):** 1. "Releia o parágrafo do `128K` logo acima." 2. "Quantos bytes tem o setlist? E o IA cobra como se tivesse quanto?" 3. "Somando o mínimo de 30 dias e a taxa de leitura: valeu a pena?"

**💥:** 1. "Qual `Days` a mensagem diz que tem que ser maior?" 2. "A escada das classes sobe ou desce com o tempo?" 3. "O degrau de 10 dias vem antes ou depois do de 30? E para qual classe ele vai?"

**Passo 3:** se o `UPLOAD_ID` ficar vazio, ver a linha `NoSuchUpload` nos erros comuns.

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `MalformedXML` no `put` | `Status` em minúsculas (`enabled`), classe com nome errado (`STANDARD-IA`, `IA`) ou regra sem `Filter` | conferir maiúsculas e o nome exato (`STANDARD_IA`, com sublinhado) |
| `Error parsing parameter '--lifecycle-configuration': Invalid JSON` | vírgula sobrando/faltando entre regras | o CLI mostra a linha; conferir as vírgulas |
| `InvalidArgument: Rule ID must be unique` | copiou uma regra e esqueceu de mudar o `ID` | IDs diferentes |
| `At least one action needs to be specified in a rule` | regra só com `ID`/`Filter`/`Status` | faltou a ação |
| `NoSuchLifecycleConfiguration` num `get` antes do `put` | é o esperado (ainda não há regras) | ler o erro, seguir |
| Sumiram regras depois de um `put` | o `put` **substitui** a configuração inteira | todas as regras no mesmo arquivo |
| `InvalidObjectState` no passo 2 | é o esperado (Glacier) | `restore-object` |
| `RestoreAlreadyInProgress` | rodou o `restore-object` duas vezes | normal, já está descongelando |
| `abort-multipart-upload` falha com `NoSuchUpload` | a variável `UPLOAD_ID` ficou vazia (terminal novo) | `list-multipart-uploads` mostra o `UploadId`; usar direto |
| `The user-provided path infra/banners/rock-in-bora.svg does not exist` | rodou fora da raiz do repositório, ou não fez a 02.02 | `cd` para a raiz |

## Notas
- Tempo: a aula agora tem ~30 min (≈7 de leitura + ≈23 de prática). Antes da Base teórica, o passo 4 antigo ("veja o erro de sem lifecycle"), o `head-object` do restore, o ✋ factual do passo 1, a linha `ONEZONE_IA` e o 🎭 da divergência saíram para caber no tempo. O `ONEZONE_IA`, se o aluno perguntar: IA guardado em **uma** zona (AZ) só, ~40% do Standard; se aquele prédio cair, perdeu; serve para o que dá para recriar (miniaturas).
- `put-bucket-lifecycle-configuration` devolve `TransitionDefaultMinimumObjectSize: all_storage_classes_128K` (o emulador imita o padrão novo da AWS). Dá para mudar com `--transition-default-minimum-object-size varies_by_storage_class`, mas não vale a pena na aula.
- Esse campo só aparece com AWS CLI v2 recente (testado com 2.44.5). Se não aparecer no passo 5, `aws --version`: CLI antigo. Conte o fato do 128 KB do mesmo jeito e sugira atualizar o CLI depois.
- O emulador restaura Glacier/Deep Archive quase na hora (o `Restore` fica `ongoing-request="true"` por uns 3 s e depois vira `"false"`; o `get` já funciona). Na AWS real o `get` continuaria dando `InvalidObjectState` até terminar.
- Se o aluno perguntar sobre custo de transição: cada transição é uma requisição cobrada (por 1.000 objetos). Mover milhões de arquivinhos para o Glacier pode custar mais do que guardá-los no Standard. Use o Rafa: "economia que custa mais que o gasto não é economia".
- Intelligent-Tiering: cobra uma taxa de monitoramento por objeto (objetos < 128 KB não são monitorados e ficam sempre na camada frequente) e não cobra leitura. Bom quando ninguém sabe o padrão de acesso.
- O verificar também confere o setlist em `STANDARD_IA`, o acervo em `GLACIER` com restauração pedida e que não sobrou upload pela metade no bucket.
- O `abort-multipart-upload` do emulador responde com um `VersionId` (a AWS real responde vazio). Ignorável.

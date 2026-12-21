# 02.07 · Lifecycle e classes de armazenamento

> ⏱️ ~24 min · 🎯 Escolher a classe de armazenamento certa e deixar a AWS fazer a faxina do bucket sozinha

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.07`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-23** · de: Rafa
>
> "Abri a fatura do S3 e quase caí da cadeira. 😱 Tem **1.247 versões** do banner do Rock in Bora (o designer salva a cada vírgula), guardadas pra sempre, e cada uma paga aluguel. Os rascunhos de 2025 ninguém abre, mas pagam o preço de arquivo quente. Quero três coisas: versão velha **some** em 30 dias, rascunho **esfria** depois de 30 dias e upload que quebrou no meio **não fica cobrando**. E sem ninguém lembrar de rodar script, por favor."

## 🧊 As classes de armazenamento

Todo objeto do S3 tem uma **classe**. Ela muda **quanto custa guardar**, **quanto custa ler** e **quanto tempo demora** para ler. O padrão é `STANDARD`. Pense na cozinha da BoraShow 🍳:

| Classe | Para quê | 💰 Guardar (vs Standard) | Ler cobra extra? | Mínimo cobrado | Ler demora |
|---|---|---|---|---|---|
| `STANDARD` (bancada) | uso frequente | 1x (referência) | não | nenhum | milissegundos |
| `INTELLIGENT_TIERING` (despensa que se arruma sozinha) | acesso imprevisível | 1x, e cai sozinho quando o objeto esfria (+ taxinha por objeto) | não | nenhum | milissegundos |
| `STANDARD_IA` (geladeira) | lido ~1x por mês | ~metade | sim, por GB lido | 30 dias | milissegundos |
| `GLACIER_IR`, *Instant Retrieval* (freezer de porta de vidro) | raro, mas tem que abrir na hora | ~1/6 | sim (mais caro) | 90 dias | milissegundos |
| `GLACIER`, *Flexible Retrieval* (freezer do depósito) | backup, auditoria | ~1/6 | sim **+ descongelar antes** | 90 dias | minutos a horas |
| `DEEP_ARCHIVE` (câmara fria em outra cidade) | guardar por lei, anos | ~1/20 | sim **+ descongelar antes** | 180 dias | até 12 horas (ou 48) |

Valores aproximados, só a ordem de grandeza. Para número de verdade: [calculadora da AWS](https://calculator.aws) e a página de preços do S3.

- **IA** = *Infrequent Access*. Guardar é mais barato, **ler** é que cobra.
- **Mínimo cobrado:** apagou um objeto `STANDARD_IA` no dia 10? Paga os 30 dias do mesmo jeito.

> ✋ **Pare e pense:** qual classe você daria para: (a) o banner do show da semana que vem, (b) os contratos dos artistas de 2019, que a lei manda guardar por 5 anos, (c) os rascunhos que ninguém abre depois de um mês?

## ⌨️ Mão na massa

**1. Upload já numa classe mais fria.** O setlist secreto do Rock in Bora é rascunho: ninguém vai ler toda hora.

```bash
echo "setlist 2027: Meu Erro 403, Lanterna dos Logados, Vital e Sua Nuvem" | aws s3 cp - s3://bora-banners/rascunhos/setlist-2027.txt --storage-class STANDARD_IA
aws s3api list-objects-v2 --bucket bora-banners --query "Contents[].[Key,StorageClass]" --output table
```

Repare: o setlist é o único `STANDARD_IA`. Os outros foram enviados sem `--storage-class`, então ficaram no padrão. (Guarde esse setlist de poucos bytes na memória: ele volta no passo 5. 😏)

**2. O freezer. 🧊** Guarde o banner do Rock in Bora **de 2025** no acervo, em Glacier Flexible Retrieval:

```bash
aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/acervo/rock-in-bora-2025.svg --storage-class GLACIER
```

Agora **preveja** antes de rodar: o que acontece se você tentar ler o arquivo?

```bash
aws s3 cp s3://bora-banners/acervo/rock-in-bora-2025.svg -
```

Leia a mensagem: qual é o código do erro e o que ele diz sobre a classe?

Freezer do depósito: antes de comer, **descongela**. Peça a restauração (uma cópia temporária, por 1 dia):

```bash
aws s3api restore-object --bucket bora-banners --key acervo/rock-in-bora-2025.svg --restore-request Days=1
```

> 📞 **Dona Cida:** "Preciso do banner de 2025 AGORA pra postar no #tbt!"
> **Você:** "Daqui a 3 a 5 horas, Cida." ❄️

É o tempo do modo padrão na AWS real (o emulador descongela em segundos). Por isso Glacier é para o que você **quase nunca** lê, e consegue esperar.

**3. O upload fantasma. 👻** O estagiário tentou subir o *aftermovie* de 4 GB pelo Wi-Fi do café. Arquivo grande sobe em pedaços (*multipart upload*), e a conexão caiu no meio. O vídeo não aparece em lugar nenhum... mas os pedaços que já subiram **ficam guardados, cobrando**. Crie um fantasma de propósito:

```bash
UPLOAD_ID=$(aws s3api create-multipart-upload --bucket bora-banners --key videos/aftermovie.mp4 --query UploadId --output text)
aws s3 ls s3://bora-banners --recursive
aws s3api list-multipart-uploads --bucket bora-banners --query "Uploads[].[Key,Initiated]" --output table
```

> 🐚 `VAR=$(comando)` roda o comando e guarda a saída na variável (tem no `referencia/bash-de-bolso.md`). Aqui guardamos o ID do upload para usar daqui a pouco.

> ✋ O `aws s3 ls` mostrou o vídeo? E o `list-multipart-uploads`? Imagine 300 desses, de 2 GB cada, esquecidos há um ano.

Faça a faxina manual (daqui a pouco uma regra faz isso por você):

```bash
aws s3api abort-multipart-upload --bucket bora-banners --key videos/aftermovie.mp4 --upload-id "$UPLOAD_ID"
```

## ♻️ Lifecycle: a faxina automática

Uma **regra de lifecycle** diz ao S3: "objetos assim, depois de N dias, façam isso". A AWS roda as regras sozinha, uma vez por dia, sem servidor nem script seu.

☕ **Ponte Java:** é um `@Scheduled` de faxina que você não precisa escrever nem hospedar. E a configuração funciona como um `PUT` de REST: cada envio **substitui todas as regras**. Por isso todas ficam no mesmo arquivo.

**4. Escreva** `infra/s3/bora-banners-lifecycle.json` (hoje o bucket não tem regra nenhuma). Comece por este esqueleto: a primeira regra está pronta, a segunda tem uma lacuna (`____`):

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
      "NoncurrentVersionExpiration": { "NoncurrentDays": ____ }
    }
  ]
}
```

- `Filter: {}` = vale para o bucket inteiro. Para valer só numa "pasta": `"Filter": { "Prefix": "rascunhos/" }`.
- *Noncurrent* = versão **não atual**: as antigas, que só existem porque o versionamento está ligado (02.06). A versão atual não é tocada.

> ✋ Lembra da 02.06? Quando a Dona Cida apaga o banner, a versão de verdade vira **não atual** (o delete marker fica por cima). Com essa regra, quantos dias ela tem para perceber e pedir socorro? Por que não pôr `1`, se é mais barato?

Agora **escreva você a terceira regra**, `rascunhos-esfriam`: objetos de `rascunhos/` vão para `STANDARD_IA` depois de 30 dias. A ação se chama `Transitions` e é uma **lista** de `{ "Days": ..., "StorageClass": "..." }`. Atenção à vírgula entre as regras.

**5. Aplique e confira:**

```bash
aws s3api put-bucket-lifecycle-configuration --bucket bora-banners --lifecycle-configuration file://infra/s3/bora-banners-lifecycle.json
aws s3api get-bucket-lifecycle-configuration --bucket bora-banners
```

Apareceram as 3 regras? Repare no `TransitionDefaultMinimumObjectSize` de `128K` na resposta do `put`: IA e Glacier IR cobram cada objeto como se tivesse **pelo menos 128 KB**, e por isso o lifecycle nem move objeto menor que isso.

> ✋ **Checkpoint:** e aquele setlist de poucos bytes que você mandou **direto** para o `STANDARD_IA` no passo 1? A BoraShow **economizou ou gastou** com ele? 😬
>
> 💸 **Rafa:** "Me devolve meus centavos."

> 🕰️ **E agora, os rascunhos mudaram de classe?** Não, e nem vão mudar no emulador: ele **guarda** a regra, mas não envelhece objetos. Na AWS real, o S3 avalia as regras **uma vez por dia**, de forma assíncrona: o objeto que completou 30 dias muda de classe "em algum momento" do dia seguinte. Não dá para testar a regra esperando 30 dias; por isso conferimos a **configuração**.

## 💥 Quebre de propósito

O Rafa se empolgou: "Manda os rascunhos para o Glacier Instant em **10** dias, já!". No seu arquivo, acrescente na lista `Transitions` da regra `rascunhos-esfriam` um segundo degrau:

```json
{ "Days": 10, "StorageClass": "GLACIER_IR" }
```

Rode o `put-bucket-lifecycle-configuration` de novo e **leia o erro**. Ele diz qual `Days` tem que ser maior do que qual. Em português: a escada das classes **só desce** (Standard → IA → Glacier). Ir para o Glacier no dia 10 e "subir" para o IA no dia 30 não existe.

E mandar só para o IA, já no dia 10, pode? Na AWS real, não: para ir ao `STANDARD_IA`, o objeto precisa ter pelo menos **30 dias** de idade (o IA cobra 30 dias no mínimo, então mover antes só gasta).

Depois **desfaça** (apague o degrau extra) e aplique de novo, senão o verificar reclama.

## 🏆 Desafio

- 🟡 O Rafa quer um segundo degrau **válido**: rascunho com mais de 1 ano vai para `DEEP_ARCHIVE`. Acrescente e aplique. Que pergunta você faria à Dona Cida antes de mandar algo para lá?
- 🔴 Com versionamento, um `aws s3 rm` deixa um *delete marker*. Quando as versões antigas expiram, sobra um marker "órfão", sem versão nenhuma atrás dele. Descubra o campo de `Expiration` que limpa esses markers e o campo de `NoncurrentVersionExpiration` que guarda sempre as **3 últimas** versões, mesmo velhas. Aplique e confira com o `get`.

## ✅ Verificar

```bash
bash scripts/verificar.sh 02.07
```

## 🧠 3 perguntas

1. Por que não colocar **tudo** em `DEEP_ARCHIVE`, se é a classe mais barata para guardar?
2. Você aplicou a regra hoje. Por que os rascunhos ainda estão em `STANDARD` agora, e quando mudariam na AWS real?
3. Para que serve a regra `AbortIncompleteMultipartUpload`, se o upload pela metade nem aparece no `aws s3 ls`?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.07: lifecycle e classes de armazenamento"
```

> 🔜 **Próxima aula:** 🐉 **Boss.** O Rafa auditou a role da app e não gostou do que viu. E o Cambista Robô está de olho. Traga tudo do módulo.

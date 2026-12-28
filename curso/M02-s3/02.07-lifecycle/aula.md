# 02.07 · Lifecycle e classes de armazenamento

> ⏱️ ~30 min (≈7 de leitura + ≈23 de prática) · 🎯 Escolher a classe de armazenamento certa e deixar a AWS fazer a faxina do bucket sozinha

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.07`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-23** · de: Rafa
>
> "Abri a fatura do S3 e quase caí da cadeira. 😱 Tem **1.247 versões** do banner do Rock in Bora (o designer salva a cada vírgula), guardadas pra sempre, e cada uma paga aluguel. Os rascunhos de 2025 ninguém abre, mas pagam o preço de arquivo quente. Quero três coisas: versão velha **some** em 30 dias, rascunho **esfria** depois de 30 dias e upload que quebrou no meio **não fica cobrando**. E sem ninguém lembrar de rodar script, por favor."

## 📖 Base teórica

### O problema
O S3 cobra por três coisas: **GB guardados** por mês, **requisições** (cada `PUT`, `GET`, transição) e **GB lidos**. Classe barata de guardar costuma ser cara de ler. Escolher a classe é trocar uma coisa pela outra; o lifecycle faz essa troca **sozinho**, pela idade do objeto.

### As classes de armazenamento
Todo objeto tem uma **classe**, escolhida no upload (`--storage-class`) ou trocada depois por regra. O padrão é `STANDARD`. Pense na cozinha da BoraShow 🍳 (IA = *Infrequent Access*):

| Classe | Para quê | 💰 Guardar (vs Standard) | Ler cobra extra? | Ler demora |
|---|---|---|---|---|
| `STANDARD` (bancada) | uso frequente | 1x (referência) | não | milissegundos |
| `STANDARD_IA` (geladeira) | lido ~1x por mês | ~metade | sim, por GB lido | milissegundos |
| `GLACIER_IR`, *Instant Retrieval* (freezer de porta de vidro) | raro, mas tem que abrir na hora | ~1/6 | sim (mais caro) | milissegundos |
| `GLACIER`, *Flexible Retrieval* (freezer do depósito) | backup, auditoria | ~1/6 | sim **+ descongelar antes** | minutos a horas |
| `DEEP_ARCHIVE` (câmara fria em outra cidade) | guardar por lei, anos | ~1/20 | sim **+ descongelar antes** | até 12 horas (ou 48) |

Valores aproximados; preço de verdade na [calculadora da AWS](https://calculator.aws).

### As letras miúdas da fatura
- **Duração mínima:** 30 dias no IA, 90 no Glacier IR e no Glacier, 180 no Deep Archive. Apagou (ou mudou de classe) um objeto `STANDARD_IA` no dia 10? Paga os 30 dias do mesmo jeito.
- **Tamanho mínimo:** IA e Glacier IR cobram cada objeto como se tivesse **pelo menos 128 KB**. Classe fria é para arquivo **grande** e pouco lido.
- **Descongelar:** em `GLACIER` e `DEEP_ARCHIVE` o objeto fica arquivado. Para ler, um `restore-object` cria uma **cópia temporária** (por N dias); o original continua no freezer.
- **Mudar de classe também é requisição cobrada:** mover milhões de arquivinhos pode custar mais do que deixá-los onde estão.

### Como funciona o lifecycle
1. A configuração do bucket é uma lista de **regras**. Cada regra = `ID` + `Status` + `Filter` (bucket inteiro, prefixo, tag ou tamanho) + **ações**.
2. As ações: `Transitions` (muda de classe depois de N dias), `Expiration` (expira a versão atual), `NoncurrentVersionExpiration` / `NoncurrentVersionTransitions` (o mesmo para as versões **não atuais** da 02.06, contando desde que deixaram de ser atuais) e `AbortIncompleteMultipartUpload`.
3. Um processo da AWS percorre o bucket cerca de **1 vez por dia**, de forma assíncrona. O objeto que completou a idade muda "em algum momento" depois, não na hora.
4. A escada **só desce**: Standard → IA → Glacier IR → Glacier → Deep Archive. E, para ir ao IA, o objeto precisa ter pelo menos 30 dias.
5. O `put` da configuração **substitui todas as regras**, como um `PUT` de REST. Por isso todas moram no mesmo arquivo.

☕ **Ponte Java:** é um `@Scheduled` de faxina que a AWS escreve, hospeda e roda para você. Você só declara **o quê** e **quando**.

### O upload pela metade
Arquivo grande sobe em partes (o *multipart upload* citado na 02.03): `create` → várias `upload-part` → `complete`. Se ninguém chama o `complete` nem o `abort`, as partes ficam guardadas **e cobrando**, sem aparecer no `ls` nem virar objeto. Só o `list-multipart-uploads` enxerga.

### O que costuma dar errado
- Regras "sumiram" → um `put` novo substituiu a configuração inteira.
- `MalformedXML` → o JSON passou, mas algum valor não é um dos que a API aceita: nome de classe e `Status` são exatos, com maiúsculas e sublinhado.
- Um `put` recusado não muda nada: a configuração anterior continua valendo. Leia o erro antes de achar que aplicou.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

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

**3. O upload fantasma. 👻** O estagiário tentou subir o *aftermovie* de 4 GB pelo Wi-Fi do café. A conexão caiu no meio do *multipart upload* (visto na Base teórica). Crie um fantasma de propósito:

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

Hora de transformar o pedido do Rafa em regras (filtro + ação, como na Base teórica). Lembre: cada `put` **substitui todas**.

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

> ✋ Lembra da 02.06? Quando a Dona Cida apaga o banner, a versão de verdade vira **não atual** (o delete marker fica por cima). Com essa regra, quantos dias ela tem para perceber e pedir socorro? Por que não pôr `1`, se é mais barato?

Agora **escreva você a terceira regra**, `rascunhos-esfriam`: objetos de `rascunhos/` vão para `STANDARD_IA` depois de 30 dias. A ação se chama `Transitions` e é uma **lista** de `{ "Days": ..., "StorageClass": "..." }`. Atenção à vírgula entre as regras.

**5. Aplique e confira:**

```bash
aws s3api put-bucket-lifecycle-configuration --bucket bora-banners --lifecycle-configuration file://infra/s3/bora-banners-lifecycle.json
aws s3api get-bucket-lifecycle-configuration --bucket bora-banners
```

Apareceram as 3 regras? Repare no `TransitionDefaultMinimumObjectSize` de `128K` na resposta do `put`: por causa do tamanho mínimo cobrado (visto na Base teórica), o lifecycle nem move objeto menor que isso.

> ✋ **Checkpoint:** e aquele setlist de poucos bytes que você mandou **direto** para o `STANDARD_IA` no passo 1? A BoraShow **economizou ou gastou** com ele? 😬
>
> 💸 **Rafa:** "Me devolve meus centavos."

> 🕰️ **E os rascunhos, mudaram de classe?** No emulador, nunca: ele **guarda** a regra, mas não envelhece objetos. Por isso conferimos a **configuração**.

## 💥 Quebre de propósito

O Rafa se empolgou: "Manda os rascunhos para o Glacier Instant em **10** dias, já!". No seu arquivo, acrescente na lista `Transitions` da regra `rascunhos-esfriam` um segundo degrau:

```json
{ "Days": 10, "StorageClass": "GLACIER_IR" }
```

Rode o `put-bucket-lifecycle-configuration` de novo e **leia o erro**: qual `Days` tem que ser maior do que qual, e por quê (a escada, visto na Base teórica)? E mandar só para o IA, já no dia 10? O emulador aceita, mas a AWS real recusa (o mínimo de 30 dias).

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
2. Na AWS real, um dia depois de aplicar a `rascunhos-esfriam`, o Rafa vê que os rascunhos antigos continuam em `STANDARD` e diz "a regra não funciona". Lá há PDFs de 5 MB e `.txt` de 2 KB, todos com 6 meses. Preveja o que acontece com cada tipo, e em quanto tempo.
3. O app de celular passa a subir vídeos de 3 GB, e 1 em cada 10 uploads cai no meio. Sem a regra `limpa-upload-pela-metade`, o que acontece com a fatura ao longo de um ano, e por que ninguém percebe olhando o bucket? Com a regra de 7 dias, quanto "lixo" pode existir, no máximo?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.07: lifecycle e classes de armazenamento"
```

> 🔜 **Próxima aula:** 🐉 **Boss.** O Rafa auditou a role da app e não gostou do que viu. E o Cambista Robô está de olho. Traga tudo do módulo.

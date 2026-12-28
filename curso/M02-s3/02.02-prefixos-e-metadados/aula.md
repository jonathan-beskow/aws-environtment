# 02.02 · Prefixos, listagem e metadados

> ⏱️ ~30 min (≈6 de leitura + ≈24 de prática) · 🎯 Entender que "pasta" no S3 é só um pedaço do nome, e controlar o Content-Type e os metadados de um objeto

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.02`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-18** · de: Dona Cida
>
> "Chegou a arte do **Rock in Bora**! 🎸 Duas coisas:
> 1. No S3 eu vejo as pastas `publico` e `rascunhos`, mas o Rafa jura que **pasta não existe** no S3. Quem tá certo?
> 2. Da última vez que o estagiário subiu um banner, eu abri o link e o navegador **baixou** um arquivo esquisito em vez de **mostrar** a imagem. Dessa vez, sem vexame!"

## 📖 Base teórica

### O problema
O console desenha pastinhas, o `s3 ls` mostra `PRE`, e o Rafa jura que pasta não existe. E o navegador decide entre **mostrar** e **baixar** por algo que não está nos bytes do arquivo. Os dois mistérios têm a mesma raiz: no S3, o que parece estrutura é **texto** (a chave) e **cabeçalho** (os metadados).

### Como a listagem funciona por baixo
O bucket é um índice **plano** de chaves, em ordem alfabética (binária, UTF-8). A chamada `ListObjectsV2` percorre esse índice:

1. **`Prefix`**: devolve só as chaves que começam com aquele texto. É comparação de `String`, não navegação.
2. **`Delimiter`** (quase sempre `/`): de cada chave, olha o trecho **depois do prefixo até o próximo delimitador**. Chaves que compartilham esse trecho viram **uma** entrada em `CommonPrefixes` e não aparecem em `Contents`. É isso que o console e o `s3 ls` desenham como pasta.
3. **`MaxKeys`**: no máximo **1.000** itens por resposta (`Contents` + `CommonPrefixes`). Se sobrou, vem `IsTruncated: true` e um `NextContinuationToken`.
4. A próxima página é **outra requisição**, com `ContinuationToken=<token>`, até `IsTruncated` ser `false`.

O CLI faz o passo 4 sozinho: `aws s3 ls` e `aws s3api list-objects-v2` **paginam por você** e juntam tudo. No SDK Java, ou você usa o *paginator* (`listObjectsV2Paginator`), ou faz o laço do token. Quem esquece disso vê "só 1.000 arquivos" em produção.

☕ **Ponte Java:** parece o `Pageable` do Spring Data, mas por **cursor** (o token), não por número de página: não dá para pular direto para a página 7.

### Metadados: de sistema × de usuário
| | De sistema | De usuário |
|---|---|---|
| Exemplos | `Content-Type`, `Content-Length`, `ETag`, `Last-Modified` | `x-amz-meta-evento` |
| Quem define | o S3 (tamanho, data, ETag) ou você no upload (Content-Type) | só você, no upload |
| No download | cabeçalhos HTTP padrão: o navegador **obedece** | cabeçalhos `x-amz-meta-*`: o navegador ignora; servem ao seu código |

- **Content-Type:** o S3 não olha o conteúdo para descobrir o tipo. Ele grava o que o upload mandou e repete em todo download.
- **ETag:** uma impressão digital do conteúdo; num upload simples (sem criptografia KMS), é o MD5 dos bytes (multipart muda a regra). Mudou o conteúdo, mudou o ETag. Pense num `hashCode()` usado para cache.
- **Imutáveis:** metadado é gravado **junto** com o objeto. Não existe "editar metadado": mudar = gravar o objeto de novo na mesma chave. O jeito barato é **copiar o objeto sobre ele mesmo**, dentro do S3, sem os bytes passarem pela sua máquina.
- Metadados de usuário somam no máximo 2 KB, e o S3 **não pesquisa** por eles.

### O que costuma dar errado
| Sintoma | Causa |
|---|---|
| navegador **baixa** em vez de mostrar | Content-Type gravado errado (ou não informado) no upload |
| código Java "perdeu" arquivos: só vêm 1.000 | listagem sem paginação |
| `--prefix` não acha nada | prefixo é texto exato: maiúscula, `/` no começo (`/publico`) ou acento contam |

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## 📂 Parte 1: as "pastas"

**1. Liste o bucket dos banners do jeito de sempre, e depois tudo:**

```bash
aws s3 ls s3://bora-banners
aws s3 ls s3://bora-banners --recursive
```

O `PRE` na primeira listagem significa *prefix*. Agora pergunte direto para a API quais objetos existem:

```bash
aws s3api list-objects-v2 --bucket bora-banners --query "Contents[].Key"
```

> ✋ Quantos objetos tem o bucket? Aparece algum objeto chamado `publico/` ou `rascunhos/`?

O bucket é plano (visto na Base teórica): `publico/banner-rock.txt` é uma `String` com `/` no meio, e "listar uma pasta" é um `mapa.keySet().stream().filter(k -> k.startsWith("publico/"))`.

**2. O `--prefix` é exatamente esse `startsWith`.** Preveja o resultado **antes** de rodar (repare: `publ`, pela metade):

```bash
aws s3api list-objects-v2 --bucket bora-banners --prefix publ --query "Contents[].Key"
```

> ✋ Funcionou com meia palavra? O que isso prova sobre as "pastas"?

**3. E de onde o `s3 ls` tira as pastas?** Do `--delimiter`: ele agrupa as chaves pelo pedaço que vai até a próxima `/` e devolve esses grupos como `CommonPrefixes`:

```bash
aws s3api list-objects-v2 --bucket bora-banners --delimiter / --query "CommonPrefixes[].Prefix"
```

A "pasta" é calculada **na hora da listagem**. O console da AWS e o `aws s3 ls` fazem exatamente isso para desenhar pastinhas para você.

Quer ver o mecanismo inteiro? Rode o mesmo comando **sem** o `--query`: com o `--delimiter`, nenhuma chave com `/` aparece em `Contents`; cada "pasta" vira uma entrada só em `CommonPrefixes`.

## 🏷️ Parte 2: o banner e o Content-Type

**4. Crie o arquivo do banner.** Um SVG é uma imagem escrita em texto (XML). Rode o bloco inteiro de uma vez:

```bash
mkdir -p infra/banners
cat > infra/banners/rock-in-bora.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="480" height="240">
  <rect width="480" height="240" fill="midnightblue"/>
  <text x="24" y="80" font-size="36" fill="gold">ROCK IN BORA 2027</text>
  <text x="24" y="140" font-size="24" fill="white">Os Paralamas da Nuvem</text>
  <text x="24" y="200" font-size="14" fill="lightgray">Proibida a entrada de Cambista Robô</text>
</svg>
EOF
```

> 🐚 **Bash de bolso:**
> - `mkdir -p pasta` cria a pasta (e as de cima, se faltar) e não reclama se ela já existe.
> - `cat > arquivo <<'EOF'` ... `EOF` é um *heredoc*: tudo o que vem entre as duas linhas `EOF` vai para dentro do `arquivo`. As aspas em `'EOF'` dizem "não interprete nada aí dentro, copie igualzinho".
> - Prefere o editor? Pode criar o arquivo nele e colar o conteúdo do `<svg` até o `</svg>`. O resultado é o mesmo.

Quer ver o banner? Abra o arquivo no navegador (arraste o `rock-in-bora.svg` para uma aba). 🤘

## 💥 Quebre de propósito: o upload do estagiário

**5. Suba do jeito que o estagiário subiu**, pela API crua, sem dizer o tipo:

```bash
aws s3api put-object --bucket bora-banners --key publico/rock-in-bora.svg \
  --body infra/banners/rock-in-bora.svg
aws s3api head-object --bucket bora-banners --key publico/rock-in-bora.svg
```

> ✋ Qual é o `ContentType`? Na 02.01 o `index.html` ganhou `text/html` sozinho. Por que aqui não?

O tipo gravado no upload volta como cabeçalho em todo download (visto na Base teórica), e `binary/octet-stream` diz ao navegador "salve no disco": eis o vexame da Dona Cida.

**6. Suba de novo, agora dizendo o tipo e com uma etiqueta (metadado) do evento:**

```bash
aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/rock-in-bora.svg \
  --content-type image/svg+xml --metadata evento=rock-in-bora
aws s3api head-object --bucket bora-banners --key publico/rock-in-bora.svg
```

O `aws s3 cp` até adivinharia `image/svg+xml` pela extensão, mas **tipo importante a gente diz, não deixa adivinhar.**

O metadado aparece em `Metadata` e viaja como `x-amz-meta-evento` (de usuário, visto na Base teórica).

## ✏️ Parte 3: mudar metadado sem reenviar

**7. A Dona Cida quer mais uma etiqueta:** `artista=paralamas-da-nuvem`. Metadado não se edita: o objeto é **copiado sobre ele mesmo** com os metadados novos. Preveja e rode:

```bash
aws s3api copy-object --bucket bora-banners --key publico/rock-in-bora.svg \
  --copy-source bora-banners/publico/rock-in-bora.svg \
  --metadata evento=rock-in-bora,artista=paralamas-da-nuvem
```

Leia o erro inteiro. Por padrão, a cópia **mantém** os metadados da origem (`--metadata-directive COPY`), e copiar um objeto sobre ele mesmo sem mudar nada é proibido.

**8. Use `--metadata-directive REPLACE`.** Ele troca **todos** os metadados do objeto, inclusive o Content-Type: o que você não repetir, se perde. Complete as lacunas:

```text
aws s3api copy-object --bucket bora-banners --key publico/rock-in-bora.svg \
  --copy-source bora-banners/publico/rock-in-bora.svg \
  --metadata-directive REPLACE \
  --content-type ____ \
  --metadata evento=____,artista=paralamas-da-nuvem
```

> ✋ Confira com `head-object`: o `ContentType` continua `image/svg+xml`? Os **dois** metadados estão lá?

## 🏆 Desafio

- 🟡 Copie o banner para `publico/teste.svg` usando `copy-object` com `REPLACE` **sem** o `--content-type`. Que tipo o `teste.svg` ganhou? Imagine isso num script "só para trocar uma etiqueta" rodando em mil banners. Depois apague o `teste.svg`.
- 🔴 O console da AWS tem um botão **"Criar pasta"**. Ué, pasta não existia? Faça o que ele faz: `put-object` com `--key publico/eventos/` e **sem** `--body`. Depois investigue com `aws s3 ls s3://bora-banners/publico/` e com `list-objects-v2 --prefix publico/eventos/`. O que o botão cria de verdade? No fim, apague com `aws s3 rm s3://bora-banners/publico/eventos/`.

## ✅ Verificar

```bash
bash scripts/verificar.sh 02.02
```

## 🧠 3 perguntas

1. Se pasta não existe no S3, por que a "pasta" `rascunhos/` **sumiria** da listagem se alguém apagasse o único arquivo dela? (Só pense, não apague!)
2. O Rafa quer que o PDF do ingresso seja **baixado**, não aberto no navegador. Ele sobe com `--content-type application/pdf --metadata disposicao=attachment`. O navegador baixa ou abre o PDF?
3. Você precisa trocar um metadado de um banner de 2 GB. Precisa baixar e subir de novo? E o que acontece com o Content-Type se você esquecer dele no `REPLACE`?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.02: prefixos, listagem e metadados"
```

> 🔜 **Próxima aula:** a Dona Cida cansou de pedir para o dev subir banner pelo terminal. Bora fazer o BoraShow subir sozinho, em Java.

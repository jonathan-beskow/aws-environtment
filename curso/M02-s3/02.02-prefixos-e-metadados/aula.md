# 02.02 · Prefixos, listagem e metadados

> ⏱️ ~20 min · 🎯 Entender que "pasta" no S3 é só um pedaço do nome, e controlar o Content-Type e os metadados de um objeto

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.02`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-18** · de: Dona Cida
>
> "Chegou a arte do **Rock in Bora**! 🎸 Duas coisas:
> 1. No S3 eu vejo as pastas `publico` e `rascunhos`, mas o Rafa jura que **pasta não existe** no S3. Quem tá certo?
> 2. Da última vez que o estagiário subiu um banner, eu abri o link e o navegador **baixou** um arquivo esquisito em vez de **mostrar** a imagem. Dessa vez, sem vexame!"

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

O bucket é **plano**: só existem chaves, e a chave `publico/banner-rock.txt` é uma `String` que por acaso tem uma `/` no meio. Não existe `mkdir` no S3.

☕ **Ponte Java:** lembra do `Map<String, byte[]>`? Ninguém cria pasta num `Map`. Você só faz `put("publico/banner-rock.txt", bytes)`. E "listar uma pasta" é filtrar as chaves por começo:

```java
mapa.keySet().stream().filter(k -> k.startsWith("publico/"))
```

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

O S3 guarda o Content-Type **no momento do upload** e o devolve como cabeçalho HTTP em **todo** download. O navegador obedece: `binary/octet-stream` quer dizer "são bytes quaisquer, salve no disco". Para **mostrar** um SVG, o cabeçalho tem que dizer `image/svg+xml`. Eis o vexame da Dona Cida.

☕ **Ponte Java:** no Spring você escolhe o tipo **em cada resposta** (`ResponseEntity.ok().contentType(...)`). No S3 você escolhe **uma vez, no upload**, e ele repete aquilo para sempre.

**6. Suba de novo, agora dizendo o tipo e com uma etiqueta (metadado) do evento:**

```bash
aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/rock-in-bora.svg \
  --content-type image/svg+xml --metadata evento=rock-in-bora
aws s3api head-object --bucket bora-banners --key publico/rock-in-bora.svg
```

O `aws s3 cp` até adivinharia `image/svg+xml` pela extensão, mas **tipo importante a gente diz, não deixa adivinhar.**

Os metadados aparecem em `Metadata` e viajam como cabeçalhos `x-amz-meta-evento` em todo download. Atenção: o S3 **não pesquisa** por metadado (não existe "liste tudo com `evento=rock-in-bora`"). Para achar coisas, o que vale é o **prefixo** da chave.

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
2. Por que o navegador **baixou** o banner do estagiário em vez de mostrar? Onde fica guardada essa informação?
3. Você precisa trocar um metadado de um banner de 2 GB. Precisa baixar e subir de novo? E o que acontece com o Content-Type se você esquecer dele no `REPLACE`?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.02: prefixos, listagem e metadados"
```

> 🔜 **Próxima aula:** a Dona Cida cansou de pedir para o dev subir banner pelo terminal. Bora fazer o BoraShow subir sozinho, em Java.

# 02.02 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- O bucket é um índice **plano** de chaves; `Prefix` é `startsWith` e `Delimiter` agrupa o trecho até a próxima `/` em `CommonPrefixes`. A "pasta" é calculada na listagem.
- `ListObjectsV2` devolve no máximo **1.000** itens por chamada; o resto vem por **continuation token**. O CLI pagina sozinho; o código Java precisa de paginator ou laço.
- Metadados de **sistema** (Content-Type, ETag...) viram cabeçalhos que o navegador obedece; de **usuário** viram `x-amz-meta-*`. Todos são gravados com o objeto e **não se editam**: mudar = gravar de novo (copiar sobre si mesmo).

**Pergunta 1 (previsão):** "O bucket tem 2.500 objetos em `ingressos/`. Seu código Java faz **uma** chamada `listObjectsV2` com esse prefixo. Quantas chaves voltam?"
- Esperado: **1.000** (o máximo por resposta). O resto exige outra chamada com o `nextContinuationToken` (ou o `listObjectsV2Paginator`).
- Erro provável: "2.500", porque no CLI sempre veio tudo. Cobre o porquê: quem juntou as páginas foi o CLI, não o S3.

**Pergunta 2 (previsão):** "Chaves: `publico/a.svg`, `publico/2027/b.svg`, `rascunhos/c.txt`. Com `--prefix publico/ --delimiter /`, o que vem em `CommonPrefixes`?"
- Esperado: só `publico/2027/`. (Em `Contents` fica `publico/a.svg`; o `rascunhos/c.txt` nem entra, porque não casa o prefixo.)
- Erro provável: pôr `publico/2027/b.svg` em `Contents`, ou listar `publico/` como CommonPrefix. Degrau: "depois de tirar o prefixo `publico/`, onde fica a próxima `/` em cada chave?".


Os **porquês** desta aula: (1) o S3 é um mapa plano de chaves; pasta é ilusão de listagem; (2) o Content-Type é gravado no upload e repetido em todo download, e é ele que decide se o navegador mostra ou baixa; (3) metadado não se edita: só reenviando ou copiando sobre si mesmo, e o `REPLACE` troca **tudo**.

## Respostas

- **Checkpoint do passo 1:** com o estado do `restaurar.sh`, 2 objetos: `publico/banner-rock.txt` e `rascunhos/lineup-secreto.txt` (o aluno pode ter outros, ex.: `app/banner-novo.txt` da 01.05). Nenhum objeto chamado `publico/` ou `rascunhos/`.
- **Checkpoint do passo 2:** funciona com `publ`: devolve tudo que começa com `publ`. Prova que é comparação de texto (`startsWith`), não navegação de pasta.
- **Passo 3:** `["publico/", "rascunhos/"]`. Na linha de observação logo depois (mesmo comando sem `--query`): só `CommonPrefixes`, sem `Contents`, se todas as chaves do bucket tiverem `/` (estado do `restaurar.sh`); se o aluno tiver algum objeto na raiz, ele aparece em `Contents`. Os outros campos da resposta (`KeyCount`, `Delimiter`...) não são o foco. (A pergunta "e se apagar o único arquivo de `rascunhos/`?" ficou para a P1. Não deixe o aluno apagar: as aulas 02.05 e seguintes usam o line-up secreto.)
- **Checkpoint do passo 5:** `binary/octet-stream`. Na 02.01 foi o `aws s3 cp` (alto nível) que adivinhou pela extensão; o `s3api put-object` é 1:1 com a API e só manda o que você mandou. Sem tipo, o S3 grava o padrão `binary/octet-stream`.
- **Passo 6:** `head-object` mostra `"ContentType": "image/svg+xml"` e `"Metadata": {"evento": "rock-in-bora"}`. Metadado vira cabeçalho `x-amz-meta-evento` (o S3 guarda o nome em minúsculas: `--metadata Evento=X` vira `evento`).
- **Passo 7:** `InvalidRequest ... This copy request is illegal because it is trying to copy an object to itself without changing the object's metadata, storage class, website redirect location or encryption attributes.` O `--metadata` é **ignorado** com a diretiva padrão `COPY`, então a cópia não muda nada, e copiar sobre si mesmo sem mudança é proibido. Boa hora para praticar a leitura de erro da 00.04: a mensagem já lista o que precisaria mudar.
- **Passo 8 (gabarito):**
  ```bash
  aws s3api copy-object --bucket bora-banners --key publico/rock-in-bora.svg \
    --copy-source bora-banners/publico/rock-in-bora.svg \
    --metadata-directive REPLACE \
    --content-type image/svg+xml \
    --metadata evento=rock-in-bora,artista=paralamas-da-nuvem
  ```
  Checkpoint: `image/svg+xml` e os dois metadados. Se o aluno esqueceu o `--content-type`, o tipo volta para `binary/octet-stream` (o verificar pega). Se esqueceu o `evento`, ele some (o verificar pega também).
- **🟡:**
  ```bash
  aws s3api copy-object --bucket bora-banners --key publico/teste.svg \
    --copy-source bora-banners/publico/rock-in-bora.svg \
    --metadata-directive REPLACE --metadata artista=paralamas-da-nuvem
  aws s3api head-object --bucket bora-banners --key publico/teste.svg
  aws s3 rm s3://bora-banners/publico/teste.svg
  ```
  `teste.svg` fica `binary/octet-stream` e perde o `evento`. Lição: um script "só para trocar uma etiqueta" com `REPLACE` sem repetir o tipo quebra a exibição de mil banners de uma vez. (Detalhe: copiando para **outra** chave **sem** `REPLACE`, o S3 copia os metadados da origem e ignora o `--metadata` passado.)
- **🔴:**
  ```bash
  aws s3api put-object --bucket bora-banners --key publico/eventos/
  aws s3 ls s3://bora-banners/publico/
  aws s3api list-objects-v2 --bucket bora-banners --prefix publico/eventos/ --query "Contents[].[Key,Size]" --output text
  aws s3 rm s3://bora-banners/publico/eventos/
  ```
  O `s3 ls` mostra `PRE eventos/`; o `list-objects-v2` revela um **objeto de 0 bytes** cuja chave termina em `/`. O botão "Criar pasta" do console cria exatamente isso: um objeto vazio para a pasta aparecer antes de ter arquivos. Se sobrar, não atrapalha a 02.03.
- **P1:** some, porque a "pasta" nunca foi guardada: é um **prefixo** comum das chaves, calculado na hora da listagem. O `s3 ls` (e o console) pede `--delimiter /` e o S3 agrupa as chaves até a próxima `/` em `CommonPrefixes`. Sem nenhuma chave começando com `rascunhos/`, não há o que agrupar. (O 🔴 mostra a exceção: o "Criar pasta" do console grava um objeto vazio `rascunhos/` justamente para a pasta não sumir.)
- **P2 (aplicação):** **abre** o PDF. O `x-amz-meta-disposicao` é metadado **de usuário**: vira cabeçalho `x-amz-meta-*`, que o navegador ignora. Quem manda é o `Content-Type: application/pdf` (metadado de sistema), e o navegador sabe mostrar PDF. Para forçar o download existe outro metadado **de sistema**, o `Content-Disposition: attachment` (`--content-disposition attachment` no CLI). Erro provável: "baixa" (achar que qualquer metadado vira instrução para o navegador). Pergunta de apoio: "esse metadado sai como qual cabeçalho?".
- **P3:** não precisa baixar: `copy-object` sobre a mesma chave com `--metadata-directive REPLACE` é uma cópia feita **dentro** do S3 (os bytes não passam pela sua máquina; vale até 5 GB numa chamada só). Mas o `REPLACE` troca todos os metadados: esquecendo o `--content-type`, ele vira `binary/octet-stream`.

## Escada de dicas por passo

- **Passo 1/2 ("cadê as pastas?"):** 1. "Na lista do `list-objects-v2`, qual é o nome completo do banner?" 2. "Se fosse um `Map<String, byte[]>`, como você acharia tudo de `publico/`?" 3. `startsWith` = `--prefix`.
- **Passo 3:** 1. "O que o `--delimiter /` faz com o pedaço depois da primeira `/`?" 2. Mostre a saída sem o `--query`, com `CommonPrefixes` e `Prefix`.
- **Passo 5:** 1. "O que a 02.01 disse sobre `s3` vs `s3api`?" 2. "Qual dos dois adivinha coisas?"
- **Passo 7:** 1. "O que a mensagem diz que precisaria mudar?" 2. "Qual o valor padrão de `--metadata-directive`?" (`aws s3api copy-object help`) 3. `REPLACE`.
- **Passo 8:** 1. "O que o `REPLACE` substitui?" 2. "Qual tipo o SVG precisa ter?" 3. Lacunas: `image/svg+xml` e `rock-in-bora`.

## Erros comuns

| Sintoma | Causa | Saída |
|---|---|---|
| verificar: "Content-Type é image/svg+xml" ❌ depois do passo 8 | `REPLACE` sem `--content-type` | refazer o passo 8 com as duas lacunas |
| verificar: "Metadado evento" ❌ depois do passo 8 | `REPLACE` só com `artista` | o `--metadata` do `REPLACE` precisa ter os dois |
| `The user-provided path infra/banners/rock-in-bora.svg does not exist` / `Error parsing parameter '--body'` | terminal fora da raiz do repo, ou o heredoc não rodou | `pwd`; `ls infra/banners` |
| o terminal fica em `>` (ou `heredoc>` no zsh) sem voltar | a linha final `EOF` não foi colada (ou ganhou espaço antes) | digitar `EOF` sozinho numa linha e Enter; conferir o arquivo |
| arquivo SVG com lixo ou vazio | colou só um pedaço do bloco | rodar o bloco inteiro de novo (o `>` sobrescreve) |
| `NoSuchKey` no `copy-object` | `--copy-source` com barra no começo ou nome errado | formato `bucket/chave`: `bora-banners/publico/rock-in-bora.svg` |
| `--delimiter /` estranho no Windows | Git Bash converte `/` em caminho | o `ambiente.sh` liga `MSYS_NO_PATHCONV=1`; terminal novo precisa do `source` |
| aparece `VersionId` nas respostas | versionamento ligado no bucket (alguém rodou `restaurar.sh` de aula posterior) | sem problema; é o assunto da 02.06 |

## Notas técnicas (testado no emulador em 2026-12-21)

- Content-Type: `aws s3 cp arquivo.svg` → `image/svg+xml` (palpite pela extensão, via `mimetypes` do Python; no Windows o palpite pode consultar o registro e variar). `s3api put-object` sem `--content-type`, `aws s3 cp -` (stdin), arquivo sem extensão e `--no-guess-mime-type` → `binary/octet-stream`.
- SDK Java v2 (para a 02.03): `RequestBody.fromFile(...)` adivinha pelo nome do arquivo; `fromInputStream`/`fromBytes` mandam `application/octet-stream` se o `PutObjectRequest` não tiver `contentType`. Por isso a 02.03 passa o tipo do `MultipartFile` explicitamente.
- `copy-object` sobre si mesmo sem `REPLACE` → `InvalidRequest` (igual à AWS). Com `REPLACE` e sem `--content-type` → `binary/octet-stream`. O `aws s3 cp s3://... s3://...` com `--content-type` já manda `REPLACE` sozinho.
- `list-objects-v2 --delimiter /` devolve `CommonPrefixes`; `--prefix publ` (meia palavra) funciona.
- `put-object` só com `--key pasta/` cria objeto de 0 bytes (o "Criar pasta" do console).
- O S3 não busca por metadado. Para "todos os banners do evento X", ou se modela a chave (`publico/eventos/{id}/banner`, como na 02.03) ou se guarda um índice num banco (DynamoDB, mais adiante).
- O `verificar.sh` confere arquivo local, objeto, Content-Type e os dois metadados (`evento` e `artista`).
- O `gabarito.sh` **não reenvia** se o objeto já tiver `image/svg+xml` e `evento=rock-in-bora` (com versionamento ligado nas aulas seguintes, cada reenvio criaria uma versão). Se precisar enviar, usa `infra/banners/rock-in-bora.svg` quando existe, senão o mesmo SVG embutido; grava `evento` e `artista`.
- O SVG da aula é curto de propósito (6 linhas: só fundo e textos; o heredoc é o travamento nº 1 no zsh). O verificar só exige "Paralamas da Nuvem". O SVG não tem `#`, `$` nem `!` de propósito: copiado no terminal, nada é interpretado (cores por nome: `midnightblue`, `gold`).

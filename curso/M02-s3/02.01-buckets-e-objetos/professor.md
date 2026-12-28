# 02.01 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- S3 é **object storage**: chave → objeto inteiro por HTTP. Não edita no meio e não tem pasta de verdade (diferente de block/EBS e file/EFS).
- Bucket mora numa **região**, mas o **nome é global** porque vira hostname. Objeto = chave + bytes + metadados.
- **Durabilidade** (não perder) ≠ **disponibilidade** (conseguir acessar agora); e o S3 tem consistência forte: depois do 200 no `PUT`, a leitura seguinte já vê o novo.

**Pergunta 1 (previsão):** "O `index.html` de 2 MB já está no S3 e você quer trocar só o título dentro dele. O que precisa ir pela rede?"
- Esperado: o objeto **inteiro** (os 2 MB) num novo `PUT`. Object storage não tem "editar no meio": o objeto é substituído por completo.
- Erro provável: "só a linha que mudou" (pensando em file system ou em `git`). Degrau: "no `Map<String, byte[]>`, dá para mudar meio `byte[]` com um `put`?".

**Pergunta 2 (lacuna):** "Complete: durabilidade é a chance de o objeto não ____; disponibilidade é a chance de eu conseguir ____ agora. O S3 ficou 10 minutos fora do ar e depois voltou com tudo: isso feriu a ____."
- Esperado: **se perder** / **acessar** / **disponibilidade**.
- Erro provável: tratar os dois como sinônimos, ou trocar a ordem no fim. Bônus se ele lembrar que o emulador não tem durabilidade nenhuma (estado em memória).


Aula sem Java e sem IAM: é a "aula do HD na nuvem". O foco do **porquê** está em três pontos: nome global (DNS), `s3` vs `s3api` (alto nível adivinha; API crua faz só o que você pede) e o `rb` que se recusa a apagar bucket com conteúdo.

## Respostas

- **Passo 0:** `000000000000`. Se aparecer outro número, ou erro de credencial, **pare tudo**: o terminal está sem `ambiente.sh` e, no Mac de trabalho, falaria com a AWS real.
- **Passo 1:** `make_bucket failed: s3://Bora_Site An error occurred (InvalidBucketName) ... The specified bucket is not valid.` O nome vira parte de um hostname (`bora-site.s3.amazonaws.com`, o estilo *virtual-hosted*). DNS não diferencia maiúsculas e não aceita `_` em hostname; por isso as regras. Outros nomes que também falham no emulador: `BoraSite`, `ab` (curto demais), `bora.site..x` (pontos seguidos).
- **Passo 2 (de novo):** não dá erro: aparece `make_bucket: bora-site` outra vez. É o comportamento da AWS real na `us-east-1`: criar um bucket que **já é seu** responde 200 OK. Em outras regiões viria `BucketAlreadyOwnedByYou` (409). Nome de **outra** conta: `BucketAlreadyExists` (409), em qualquer região. O emulador só tem uma conta, então esse último não dá para mostrar.
- **s3 vs s3api (`ls`):** mesmos buckets; o `s3 ls` mostra data + nome em texto, o `s3api list-buckets` devolve JSON (aqui filtrado pelo `--query`). O aluno pode ver outros buckets de experimentos; tudo bem.
- **Checkpoint do passo 4:** `ContentType: text/html`. Quem preencheu foi o **`aws s3 cp`**: ele adivinha o tipo pela extensão do arquivo. O `s3api put-object` não adivinharia (vira `binary/octet-stream`). Não entregue a explicação completa: é o gancho da 02.02. Basta "o `s3` é o alto nível que adivinha coisas".
- **Checkpoint do passo 5:** a 1ª execução envia só o `index.html` (mudou); a 2ª não envia nada. O `sync` compara **tamanho e data de modificação** (local mais novo que o do bucket → envia). Ele não compara o conteúdo byte a byte.
  - ⚠️ Se o aluno salvar o arquivo e rodar o `sync` **no mesmo segundo**, a 2ª execução pode enviar de novo (o `LastModified` do bucket é truncado em segundos e fica "mais velho" que o arquivo local). Na 3ª para. Não é erro dele.
- **Passo 6:** o `rm` responde `delete: s3://bora-site/senha-wifi.txt`. Curiosidade: `rm` de uma chave que **não existe** também responde `delete:` sem erro (o `DeleteObject` do S3 é idempotente, igual na AWS real).
- **💥:** `remove_bucket failed: ... (BucketNotEmpty) ... The bucket you tried to delete is not empty`. Por quê:
  1. apagar bucket é irreversível, e apagar junto milhões de objetos por um comando digitado errado seria um desastre;
  2. quando um bucket é apagado, **o nome fica livre para qualquer pessoa no mundo**. Se algum app, link ou DNS ainda aponta para ele, quem criar o bucket com aquele nome passa a receber os dados ou servir conteúdo no seu lugar (o Cambista Robô adoraria). Por isso apagar bucket é decisão pensada.
- **🟡:**
  ```bash
  aws s3 mb s3://bora-lixo
  echo "lixo" | aws s3 cp - s3://bora-lixo/lixo.txt
  aws s3 rb s3://bora-lixo --force
  aws s3 ls
  ```
  O verificar não olha o `bora-lixo`; se sobrar, não atrapalha.
- **🔴:** `--dryrun`. Ex.: `aws s3 sync infra/site/ s3://bora-site/ --delete --dryrun`. Com o bucket em dia não aparece nada; para ver o efeito, suba um arquivo só no bucket (`echo x | aws s3 cp - s3://bora-site/x.txt`) e o ensaio mostra `(dryrun) delete: s3://bora-site/x.txt`. Por quê ensaiar: `--delete` com a pasta errada (vazia, ou origem e destino trocados) apaga o bucket inteiro ou a sua pasta local. Depois do 🔴, peça para apagar o `x.txt` de verdade.
- **P1 (aplicação):** **não dá**. A região é do bucket, mas o **nome** é global (vira hostname, e DNS é um só): `bora-site` já existe, e é seu. Na AWS real viria um erro de "bucket já existe e é seu" (`BucketAlreadyOwnedByYou`); no emulador, que só tem uma conta, não teste: fica no raciocínio. Nome bom: algo com sufixo de região e conta, como `borashow-site-eu-west-1-<conta>`. Erro provável: "dá, porque é outra região" (achar que o nome é por região). Pergunta de apoio: "esse nome vai aparecer em qual hostname?".
- **P2:** `s3` = comandos de alto nível para gente (copiar, sincronizar, pastas inteiras), que podem fazer várias chamadas e adivinhar coisas; `s3api` = uma operação da API por comando, JSON, controle total (metadados, versões, configurações do bucket). Dia a dia de arquivo: `s3`. Configuração fina e scripts que precisam de precisão: `s3api`.
- **P3:** apagar um monte de objetos por engano com um comando só, e liberar o nome do bucket para outra pessoa no mundo.

## Escada de dicas por passo

- **Passo 1 (entender o erro):** 1. "Qual o código entre parênteses?" 2. "Esse nome vai aparecer onde?" (mostre `bora-site.s3.amazonaws.com`) 3. "Hostname aceita `_`? Diferencia maiúscula?"
- **Passo 3 (pasta):** 1. "Onde o `cp` do passo 4 procura o arquivo?" 2. Caminho relativo a partir da **raiz do repositório**: `infra/site/index.html`. No terminal: `mkdir -p infra/site`.
- **Passo 5 (sync):** 1. "O sync olha o quê para decidir?" 2. `aws s3 sync help`, seção de descrição. 3. Tamanho e data.
- **💥 (por que recusar):** 1. "E se fosse o bucket de ingressos?" 2. "Depois de apagado, de quem é o nome?"

## Erros comuns

| Sintoma | Causa | Saída |
|---|---|---|
| `ParamValidation: <S3Uri> ... Invalid argument type` | esqueceu o `s3://` (`aws s3 mb bora-site`) | `aws s3 mb s3://bora-site` |
| `The user-provided path infra/site/index.html does not exist.` | terminal fora da raiz do repositório, ou nome errado (`index.htm`) | `pwd`; voltar para a raiz |
| `NoSuchBucket` | erro de digitação no nome (`bora-sit`) | `aws s3 ls` para ver os nomes |
| Conta diferente de `000000000000` / `Unable to locate credentials` | terminal sem `ambiente.sh` | `source scripts/ambiente.sh` e conferir a conta **antes** de qualquer `mb`/`rb` |
| Emoji/acentos estranhos no `cp ... -` (Windows) | terminal fora de UTF-8 | o arquivo está certo; o `ambiente.sh` já exporta `PYTHONUTF8=1`; conferir o Git Bash em UTF-8 |
| verificar: "O bucket está igual à sua pasta" ❌ | editou o `index.html` depois do último `sync` | rodar o `sync` de novo |

## Notas técnicas (testado no emulador em 2026-12-21)

- `InvalidBucketName` vem tanto do `s3 mb` quanto do `s3api create-bucket`, com a mesma mensagem da AWS.
- `mb` repetido no próprio bucket: sucesso silencioso (igual à `us-east-1` real).
- `aws s3 cp arquivo.html` → `ContentType: text/html` (palpite pela extensão); `aws s3 cp -` (stdin) e `s3api put-object` sem `--content-type` → `binary/octet-stream`.
- `head-object` mostra também `ServerSideEncryption: AES256`: o S3 criptografa tudo em repouso por padrão (SSE-S3). Se o aluno perguntar, é isso; o assunto volta no módulo de segurança.
- `rb --force` apaga objetos e bucket. `rb` sem `--force` em bucket com objetos → `BucketNotEmpty`.
- O verificar compara o **tamanho** do `index.html` local com o `ContentLength` do objeto (detecta "editei e esqueci o sync" e é robusto a CRLF no Windows, porque o arquivo enviado é o mesmo do disco).
- O `gabarito.sh` sobe `infra/site/index.html` se existir (o arquivo vem pelo git); senão, gera um HTML mínimo inline. Ele força `Content-Type: text/html; charset=utf-8`.
- O fim da aula deixa o gancho "daqui a três aulas ela abre": a recompensa vem na 02.04, passo 2 (URL temporária do `index.html`).
- Se o aluno perguntar "como a Dona Cida abre isso no navegador?": hoje não abre, e é de propósito. Bucket público passa pelo Block Public Access (02.05); o jeito certo de mostrar sem abrir o bucket é URL temporária (02.04) e, para site de verdade, CloudFront (11.05).

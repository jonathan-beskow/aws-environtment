# 02.01 · Buckets e objetos pelo CLI

> ⏱️ ~20 min · 🎯 Criar um bucket, subir, baixar, sincronizar e apagar arquivos, e saber quando usar `aws s3` ou `aws s3api`

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.01`.

## 🎫 O ticket

> **BORA-17** · de: Dona Cida
>
> "Todo mundo me pergunta quando a BoraShow abre! Quero uma página **'em breve'** guardada na nuvem hoje. O Rafa falou que servidor custa caro e que o S3 guarda arquivo por centavos. Então bora de S3!"

## 🪣 S3 em 3 ideias

- **Bucket**: o "balde" onde os arquivos moram. O nome é **único no mundo inteiro** (de todas as contas da AWS), porque ele vira parte de um endereço na internet: `bora-site.s3.amazonaws.com`.
- **Objeto**: o arquivo em si (os bytes) + algumas informações sobre ele (tamanho, tipo, data).
- **Chave** (*key*): o nome completo do objeto dentro do bucket, por exemplo `index.html` ou `publico/banner-rock.txt`.

☕ **Ponte Java:** um bucket é um `Map<String, byte[]>` gigante e durável. A chave é a `String`, o objeto é o `byte[]`. Guardar é `put`, ler é `get`, apagar é `remove`.

## ⌨️ Mão na massa

**0. Hábito de profissional:** antes de criar qualquer coisa, confira em que conta você está.

```bash
aws sts get-caller-identity --query Account --output text
```

Tem que ser `000000000000` (o emulador). Qualquer outro número: **pare** e rode `source scripts/ambiente.sh`.

**1. Preveja e rode.** Nome bonito, com maiúscula e sublinhado:

```bash
aws s3 mb s3://Bora_Site
```

> ✋ Leia o erro: qual o código dele? Por que um nome de bucket não pode ter `_` nem letra maiúscula? (Dica: olhe de novo o endereço `bora-site.s3.amazonaws.com`.)

Regras do nome: 3 a 63 caracteres, só **minúsculas, números, `-` e `.`**, começando e terminando com letra ou número.

**2. Agora o nome certo** (`mb` = *make bucket*):

```bash
aws s3 mb s3://bora-site
```

Rode o **mesmo comando de novo**. Deu erro? Na `us-east-1`, criar um bucket que **já é seu** responde "ok". Se o nome fosse de **outra conta**, viria `BucketAlreadyExists` (o emulador só tem uma conta).

> 💸 **Rafa:** "Na AWS de verdade, `bora-site` provavelmente já tem dono. Por isso as empresas põem um sufixo único, tipo `borashow-site-123456789012`."

## 🔀 Dois sabores de CLI: `s3` e `s3api`

Liste os buckets dos dois jeitos:

```bash
aws s3 ls
aws s3api list-buckets --query "Buckets[].Name"
```

- `aws s3` é o **alto nível**: comandos com cara de terminal (`ls`, `cp`, `mb`, `rb`, `sync`). Um comando pode fazer **várias** chamadas à API e ainda adivinha umas coisas por você.
- `aws s3api` é **1 para 1 com a API** do S3: `create-bucket` é a chamada `CreateBucket`, `put-object` é `PutObject`. Devolve JSON e faz **exatamente** o que você pediu, nada mais.

☕ **Ponte Java:** `aws s3` é o `JdbcTemplate` (prático, esconde detalhes); `aws s3api` é o JDBC cru (`PreparedStatement`, uma chamada de cada vez). E o `S3Client` do SDK Java, que você vai usar na 02.03, é do time do `s3api`.

**3. Crie a página.** No seu editor, crie o arquivo `infra/site/index.html` (a pasta `infra/site/` ainda não existe; crie). Pode personalizar à vontade:

```html
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8">
  <title>BoraShow</title>
</head>
<body>
  <h1>🎸 BoraShow: em breve!</h1>
  <p>Ingressos sem fila, sem golpe e sem Cambista Robô.</p>
</body>
</html>
```

**4. Suba, liste e baixe de volta:**

```bash
aws s3 cp infra/site/index.html s3://bora-site/
aws s3 ls s3://bora-site
aws s3 cp s3://bora-site/index.html -
```

O `-` no último comando você já conhece da 01.03: aqui é "escreva na tela" em vez de num arquivo.

Agora espie o objeto pela API crua (`head-object` traz as informações **sem** baixar os bytes):

```bash
aws s3api head-object --bucket bora-site --key index.html
```

> ✋ Olhe o `ContentType`. Você não disse em lugar nenhum que era HTML. Quem preencheu? (Guarde essa: é o assunto da 02.02.)

**5. A Dona Cida mudou de ideia** (sempre muda). Acrescente esta linha no `index.html`, logo abaixo do `<p>` que já existe:

```html
  <p>Primeiro show: Rock in Bora 2027, com Os Paralamas da Nuvem 🤘</p>
```

Em vez de lembrar quais arquivos mudaram, deixe o `sync` descobrir. Rode **duas vezes** e compare:

```bash
aws s3 sync infra/site/ s3://bora-site/
aws s3 sync infra/site/ s3://bora-site/
```

> ✋ O que a primeira execução enviou? E a segunda? Como o `sync` decide o que mandar?

**6. Ops.** Alguém subiu um arquivo que não devia:

```bash
echo "senha do wifi: bora123" | aws s3 cp - s3://bora-site/senha-wifi.txt
aws s3 ls s3://bora-site
```

Isso **não** pode ficar no bucket do site. Apague (`rm`) e confira:

```bash
aws s3 rm s3://bora-site/senha-wifi.txt
aws s3 ls s3://bora-site
```

## 💥 Quebre de propósito

Tente apagar o bucket do site inteiro (`rb` = *remove bucket*). Preveja antes:

```bash
aws s3 rb s3://bora-site
```

Leia o erro com calma. A AWS **se recusa** a apagar um bucket que ainda tem objetos. Por que você acha que ela foi feita assim, em vez de levar tudo junto? (Dica: depois de apagado, o nome `bora-site` fica livre para **qualquer pessoa no mundo**. Inclusive para um certo robô. 🤖)

Existe o atalho `aws s3 rb s3://<bucket> --force`: ele apaga **todos** os objetos e depois o bucket. **Não** rode no `bora-site`. Em produção, esse comando é daqueles que se digita com as duas mãos e conferindo a conta antes.

## 🏆 Desafio

- 🟡 Crie um bucket `bora-lixo`, suba qualquer arquivo nele e apague tudo com **um** comando. Confira com `aws s3 ls` que ele sumiu.
- 🔴 O `sync` tem a opção `--delete`, que apaga do bucket o que não existe mais na sua pasta. Descubra como **ensaiar** o comando sem executar nada de verdade (procure em `aws s3 sync help` uma opção que começa com `--dry`). Por que ensaiar antes é uma boa ideia com `--delete`?

## ✅ Verificar

```bash
bash scripts/verificar.sh 02.01
```

## 🧠 3 perguntas

1. Por que o nome de um bucket precisa ser único no mundo, e não só na sua conta?
2. Em uma frase: qual a diferença entre `aws s3` e `aws s3api`? Quando você usaria cada um?
3. O `rb` recusou apagar o bucket com arquivos. Que desastre essa recusa evita?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.01: buckets e objetos pelo CLI"
```

🤔 **E a Dona Cida já consegue abrir a página?** Ainda não, e de propósito: bucket nasce **fechado**. Guarde esse gancho: daqui a três aulas ela abre, sem o bucket virar público.

> 🔜 **Próxima aula:** o site tem um arquivo só. O bucket `bora-banners` tem "pastas"... ou será que não tem? E por que o navegador da Dona Cida **baixa** o banner em vez de mostrar?

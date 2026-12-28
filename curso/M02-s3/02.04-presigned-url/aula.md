# 02.04 · URL temporária: presigned URL

> ⏱️ ~30 min (≈7 de leitura + ≈23 de prática) · 🎯 Mostrar um arquivo de um bucket fechado com um link assinado que vence sozinho, pelo CLI e pelo BoraShow

**Antes de começar:** Docker ligado (o teste sobe um Postgres) + emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.04`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-20** · de: Dona Cida
>
> "O banner subiu! 🎉 Mas no app aparece um quadradinho quebrado. 😭 O estagiário sugeriu deixar o bucket **público**..."
>
> **Resposta do Rafa:** "Bucket público, só por cima do meu cadáver. Quero um **link com prazo de validade**: o app pede, mostra o banner, e daqui a 10 minutos o link não serve pra mais nada. Se o Cambista Robô copiar, que copie um link morto. E antes que alguém pergunte: multa da LGPD por vazamento custa mais que dez anos de fatura do S3."

## 📖 Base teórica

### O problema
O bucket é privado e vai continuar privado. Mas quem baixa o banner é o **navegador** de um fã, que não tem (nem deveria ter) credencial AWS. Precisamos de uma requisição que já chegue **assinada** por alguém da casa, e que valha por pouco tempo.

### Como funciona por baixo
Lembra do SigV4 (00.04)? Numa chamada normal, a assinatura vai no cabeçalho `Authorization`. Na presigned URL, **a mesma assinatura vai na query string**:
1. Quem assina (a app, com o crachá da role) monta o pedido: método `GET`, bucket, chave, data e validade.
2. O SDK calcula um HMAC-SHA256 desse pedido usando a **secret key**. Tudo **local**: nenhuma chamada à AWS, nem para saber se o objeto existe.
3. O resultado vira uma URL comum: o caminho do objeto + os parâmetros `X-Amz-*`.
4. Quem recebe faz um `GET` simples. O S3 lê o ID da chave em `X-Amz-Credential`, busca a secret dela (a AWS conhece as duas metades), **recalcula** o HMAC com o que chegou e compara.
5. Bateu e está no prazo? Só aí o S3 avalia as policies, **como se o pedido viesse de quem assinou**. A URL não carrega permissão: carrega **identidade** e assinatura.

### Anatomia da URL
Na AWS real, quebrada em linhas só para ler:

```text
https://bora-banners.s3.us-east-1.amazonaws.com/publico/eventos/1/banner
  ?X-Amz-Algorithm=AWS4-HMAC-SHA256
  &X-Amz-Credential=ASIA.../20261228/us-east-1/s3/aws4_request
  &X-Amz-Date=20261228T120000Z&X-Amz-Expires=600&X-Amz-SignedHeaders=host
  &X-Amz-Security-Token=...
  &X-Amz-Signature=9f3c...
```

- `X-Amz-Credential` leva só o **ID** da access key (mais data, região e serviço). A secret key **nunca** aparece.
- `X-Amz-Date` e `X-Amz-Expires` dizem quando a URL foi assinada e por quantos segundos vale; os dois entram no texto assinado.
- `X-Amz-Security-Token` só aparece quando quem assinou usa credencial **temporária** (uma role).
- `X-Amz-Signature` é o HMAC: a prova de que alguém com a secret montou **exatamente** este pedido.

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| Presigned URL | uma requisição pronta e assinada, que qualquer um executa | URL de bucket público (aberto para todos, sempre) |
| `S3Presigner` | o "carimbo" do SDK: assina sem fazer rede | `S3Client`, que envia requisições |
| Secret key | a metade secreta da credencial, usada só no cálculo | access key ID, que viaja na URL |
| Assinar × autorizar | provar **quem** pediu × decidir se **pode** | a mesma etapa: são momentos diferentes |

☕ **Ponte Java:** é um **JWT** de uma requisição só: o "payload" vai aberto e a assinatura é um HMAC que o servidor recalcula, como o seu filtro do Spring Security validando um token. A diferença: o JWT costuma carregar as *claims*; a URL carrega só **quem** assinou, e as permissões são buscadas na hora.

🎸 **Na língua da BoraShow:** é um **ingresso com QR code**. A portaria (o S3) não quer saber quem está segurando; confere a assinatura, a data e se **quem emitiu** ainda pode deixar entrar ali.

### O que costuma dar errado
- URL colada no terminal **sem aspas** → o shell interpreta o `&` e o `?`, e a URL chega cortada no S3. Sempre `"$URL"`.
- `curl: (60)` ou `PKIX` → o cliente não confia no certificado do emulador (00.06): é TLS, acontece antes de qualquer assinatura ser lida.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. Primeiro pelo CLI.** Gere a URL do banner que o BoraShow subiu na 02.03 e baixe com o `curl`, que não tem credencial nenhuma:

```bash
URL=$(aws s3 presign s3://bora-banners/publico/eventos/1/banner --expires-in 600)
echo "$URL"
curl -s --cacert "$AWS_CA_BUNDLE" "$URL"
```

> 🐚 `URL=$(comando)` guarda a saída do comando na variável `URL` (está no `referencia/bash-de-bolso.md`). Use sempre `"$URL"`, entre aspas. E se um dia colar uma URL dessas direto no terminal, cole entre aspas também: sem elas, o `&` vira "rode em segundo plano" e o `?` vira curinga de nome de arquivo.
>
> O `--cacert "$AWS_CA_BUNDLE"` é o mesmo problema do `PKIX` da 00.06: o `curl` também precisa confiar no certificado do emulador. Na AWS real não precisa.

> ✋ **Checkpoint:** apareceu o `<svg ...>`? Agora leia a URL: ache o **bucket**, a **chave**, a **validade** (`X-Amz-Expires`) e a **assinatura**. Alguma senha aparece ali?

**2. A URL empresta a permissão de quem assinou.** Vire a role `borashow-app` (desde a 01.06 o admin pode assumi-la) e recrie o atalho `app` da 01.05:

```bash
read -r ROLE_ID ROLE_SECRET ROLE_TOKEN <<< "$(aws sts assume-role \
  --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name presign \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)"
app() { AWS_ACCESS_KEY_ID=$ROLE_ID AWS_SECRET_ACCESS_KEY=$ROLE_SECRET AWS_SESSION_TOKEN=$ROLE_TOKEN "$@"; }
app aws sts get-caller-identity --query Arn --output text
```

> 🐚 Por que uma **função** e não `export AWS_ACCESS_KEY_ID=...`? Com `export`, o terminal **inteiro** viraria a role, e daqui a 5 minutos você nem lembraria quem é. Na função, o `VAR=valor "$@"` faz o crachá valer **só na linha** que começa com `app`; `aws ...` sem ele continua sendo você, o admin.

Tem que aparecer `assumed-role/borashow-app/presign`. Agora assine **o mesmo arquivo** duas vezes, uma como admin e outra como a role, e baixe as duas. O arquivo é o `index.html` do site (02.01), que fica num bucket onde a role **não** tem permissão. Preveja antes de rodar:

```bash
URL_ADMIN=$(aws s3 presign s3://bora-site/index.html --expires-in 600)
URL_ROLE=$(app aws s3 presign s3://bora-site/index.html --expires-in 600)
curl -s --cacert "$AWS_CA_BUNDLE" "$URL_ADMIN"
curl -s --cacert "$AWS_CA_BUNDLE" "$URL_ROLE"
```

🎉 Repare no primeiro `curl`: é a página **"em breve" da 02.01**, finalmente aparecendo para alguém, com o bucket **fechado**. Prometido, entregue (por 10 minutos 😅).

> ✋ **Checkpoint:**
> 1. A role **conseguiu gerar** a URL para um bucket que ela não pode ler? O que isso diz sobre **quando** a permissão é conferida?
> 2. No erro do segundo `curl`, quem aparece como `User`? O `curl` nem tinha credencial!

**3. Agora no BoraShow.** No `AwsConfig`, **escreva você** um bean `S3Presigner s3Presigner(AwsCredentialsProvider credenciaisAws)`, no mesmo molde do `S3Client` (o pacote é `software.amazon.awssdk.services.s3.presigner`). Ele é `AutoCloseable`, e o Spring chama o `close()` quando a aplicação desliga, igual ao `StsClient` da 00.07.

**4. O serviço.** No `BannerService`, receba o `S3Presigner` no construtor e complete o método novo (a chave é a mesma do upload: que tal extrair um método `chaveDoBanner(eventoId)`?):

```java
private static final Duration VALIDADE_DA_URL = Duration.ofMinutes(10);

public UrlTemporaria urlTemporaria(Long eventoId) {
    var assinada = presigner.presignGetObject(r -> r
            .signatureDuration(____)
            .getObjectRequest(get -> get.bucket(____).key(____)));
    return new UrlTemporaria(assinada.url().toString(), assinada.____());
}

public record UrlTemporaria(String url, Instant expiraEm) {
}
```

Repare no aninhado: você assina um **`GetObjectRequest`** (o mesmo pedido que o `s3.getObject` mandaria), só que em vez de enviar, guarda a assinatura.

**5. O endpoint.** No `BannerController`:

```java
@GetMapping("/banner-url")
public UrlTemporaria urlDoBanner(@PathVariable Long id) {
    return banners.urlTemporaria(id);
}
```

**6. Teste automatizado.** Mesmo truque da 02.03: copie o `BannerControllerTest.java` para `BannerUrlTest.java` (mesma pasta), troque o nome da classe e o miolo por este (a IDE completa os imports). Ele sobe um banner, pede a URL e baixa com o `HttpClient` do Java, **sem credencial nenhuma**:

```java
    private static final long EVENTO_DE_TESTE = 99L;

    @Autowired BannerController banners;

    @Test
    void urlTemporariaBaixaOBannerSemCredencialNenhuma() throws Exception {
        var svg = "<svg xmlns=\"http://www.w3.org/2000/svg\"/>";
        banners.enviar(EVENTO_DE_TESTE, new MockMultipartFile("arquivo", "teste.svg", "image/svg+xml", svg.getBytes()));

        var resposta = banners.urlDoBanner(EVENTO_DE_TESTE);

        assertThat(resposta.url()).contains("X-Amz-Signature=", "X-Amz-Expires=600");
        assertThat(resposta.expiraEm()).isBetween(Instant.now().plus(Duration.ofMinutes(9)),
                Instant.now().plus(Duration.ofMinutes(11)));
        assertThat(baixar(resposta.url())).isEqualTo(svg);
    }

    private String baixar(String url) throws Exception {
        try (var http = HttpClient.newHttpClient()) {
            return http.send(HttpRequest.newBuilder(URI.create(url)).build(), HttpResponse.BodyHandlers.ofString()).body();
        }
    }
```

Rode os dois testes (~1 min; o `BannerControllerTest` vai junto para provar que o upload não quebrou com o construtor novo):

```bash
cd borashow
./mvnw test -Dtest='BannerControllerTest,BannerUrlTest'
cd ..
```

O `cd ..` volta para a raiz do repositório: o resto da aula é lá.

## 💥 Quebre de propósito: o Cambista Robô ataca

**Ataque 1: esticar a validade.** O Cambista pegou uma URL de 10 minutos e quer que ela valha uma semana. Gere uma nova (a do passo 1 pode já ter vencido) e estique:

```bash
URL=$(aws s3 presign s3://bora-banners/publico/eventos/1/banner --expires-in 600)
curl -s --cacert "$AWS_CA_BUNDLE" "${URL/X-Amz-Expires=600/X-Amz-Expires=604800}"
```

> 🐚 `${URL/de/para}` é a `URL` com o primeiro `de` trocado por `para` (um `String.replaceFirst` do shell). A variável original não muda.

Leia o `Code` e a `Message`. A validade faz parte do que foi assinado: mexeu, a assinatura não bate.

**Ataque 2: guardar a URL para depois.** Gere uma URL de **1 segundo**, espere 2 e tente:

```bash
URL_CURTA=$(aws s3 presign s3://bora-banners/publico/eventos/1/banner --expires-in 1)
sleep 2
curl -s --cacert "$AWS_CA_BUNDLE" "$URL_CURTA"
```

> ✋ Os dois ataques dão **403**, mas com `Code` diferente. Qual é cada um? Algum dos dois o Cambista consegue "consertar" sem ter a secret key?

## 🏆 Desafio

- 🟢 **Ao vivo:** suba a aplicação como a role (`cd borashow` e `BORA_ROLE_ARN=arn:aws:iam::000000000000:role/borashow-app ./mvnw spring-boot:run`). Num segundo terminal, na raiz (com `source scripts/ambiente.sh`), peça a URL ao BoraShow, recorte e baixe:
  ```bash
  curl -s localhost:8080/eventos/1/banner-url
  URL=$(curl -s localhost:8080/eventos/1/banner-url | sed 's/.*"url":"//; s/".*//')
  curl -s --cacert "$AWS_CA_BUNDLE" "$URL"
  ```
  O `sed 's/.*"url":"//; s/".*//'` recorta o texto: apaga tudo até `"url":"` e depois tudo a partir da próxima aspa. Sobra só a URL. (Guarde esse truque: o boss usa.) Pare a aplicação com `Ctrl+C`.
- 🟡 Com a aplicação do 🟢 de pé, peça a URL de um evento **sem banner**: `/eventos/42/banner-url`. O BoraShow gera a URL? E o que o `curl` recebe ao usar essa URL? Leia o erro com calma: por que o S3 fala de **`s3:ListBucket`** em vez de dizer "não existe"? (Dica: o que o Cambista Robô aprenderia se o S3 respondesse 404 para quem não pode listar?)
- 🔴 A Dona Cida quer um link que dure **um mês** para mandar para a imprensa. Gere com `--expires-in 2592000` e baixe com o `curl`. Quem reclama: o CLI ou o S3? Qual é o máximo? E a URL que o BoraShow assina com o crachá da role: ela dura 10 minutos **mesmo** se o crachá vencer antes? (Pense, e depois pergunte ao professor.)

## ✅ Verificar

Na raiz do repositório. O verificar roda os testes de novo: ~1 min.

```bash
bash scripts/verificar.sh 02.04
```

## 🧠 3 perguntas

1. O estagiário sugeriu assinar as URLs com a chave do **admin**, "pra nunca mais dar AccessDenied". Por que o Rafa vetaria? (Pense: de quem é a permissão que a URL usa?)
2. Um colega escreve um teste: gerar a URL temporária de `publico/eventos/42/banner` (que não existe) e esperar uma exceção do `presignGetObject`. Preveja: o teste passa? Por quê, e em que momento o problema apareceria de verdade?
3. O Cambista Robô copiou uma URL válida do app. O que ele consegue fazer com ela, e por quanto tempo? Que parte da URL ele **não** consegue mudar?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.04: presigned URL do banner"
```

> 🔜 **Próxima aula:** o Rafa ganhou a briga do bucket público hoje. Mas e amanhã, quando alguém tentar de novo? A proteção vai morar no próprio bucket.

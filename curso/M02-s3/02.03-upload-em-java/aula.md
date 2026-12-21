# 02.03 · Upload do banner em Java

> ⏱️ ~20–25 min · 🎯 Criar o `S3Client` como bean e um endpoint que recebe o banner e grava no S3, falando com a AWS **como a role** da aplicação

**Antes de começar:** Docker ligado (o teste sobe um Postgres) + emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.03`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`.

## 🎫 O ticket

> **BORA-19** · de: Dona Cida
>
> "Toda vez que chega um banner eu tenho que pedir pra alguém rodar comando no terminal. 😩 Eu quero um botão **'enviar banner'** no sistema! O front-end já está pronto, só falta a API: `PUT /eventos/{id}/banner`, com o arquivo no campo `arquivo`."
>
> **PS do Rafa:** "E a aplicação sobe banner **como a role `borashow-app`**, viu? Nada de admin."

## ☕ Ponte Java

Você já conhece as duas pontas, falta ligar uma na outra:

| Spring (o que chega) | SDK do S3 (o que sai) |
|---|---|
| `MultipartFile arquivo` | `PutObjectRequest` (bucket, chave, Content-Type) + `RequestBody` (os bytes) |
| `arquivo.getContentType()` | `.contentType(...)`: lembra da 02.02? O S3 guarda e repete em todo download. E com `InputStream` o SDK **não adivinha**: ou você diz, ou vira `application/octet-stream` |
| `arquivo.getInputStream()`, `arquivo.getSize()` | `RequestBody.fromInputStream(stream, tamanho)` |

E o `S3Client` é um bean igualzinho ao `StsClient` da 01.06: recebe o **mesmo** `credenciaisAws`. Então, com `BORA_ROLE_ARN` preenchida, **todo** upload sai com o crachá da `borashow-app`. O código do upload nem sabe disso.

## ⌨️ Mão na massa

**1. O módulo do S3 no `borashow/pom.xml`**, ao lado do `sts` (sem versão: ela vem do BOM da 00.06):

```xml
<dependency>
    <groupId>software.amazon.awssdk</groupId>
    <artifactId>s3</artifactId>
</dependency>
```

**2. Configuração.** Em `borashow/src/main/resources/application.properties`, o nome do bucket (nome de bucket é config, não é código):

```properties
bora.s3.bucket-banners=bora-banners
```

E no `AwsConfig`, **escreva você** um bean `S3Client s3Client(AwsCredentialsProvider credenciaisAws)`. É o `stsClient` da 01.06 trocando `StsClient` por `S3Client`. Nada de endpoint, região ou chave: o SDK acha tudo no ambiente.

**3. O serviço:** `borashow/src/main/java/br/com/borashow/banner/BannerService.java`. Complete as lacunas `____`:

```java
package br.com.borashow.banner;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;

import java.io.IOException;

@Service
public class BannerService {

    private final S3Client s3;
    private final String bucket;

    public BannerService(S3Client s3, @Value("${____}") String bucket) {
        this.s3 = s3;
        this.bucket = bucket;
    }

    public String enviar(Long eventoId, MultipartFile arquivo) throws IOException {
        String chave = "publico/eventos/" + eventoId + "/banner";
        s3.putObject(r -> r.bucket(____).key(____).contentType(____),
                RequestBody.fromInputStream(____, ____));
        return chave;
    }
}
```

O `r -> r.bucket(...)` é o jeito curto do SDK v2: em vez de `PutObjectRequest.builder()...build()`, você recebe o builder pronto numa lambda (um `Consumer<PutObjectRequest.Builder>`).

**4. O endpoint:** `borashow/src/main/java/br/com/borashow/banner/BannerController.java`. Escreva você um `@RestController` com `@RequestMapping("/eventos/{id}")` que recebe o `BannerService` no construtor e tem:

```java
@PutMapping("/banner")
@ResponseStatus(HttpStatus.CREATED)
public BannerEnviado enviar(@PathVariable Long id, @RequestParam MultipartFile arquivo) throws IOException {
    return new BannerEnviado(banners.enviar(id, arquivo));
}

public record BannerEnviado(String chave) {
}
```

O `@RequestParam MultipartFile arquivo` pega o campo `arquivo` do formulário *multipart*, como num `<input type="file" name="arquivo">`.

**5. Teste automatizado.** Não comece do zero: copie o `InfraComRoleTest.java` (01.06) para `borashow/src/test/java/br/com/borashow/BannerControllerTest.java` e troque o nome da classe. As anotações ficam **iguais**: o `properties` do `@SpringBootTest` faz o teste rodar **como a role**. Troque só o miolo da classe por este (a IDE completa os imports novos):

```java
    // Evento "de mentira", só para o teste não sobrescrever o banner de verdade do evento 1
    private static final long EVENTO_DE_TESTE = 99L;

    @Autowired BannerController banners;
    @Autowired S3Client s3;

    @Test
    void enviaOBannerParaOS3() throws Exception {
        var svg = "<svg xmlns=\"http://www.w3.org/2000/svg\"/>".getBytes();
        var arquivo = new MockMultipartFile("arquivo", "teste.svg", "image/svg+xml", svg);

        var resposta = banners.enviar(EVENTO_DE_TESTE, arquivo);

        assertThat(resposta.chave()).isEqualTo("publico/eventos/99/banner");
        var noS3 = s3.headObject(r -> r.bucket("bora-banners").key(resposta.chave()));
        assertThat(noS3.contentType()).isEqualTo("image/svg+xml");
        assertThat(noS3.contentLength()).isEqualTo(svg.length);
    }
```

O `headObject` é o `aws s3api head-object` da 02.02, em Java. Rode (a 1ª vez baixa o módulo do S3 e sobe o Postgres de teste: 1 a 2 min, paciência ☕):

```bash
cd borashow
./mvnw test -Dtest=BannerControllerTest
```

Verde? Se ficou vermelho, leia o primeiro `Caused by` antes de pedir dica. (Quem gravou o objeto, o admin ou a role? O 💥 vai provar.)

**6. Agora de verdade, com o banner da 02.02.** Suba a aplicação como a role (a sintaxe `VAR=valor comando` é a da 01.06):

```bash
BORA_ROLE_ARN=arn:aws:iam::000000000000:role/borashow-app ./mvnw spring-boot:run
```

Em **outro terminal**, na raiz do repositório (`source scripts/ambiente.sh` de novo: terminal novo não herda nada), mande o banner como o front-end da Dona Cida mandaria:

```bash
curl -s -X PUT -F "arquivo=@infra/banners/rock-in-bora.svg;type=image/svg+xml" http://localhost:8080/eventos/1/banner
aws s3api head-object --bucket bora-banners --key publico/eventos/1/banner
```

> 🐚 `curl -F "campo=@arquivo;type=..."` monta um formulário *multipart*: o `@` diz "mande o **conteúdo** deste arquivo" e o `;type=` escolhe o Content-Type da parte. É o que o navegador faz num upload.

> ✋ **Checkpoint:** a resposta foi `{"chave":"publico/eventos/1/banner"}`? O `ContentType` no `head-object` é `image/svg+xml`? Deixe a aplicação rodando para o 💥.

> 🎉 **Dona Cida:** "É SÓ ISSO? Apertei o botão e foi? Vou mandar banner até de aniversário."

## 💥 Quebre de propósito

O Rafa, desconfiado: *"Prova que é a role mesmo, e não um admin escondido no código. Tira a permissão dela ao vivo."* A role só pode o que a `borashow-app-s3` dá (`cat infra/iam/borashow-app-s3.json`: Get e Put em `bora-banners/*`). No segundo terminal, **tire** essa policy da role (com a aplicação ainda rodando) e tente de novo:

```bash
aws iam detach-role-policy --role-name borashow-app --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3
curl -s -X PUT -F "arquivo=@infra/banners/rock-in-bora.svg;type=image/svg+xml" http://localhost:8080/eventos/1/banner
```

O `curl` só mostra um `500`. A história inteira está no **log da aplicação** (primeiro terminal): procure `AccessDeniedException` e leia como na 00.04: **quem** tentou, **qual ação**, **em qual recurso** e **por quê**.

Agora **conserte**, sem reiniciar a aplicação:

```bash
aws iam attach-role-policy --role-name borashow-app --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3
curl -s -X PUT -F "arquivo=@infra/banners/rock-in-bora.svg;type=image/svg+xml" http://localhost:8080/eventos/1/banner
```

> ✋ Voltou a funcionar **sem reiniciar**. O que isso diz sobre **quando** a AWS confere as permissões? (O crachá da aplicação mudou?)

Pare a aplicação com `Ctrl+C`.

## 🏆 Desafio

- 🟡 Suba a aplicação **sem** `BORA_ROLE_ARN` e chame `curl -s localhost:8080/infra/quem-sou-eu`. Quem está mandando os banners agora? Se você repetisse o 💥 assim (tirando a policy da role), o upload falharia? Por que isso é perigoso?
- 🟡 Por que `RequestBody.fromInputStream(stream, tamanho)` e não `RequestBody.fromBytes(arquivo.getBytes())`? Os dois funcionam. O que muda quando 200 pessoas mandam banners de 50 MB ao mesmo tempo?
- 🔴 Veja a requisição que o SDK manda: rode o teste com `-Dlogging.level.software.amazon.awssdk.request=DEBUG` e procure `Sending Request` com `httpMethod=PUT`. O nome do bucket está no `host` ou no `encodedPath`? Na AWS real ficaria `bora-banners.s3.us-east-1.amazonaws.com`. Por que aqui é diferente?

## ✅ Verificar

No segundo terminal (o que já está na raiz do repositório). O verificar roda o teste de novo: ~1 min.

```bash
bash scripts/verificar.sh 02.03
```

## 🧠 3 perguntas

1. O `BannerService` não menciona role nenhuma. Então como o upload sai com as permissões da `borashow-app`?
2. Às 3 da manhã, o Cambista Robô começa a mandar banners falsos por um bug na API. O Rafa quer **cortar o upload na hora**, sem deploy. O que ele faz, e por que funciona com a aplicação rodando?
3. Por que o endpoint passa `arquivo.getContentType()` para o S3? O que a Dona Cida veria se ele não passasse?

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.03: upload do banner em Java com S3Client"
```

> 🔜 **Próxima aula:** o banner está no S3, mas o bucket é fechado (e vai continuar fechado). Como o app mostra a imagem para o público? Com um link que **vence sozinho**.

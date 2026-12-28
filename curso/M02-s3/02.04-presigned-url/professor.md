# 02.04 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Presigned URL = a assinatura SigV4 de sempre, só que na **query string**, calculada **localmente** (HMAC com a secret key, sem chamar a AWS). A secret nunca aparece na URL, só o ID da chave.
- A URL carrega **identidade**, não permissão: o S3 recalcula a assinatura e avalia o `GET` **como quem assinou**, na hora do download.
- Data e validade entram no texto assinado. A Base **não** diz mais o que acontece ao mexer na URL, o máximo de validade nem a relação com o crachá: isso é descoberto no 💥 e no 🔴.

**Pergunta 1 (lacuna, 3 lacunas).** "Complete: a presigned URL leva a assinatura na ____, em vez do cabeçalho `Authorization`. Ela é calculada ____ (com ou sem chamar a AWS?). Quem baixa usa a permissão de ____."
- Esperado: query string; localmente, sem chamar a AWS; quem assinou.
- Erro provável: "de quem baixa" na terceira. Se errar, use o JWT da leitura: "o seu filtro do Spring sabe quem é o usuário olhando o quê?".

**Pergunta 2 (previsão, uma parte).** "O Cambista Robô pega uma URL válida de 10 minutos e troca `X-Amz-Expires=600` por `604800`. Preveja: o que o S3 faz, e por quê?"
- Esperado: **recusa**. A validade entra no texto assinado; o S3 recalcula o HMAC com o `604800` que chegou, e ele não bate com o `X-Amz-Signature` (o `Code` será `SignatureDoesNotMatch`, que ele vai ver no Ataque 1; não exija o nome agora).
- Erro provável: "funciona por uma semana" (achar que o S3 só lê o número) ou "dá expirado". Pergunte: "o `X-Amz-Expires` entrou ou não na conta do HMAC?".
- Os checkpoints do passo 1 (achar as partes da URL) e do passo 2 (gerar para bucket sem permissão) viram **aplicação** da leitura: deixe ele prever antes de rodar.

## Gabarito: AwsConfig (final do M02 até aqui)
```java
package br.com.borashow.infra;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.auth.credentials.AwsCredentialsProvider;
import software.amazon.awssdk.auth.credentials.DefaultCredentialsProvider;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.sts.StsClient;
import software.amazon.awssdk.services.sts.auth.StsAssumeRoleCredentialsProvider;

@Configuration
public class AwsConfig {

    @Bean
    AwsCredentialsProvider credenciaisAws(@Value("${bora.aws.role-arn}") String roleArn) {
        if (roleArn.isBlank()) {
            return DefaultCredentialsProvider.builder().build();
        }
        return StsAssumeRoleCredentialsProvider.builder()
                .stsClient(StsClient.create())
                .refreshRequest(r -> r.roleArn(roleArn).roleSessionName("borashow-api"))
                .build();
    }

    @Bean
    StsClient stsClient(AwsCredentialsProvider credenciaisAws) {
        return StsClient.builder().credentialsProvider(credenciaisAws).build();
    }

    @Bean
    S3Client s3Client(AwsCredentialsProvider credenciaisAws) {
        return S3Client.builder().credentialsProvider(credenciaisAws).build();
    }

    @Bean
    S3Presigner s3Presigner(AwsCredentialsProvider credenciaisAws) {
        return S3Presigner.builder().credentialsProvider(credenciaisAws).build();
    }
}
```

## Gabarito: BannerService
```java
package br.com.borashow.banner;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;

import java.io.IOException;
import java.time.Duration;
import java.time.Instant;

@Service
public class BannerService {

    private static final Duration VALIDADE_DA_URL = Duration.ofMinutes(10);

    private final S3Client s3;
    private final S3Presigner presigner;
    private final String bucket;

    public BannerService(S3Client s3, S3Presigner presigner, @Value("${bora.s3.bucket-banners}") String bucket) {
        this.s3 = s3;
        this.presigner = presigner;
        this.bucket = bucket;
    }

    public String enviar(Long eventoId, MultipartFile arquivo) throws IOException {
        String chave = chaveDoBanner(eventoId);
        s3.putObject(r -> r.bucket(bucket).key(chave).contentType(arquivo.getContentType()),
                RequestBody.fromInputStream(arquivo.getInputStream(), arquivo.getSize()));
        return chave;
    }

    public UrlTemporaria urlTemporaria(Long eventoId) {
        var assinada = presigner.presignGetObject(r -> r
                .signatureDuration(VALIDADE_DA_URL)
                .getObjectRequest(get -> get.bucket(bucket).key(chaveDoBanner(eventoId))));
        return new UrlTemporaria(assinada.url().toString(), assinada.expiration());
    }

    public record UrlTemporaria(String url, Instant expiraEm) {
    }

    static String chaveDoBanner(Long eventoId) {
        return "publico/eventos/" + eventoId + "/banner";
    }
}
```

## Gabarito: BannerController
```java
package br.com.borashow.banner;

import br.com.borashow.banner.BannerService.UrlTemporaria;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;

@RestController
@RequestMapping("/eventos/{id}")
public class BannerController {

    private final BannerService banners;

    public BannerController(BannerService banners) {
        this.banners = banners;
    }

    @PutMapping("/banner")
    @ResponseStatus(HttpStatus.CREATED)
    public BannerEnviado enviar(@PathVariable Long id, @RequestParam MultipartFile arquivo) throws IOException {
        return new BannerEnviado(banners.enviar(id, arquivo));
    }

    @GetMapping("/banner-url")
    public UrlTemporaria urlDoBanner(@PathVariable Long id) {
        return banners.urlTemporaria(id);
    }

    public record BannerEnviado(String chave) {
    }
}
```
## Gabarito: BannerUrlTest
A aula manda copiar o `BannerControllerTest` (02.03) e trocar o miolo. Resultado:
```java
package br.com.borashow;

import br.com.borashow.banner.BannerController;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockMultipartFile;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")
class BannerUrlTest {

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
}
```
O teste de adulteração ficou de fora de propósito (tempo): o 💥 Ataque 1 pelo CLI ensina o mesmo e ainda mostra o `Code`. O `HttpClient` é `AutoCloseable` desde o Java 21 (try-with-resources, igual à 02.08).

Resposta do endpoint (testado): `{"url":"https://127.0.0.1:9297/bora-banners/publico/eventos/1/banner?X-Amz-Security-Token=...&X-Amz-Expires=600&...&X-Amz-Signature=...","expiraEm":"2026-12-21T15:06:47.528588Z"}`. O Jackson 3 (Boot 4) já escreve `Instant` como texto ISO-8601.

## Respostas
- **Checkpoint 1:** sim, o SVG. Bucket e chave estão no caminho (`/bora-banners/publico/eventos/1/banner`: path-style, porque o endpoint é um IP; ver 02.03), `X-Amz-Expires=600`, `X-Amz-Signature=...`. Senha **não**: aparece o `X-Amz-Credential` (o **ID** da access key + data + região + serviço), nunca a secret key. A secret só foi usada para calcular o HMAC.
- **Checkpoint 2 (testado):**
  - admin → o HTML do site (200);
  - role → `AccessDenied: User: arn:aws:sts::000000000000:assumed-role/borashow-app/presign is not authorized to perform: s3:GetObject on resource: "arn:aws:s3:::bora-site/index.html" because no identity-based policy allows the s3:GetObject action`.
  1. Sim, gerou sem erro (até para bucket que nem existe; testado). Assinar é uma conta **local** (HMAC), sem chamar a AWS. A permissão é conferida pelo S3 **na hora do download**.
  2. A role (`assumed-role/borashow-app/presign`): o S3 avalia a requisição **como se fosse quem assinou**. A URL empresta a permissão de quem assinou, nem mais, nem menos.
  - **Se sobrar tempo** (saiu do checkpoint para caber em 20 min): "procure `X-Amz-Security-Token` nas duas URLs (`echo "$URL_ROLE"`). Por que só a da role tem?" Credencial temporária tem três partes (01.05). A URL carrega o ID da chave (`X-Amz-Credential`) e o `SessionToken` (`X-Amz-Security-Token`); a secret fica de fora. O admin usa chave fixa, sem token.
- **Recompensa do passo 2:** o primeiro `curl` mostra o `index.html` "em breve" da 02.01 (o gancho "daqui a três aulas ela abre"). Comemore com o aluno: o ticket BORA-17 só fecha de verdade aqui.
- **Passo 3:** o `close()` é do Spring (método de destruição inferido: o `S3Presigner` é `SdkAutoCloseable`). Virou frase na aula, não pergunta.
- **🟢 Ao vivo:** `expiraEm` ≈ agora + 10 min (em UTC, o `Z` no fim); o SVG do Rock in Bora. O `sed` aparece de novo no boss (02.08, Fase 4) e está no `bash-de-bolso.md`. Se o aluno pulou o 🟢, no boss ele pode consultar a colinha.
- **💥 (testado):**
  - Ataque 1: `SignatureDoesNotMatch` (`The request signature we calculated does not match the signature you provided`). O emulador ainda devolve o `CanonicalRequest` com o `X-Amz-Expires` dentro: ótimo para mostrar que a validade **faz parte** do texto assinado.
  - Ataque 2: `AccessDenied` com `Request has expired` (traz `Expires` e `ServerTime`).
  - Nenhum dos dois tem conserto sem a secret key: para mudar qualquer coisa é preciso assinar de novo.
- **🟡 (testado):** o BoraShow gera a URL normalmente (assinar não confere se o objeto existe). O download dá `AccessDenied ... is not authorized to perform: s3:ListBucket on resource: "arn:aws:s3:::bora-banners"`. É comportamento **da AWS real**: para quem **não pode listar** o bucket, objeto inexistente vira 403, não 404. Senão o Cambista Robô descobriria quais chaves existem testando nomes (`/eventos/43`, `/eventos/44`...). Quem tem `s3:ListBucket` recebe `NoSuchKey` (404). Melhoria possível: o endpoint fazer um `s3.headObject` antes e devolver 404 para evento sem banner.
- **🔴 (testado em parte):** o CLI gera a URL sem reclamar; quem recusa é o S3: `AuthorizationQueryParametersError: X-Amz-Expires must be less than a week (in seconds); that is, the given X-Amz-Expires must be less than 604800 seconds`. Máximo: **7 dias** (604800 s), e só com credencial de longo prazo (usuário IAM). Com credencial **temporária** (a role), a URL para de funcionar quando o **crachá** vence, mesmo que o `X-Amz-Expires` diga mais (comportamento da AWS real; não testado no emulador, porque o crachá mínimo é de 15 min). O `StsAssumeRoleCredentialsProvider` renova o crachá alguns minutos antes de vencer, então uma URL de 10 min pode ser assinada com um crachá que vence antes dela. Em produção: sessão bem maior que a validade da URL. Link de um mês para a imprensa não é caso de presigned URL (CloudFront, ou um prefixo público de propósito, decisão do Rafa).
- **P1:** a URL empresta a permissão de **quem assinou**: o S3 avalia o GET como se fosse ele. Assinada pelo admin, qualquer URL que vazar (ou que um bug gere com a chave errada, ex.: `rascunhos/lineup-secreto.txt`) abre **qualquer** objeto da conta. Assinada pela role, o estrago máximo é o que a role pode. Menor privilégio vale também para quem assina. (E chave de admin dentro da aplicação já é um problema por si só.)
- **P2 (aplicação):** o teste **falha**: o `presignGetObject` não lança nada, porque assinar é só matemática local (HMAC com a secret key), sem rede; ele nem sabe se o objeto existe (nem se quem assina pode ler). O problema só aparece no **download**, quando o S3 responde (403 `ListBucket` para quem não pode listar, como no 🟡; ou 404 `NoSuchKey` para quem pode). Se o colega quer 404 na API, o serviço precisa perguntar ao S3 antes (`s3.headObject`). Se o aluno disser "passa, dá `NoSuchKey`", pergunte: "o `presignGetObject` fez alguma requisição?".
- **P3:** baixar **aquele** objeto, só com `GET`, até a hora do `X-Amz-Expires` (ou até o crachá de quem assinou vencer). Ele não consegue mudar nada do que foi assinado: bucket, chave, validade, método, credencial. Por isso a validade é curta: URL vazada vira link morto logo.

## Escada de dicas por passo
- **Passo 1:** 1) "O que o `curl` respondeu?" 2) Nada impresso? Tire o `-s` para ver o erro; `curl: (60)` é certificado: faltou `--cacert "$AWS_CA_BUNDLE"` ou o terminal está sem `source scripts/ambiente.sh` (`echo $AWS_CA_BUNDLE`).
- **Passo 2:** 1) "O `get-caller-identity` mostrou a role?" 2) Se mostrou `user/emulator`, as variáveis ficaram vazias: refazer o `read`. 3) `AccessDenied` no `assume-role`: a trust perdeu o `user/emulator` (`bash scripts/restaurar.sh 02.04` recoloca).
- **Passo 3 (bean):** 1) "É o `s3Client` trocando o quê?" 2) `S3Presigner.builder().credentialsProvider(credenciaisAws).build()`.
- **Passo 4:** 1) "O que você quer assinar: um upload ou um download?" 2) `presignGetObject` recebe duas coisas: a duração e o pedido de GET. 3) `.signatureDuration(VALIDADE_DA_URL)` e `.getObjectRequest(get -> get.bucket(bucket).key(...))`. 4) O `PresignedGetObjectRequest` tem `url()` e `expiration()`.
- **Passo 6 (teste falha):** 1) "Qual assert falhou?" 2) `X-Amz-Expires=600` não aparece: a duração não é de 10 min (`VALIDADE_DA_URL`). 3) O download deu 403 `ListBucket`: o upload do próprio teste falhou antes ou a chave do `urlTemporaria` é diferente da do `enviar` (por isso o `chaveDoBanner`). 4) `PKIX path building failed`: terminal sem `source scripts/ambiente.sh`.
- **💥:** 1) "Compare o `<Code>` dos dois XMLs." 2) "O que a `Message` do primeiro diz que não bate? E a do segundo traz qual horário?"
- **🟢:** 1) "O `curl` da URL voltou vazio?" 2) `echo "$URL"`: começa com `https://127.0.0.1:9297/`? Se estiver vazia, a aplicação não estava de pé quando você rodou o `sed`.

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `curl` não imprime nada no passo 1 | sem `--cacert`: o erro de certificado some por causa do `-s` | `--cacert "$AWS_CA_BUNDLE"` |
| `NoSuchBucket` no passo 2 | o `bora-site` (02.01) não existe neste emulador | `bash scripts/restaurar.sh 02.04` |
| `AccessDenied ... s3:ListBucket` com o banner do evento 1 | o banner sumiu (emulador religou) | `bash scripts/restaurar.sh 02.04` (o gabarito da 02.03 sobe o banner) |
| `No qualifying bean of type 'S3Presigner'` | faltou o `@Bean` | passo 3 |
| `SignatureDoesNotMatch` sem ter adulterado | URL colada sem aspas (o shell comeu o `&`) ou quebrada em duas linhas | sempre `"$URL"` |
| `sed` devolve o JSON inteiro ou um erro | a resposta não era o JSON esperado (app fora do ar, 404) | rodar `curl -s localhost:8080/eventos/1/banner-url` sem o `sed` |
| `${URL/.../...}` dá `bad substitution` | rodando em `sh` | usar bash (Git Bash) ou zsh |
| `bash: scripts/verificar.sh: No such file or directory` | ficou dentro de `borashow/` (esqueceu o `cd ..` do passo 6) | `cd ..` |

## Notas
- **`S3Presigner` e o `AWS_ENDPOINT_URL` (testado, SDK 2.61.4):** o `S3Presigner.builder()` respeita o endpoint do ambiente e gera URL path-style para o IP do emulador. Nada de endpoint no código. A URL baixa com `curl --cacert "$AWS_CA_BUNDLE"` e com o `HttpClient` do Java no teste (o perfil `emulador` do `pom.xml` passa o truststore para a JVM do teste, e o `HttpClient` usa o `SSLContext` padrão).
- **Por que não há `gabarito.sh`:** a aula não cria nada na AWS (presign é local; o `app` do passo 2 só vive no terminal). Ela depende do banner `publico/eventos/1/banner`, que o `gabarito.sh` da **02.03** cria, e do `bora-site/index.html` (gabarito da 02.01). O `restaurar.sh 02.04` roda os dois.
- Os testes usam o evento 99 (o `BannerUrlTest` sobe o próprio banner antes), então não dependem do banner do evento 1 nem da ordem dos testes.
- Na 02.08 a policy da role fica mínima (`GetObject` em `publico/*`, `PutObject` em `publico/eventos/*`): o evento 99 continua dentro, e os dois testes seguem passando.
- Com versionamento ligado (02.06), a presigned URL sem `versionId` baixa sempre a versão **atual**.

# 02.03 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- `putObject` é **uma** requisição HTTP `PUT` assinada (SigV4): request → cabeçalhos, `RequestBody` → corpo. O `S3Client` é um bean único (pool + provider de credenciais).
- O crachá da role diz **quem** a app é; **o que** ela pode é avaliado pelo IAM **a cada requisição** (é o que o 💥 prova).
- Stream × bytes: `fromInputStream` não enche o heap, mas exige o tamanho (`Content-Length` vai antes do corpo); com stream/bytes o SDK manda `application/octet-stream` se você não disser o tipo.

**Pergunta 1 (lacuna, 3 lacunas).** "Complete: o `s3.putObject(...)` vira uma requisição HTTP ____; o `RequestBody` vira o ____ dela; e, antes de sair, o SDK ____ a requisição com as credenciais do provider."
- Esperado: `PUT`; corpo; assina (SigV4).
- Erro provável: "manda a chave/senha" na terceira (a secret **nunca** viaja: vão o ID da chave no `Credential=` e a assinatura) ou misturar com o certificado (PKIX). Se confundir, peça para ele apontar a assinatura no exemplo de requisição da leitura.

**Pergunta 2 (previsão, uma parte).** "O banner de 2 MB chega na app como `@RequestParam MultipartFile`. Preveja: quantas requisições a app faz ao S3 para gravá-lo?"
- Esperado: **uma** (um `PUT`). O *multipart* do `MultipartFile` é o formato do **formulário** entre o navegador e a app (`multipart/form-data`); o *multipart upload* do S3 é outra API (`CreateMultipartUpload` → `UploadPart` × N → `Complete...`), para arquivos grandes.
- Erro provável: "várias, porque é multipart". Aí pergunte: "multipart entre quem e quem?".

## Gabarito: pom.xml e application.properties
Dentro de `<dependencies>` (o BOM `2.61.4` já está no `dependencyManagement` desde a 00.06):
```xml
<dependency>
    <groupId>software.amazon.awssdk</groupId>
    <artifactId>s3</artifactId>
</dependency>
```
`application.properties` ganha `bora.s3.bucket-banners=bora-banners` (além do `bora.aws.role-arn=${BORA_ROLE_ARN:}` da 01.06).

## Gabarito: AwsConfig (bean novo)
```java
// import software.amazon.awssdk.services.s3.S3Client;

@Bean
S3Client s3Client(AwsCredentialsProvider credenciaisAws) {
    return S3Client.builder().credentialsProvider(credenciaisAws).build();
}
```
O resto do `AwsConfig` é o da 01.06 (`credenciaisAws` + `stsClient`).

## Gabarito: BannerService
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

    public BannerService(S3Client s3, @Value("${bora.s3.bucket-banners}") String bucket) {
        this.s3 = s3;
        this.bucket = bucket;
    }

    public String enviar(Long eventoId, MultipartFile arquivo) throws IOException {
        String chave = "publico/eventos/" + eventoId + "/banner";
        s3.putObject(r -> r.bucket(bucket).key(chave).contentType(arquivo.getContentType()),
                RequestBody.fromInputStream(arquivo.getInputStream(), arquivo.getSize()));
        return chave;
    }
}
```

## Gabarito: BannerController
```java
package br.com.borashow.banner;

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

    public record BannerEnviado(String chave) {
    }
}
```
## Gabarito: BannerControllerTest
A aula manda copiar o `InfraComRoleTest` (01.06) e trocar o miolo. Resultado (o `import ...InfraController` que sobra da cópia é inofensivo; pode apagar):
```java
package br.com.borashow;

import br.com.borashow.banner.BannerController;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockMultipartFile;
import software.amazon.awssdk.services.s3.S3Client;

import static org.assertj.core.api.Assertions.assertThat;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")
class BannerControllerTest {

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
}
```

## Respostas
- **Abertura do 💥 (a role pode o quê?):** `s3:GetObject` e `s3:PutObject` em `arn:aws:s3:::bora-banners/*` (todos os objetos do bucket, nenhum outro bucket, nada de listar ou apagar). A aula diz isso na hora de tirar a policy; não vale mais um ✋ solto na ponte.
- **Dona Cida e Rafa:** as falas (passo 6 e abertura do 💥) são só tempero; não cobre nada delas.
- **Passo 5 ("quem gravou?", provado no 💥):** a role. O teste liga `bora.aws.role-arn`, então o `credenciaisAws` é o `StsAssumeRoleCredentialsProvider` e o `S3Client` usa o crachá `assumed-role/borashow-app/borashow-api`. Prova: o `InfraComRoleTest` (mesma configuração) mostra esse ARN; e o 💥 mostra o nome da role no AccessDenied.
- **Checkpoint do passo 6:** `201` com `{"chave":"publico/eventos/1/banner"}`; `ContentType: image/svg+xml`, `ContentLength` = tamanho do SVG. (Se o versionamento já estiver ligado por outra aula, aparece um `VersionId`: tudo bem.)
- **💥:** no log da aplicação (testado):
  `AccessDeniedException: User: arn:aws:sts::000000000000:assumed-role/borashow-app/borashow-api is not authorized to perform: s3:PutObject on resource: "arn:aws:s3:::bora-banners/publico/eventos/1/banner" because no identity-based policy allows the s3:PutObject action (Service: S3, Status Code: 403, ...)`.
  Quem: a sessão `borashow-api` da role. Ação: `s3:PutObject`. Recurso: o ARN do objeto. Por quê: nenhuma policy de identidade permite (a role ficou sem policy). O `curl` vê só um `500` genérico do Spring: a exceção não tem tratamento (bom gancho: em produção você mapearia para um erro claro, sem vazar ARN para o cliente).
  O SDK 2.61 lança `software.amazon.awssdk.services.s3.model.AccessDeniedException` (subclasse de `S3Exception`), por isso o nome aparece assim.
- **Checkpoint do 💥:** a AWS avalia as policies **a cada requisição**. O crachá (credenciais temporárias) só diz **quem** a aplicação é; **o que** ela pode é consultado na hora. Por isso tirar e recolocar a policy vale na hora, sem reiniciar nem trocar de crachá. (Na AWS real há uma pequena demora de propagação, em geral segundos.)
- **🟡 1:** `arn:aws:iam::000000000000:user/emulator`, o admin. O upload **não** falharia sem a policy da role, porque a role nem é usada: o admin pode tudo. Perigo: um bug (ou o Cambista Robô explorando um bug) teria acesso a **toda** a conta. Por isso a aplicação deve rodar com uma role de permissão mínima, e não com credenciais "de gente".
- **🟡 2 (experimento do arquivo de 2 MB; NÃO testado no emulador):** quem barra é o **Spring**, antes de chegar no S3: o limite padrão de upload é 1 MB (`spring.servlet.multipart.max-file-size`, e `max-request-size` de 10 MB). O log mostra `MaxUploadSizeExceededException`; a resposta deve ser `413` (Spring 6.1+ mapeia essa exceção) ou, conforme a versão, um `500`: aceite o que aparecer e leia o log com ele. O S3 nem foi chamado (nada novo em `publico/eventos/98/`). Se subir o limite para 500 MB: com `fromBytes(getBytes())` cada upload põe o arquivo **inteiro** no heap (200 × 50 MB = 10 GB: `OutOfMemoryError`); `fromInputStream` vai lendo e mandando aos pedaços (o tamanho é obrigatório por causa do `Content-Length`). E acima de ~100 MB, *multipart upload* (`S3TransferManager`), fora do escopo. Lembre o `rm saida-grande.bin` (o `.gitignore` cobre `saida*` de qualquer jeito).
- **🔴 (opcional; corte se a aula passar de 30 min):** o bucket aparece no `encodedPath` (`/bora-banners/publico/eventos/1/banner`, com `host=127.0.0.1`): é o **path-style**. Na AWS real o SDK usa **virtual-hosted style** (bucket no nome do host). Aqui o endpoint é um **IP**, e não existe DNS `bora-banners.127.0.0.1`, então o SDK escolhe path-style **sozinho** (regra de endpoint do SDK: endpoint customizado que é IP → path-style). Por isso **não** precisamos de `forcePathStyle(true)` no código. Com emuladores que usam nome (`localhost`) às vezes é preciso; mesmo assim, isso seria configuração de cliente para o ambiente local, nunca para produção. (O `-D...` funciona porque o Surefire repassa as propriedades do Maven para a JVM do teste; testado.)
- **P1 (aplicação):** não mexe no `BannerService`. Muda só a configuração: `BORA_ROLE_ARN` (`bora.aws.role-arn`) apontando para a `borashow-homolog`. O bean `credenciaisAws` vira um `StsAssumeRoleCredentialsProvider` dessa role, e o `S3Client` é construído com ele: a injeção de dependência deixa o "como assinar" fora do código de negócio. Bônus que mostra entendimento: a trust policy da `borashow-homolog` precisa aceitar quem a app é antes de assumir (01.05/01.06), e a role precisa de uma policy com `PutObject` no bucket certo. Se ele disser "trocar a role no código", pergunte: "onde o `S3Client` recebe as credenciais?".
- **P2:** tira a permissão da role (`detach-role-policy` da `borashow-app-s3`, ou um Deny de `s3:PutObject` na role/no bucket). Funciona sem deploy nem restart porque a AWS avalia as policies **a cada requisição**; o crachá só diz **quem** a app é. É exatamente o 💥 de hoje, usado como ferramenta de incidente. (Detalhe para curiosos: *session policies* passadas no `assume-role` ficam no crachá; as policies da role, não.) Se o aluno responder "reiniciar a app" ou "mudar o código", volte ao 💥: "o que você fez lá, e precisou reiniciar?".
- **P3 (aplicação):** o objeto fica com `application/octet-stream` (o código repassa o que o cliente disse; o S3 guarda e devolve em todo download, 02.02), e o navegador do fã **baixa** o banner em vez de mostrar. Onde consertar: no **servidor** (controller/serviço), validando o tipo contra uma lista permitida (`image/svg+xml`, `image/png`, `image/jpeg`) ou deduzindo pela extensão/conteúdo, e recusando o resto com `400`. Por que não confiar: o tipo é só um texto que o cliente escolhe; um Cambista pode mandar `text/html` com script dentro e o S3 serviria aquilo como página (XSS no domínio do bucket/CDN). SVG também pode carregar script, então em produção vale servir SVG com cuidado. Cobre as duas partes (o que o fã vê; onde consertar e por quê).

## Escada de dicas por passo
- **Passo 2 (bean):** 1) "Como o `stsClient` recebe as credenciais?" 2) "Olhe o `AwsConfig` da 01.06." 3) builder + `credentialsProvider(...)`. 4) `return S3Client.______().credentialsProvider(______).build();`
- **Passo 3 (lacunas):** 1) "Qual propriedade você criou no passo 2?" 2) "De onde vem o tipo do arquivo? E os bytes? E o tamanho?" 3) `MultipartFile` tem `getContentType()`, `getInputStream()`, `getSize()`. 4) `r.bucket(bucket).key(chave).contentType(arquivo.______())`.
- **Passo 4:** 1) "Qual anotação diz que a classe é um controller REST?" 2) Compare com o `EventoController`. 3) `@RestController` + `@RequestMapping` + injeção pelo construtor.
- **Passo 5 (teste falha):** 1) "Qual é a primeira linha de `Caused by`?" 2) Se for `PKIX path building failed`: "Esse terminal rodou o `source scripts/ambiente.sh`?" (é o certificado do emulador; sem o `ambiente.sh` o Maven não passa o truststore). 3) Se for `Could not resolve dependencies` no Mac: o `commons-codec` do JFrog (ver Notas). 4) Se for erro de compilação: o nome da classe copiada ainda é `InfraComRoleTest`?
- **Passo 6 (curl):** 1) "Em que pasta você está? O `@infra/...` é relativo a ela." 2) `pwd`; tem que ser a raiz. 3) Confira se o `rock-in-bora.svg` existe (`ls infra/banners`).

- **💥 (achar a exceção no log):** 1) "Em qual terminal está o log da aplicação?" 2) "Procure `AccessDenied` no log (Cmd+F no Terminal do Mac; no Git Bash, role para cima ou use a busca do mintty, Alt+F3)." 3) "Leia só a frase depois de `User:`: quem, ação, recurso, `because`." 4) Mostre a linha do gabarito acima e peça para ele apontar os 4 pedaços.

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `Could not resolve placeholder 'bora.s3.bucket-banners'` | faltou a propriedade do passo 2 | adicionar no `application.properties` |
| `package software.amazon.awssdk.services.s3 does not exist` | faltou a dependência `s3` (ou pôs dentro do `dependencyManagement`) | passo 1, dentro de `<dependencies>` |
| `No qualifying bean of type 'S3Client'` | esqueceu o `@Bean` ou pôs fora do `AwsConfig` | passo 2 |
| `curl: (26) Failed to open/read local file data` | `curl` rodado dentro de `borashow/` ou sem o SVG da 02.02 | rodar na raiz; recriar o SVG (passo 4 da 02.02) |
| `400 Bad Request` no PUT (log: `Required part 'arquivo' is not present`) | campo do formulário com outro nome (`-F "file=@..."`) | o campo é `arquivo` (`@RequestParam MultipartFile arquivo`) |
| `500` + `Current request is not a multipart request` | `curl -X PUT` sem `-F` (ou com `-d`/`--data-binary`) | usar `-F "arquivo=@...;type=image/svg+xml"` |
| `MaxUploadSizeExceededException` | arquivo acima de 1 MB (limite padrão do Spring) | `spring.servlet.multipart.max-file-size=5MB` (e `max-request-size`) |
| `ContentType` = `application/octet-stream` | não passou `contentType(...)` no `putObject` | passo 3 |
| `AccessDenied ... no identity-based policy allows the s3:PutObject` fora do 💥 | a policy ficou destacada depois do 💥 | `aws iam attach-role-policy ...` (o verificar acusa) |
| `PKIX path building failed` no teste ou na app | terminal sem `source scripts/ambiente.sh` (ou emulador religado depois do `source`) | `source scripts/ambiente.sh` no terminal do Maven e rodar de novo |
| `Could not resolve dependencies` / `commons-codec` no Mac de trabalho | o JFrog da empresa bloqueia a versão do `commons-codec` | `./mvnw test -Dcommons-codec.version=1.23.0 ...` ou a propriedade no `pom.xml` (00.05) |
| `Could not find a valid Docker environment` | Docker desligado (o teste sobe Postgres pelo Testcontainers) | ligar o Docker e rodar de novo |
| `Port 8080 was already in use` | aplicação de outra aula ainda rodando | `Ctrl+C` no outro terminal |
| `The security token included in the request is invalid` | emulador religou com a aplicação de pé | reiniciar a aplicação (e `source scripts/ambiente.sh`) |

## Notas
- **Exemplo de requisição da Base teórica:** é a forma da **AWS real** (virtual-hosted: bucket no `Host`), de propósito; o 🔴 pede para comparar com o que o SDK manda ao emulador (path-style). Marcado como "simplificado": valores ilustrativos (`412`, data, `ASIA...`); o `X-Amz-Content-Sha256` (obrigatório no S3) aparece como `UNSIGNED-PAYLOAD`, mas o SDK 2.61 com checksum costuma mandar `STREAMING-UNSIGNED-PAYLOAD-TRAILER`; no emulador a access key começa com `EMULATOR`. O SDK 2.61 também manda um checksum do corpo (CRC32, desde o SDK 2.30; aparece como `x-amz-sdk-checksum-algorithm` / `x-amz-checksum-crc32`, às vezes no *trailer*), omitido no exemplo para não poluir. Se o aluno vir no log do 🔴 e perguntar: é o S3 conferindo a integridade do corpo. Não testado se o emulador valida.
- **Path-style (testado em 2026-12-21, SDK 2.61.4):** com `AWS_ENDPOINT_URL=https://127.0.0.1:9297`, o `S3Client` monta `https://127.0.0.1:9297/bora-banners/<chave>` sozinho. Nada de `forcePathStyle` nem endpoint no código.
- O JFrog da empresa liberou `software.amazon.awssdk:s3:2.61.4` (o mesmo BOM da 00.06). No Mac de trabalho, o `commons-codec` precisa da correção da 00.05 (`-Dcommons-codec.version=1.23.0` ou a propriedade no `pom.xml`), senão o `mvn_testes` do verificar não resolve dependências.
- O teste usa o evento **99** de propósito: não existe no banco, mas o upload não confere isso, e assim o teste não sobrescreve o banner de verdade do evento 1. Se o aluno perguntar "e se o evento não existir?", é um ótimo gancho (`EventoRepository.existsById` + `NaoEncontradoException` → 404), mas aí o teste precisaria de um evento real.
- O `curl` adivinha `image/svg+xml` pela extensão `.svg` mesmo sem `;type=` (testado), mas a aula manda explícito pelo mesmo motivo da 02.02: tipo importante a gente diz.
- O `gabarito.sh` sobe `publico/eventos/1/banner` pelo CLI (com `image/svg+xml`), para o `restaurar.sh` das aulas seguintes (a 02.04 precisa do banner). O código Java vem pelo git.
- Se o versionamento estiver ligado (02.06 em diante), cada `restaurar.sh` cria mais uma versão desse objeto. Inofensivo.

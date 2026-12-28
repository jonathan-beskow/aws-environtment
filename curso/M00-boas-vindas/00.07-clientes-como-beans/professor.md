# 00.07 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Cliente do SDK = config resolvida no boot + credentials provider + pool HTTP (nasce vazio; conexão e TLS na 1ª chamada); é thread-safe e caro de criar, por isso é **um bean**, como o `HikariDataSource`.
- **Região** é resolvida na construção (app nem sobe); **credencial** só na 1ª chamada (app sobe e quebra no endpoint). A cadeia de credenciais: primeiro elo que responde ganha, e ela memoriza o vencedor.
- Credencial (quem **eu** sou para a AWS) ≠ certificado (quem o **servidor** é para mim). Ponto cego dele na 00.06.

**Pergunta 1 (previsão):** "Nenhum elo da cadeia acha credencial. A app sobe ou quebra no boot? Por quê?"
- Esperado: **sobe**. O provider só é consultado quando a 1ª chamada precisa assinar; aí o `curl` dá 500 (`SdkClientException: Unable to load credentials from any of the providers in the chain`). A região fica para o 🔴.
- Erro provável: "quebra no boot" (achar que o `create()` já busca tudo) ou responder só "sobe" sem o porquê. Cobre o porquê: credencial é resolvida **sob demanda**.

**Pergunta 2 (lacuna):** "Complete: a access key prova quem ____ é (para a AWS); o certificado prova quem ____ é (para o Java). O `PKIX path building failed` da 00.06 era problema de ____."
- Esperado: *eu, a app*; *o servidor*; *certificado* (confiança no servidor, falha no handshake antes da AWS ver a requisição).
- Erro provável: trocar credencial por certificado de novo (está na pilha de revisão). Se errar, peça para ele reler a tabela de vocabulário e refazer a lacuna.

## Gabarito: InfraController
```java
package br.com.borashow.infra;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import software.amazon.awssdk.services.sts.StsClient;

@RestController
@RequestMapping("/infra")
public class InfraController {

    private final StsClient sts;

    public InfraController(StsClient sts) {
        this.sts = sts;
    }

    @GetMapping("/quem-sou-eu")
    public QuemSouEu quemSouEu() {
        var eu = sts.getCallerIdentity();
        return new QuemSouEu(eu.account(), eu.arn());
    }

    public record QuemSouEu(String conta, String arn) {
    }
}
```

## Gabarito: InfraControllerTest
```java
package br.com.borashow;

import br.com.borashow.infra.InfraController;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

import static org.assertj.core.api.Assertions.assertThat;

@Import(TestcontainersConfiguration.class)
@SpringBootTest
class InfraControllerTest {

    @Autowired InfraController infra;

    @Test
    void mostraAContaDoEmulador() {
        assertThat(infra.quemSouEu().conta()).isEqualTo("000000000000");
    }
}
```
O teste precisa ficar no pacote `br.com.borashow`, porque `TestcontainersConfiguration` é package-private. Se o aluno puser em `infra`, vai dar erro de visibilidade: é um bom momento de ensino.

## Respostas
- **Checkpoint do passo 3:** elo 4, o arquivo de credenciais (`AWS_SHARED_CREDENTIALS_FILE` aponta para `~/.aws/emulator/9297/emulator_credentials`, exportado pelo `ambiente.sh`). Os elos 1 a 3 estão vazios. Se ele disser "o ambiente", cobre o **nome** do elo e a variável.
- **🔴:** a app **não sobe**. O `StsClient.create()` resolve a região na construção do bean e falha com `Unable to load region from any of the providers in the chain` (testado). A classe no `Caused by:` é a cadeia de região do SDK (`DefaultAwsRegionProviderChain` / `AwsRegionProviderChain`, conforme a versão); aceite qualquer uma que ele ache e mostre que o nome diz "cadeia de providers", igual à de credenciais. Lição: região é resolvida no boot; credenciais e rede só na primeira chamada (contraste com a pergunta 1 da leitura). Antes de rodar, pergunte: "pela Base, ela sobe?".
  - ⚠️ **Nunca** proponha subir a app num terminal sem o `ambiente.sh`: no Mac de trabalho ela usaria as credenciais reais da empresa. O comando do desafio mantém endpoint e credenciais do emulador e só apaga a região.
- **P1:** é thread-safe, tem pool de conexões (com handshake TLS já pago) e é caro de criar; um por aplicação. Cobre o porquê com a ponte do Hikari (00.05).
- **P2:** o Spring (o método de destruição inferido chama `close()` de beans `AutoCloseable`), no desligamento do contexto.
- **P3 (reformulada):** ganha o elo 5, **container**: a credencial temporária da **task role** do ECS (na Lambda, a role chega por variáveis de ambiente com `AWS_SESSION_TOKEN`: elo 2; no EC2, elo 6, instance profile). Sem chave nenhuma no código. Se houver um `AWS_ACCESS_KEY_ID` esquecido, o **elo 2 vence** e a app passa a rodar com aquela chave de longo prazo, ignorando a role: permissões erradas e risco de vazamento. É exatamente o que o `/infra/quem-sou-eu` denuncia num incidente. Ele tende a responder só a 1ª parte: cobre a segunda.

## Notas
- `GetCallerIdentity` não exige permissão na AWS real (funciona com qualquer credencial válida). Em produção, um endpoint assim deve ficar protegido (rede interna ou actuator com auth): ele revela conta e ARN.
- Se ele perguntar de retries: o SDK repete erros transitórios (throttling, 5xx, rede) com backoff exponencial e jitter; o número de tentativas depende do retry mode configurado. Não é assunto desta aula, aparece de novo em SQS/DynamoDB.

## Verificação
O `verificar.sh` roda o `InfraControllerTest` (precisa do Docker para o Postgres do Testcontainers e do emulador ligado).

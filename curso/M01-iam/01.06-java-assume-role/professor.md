# 01.06 · Notas do professor

## Gabarito: AwsConfig
```java
package br.com.borashow.infra;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.auth.credentials.AwsCredentialsProvider;
import software.amazon.awssdk.auth.credentials.DefaultCredentialsProvider;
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
}
```

## Gabarito: InfraComRoleTest
```java
package br.com.borashow;

import br.com.borashow.infra.InfraController;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

import static org.assertj.core.api.Assertions.assertThat;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")
class InfraComRoleTest {

    @Autowired InfraController infra;

    @Test
    void falaComoARole() {
        assertThat(infra.quemSouEu().arn()).contains("assumed-role/borashow-app/borashow-api");
    }
}
```

## Respostas
- **Checkpoint:** os dois verdes; sessão `borashow-api` (`arn:aws:sts::000000000000:assumed-role/borashow-app/borashow-api`).
- **Quebre:** AccessDenied em `sts:AssumeRole` pela trust policy. Na aplicação, isso viraria uma exceção do SDK na primeira chamada.
- **🟢:** com a variável o `arn` é o da role; sem ela, `user/emulator`.
- **🔴:** com `asyncCredentialUpdateEnabled(true)` uma thread em segundo plano renova o crachá antes de expirar; no padrão (`false`), a renovação acontece na thread da próxima chamada quando o crachá está perto de expirar (pode adicionar latência àquela chamada).
- **P1:** renova as credenciais sozinho quando estão perto de expirar, e se integra a qualquer cliente do SDK.
- **P2:** porque quem chama o `assume-role` é a aplicação, rodando com as credenciais do ambiente (`user/emulator`). A trust precisa citar quem assume.
- **P3:** da task role do ECS: o agente do ECS expõe credenciais temporárias num endpoint interno, e o `DefaultCredentialsProvider` as encontra sozinho. O código de hoje não é necessário (com `BORA_ROLE_ARN` vazia, ele cai no `DefaultCredentialsProvider`).

## Erros comuns
| Sintoma | Causa |
|---|---|
| `Could not resolve placeholder 'bora.aws.role-arn'` | esqueceu o passo 2 |
| `No qualifying bean of type StsClient` / dois beans | deixou o bean antigo `stsClient()` junto com o novo |
| `MalformedPolicyDocument` no update | JSON da lista quebrado (vírgula) |
| `BORA_ROLE_ARN=... ./mvnw` não funciona | rodou no PowerShell (sintaxe bash) |

## Nota
O Spring chama `close()` no `StsAssumeRoleCredentialsProvider` (método de destruição inferido), mas isso **não** fecha o `StsClient.create()` passado em `.stsClient(...)`: o provider não é dono dele. Para a aula, tudo bem; se o aluno perguntar, é um ótimo ponto: criar um bean `StsClient stsBase()` separado, que o Spring fecha, e injetá-lo no provider.

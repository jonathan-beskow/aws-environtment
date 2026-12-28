# 01.06 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- O cliente do SDK pergunta credenciais ao **provider** a cada requisição; o `StsAssumeRoleCredentialsProvider` chama `AssumeRole` uma vez, guarda em **cache** e **renova antes de expirar**.
- Existem duas credenciais em jogo: as **de base** (do ambiente, `user/emulator`), que pedem o crachá e por isso precisam estar na trust, e as **da role**, que o cliente usa.
- Em produção (Lambda/ECS/EC2) a plataforma entrega e renova as credenciais da role, e o `DefaultCredentialsProvider` acha sozinho (variáveis / endpoint do container / metadata do EC2). O provider de hoje é para "virar outra role".

**Pergunta 1 (previsão):** "A app sobe com a role e atende 1.000 requisições nos primeiros 30 minutos. Quantas vezes ela chama o `AssumeRole`?"
- Esperado: **uma**. Depois da primeira, o crachá sai do cache; a renovação só acontece perto do `Expiration`.
- Erro provável: "1.000, uma por requisição" (não pegou o cache). Cobre o porquê: ir ao STS a cada requisição seria latência e limite de taxa à toa.

**Pergunta 2 (lacuna):** "Complete: na Lambda, as credenciais da role chegam por ____; no ECS, por um ____ local; e no código quem as encontra é o ____."
- Esperado: **variáveis de ambiente** / **endpoint HTTP** (do agente do ECS, container credentials) / **`DefaultCredentialsProvider`** (a cadeia da 00.06).
- Erro provável: dizer que em produção "precisa do `StsAssumeRoleCredentialsProvider`" ou de um arquivo de credenciais. Volte à tabela da cadeia da 00.06: as posições "container" e "EC2" existem justamente para isso.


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
- **P1 (aplicação):** **uma** vez (nos primeiros 40 min não há renovação). O cache mora **dentro do provider**, e os dois clientes compartilham o mesmo bean. Se cada cliente criasse o seu próprio `StsAssumeRoleCredentialsProvider`, seriam duas chamadas, duas sessões e dois caches para renovar. Erro provável: "duas, uma por cliente" (achar que o cache é do cliente). É o motivo de o provider ser um bean.
- **P2 (aplicação):** na **permission policy da role** (`borashow-app`). Com o provider, toda chamada sai assinada com o crachá, e a sessão só tem as permissões da role (01.05: não soma com as do chamador). Pôr no `user/emulator` não adianta (ele só **pede** o crachá); a trust só decide quem assume. Erro provável: "na trust". Na prática, o Rafa ouviria um não: IAM não é trabalho da app (menor privilégio, 01.07).
- **P3 (aplicação):** as credenciais **de base** agora são da própria `borashow-app` (entregues pelo ECS). O provider tenta usá-las para assumir a `borashow-app` de novo, e a trust só cita `user/rafa` e `user/emulator`: `AccessDenied` em `sts:AssumeRole`. A app falha na primeira chamada à AWS. (Na AWS real, uma role só assume a si mesma se a trust a citar explicitamente.) Lição: no ECS a variável fica vazia e o `DefaultCredentialsProvider` pega a task role sozinho; o código de hoje continua lá, mas cai no `if (roleArn.isBlank())`. Erro provável: "funciona igual, já é a mesma role". Pergunta de apoio: "quem são as credenciais de base nesse cenário?".

## Erros comuns
| Sintoma | Causa |
|---|---|
| `Could not resolve placeholder 'bora.aws.role-arn'` | esqueceu o passo 2 |
| `No qualifying bean of type StsClient` / dois beans | deixou o bean antigo `stsClient()` junto com o novo |
| `MalformedPolicyDocument` no update | JSON da lista quebrado (vírgula) |
| `BORA_ROLE_ARN=... ./mvnw` não funciona | rodou no PowerShell (sintaxe bash) |

## Nota
O Spring chama `close()` no `StsAssumeRoleCredentialsProvider` (método de destruição inferido), mas isso **não** fecha o `StsClient.create()` passado em `.stsClient(...)`: o provider não é dono dele. Para a aula, tudo bem; se o aluno perguntar, é um ótimo ponto: criar um bean `StsClient stsBase()` separado, que o Spring fecha, e injetá-lo no provider.

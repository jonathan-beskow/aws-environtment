# 00.07 · Notas do professor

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
- **🔴:** a app **não sobe**. O `StsClient.create()` resolve a região na construção do bean e falha com `Unable to load region from any of the providers in the chain` (testado). Lição: região é resolvida no boot; credenciais e rede só na primeira chamada (sem credenciais, a app subiria e falharia no endpoint). Por isso o endpoint de diagnóstico é útil.
  - ⚠️ **Nunca** proponha subir a app num terminal sem o `ambiente.sh`: no Mac de trabalho ela usaria as credenciais reais da empresa. O comando do desafio mantém endpoint e credenciais do emulador e só apaga a região.
- **P1:** é thread-safe, tem pool de conexões e é caro de criar; um por aplicação.
- **P2:** o Spring (o método de destruição inferido chama `close()` de beans `AutoCloseable`).
- **P3:** da **role** associada ao recurso que roda a app (task role do ECS, role da Lambda, instance profile do EC2), pela mesma cadeia padrão. Sem chave nenhuma.

## Verificação
O `verificar.sh` roda o `InfraControllerTest` (precisa do Docker para o Postgres do Testcontainers e do emulador ligado).

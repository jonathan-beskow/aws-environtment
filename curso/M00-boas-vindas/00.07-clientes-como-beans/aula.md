# 00.07 · Clientes AWS como beans do Spring

> ⏱️ ~20 min · 🎯 Criar os clientes da AWS do jeito certo no Spring e expor o primeiro endpoint que fala com a nuvem

**Antes de começar:** emulador ligado e `source scripts/ambiente.sh`.

## 🎫 O ticket

> **BORA-6** · de: Rafa
>
> "Quero um endpoint de diagnóstico: `GET /infra/quem-sou-eu`, mostrando com qual conta e identidade a BoraShow está falando com a AWS. Vai salvar a nossa vida em incidente."

## ☕ Ponte Java

Clientes do SDK são **thread-safe** e **caros de criar** (cada um tem pool de conexões HTTP). Então:
- **Errado:** `StsClient.create()` dentro do método, a cada requisição.
- **Certo:** **um** cliente para a aplicação inteira, um `@Bean` injetado onde precisar.

Bônus: o `StsClient` implementa `AutoCloseable`, e o Spring chama `close()` sozinho quando a aplicação desliga.

## ⌨️ Mão na massa

**1. A configuração:** `borashow/src/main/java/br/com/borashow/infra/AwsConfig.java`

```java
package br.com.borashow.infra;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.services.sts.StsClient;

@Configuration
public class AwsConfig {

    @Bean
    StsClient stsClient() {
        return StsClient.create();
    }
}
```

**2. O endpoint:** `borashow/src/main/java/br/com/borashow/infra/InfraController.java`

Escreva você: um `@RestController` com `@RequestMapping("/infra")`, que recebe o `StsClient` no construtor e tem:

```java
@GetMapping("/quem-sou-eu")
public QuemSouEu quemSouEu() {
    var eu = sts.getCallerIdentity();
    return new QuemSouEu(eu.account(), eu.arn());
}

public record QuemSouEu(String conta, String arn) {
}
```

**3. Suba e teste:**

```bash
cd borashow
./mvnw spring-boot:run
```

Em outro terminal:

```bash
curl -s localhost:8080/infra/quem-sou-eu
```

> ✋ **Checkpoint:** apareceu a conta `000000000000`? Pare a app com `Ctrl+C`.

**4. Teste automatizado:** crie `borashow/src/test/java/br/com/borashow/InfraControllerTest.java` e preencha as lacunas `____` (o `CompraDeIngressosTest` é um bom modelo):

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

    @Autowired ____ infra;

    @Test
    void mostraAContaDoEmulador() {
        assertThat(infra.____().conta()).isEqualTo("____");
    }
}
```

Ele roda no **Verificar** (e você pode rodar sozinho com `./mvnw test -Dtest=InfraControllerTest`).

## 🏆 Desafio

- 🟡 Inclua a **região** na resposta: `sts.serviceClientConfiguration().region()`.
- 🔴 E se faltar a **região**? Neste mesmo terminal (com o `ambiente.sh` carregado; nunca num terminal sem ele), suba a aplicação "esquecendo" a região de propósito:

  ```bash
  AWS_REGION= AWS_DEFAULT_REGION= AWS_CONFIG_FILE=nao-existe ./mvnw spring-boot:run
  ```

  A aplicação sobe? Em que momento ela falha? Leia o `Caused by:` mais de baixo.

## ✅ Verificar

```bash
cd ..
bash scripts/verificar.sh 00.07
```

## 🧠 3 perguntas

1. Por que o cliente do SDK deve ser um bean, e não criado a cada requisição?
2. Quem fecha o cliente quando a aplicação desliga?
3. Em produção na AWS, de onde esse mesmo código vai tirar as credenciais? (Chute; a resposta completa vem no módulo de IAM.)

## 🎉 Fim do módulo 0

Você ligou a sua AWS local, aprendeu o CLI, lê erros como gente grande e fez o Java falar com a nuvem. Próximo módulo: **IAM**, quem pode fazer o quê.

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.07: clientes AWS como beans + /infra/quem-sou-eu"
```

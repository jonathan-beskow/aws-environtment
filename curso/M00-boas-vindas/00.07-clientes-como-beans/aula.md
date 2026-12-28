# 00.07 · Clientes AWS como beans do Spring

> ⏱️ ~30 min (≈6 de leitura + ≈22 de prática) · 🎯 Criar os clientes da AWS do jeito certo no Spring e expor o primeiro endpoint que fala com a nuvem

**Antes de começar:** emulador ligado e `source scripts/ambiente.sh`.

## 🎫 O ticket

> **BORA-6** · de: Rafa
>
> "Quero um endpoint de diagnóstico: `GET /infra/quem-sou-eu`, mostrando com qual conta e identidade a BoraShow está falando com a AWS. Vai salvar a nossa vida em incidente."

## 📖 Base teórica

### O problema

Na 00.06 o teste fazia `StsClient.create()` dentro de um `try-with-resources`: cria, usa uma vez, fecha. Num teste, ok. Num servidor que atende mil requisições por minuto, isso seria criar e destruir mil clientes. Para saber por que é ruim, precisa saber o que tem dentro de um.

### Como funciona por baixo

**Na construção** (`create()`), o cliente:
1. Resolve a **região** e o **endpoint**. É configuração de que ele precisa para existir, então isso acontece já aqui.
2. Guarda um **credentials provider**: quem vai buscar as credenciais quando precisar. Ainda não busca nada.
3. Monta um **cliente HTTP com pool de conexões**, que nasce **vazio**.

**A cada chamada** (`getCallerIdentity()`):
1. Pede as credenciais ao provider (na 1ª chamada ele percorre a cadeia; depois usa o que guardou).
2. Assina a requisição com SigV4 e pega uma conexão do pool. Na 1ª chamada a conexão é aberta e paga o handshake TLS (o servidor prova quem é com o certificado; recapitule em `referencia/certificados-e-tls.md`). As seguintes reaproveitam a conexão aberta.
3. Erro transitório (throttling, 5xx, falha de rede)? **Retry automático** com espera crescente. A maioria dos 4xx (como `AccessDenied`) não tem retry: repetir não muda nada.

Ele é **imutável e thread-safe**: uma instância atende todas as threads do Tomcat. É para a AWS o que o `HikariDataSource` é para o Postgres (a 00.05): você não cria um pool por requisição.

### A cadeia de credenciais, de perto

O `DefaultCredentialsProvider` tenta, em ordem, e **o primeiro que responder ganha**:
1. System properties da JVM (`-Daws.accessKeyId=...`)
2. Variáveis `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`
3. Token de web identity (Kubernetes/EKS)
4. Arquivo de credenciais (`~/.aws/credentials` ou `AWS_SHARED_CREDENTIALS_FILE`: **o nosso caso**)
5. Container (a role da task no ECS)
6. Instance profile (a role da máquina EC2)

Ele **memoriza** qual elo ganhou e não refaz a busca a cada chamada. Credencial temporária (5 e 6) fica em cache e é renovada antes de expirar (vem na 01.06).

### Vocabulário

| Termo | O que é | Não confundir com |
|---|---|---|
| Cliente do SDK (`StsClient`) | config + credentials provider + pool HTTP | um objeto barato tipo DTO |
| Credentials provider | quem **busca** a credencial, sob demanda | a credencial em si |
| Credencial (access key) | prova **quem você é** para a AWS (assina a requisição) | certificado |
| Certificado | prova **quem o servidor é** para você (TLS) | credencial |

**Ciclo de vida:** o `@Bean` nasce uma vez no boot e é injetado onde precisar. No desligamento, o Spring chama `close()` sozinho em beans que têm esse método (o `StsClient` é `AutoCloseable`), e o pool é fechado. É o mesmo que ele faz com o Hikari.

### O que costuma dar errado

- **Quebra no boot × quebra na 1ª requisição**: o que o cliente resolve na construção derruba a subida da app; o que ele busca sob demanda só falha quando a primeira chamada precisa daquilo. Saber em qual camada cada coisa é resolvida diz onde procurar.
- **App falando com a conta errada**: um elo de cima da cadeia (ex.: uma variável esquecida no container) vence a role de um elo de baixo. É por isso que o `/infra/quem-sou-eu` salva incidente: ele mostra **qual identidade ganhou**. E a chamada `GetCallerIdentity` não exige permissão nenhuma.
- **Rodar pelo botão do IntelliJ**: ele não tem as variáveis do `ambiente.sh`, então o SDK iria para o endpoint **real** da AWS. Neste curso, sempre pelo terminal.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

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

Este `StsClient.create()` roda **uma vez**, no boot, e o mesmo cliente atende todas as requisições.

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

**3. Suba e teste** (pelo terminal, com o `ambiente.sh` carregado):

```bash
cd borashow
./mvnw spring-boot:run
```

Em outro terminal:

```bash
curl -s localhost:8080/infra/quem-sou-eu
```

> ✋ **Checkpoint:** apareceu a conta `000000000000`? O `arn` mostra `user/emulator`: qual elo da cadeia de credenciais ganhou? Pare a app com `Ctrl+C`.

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

  Confirme o que você previu na leitura: ache no `Caused by:` mais de baixo a classe que tentou resolver a região.

## ✅ Verificar

```bash
cd ..
bash scripts/verificar.sh 00.07
```

## 🧠 3 perguntas

1. Por que o cliente do SDK deve ser um bean, e não criado a cada requisição?
2. Quem fecha o cliente quando a aplicação desliga?
3. A BoraShow roda no ECS, sem nenhuma variável de credencial: qual elo da cadeia ganha? E se alguém deixar um `AWS_ACCESS_KEY_ID` esquecido na configuração do container, o que muda? (A parte da role vem completa no módulo de IAM.)

## 🎉 Fim do módulo 0

Você ligou a sua AWS local, aprendeu o CLI, lê erros como gente grande e fez o Java falar com a nuvem. Próximo módulo: **IAM**, quem pode fazer o quê.

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.07: clientes AWS como beans + /infra/quem-sou-eu"
```

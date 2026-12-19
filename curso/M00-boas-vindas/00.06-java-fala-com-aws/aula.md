# 00.06 · Java conversa com a AWS

> ⏱️ ~20 min · 🎯 Fazer o Java chamar a AWS com o SDK v2, sem colocar endpoint nem senha no código

**Antes de começar:** emulador ligado e `source scripts/ambiente.sh` (na raiz).

## 🎫 O ticket

> **BORA-5** · de: Rafa
>
> "Até agora você falou com a AWS pelo terminal. A BoraShow é Java. Quero ver o Java perguntando para a AWS 'quem sou eu?'. E nada de chave no código, hein!"

## ☕ Ponte Java

O **AWS SDK for Java v2** tem um cliente para cada serviço (`StsClient`, `S3Client`, `SqsClient`...), parecido com um `RestTemplate` tipado.

A mágica está em **como o cliente se configura sozinho**, procurando em ordem, como as propriedades do Spring:

| O cliente precisa de... | Procura em (resumido) | No nosso ambiente vem de |
|---|---|---|
| Região | `AWS_REGION` → arquivo de config → ... | `AWS_REGION=us-east-1` |
| Credenciais | variáveis `AWS_ACCESS_KEY_ID` → arquivo de credenciais → container → servidor EC2 | `AWS_SHARED_CREDENTIALS_FILE` |
| Endpoint | `AWS_ENDPOINT_URL` → endpoint oficial da AWS | `https://127.0.0.1:9297` |

> ✋ **Pare e pense:** rode `echo $AWS_ENDPOINT_URL`. Quem colocou esse valor aí? O que aconteceria com o Java se ele estivesse vazio?

O **mesmo código** roda no emulador e na AWS real. Só muda o ambiente (é o princípio "config no ambiente" do 12-factor).

## ⌨️ Mão na massa

**1. Coloque o SDK no `borashow/pom.xml`.**

Antes de `<dependencies>`, o BOM (fixa as versões de todos os módulos do SDK, como o BOM do Spring):

```xml
<dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>software.amazon.awssdk</groupId>
            <artifactId>bom</artifactId>
            <version>2.61.4</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>
```

Dentro de `<dependencies>`, o módulo do STS (sem versão, ela vem do BOM):

```xml
<dependency>
    <groupId>software.amazon.awssdk</groupId>
    <artifactId>sts</artifactId>
</dependency>
```

**2. Crie o teste** `borashow/src/test/java/br/com/borashow/infra/QuemSouEuTest.java`:

```java
package br.com.borashow.infra;

import org.junit.jupiter.api.Test;
import software.amazon.awssdk.services.sts.StsClient;

import static org.assertj.core.api.Assertions.assertThat;

class QuemSouEuTest {

    @Test
    void falaComOEmulador() {
        try (var sts = StsClient.create()) {
            var eu = sts.getCallerIdentity();
            System.out.println("ARN = " + eu.arn());
            assertThat(eu.account()).isEqualTo("000000000000");
        }
    }
}
```

> ✋ Antes de rodar: onde está o endpoint? E a senha? (Spoiler: em lugar nenhum do código.)

**3. Rode:**

```bash
cd borashow
./mvnw test -Dtest=QuemSouEuTest
```

Procure a linha `ARN = ...` no meio do log.

## 💥 Quebre de propósito

Rode de novo, desligando o perfil `emulador` do `pom.xml`:

```bash
./mvnw test -Dtest=QuemSouEuTest -P '!emulador'
```

Procure no erro a frase `PKIX path building failed`.

**O que aconteceu:** o emulador usa HTTPS com um certificado **feito por ele mesmo**, e o Java só confia em certificados de autoridades conhecidas. O perfil `emulador` (abra o `pom.xml` e leia o final) diz para a JVM dos testes confiar no certificado do emulador. Ele liga sozinho quando você roda `source scripts/ambiente.sh`.

> Na AWS real esse problema não existe: os certificados da AWS são de autoridades conhecidas.

## ✅ Verificar

```bash
cd ..
bash scripts/verificar.sh 00.06
```

## 🧠 3 perguntas

1. De onde o `StsClient.create()` tirou as credenciais nesse teste?
2. Por que é bom **não** ter o endpoint no código?
3. O que significa o erro `PKIX path building failed`?

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.06: SDK Java falando com a AWS"
```

# 01.06 · A BoraShow assume uma role

> ⏱️ ~30 min (≈6 de leitura + ≈24 de prática) · 🎯 Fazer a aplicação Spring trabalhar com credenciais temporárias de uma role, renovadas sozinhas

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.06`.

## 🎫 O ticket

> **BORA-15** · de: Rafa
>
> "Ontem o crachá foi no terminal. Hoje é a aplicação: a BoraShow tem que falar com a AWS **como a role `borashow-app`**, e não como admin. E o crachá expira, hein: quero que ela renove sozinha."

## 📖 Base teórica

### O problema
Na 01.05 o crachá foi pedido à mão e morre em ~1 hora. A aplicação fica de pé por dias: alguém precisa pedir o crachá, guardar, e pedir outro **antes** de vencer, sem derrubar nenhuma requisição. No SDK, esse "alguém" é um **credentials provider**.

### Como funciona por baixo
Todo cliente do SDK tem um `AwsCredentialsProvider` (uma interface com `resolveCredentials()`). A cada requisição, o cliente pede credenciais ao provider, assina com elas (SigV4, 00.04; o `SessionToken` vai junto) e envia. Até agora o provider era o `DefaultCredentialsProvider`: a cadeia da 00.07.

O `StsAssumeRoleCredentialsProvider` responde ao `resolveCredentials()` assim:

1. Na primeira vez, usa um `StsClient` **de base** (com as credenciais do ambiente, aqui `user/emulator`) para chamar `AssumeRole`.
2. Guarda o trio em **cache**, junto com o `Expiration`.
3. Nas chamadas seguintes, devolve o cache: nenhuma ida ao STS.
4. Quando falta pouco para expirar (uma margem de alguns minutos), chama `AssumeRole` de novo e troca o cache. Por padrão, quem faz isso é a própria thread da requisição que percebeu (existe uma alternativa: é o 🔴 de hoje).

Para o resto do código nada muda: é só outro provider injetado no cliente.

```
[credenciais do ambiente] --AssumeRole--> [crachá da borashow-app, em cache] --> StsClient (depois S3Client, SqsClient...)
```

☕ **Ponte Java:** é o `OAuth2AuthorizedClientManager` do Spring Security: guarda o access token e busca outro antes de vencer, sem o seu `RestClient` saber. Ou um `@Cacheable` com TTL que se recarrega sozinho.

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| `AwsCredentialsProvider` | "quem me dá credenciais"; o cliente pergunta a cada requisição | as credenciais em si (`AwsCredentials`) |
| `StsAssumeRoleCredentialsProvider` | chama `AssumeRole`, guarda em cache e renova | o `assume-role` do CLI: uma vez só, sem renovar |
| Credenciais de base | as que **pedem** o crachá; precisam estar no `Principal` da trust | as credenciais da role, que **usam** o crachá |

### Em produção: crachá sem arquivo nem código
Lembra da cadeia padrão (00.07)? Ela tem elos de container e de EC2. As duas últimas existem para isto. A plataforma assume a role da aplicação, entrega e renova o crachá:

| Onde roda | Como a role chega | Posição na cadeia |
|---|---|---|
| Lambda | variáveis `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` no ambiente da função | variáveis |
| ECS (task role) | endpoint HTTP local do agente (`AWS_CONTAINER_CREDENTIALS_RELATIVE_URI`, em `169.254.170.2`) | container |
| EC2 (instance profile) | Instance Metadata Service, em `169.254.169.254` | EC2 |

Em todos, o `DefaultCredentialsProvider` acha sozinho. Por isso, em produção, o `StsAssumeRoleCredentialsProvider` fica para "virar **outra** role" (outra conta, permissão extra pontual). Aqui ele nos deixa ver a engrenagem.

### O que costuma dar errado
| Sintoma | Causa |
|---|---|
| `StsException` ... `AccessDenied` ao usar a AWS | as credenciais **de base** não estão na trust da role |
| a app responde `user/emulator` mesmo "com role" | o ARN da role não chegou à propriedade: o bean caiu no `DefaultCredentialsProvider` |
| `ExpiredToken` depois de ~1 h | alguém guardou o trio "na mão", fora de um provider que renova |

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. Deixe a aplicação (que roda como `user/emulator`) assumir a role.** Lembra que nem o admin entrava? Edite `infra/iam/borashow-app-trust.json` para o `Principal` aceitar uma lista:

```json
"Principal": {
  "AWS": [
    "arn:aws:iam::000000000000:user/rafa",
    "arn:aws:iam::000000000000:user/emulator"
  ]
}
```

E atualize a trust na AWS:

```bash
aws iam update-assume-role-policy --role-name borashow-app \
  --policy-document file://infra/iam/borashow-app-trust.json
```

**2. Uma propriedade nova** em `borashow/src/main/resources/application.properties`:

```properties
bora.aws.role-arn=${BORA_ROLE_ARN:}
```

Vazia por padrão: sem `BORA_ROLE_ARN`, a aplicação continua como antes.

**3. O provider como bean.** Em `AwsConfig`, troque o bean do `StsClient` por estes dois:

```java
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
```

Repare que existem **dois** `StsClient`: o de dentro do provider (criado com `create()`) usa as credenciais do ambiente só para **pedir o crachá**; o bean `stsClient` **usa o crachá**. Nos próximos módulos, o `S3Client` e os outros vão receber o mesmo bean `credenciaisAws`.

Os imports ficam com você (a IDE ajuda): `AwsCredentialsProvider`, `DefaultCredentialsProvider`, `StsAssumeRoleCredentialsProvider` e o `@Value` do Spring.

**4. Teste automatizado:** crie `borashow/src/test/java/br/com/borashow/InfraComRoleTest.java`, igual ao `InfraControllerTest`, mas com

```java
@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")
```

e confira que `quemSouEu().arn()` contém `assumed-role/borashow-app/borashow-api`. Rode os dois testes juntos (o antigo prova que, sem a propriedade, tudo continua como antes):

```bash
cd borashow
./mvnw test -Dtest='InfraControllerTest,InfraComRoleTest'
```

> ✋ **Checkpoint:** passaram os dois? Qual é o nome da sessão que vai aparecer nos logs de auditoria?

## 💥 Quebre de propósito

Tire o `user/emulator` da trust (volte o arquivo para só o Rafa, rode o `update-assume-role-policy` na raiz) e tente pelo CLI, que é instantâneo:

```bash
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name borashow-api
```

É exatamente o erro que a aplicação receberia. Depois **conserte** (volte os dois ARNs e rode o update de novo), senão o verificar vai reclamar.

## 🏆 Desafio

- 🟢 Veja ao vivo: `BORA_ROLE_ARN=arn:aws:iam::000000000000:role/borashow-app ./mvnw spring-boot:run` e, em outro terminal, `curl -s localhost:8080/infra/quem-sou-eu`.
- 🔴 Leia o Javadoc de `asyncCredentialUpdateEnabled` no builder do provider. O que muda se ligar?

## ✅ Verificar

```bash
cd ..
bash scripts/verificar.sh 01.06
```

## 🧠 3 perguntas

1. No módulo de S3 você vai criar um `S3Client` que recebe o **mesmo** bean `credenciaisAws` do `StsClient`. Com a app usando os dois clientes durante 40 minutos, quantas vezes ela chama o `AssumeRole`?
2. O Rafa quer que a app, rodando com `BORA_ROLE_ARN`, também consiga listar os usuários do IAM. Onde entra o `iam:ListUsers`: na policy do `user/emulator`, na trust ou na permission policy da role?
3. A BoraShow vai para o ECS, e a task role dela já é a `borashow-app`. Alguém esquece `BORA_ROLE_ARN` apontando para a `borashow-app` na configuração de produção. O que acontece quando a app tenta falar com a AWS?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.06: BoraShow assume a role borashow-app"
```

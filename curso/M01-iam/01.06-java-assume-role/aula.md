# 01.06 · A BoraShow assume uma role

> ⏱️ ~20 min · 🎯 Fazer a aplicação Spring trabalhar com credenciais temporárias de uma role, renovadas sozinhas

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.06`.

## 🎫 O ticket

> **BORA-15** · de: Rafa
>
> "Ontem o crachá foi no terminal. Hoje é a aplicação: a BoraShow tem que falar com a AWS **como a role `borashow-app`**, e não como admin. E o crachá expira, hein: quero que ela renove sozinha."

## ☕ Ponte Java

No SDK, "de onde vêm as credenciais" é um objeto: o **`AwsCredentialsProvider`**. Até agora usamos o padrão (`DefaultCredentialsProvider`), que lê o ambiente.

O **`StsAssumeRoleCredentialsProvider`** faz o que você fez à mão na aula passada (`assume-role`) e **pede um crachá novo sozinho quando o atual está perto de expirar**. Para o resto do código, nada muda: é só outro provider injetado no cliente.

```
[credenciais do ambiente] --assume-role--> [crachá temporário da borashow-app] --> StsClient (e depois S3Client, SqsClient...)
```

> 🏭 **Antes que você pergunte: é assim em produção?** Normalmente **não**. No ECS, na Lambda ou no EC2, a AWS já entrega as credenciais da role da aplicação direto para o `DefaultCredentialsProvider`, sem código nenhum. O `StsAssumeRoleCredentialsProvider` serve quando a aplicação precisa "virar" **outra** role, por exemplo para acessar outra conta. Aqui ele nos deixa ver o mecanismo funcionando.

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

1. O que o `StsAssumeRoleCredentialsProvider` faz que o `assume-role` do terminal não fazia?
2. Por que a trust policy precisou incluir o `user/emulator`?
3. A BoraShow vai rodar no ECS. De onde vêm as credenciais dela, e você vai precisar do código de hoje?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.06: BoraShow assume a role borashow-app"
```

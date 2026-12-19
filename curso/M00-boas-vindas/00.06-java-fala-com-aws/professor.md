# 00.06 · Notas do professor

## Respostas
- **Checkpoint:** endpoint e credenciais vêm do ambiente (`AWS_ENDPOINT_URL`, `AWS_SHARED_CREDENTIALS_FILE`, `AWS_REGION`), exportado por `scripts/ambiente.sh`.
- **P1:** do arquivo apontado por `AWS_SHARED_CREDENTIALS_FILE` (perfil `default`), pela cadeia padrão de credenciais (`DefaultCredentialsProvider`).
- **P2:** o mesmo artefato roda em qualquer ambiente (local, homologação, produção) sem recompilar, e não vaza informação de infraestrutura no código.
- **P3:** a JVM não conseguiu montar uma cadeia de confiança até uma autoridade certificadora conhecida: o certificado não é confiável para o truststore em uso.

## Gabarito
O `pom.xml` final tem o `dependencyManagement` com o BOM `software.amazon.awssdk:bom:2.61.4` e a dependência `software.amazon.awssdk:sts`. O teste está no `aula.md`.

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `PKIX path building failed` sem ter desligado o perfil | terminal sem `source scripts/ambiente.sh` | rodar na raiz e voltar |
| `Unable to load credentials from any of the providers` | idem (sem `AWS_SHARED_CREDENTIALS_FILE`) | idem |
| `The security token included in the request is invalid` | emulador religou e o terminal tem credenciais antigas | `source scripts/ambiente.sh` de novo |
| `-P '!emulador'` dá `event not found` | aspas duplas no bash (history expansion do `!`) | usar aspas simples |
| BOM dentro de `<dependencies>` | lugar errado | `dependencyManagement` fica fora de `dependencies` |

## Por que não `JAVA_TOOL_OPTIONS`?
Se o truststore do emulador valesse para todo Java da máquina, o próprio Maven deixaria de confiar no Maven Central (o truststore *substitui* o padrão). O perfil aplica o truststore só na JVM dos testes e do `spring-boot:run`. Comente isso se o aluno perguntar.

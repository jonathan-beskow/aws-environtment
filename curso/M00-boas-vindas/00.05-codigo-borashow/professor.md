# 00.05 · Notas do professor

## Respostas
- **Checkpoint:** `disponiveis` do Camarote caiu de 5 para 3.
- **a)** 400 Bad Request: Bean Validation (`@Max(6)` em `NovoPedido.quantidade`).
- **b)** 409 Conflict, com JSON ProblemDetail gerado pelo `TratadorDeErros` (`IngressosEsgotadosException`).
- **Para pensar 1:** as requisições enfileiram nas threads/conexões do banco, a latência explode e vêm timeouts. O site "cai" (foi o que aconteceu no ticket BORA-0).
- **Para pensar 2:** muitas `ObjectOptimisticLockingFailureException` → muitos 409 "tente de novo", e o cliente reclicando piora tudo.
- **P1:** app: `spring-boot-docker-compose` lê o `compose.yaml`; testes: Testcontainers (`TestcontainersConfiguration`).
- **P2:** 400 = requisição inválida (o cliente errou); 409 = requisição válida que conflita com o estado atual (esgotado).
- **P3:** o cliente fica esperando todo o trabalho acontecer; no pico, o sistema satura.

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `release version 25 not supported` | JAVA_HOME em outro JDK | ajustar JAVA_HOME (COMECE-AQUI) |
| `Port 8080 was already in use` | outra app rodando | parar a outra ou `--server.port=8081` |
| Testcontainers não acha o Docker | Docker Desktop fechado | abrir |
| `./mvnw: Permission denied` (Mac) | permissão de execução perdida | `chmod +x mvnw` |
| `curl` no Windows com aspas estranhas | rodando no PowerShell | usar o Git Bash |

## Observação
Não há AWS nesta aula de propósito: o aluno precisa conhecer o "antes" para sentir o "depois".

# Plano do curso: AWS com a BoraShow

**Para quem:** dev Java/Spring que sabe pouco de AWS e quer ficar pronto para usar AWS no trabalho.
**Formato:** aulas de ~30 minutos (≈6 de leitura teórica + ≈22 de prática). Em dias corridos, uma aula; em dias folgados, várias.
**Projeto:** a **BoraShow**, venda de ingressos para shows (Java 25 + Spring Boot 4), que ganha uma peça da AWS a cada módulo.
**Ambiente:** AWS Emulator oficial, local, sem conta e sem cartão. Windows (Git Bash) e Mac (Terminal).
**Régua:** o conteúdo cobre o que se espera de um dev na prova AWS Certified Developer – Associate (fazer a prova é opcional).

Legenda: ✍️ aula escrita · 📋 planejada (escrita um ou dois módulos antes de você chegar) · 🔥 Sexta de incidente (troubleshooting) · 🐉 boss (validação de fase)

**Sequência de cada aula:**
- 🎫 ticket da Dona Cida
- 📖 base teórica (≈6 min de leitura: o mecanismo por baixo, vocabulário, o que costuma dar errado) + 2 perguntas de leitura
- ☕ ponte Java
- ⌨️ mão na massa
- 💥 quebre de propósito, ou 🏆 desafio
- ✅ `verificar.sh`
- 🧠 3 perguntas
- 📦 commit

---

## Fase 1: Fundamentos

### M00: Boas-vindas e laboratório ✍️
| Aula | Título | Você sai sabendo |
|---|---|---|
| 00.01 | Bem-vindo à BoraShow | o que é nuvem, região, AZ; ligar o emulador |
| 00.02 | Seu primeiro comando AWS | anatomia de um comando, ARN, `--output`; Parameter Store |
| 00.03 | Filtrando respostas com `--query` | JMESPath, guardar resultados em variáveis |
| 00.04 | Lendo erros como um sênior | diagnosticar os erros mais comuns, `--debug`, conferir a conta |
| 00.05 | Conhecendo o código da BoraShow | rodar a v0, testar endpoints, ler o código |
| 00.06 | Java conversa com a AWS | AWS SDK v2, cadeias de configuração, certificado |
| 00.07 | Clientes AWS como beans do Spring | `@Configuration`, ciclo de vida, endpoint `/infra/quem-sou-eu` |

### M01: IAM, quem pode fazer o quê ✍️
| Aula | Título | Você sai sabendo |
|---|---|---|
| 01.01 | Usuários e grupos | principal, root vs usuário, grupos |
| 01.02 | Sua primeira policy | Effect/Action/Resource, policy gerenciada, simulador |
| 01.03 | AccessDenied de verdade | agir como outro usuário, `ListBucket` vs `GetObject` |
| 01.04 | Deny sempre vence | lógica de avaliação, versões de policy |
| 01.05 | Roles: o crachá temporário | trust policy, STS, credenciais temporárias |
| 01.06 | A BoraShow assume uma role | `StsAssumeRoleCredentialsProvider`, renovação automática |
| 01.07 | 🐉 Menor privilégio | revisar uma policy perigosa e reescrever do jeito certo |

### M02: S3, arquivos na nuvem ✍️
| Aula | Título | Você sai sabendo |
|---|---|---|
| 02.01 | Buckets e objetos pelo CLI | bucket, objeto, chave; nome global; `s3` vs `s3api`; `cp`, `sync`, `rm`, `rb` |
| 02.02 | Prefixos, listagem e metadados | "pastas" não existem; `--prefix`/`--delimiter`; Content-Type e metadados |
| 02.03 | Upload do banner em Java | `S3Client` como bean, a app grava como a role; permissão avaliada a cada requisição |
| 02.04 | URL temporária: presigned URL | `S3Presigner`; a URL carrega a permissão de quem assinou; expiração e adulteração |
| 02.05 | Block Public Access e bucket policy | resource-based vs identity-based, `Principal`, Deny com `Condition s3:prefix` |
| 02.06 | Versionamento: o banner apagado sem querer | versões, delete marker, recuperar; versionamento não é backup |
| 02.07 | Lifecycle e classes de armazenamento | classes e custo, regras de transição/expiração, multipart abandonado |
| 02.08 | 🐉 Boss 1: banner ponta a ponta com a role mínima | policy mínima da app, prova com simulador, app + URL temporária, defesa em profundidade |

## Fase 2: Construindo

### M03: SQS, filas 📋
| Aula | Título |
|---|---|
| 03.01 | Primeira fila: o checkout que trava no pico |
| 03.02 | Visibility timeout e delete |
| 03.03 | Produtor em Java: compra vira mensagem (HTTP 202) |
| 03.04 | Consumidor em Java: processando pedidos |
| 03.05 | DLQ: a mensagem envenenada |
| 03.06 | Idempotência: não cobrar duas vezes |
| 03.07 | Long polling e lotes (custo) |
| 03.08 | FIFO vs Standard (e reavaliar Spring Cloud AWS) |

### M04: SNS, um evento, vários interessados 📋
| Aula | Título |
|---|---|
| 04.01 | Tópico e assinatura |
| 04.02 | A mensagem que sumiu: policy da fila |
| 04.03 | Fan-out em Java: "pedido confirmado" |
| 04.04 | Filter policies |
| 04.05 | Raw delivery e o envelope do evento |
| 🔥 | Sexta de incidente #1 |

### M05: DynamoDB, o assento que não pode ser vendido duas vezes 📋
| Aula | Título |
|---|---|
| 05.01 | Tabela e item |
| 05.02 | Modelando por padrão de acesso (partition/sort key) |
| 05.03 | Query vs Scan |
| 05.04 | Enhanced Client em Java |
| 05.05 | Escrita condicional: reservar o assento |
| 05.06 | A corrida: 50 virtual threads, 1 assento |
| 05.07 | TTL: a reserva expira em 10 minutos |
| 05.08 | Índices secundários (GSI) |
| 05.09 | Transações |

### M06: CloudFormation, infraestrutura como código 📋
| Aula | Título |
|---|---|
| 06.01 | Primeiro template |
| 06.02 | Parâmetros e outputs |
| 06.03 | `Ref`, `GetAtt`, `Sub` |
| 06.04 | A stack da BoraShow (S3 + SQS + SNS + DynamoDB) |
| 06.05 | Change sets: atualizar sem medo |
| 06.06 | IAM dentro do template |
| 06.07 | O `restaurar.sh` passa a usar a sua stack |

### M07: Lambda, código sem servidor 📋
| Aula | Título |
|---|---|
| 07.01 | O que é Lambda (primeira função) |
| 07.02 | Handler em Java (módulo `bora-lambda-ingresso`) |
| 07.03 | Role de execução e logs |
| 07.04 | Gatilho SQS |
| 07.05 | Gatilho S3: gerar o ingresso em PDF com QR |
| 07.06 | Memória, timeout, cold start e SnapStart |
| 07.07 | Lambda no CloudFormation |
| 🔥 | Sexta de incidente #2 |

### M08: EventBridge e Step Functions 📋
| Aula | Título |
|---|---|
| 08.01 | Barramento e regras |
| 08.02 | Eventos de domínio em Java |
| 08.03 | Agendamento: lembrete na véspera do show |
| 08.04 | Primeira máquina de estados |
| 08.05 | A saga da compra (com compensação) |
| 08.06 | 🐉 Boss 2: o pedido viaja (com caos) |

## Fase 3: Produção

### M09: Configuração e segredos 📋
| Aula | Título |
|---|---|
| 09.01 | Parameter Store para configuração |
| 09.02 | Secrets Manager |
| 09.03 | O Spring lendo segredos |
| 09.04 | RDS: visão geral e responsabilidade compartilhada |

### M10: AWS CDK em Java 📋
| Aula | Título |
|---|---|
| 10.01 | Por que CDK |
| 10.02 | Primeiro stack |
| 10.03 | Constructs L1, L2 e L3 |
| 10.04 | Migrando a stack da BoraShow |
| 10.05 | Testando infraestrutura com JUnit |
| 10.06 | Terraform: comparação |

### M11: Redes 📋
| Aula | Título |
|---|---|
| 11.01 | VPC e subnets |
| 11.02 | Rotas, Internet Gateway e NAT (e o custo do NAT) |
| 11.03 | Security groups vs NACLs |
| 11.04 | EC2 e Load Balancer |
| 11.05 | Route 53 e CloudFront (passada rápida) |
| 🔥 | Sexta de incidente #3 |

### M12: Containers 📋
| Aula | Título |
|---|---|
| 12.01 | A imagem da BoraShow |
| 12.02 | ECR |
| 12.03 | ECS: cluster, task e service |
| 12.04 | Task definition via CDK |
| 12.05 | Fargate vs EC2 vs Lambda |
| 12.06 | EKS (passada rápida) |

### M13: API Gateway e Cognito 📋
| Aula | Título |
|---|---|
| 13.01 | HTTP API |
| 13.02 | User pool e usuários |
| 13.03 | JWT no Spring Security |
| 13.04 | Grupos: produtor vs cliente (403) |
| 13.05 | Authorizer no API Gateway |

### M14: Observabilidade 📋
| Aula | Título |
|---|---|
| 14.01 | Logs estruturados e Logs Insights |
| 14.02 | Métricas de negócio com Micrometer |
| 14.03 | Alarmes (DLQ > 0) |
| 14.04 | Dashboards |
| 14.05 | CloudTrail: quem fez o quê |
| 14.06 | 🐉 Boss 3, "Fênix": recriar tudo do zero |

## Fase 4: Profissional

### M15: Produção de verdade 📋
| Aula | Título |
|---|---|
| 15.01 | KMS e criptografia |
| 15.02 | Custos (calculadora oficial) |
| 15.03 | Revisão Well-Architected da BoraShow |
| 15.04 | CI com GitHub Actions |
| 15.05 | CD: synth, lint e deploy |
| 🔥 | Sexta de incidente #4 |

### M16: Panorama 📋
| Aula | Título |
|---|---|
| 16.01 | Kinesis |
| 16.02 | ElastiCache: cache no Spring |
| 16.03 | Athena e Glue |
| 16.04 | Organizations e multi-conta |
| 16.05 | Bedrock: IA na AWS |

### M17: Validação final 📋
- **Construir:** uma feature nova sem roteiro (várias sessões).
- **Prova prática:** tarefas cronometradas no emulador.
- **Consertar:** o Professor Claude quebra 5 coisas e você investiga.
- **Defender:** entrevista de arquitetura simulada.
- **Simulado** no estilo da prova Developer Associate.

### Bônus: conta AWS real (opcional)
Alerta de gastos antes de tudo. Depois: MFA, IAM Identity Center, console, deploy do CDK de verdade e destruição de tudo no fim.

---

**Total:** cerca de 120 aulas de ~30 min. Com 4 a 5 aulas por semana, são uns 6 a 7 meses.

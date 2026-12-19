# AWS para quem pensa em Java/Spring

Uma colinha de "isso parece com aquilo". Analogia é ponto de partida, não é igualdade: cada linha tem um "mas" importante.

| AWS | Parece com... | Mas atenção |
|---|---|---|
| A AWS inteira | Centenas de `@RestController` da Amazon | Tudo é API HTTP assinada; console, CLI e SDK chamam as mesmas APIs |
| Região (`us-east-1`, `sa-east-1`) | Um datacenter de outra empresa onde você aluga máquinas | Recursos de uma região não aparecem em outra; preço muda por região |
| Zona de disponibilidade (AZ) | Prédios separados dentro da mesma cidade | Alta disponibilidade = espalhar por 2+ AZs |
| ARN | Nome totalmente qualificado de classe (`br.com.borashow.Pedido`) | Identifica qualquer recurso: `arn:aws:s3:::bora-banners` |
| AWS CLI | `curl` turbinado que já sabe assinar as requisições | Mesmas operações do SDK |
| AWS SDK for Java v2 | Um `RestTemplate` tipado para cada serviço (`S3Client`, `SqsClient`) | Clientes são thread-safe: crie um e reutilize (bean) |
| Cadeia de credenciais do SDK | Ordem de leitura de propriedades do Spring (env > arquivo > ...) | Em produção a app pega credenciais da role, nunca de arquivo |
| IAM user / role | Usuário autenticado no Spring Security | Role não tem senha: é "vestida" temporariamente (STS) |
| IAM policy | `@PreAuthorize` escrito em JSON | Tudo começa negado; um Deny explícito vence qualquer Allow |
| Parameter Store | `application.properties` na nuvem | Hierárquico (`/borashow/...`) e versionado |
| Secrets Manager | Um cofre para as senhas do `application.properties` | Rotação automática; custa por segredo |
| S3 | Um `Map<String, byte[]>` infinito e durável | Não existe pasta de verdade: a "pasta" é só prefixo da chave |
| SQS | Uma `BlockingQueue` distribuída, ou o RabbitMQ sem broker para manter | O consumidor puxa (pull); ler não apaga (visibility timeout) |
| SNS | `ApplicationEventPublisher` entre sistemas | Um publica, vários recebem (fan-out) |
| DynamoDB | Um `Map` gigante com chave composta | Você modela pelas consultas, não pelas entidades (nada de JOIN) |
| Escrita condicional (DynamoDB) | `@Version` / lock otimista do JPA | Garantido pelo banco, sem transação longa |
| Lambda | Um método `handle(event)` que a AWS chama quando algo acontece | Sem servidor para manter; cobrado por milissegundo; cold start |
| EventBridge | `@EventListener` com roteamento por regra | Eventos entre serviços e contas, com filtros por conteúdo |
| Step Functions | Uma máquina de estados / orquestrador de saga | Cada passo com retry e compensação declarativos |
| CloudFormation | Um `pom.xml` da infraestrutura | Declarativo: você descreve o estado final e a AWS chega lá |
| CDK | CloudFormation escrito em Java | Gera o CloudFormation para você (`cdk synth`) |
| CloudWatch | Actuator + Micrometer + log central | Métricas, logs e alarmes num lugar só |
| ECS / Fargate | Rodar seu `spring-boot:build-image` sem gerenciar servidor | Task = container(es); Service = mantém N tasks vivas |
| VPC | A rede privada da sua empresa | Subnets públicas/privadas, security groups = firewall por recurso |

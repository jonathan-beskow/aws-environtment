# 00.05 · Conhecendo o código da BoraShow

> ⏱️ ~20 min · 🎯 Rodar a versão atual (v0), testar os endpoints e achar os pontos fracos que a AWS vai resolver

## 🎫 O ticket

> **BORA-4** · de: Dona Cida
>
> "Antes de mexer em nuvem, conheça a nossa aplicação. Ela vende ingresso direitinho... até chegar o dia de um show grande. 😬"

## 🗺️ Tour rápido (5 min)

Abra a pasta `borashow/` no seu editor (IntelliJ, VS Code...). Spring Boot 4, Java 25, nada de AWS ainda:

| Onde | O que tem |
|---|---|
| `compose.yaml` | Postgres 17. O Spring sobe ele **sozinho** quando a app inicia (`spring-boot-docker-compose`) |
| `src/main/resources/db/migration/` | Flyway: `V1` cria as tabelas, `V2` cadastra o "Rock in Bora 2027" |
| `evento/Setor.java` | `vender()` baixa o estoque; `@Version` = lock otimista |
| `pedido/PedidoController.java` | `POST /pedidos`: a compra é **síncrona** (leia o comentário da classe) |
| `comum/TratadorDeErros.java` | exceções viram respostas HTTP padronizadas (ProblemDetail) |

## ⌨️ Mão na massa

**1. Java certo?**

```bash
java -version
```

Precisa ser 25. Se não for, veja a seção 1 do `COMECE-AQUI.md`.

**2. Suba a aplicação** (o Docker precisa estar aberto):

```bash
cd borashow
./mvnw spring-boot:run
```

Espere aparecer `Started BorashowApplication`. (Se você pulou o aquecimento do `COMECE-AQUI.md`, o Maven vai baixar as dependências agora e isso leva alguns minutos.)

**3. Num segundo terminal** (na pasta do repositório), liste os shows:

```bash
curl -s localhost:8080/eventos
```

**4. Compre 2 ingressos de camarote:**

```bash
curl -s -X POST localhost:8080/pedidos -H 'Content-Type: application/json' \
  -d '{"setorId":3,"clienteEmail":"voce@borashow.com.br","quantidade":2}'
```

> ✋ **Checkpoint:** rode o passo 3 de novo. O que mudou no setor Camarote?

## 💥 Quebre de propósito

**a)** Tente comprar **7** ingressos de uma vez. Qual status HTTP voltou? Qual regra do código barrou?

**b)** O Camarote tinha 5 lugares e você já comprou 2. Compre mais 3 (esgota) e tente comprar 1. Leia a resposta: quem gerou esse JSON?

Pare a aplicação (`Ctrl+C` no primeiro terminal). Os testes automatizados rodam no **Verificar** lá embaixo: repare que o Testcontainers sobe um Postgres descartável só para eles.

## 🤔 Para pensar (é o gancho do curso)

No dia da venda do Rock in Bora, **10 mil pessoas** clicam em "comprar Camarote" no mesmo segundo.

1. Cada requisição espera o banco gravar tudo antes de responder. O que acontece com o tempo de resposta?
2. O `@Version` vai fazer o quê com milhares de compras simultâneas no mesmo setor?

Guarde suas respostas: os módulos de **SQS** (fila) e **DynamoDB** (escrita condicional) existem para resolver exatamente isso.

## ✅ Verificar

Volte para a raiz do repositório (`cd ..`):

```bash
bash scripts/verificar.sh 00.05
```

## 🧠 3 perguntas

1. Quem sobe o Postgres quando você roda a aplicação? E nos testes?
2. Por que o pedido de 7 ingressos recebeu 400 e o do setor esgotado recebeu 409?
3. Em uma frase: qual é o maior problema da compra síncrona num pico de vendas?

## 📦 Commit

```bash
git add -A && git commit -m "aula 00.05: conhecendo a BoraShow v0"
```

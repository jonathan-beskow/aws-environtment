# 02.08 · 🐉 Boss: banner ponta a ponta com a role mínima

> ⏱️ ~40 min (≈5 de leitura + ≈35 de prática) · 🎯 Deixar a app com **só** a permissão que ela usa, provar com o simulador e com a app rodando, e sobreviver a um ataque

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 02.08`. Confira a conta: `aws sts get-caller-identity --query Account --output text` tem que dar `000000000000`. Docker ligado (a app sobe o Postgres). Você vai usar **dois terminais**.

## 🎫 O ticket

> **BORA-24** · de: Rafa
>
> "Fiz a auditoria da `borashow-app`. Ela pode ler e escrever no bucket `bora-banners` **inteiro**. Se alguém achar um bug na app, escreve em `rascunhos/`, troca o banner principal do site... Quero o mínimo: **ler** o que é público e **escrever só** banner de evento. Mais nada."

> 🚨 **Alerta do monitoramento:** o **Cambista Robô** está fazendo varredura na BoraShow. Ele adora credencial com permissão sobrando. Corra.

## 📖 Base teórica: revisão em camadas

### O problema
Cada aula do módulo pôs **uma** tranca. Elas não competem entre si: cada uma segura um tipo de falha que as outras deixam passar. Isso tem nome: **defesa em profundidade**. Hoje você aperta a tranca mais fraca (a policy da role) e prova que as outras continuam de pé.

### As camadas
| Camada | A pergunta que ela responde | Onde viu |
|---|---|---|
| Identidade da app (role + STS) | "quem é você, e até quando vale o crachá?" | 01.05, 01.06 |
| Policy da role (identity-based) | "o que você pode fazer, no máximo?" | 01.07 e hoje |
| Bucket policy + Block Public Access | "o que é proibido **aqui**, mexam como quiserem na role?" | 02.05 |
| Presigned URL | "quem, **sem** credencial, lê isto, e até quando?" | 02.04 |
| Versionamento + lifecycle | "e se quem pode fizer besteira? E quanto custa lembrar?" | 02.06, 02.07 |

### O caminho de uma requisição
Quando o navegador de um fã baixa o banner pela URL temporária, o S3 faz, nesta ordem:
1. **Quem assinou, e vale?** Lê o `X-Amz-Credential` (o crachá da `borashow-app`), recalcula a assinatura e confere o prazo. Falhou → `SignatureDoesNotMatch` ou `Request has expired`.
2. **Algum Deny casou?** Bucket policy ou policy da role: `Deny` explícito em qualquer uma vence (se o Deny for da bucket policy: `explicit deny in a resource-based policy`).
3. **Algum Allow casou?** Senão, `implicitDeny` → `no identity-based policy allows`.
4. **A chave existe na versão atual?** Se o topo da pilha é um delete marker, o arquivo "não existe" para quem pede sem `versionId` (e quem não tem `s3:ListBucket` recebe 403, não 404: o S3 não confirma o que não existe).

E o Block Public Access fica **antes** de tudo isso: impede que uma policy pública chegue a existir (ou a valer), então "todo mundo" nunca vira resposta no passo 3.

### Menor privilégio na prática
- Parta do **uso real** (endpoint → ação → chave), não de "o que pode ser útil um dia".
- O `Resource` corta por **prefixo**: o formato das suas chaves decide o quão fina a policy pode ser.
- Policy gerenciada muda por **versão** (até 5): a anexação à role não muda, e o rollback é um comando.
- Prove com o simulador, lembrando que ele só vê as policies **da identidade**, a menos que você entregue a bucket policy (02.05).

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## 🔍 Fase 1: a revisão (4 min)

Abra o `infra/iam/borashow-app-s3.json` (você escreveu na 01.05).

> ✋ **Pare e pense:**
> 1. O que a role `borashow-app` pode fazer hoje? Cite 2 estragos que o Cambista Robô faria se pegasse o crachá dela.
> 2. Complete a tabela do que a app **realmente** usa:
>
> | Endpoint da app | Ação no S3 | Recurso (chave) |
> |---|---|---|
> | `PUT /eventos/{id}/banner` | ? | ? |
> | `GET /eventos/{id}/banner-url` | ? | ? |
>
> Dica para a segunda linha: lembra da 02.04? Quem assina a URL **empresta a própria permissão**.

## ⚔️ Fase 2: a policy mínima (7 min)

**1. Ponha a app para subir** enquanto você trabalha (a primeira subida leva ~1 min). No **terminal 1** (o que já tem o `ambiente.sh`, na raiz do repositório), confira a conta de novo e suba a app **como a role**:

```bash
aws sts get-caller-identity --query Account --output text
cd borashow
BORA_ROLE_ARN=arn:aws:iam::000000000000:role/borashow-app ./mvnw spring-boot:run
```

Deixe-o rodando. Daqui para a frente, tudo no **terminal 2**: abra um novo, na raiz do repositório, e rode `source scripts/ambiente.sh`.

**2.** Reescreva **você** o `infra/iam/borashow-app-s3.json`. Requisitos do Rafa:
- `s3:PutObject` **só** debaixo de `bora-banners/publico/eventos/`;
- `s3:GetObject` debaixo de `bora-banners/publico/` (o site também mostra o banner principal);
- **nada** de `s3:*`, nada de `rascunhos/`, nada de apagar.

Dois statements, um por intenção. Dica: um `"Sid"` (nome do statement, ex.: `"SobeBannerDeEvento"`) deixa a policy autoexplicativa.

**3. Aplique como nova versão** (você fez isso na 01.03):

```bash
aws iam create-policy-version --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3 \
  --policy-document file://infra/iam/borashow-app-s3.json --set-as-default
aws iam list-policy-versions --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3
```

> ✋ Se a versão nova quebrar a app às 3 da manhã, como você volta atrás em segundos, sem reescrever nada? (Dica: a versão antiga ainda está lá.) E se o `create-policy-version` der `LimitExceeded`, leia a mensagem: ela diz o que fazer.

## 🧪 Fase 3: a prova no simulador (5 min)

A policy só passa se a matriz for **exatamente** esta:

| Recurso | `s3:GetObject` | `s3:PutObject` | `s3:DeleteObject` |
|---|---|---|---|
| `publico/eventos/1/banner` | ✅ | ✅ | ❌ |
| `publico/rock-in-bora.svg` | ✅ | ❌ | ❌ |
| `rascunhos/lineup-secreto.txt` | ❌ | ❌ | ❌ |

Prepare dois atalhos e teste a primeira linha (várias ações num comando só, **um** recurso por comando):

```bash
APP=arn:aws:iam::000000000000:role/borashow-app
BB=arn:aws:s3:::bora-banners
aws iam simulate-principal-policy --policy-source-arn $APP \
  --action-names s3:GetObject s3:PutObject s3:DeleteObject \
  --resource-arns $BB/publico/eventos/1/banner \
  --query "EvaluationResults[].[EvalActionName,EvalDecision]" --output table
```

Agora repita para as outras duas linhas, trocando só o `--resource-arns`.

> ✋ Confira célula por célula. Alguma permissão "a mais"? E repare: os ❌ de `rascunhos/` aparecem como `implicitDeny`, não `explicitDeny`. É que o simulador, assim, só olha as policies **da role**. A bucket policy da 02.05 é uma **segunda** tranca, no próprio bucket. Duas trancas independentes: isso se chama **defesa em profundidade**.

## 🚀 Fase 4: ponta a ponta com a app (5 min)

A app subiu lá na Fase 2, **antes** da policy nova existir.

> ✋ Precisa reiniciar a app para ela "pegar" a versão nova da policy? Por quê? (Lembre do 💥 da 02.03.)

No terminal 2: quem é a app?

```bash
curl -s localhost:8080/infra/quem-sou-eu
```

Tem que aparecer `assumed-role/borashow-app/borashow-api`. Agora suba o banner do Rock in Bora **pela app**:

```bash
curl -s -X PUT -F "arquivo=@infra/banners/rock-in-bora.svg;type=image/svg+xml" localhost:8080/eventos/1/banner
```

Peça a URL temporária e recorte-a do JSON com o `sed` do 🟢 da 02.04 (apaga tudo até `"url":"` e tudo a partir da próxima aspa; está no `referencia/bash-de-bolso.md`):

```bash
URL=$(curl -s localhost:8080/eventos/1/banner-url | sed 's/.*"url":"//; s/".*//')
echo "$URL"
```

E baixe como um navegador baixaria (o `--cacert` faz o `curl` confiar no certificado do emulador):

```bash
curl -s --cacert "$AWS_CA_BUNDLE" "$URL"
```

> ✋ **Checkpoint:** apareceu o SVG do Rock in Bora? Sem bucket público, sem chave no `curl`, com a app rodando só com o mínimo. 🎉

## 💥 Fase 5: o apagão (4 min)

O monitoramento apita de novo: o banner principal **sumiu** do site. 😱 Reproduza o que aconteceu (como admin):

```bash
aws s3 rm s3://bora-banners/publico/rock-in-bora.svg
aws s3 ls s3://bora-banners/publico/
```

Sumiu. A Dona Cida já está ligando. **Recupere o banner** sem reenviar o arquivo: você fez isso na 02.06. (Sem colinha no boss: qual comando mostra as versões e os *delete markers* de uma chave?)

🕵️ **Post-mortem:** não foi o Cambista Robô. Com a policy nova, a app nem tem `s3:DeleteObject` (confira na matriz da Fase 3). Foi... a Dona Cida, "faxinando" o bucket **de novo**. 🧹

> ✋ O IAM decide **quem pode** apagar. Mas quem pode, às vezes, apaga sem querer. Qual defesa do módulo salvou o banner hoje, e por que menor privilégio sozinho não bastaria?

## 🏁 Checklist do chefão

- [ ] Policy mínima aplicada como **nova versão default**
- [ ] Matriz do simulador **exatamente** igual à da Fase 3
- [ ] App rodando como a role subiu o banner do evento 1
- [ ] URL temporária baixou o SVG com `curl`
- [ ] Banner principal recuperado das cinzas

## 🏆 Desafio

- 🟡 **Teste do chefão:** crie `borashow/src/test/java/br/com/borashow/BossBannerTest.java`, com `@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")`, que prova com a app de verdade: (1) sobe um SVG em `publico/eventos/1/banner` e baixa pela URL assinada (`java.net.http.HttpClient`); (2) **tentar** gravar em `publico/rock-in-bora.svg` lança `S3Exception` com status 403; (3) ler `rascunhos/lineup-secreto.txt` também dá 403. Rode com `./mvnw test -Dtest=BossBannerTest` (leva ~1 a 2 min: sobe o Spring e o Postgres).
- 🔴 **Seja o Cambista Robô de verdade:** pegue o crachá da role no terminal (o `read <<<` + a função `app` da 02.04 e da 02.05; o `user/emulator` já está na trust) e tente sobrescrever o `publico/rock-in-bora.svg` e ler o `rascunhos/lineup-secreto.txt` (use `aws s3api get-object`, que mostra a mensagem inteira, com saída em `saida-lineup.txt`). Leia as duas mensagens: qual delas cita a **bucket policy**? Depois volte para o seu terminal normal.

## 🎓 Quiz do chefão (sem consulta!)

1. Escrever a policy mínima foi fácil porque todo banner de evento mora em `publico/eventos/{id}/banner`. E se os banners se chamassem `banner-1.svg`, `banner-2.svg`, soltos na raiz do bucket? O que ficaria difícil, e o que isso ensina sobre **escolher a chave**?
2. Amanhã alguém tira o `s3:GetObject` da `borashow-app`. As URLs temporárias que a app já entregou continuam funcionando? Por quê?
3. O Rafa diz: "versionamento é ótimo, liga e esquece". O que você responde, com o que viu na 02.07?

## ✅ Verificar

Pare a app (Ctrl+C no terminal 1) e, no terminal 2 (na raiz):

```bash
bash scripts/verificar.sh 02.08
```

## 🎉 Fim do módulo 2

Você colocou arquivos na nuvem do jeito certo: privados por padrão, entregues por URL temporária, protegidos por duas trancas, com histórico de versões e faxina automática. E a app só pode o que precisa. Badge desbloqueado: 🗂️ **Guardião dos Banners**. Próximo módulo: **SQS**, porque quando o Cambista Robô fizer 50 mil pedidos num minuto, a BoraShow vai precisar de uma fila.

## 📦 Commit

```bash
git add -A && git commit -m "aula 02.08: boss do banner com a role mínima"
```

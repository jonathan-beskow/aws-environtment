# 02.08 · Notas do professor

## 📖 Leitura (antes da mão na massa)

A Base teórica do boss é uma **revisão-síntese** (~30 linhas, ~450 palavras), sem conceito novo. Ela não entrega as respostas da Fase 1 (a pegadinha do `banner-url`) nem dos ✋ da Fase 4 e da Fase 5: não adiante.

**O que o aluno precisa tirar da leitura:**
- As 5 camadas (identidade → policy da role → bucket policy/BPA → presigned URL → versionamento/lifecycle) respondem perguntas **diferentes**; nenhuma substitui as outras.
- A ordem de uma requisição: assinatura/prazo → Deny explícito em qualquer policy → Allow → a chave existe na versão atual (sem `s3:ListBucket`, chave inexistente dá 403, não 404; testado no emulador).
- Menor privilégio parte do **uso real** e corta por **prefixo**; muda por **versão** de policy; prova-se no simulador lembrando que ele só vê a identidade.

**Pergunta 1 (lacuna, 3 lacunas).** "Complete: o que a app pode fazer está na ____ (identity-based); a ____ barra `rascunhos/` mesmo que alguém alargue a role amanhã; e se alguém **com** permissão apagar sem querer, quem salva é o ____."
- Esperado: policy da role (`borashow-app-s3`); bucket policy (resource-based, Deny); versionamento.
- Erro provável: "bucket policy" na última (a Dona Cida é admin: a bucket policy nega só para a role). Pergunte: "a Dona Cida estava na lista da porta?".

**Pergunta 2 (previsão, uma parte).** "Depois da policy nova (sem nada de `rascunhos/`), você roda o simulador para a role lendo `rascunhos/lineup-secreto.txt`, **sem** `--resource-policy`. Preveja: `allowed`, `implicitDeny` ou `explicitDeny`? Por quê?"
- Esperado: **`implicitDeny`**. Sem `--resource-policy` o simulador só vê as policies da role, e nenhuma dá `Allow` ali; o `explicitDeny` da bucket policy só aparece se você entregá-la (02.05). Na requisição de verdade, o S3 junta as duas e o resultado é `explicit deny`.
- Erro provável: `explicitDeny` ("a bucket policy está aplicada"). É exatamente a armadilha do passo 8 da 02.05 e o ✋ da Fase 3: se ele acertar aqui, na Fase 3 só confirme.

## Fase 1: respostas
1. Hoje: `s3:GetObject` + `s3:PutObject` em `bora-banners/*`. Estragos: sobrescrever o `publico/rock-in-bora.svg` (pichação do site, ou trocar por um banner com link de ingresso falso), gravar lixo/arquivos enormes em qualquer prefixo (fatura), sobrescrever o `rascunhos/lineup-secreto.txt` e, sem a bucket policy da 02.05, **ler** o line-up secreto e vender o spoiler. Ele **não** consegue apagar nem listar (não há `DeleteObject`/`ListBucket`): bom ponto para elogiar a 01.05.
2. Tabela:

| Endpoint | Ação | Recurso |
|---|---|---|
| `PUT /eventos/{id}/banner` | `s3:PutObject` | `bora-banners/publico/eventos/{id}/banner` |
| `GET /eventos/{id}/banner-url` | `s3:GetObject` (de quem assina; o S3 confere na hora do download) | `bora-banners/publico/eventos/{id}/banner` |

Gerar a URL **não** chama a AWS (é só uma conta de assinatura, feita localmente). Quem precisa do `GetObject` é a identidade que **assinou**, conferida no momento em que alguém usa a URL.

## Gabarito: infra/iam/borashow-app-s3.json
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "SobeBannerDeEvento",
      "Effect": "Allow",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::bora-banners/publico/eventos/*"
    },
    {
      "Sid": "LeBannerPublico",
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::bora-banners/publico/*"
    }
  ]
}
```
Aceite `publico/eventos/*/banner` no Put (ainda mais restrito; o verificar passa). Não aceite `publico/*` no Put (o verificar barra: deixaria sobrescrever o banner principal).

## Fase 2: respostas
- **Ordem da aula:** a app sobe no começo da Fase 2 (terminal 1) com a policy **velha**, e os ~40 a 60 s do `spring-boot:run` ficam escondidos atrás da escrita da policy. O resto do boss roda no terminal 2, na raiz.
- **✋ (3 da manhã):** `aws iam set-default-policy-version --policy-arn arn:aws:iam::000000000000:policy/borashow-app-s3 --version-id v1` (ou a versão anterior que estiver na lista). Por que versão nova ajuda: a policy continua anexada à role (nada para reanexar, nenhuma janela sem permissão), fica o histórico, e o **rollback é um comando**: `aws iam set-default-policy-version --policy-arn ... --version-id v1`. Se o aluno quiser ver, deixe fazer o rollback, rodar a matriz (tudo volta a ✅ em Get/Put) e voltar para a versão nova.
- **`LimitExceeded`** ("A managed policy can have up to 5 versions"): apagar uma versão **não default** com `aws iam delete-policy-version --policy-arn ... --version-id v2` (a default não pode ser apagada: `DeleteConflict`). Testado no emulador.

## Fase 3: resultado esperado (testado)
- `publico/eventos/1/banner`: Get `allowed`, Put `allowed`, Delete `implicitDeny`.
- `publico/rock-in-bora.svg`: Get `allowed`, Put `implicitDeny`, Delete `implicitDeny`.
- `rascunhos/lineup-secreto.txt`: tudo `implicitDeny` (sem `--resource-policy`, o simulador ignora a bucket policy; para ver o `explicitDeny` da 02.05 seria preciso passar a bucket policy em `--resource-policy`).
- ⚠️ Um recurso por comando (com vários `--resource-arns`, o emulador devolve um recurso-template e tudo `implicitDeny`). Várias ações num comando funcionam.
- ⚠️ **Não** proponha laço `for x in "a b" ...; set -- $x` para gerar a matriz: no zsh do Mac, `$x` sem aspas **não** é quebrado em palavras e o simulador recebe lixo (tudo `implicitDeny`). Três comandos explícitos são mais didáticos.

## Fase 4: respostas
- **✋ (reiniciar?):** não. A app guarda só o **crachá** (credenciais temporárias da role); a permissão é conferida pelo IAM **a cada requisição**, então a versão nova vale na hora. Foi o 💥 da 02.03: tirou a policy com a app de pé, e o upload seguinte já tomou AccessDenied. (O crachá vence em ~1 h e o SDK renova sozinho; isso não muda a resposta.)
- Saída do upload: `{"chave":"publico/eventos/1/banner"}` (201). O `;type=image/svg+xml` segue a regra da 02.02/02.03 ("tipo importante a gente diz"); sem ele o `curl` até detectaria pelo `.svg`, mas o boss não ensina o contrário do módulo.
- A URL é path-style: `https://127.0.0.1:9297/bora-banners/publico/eventos/1/banner?X-Amz-...&X-Amz-Credential=EMULATOR...&X-Amz-Security-Token=...`. O `X-Amz-Security-Token` aparece porque quem assinou foi uma **credencial temporária** (a role).
- **Checkpoint:** só "apareceu?". A pergunta "de quem é a permissão" já foi a P1 da 02.04 e volta no quiz 2; se o aluno comentar, é a **role `borashow-app`** (quem assinou).
- Recorte da URL: o mesmo `sed 's/.*"url":"//; s/".*//'` da 02.04, que não depende da ordem dos campos do JSON. Se o `echo "$URL"` mostrar o JSON inteiro ou vazio: o campo da app do aluno não se chama `url` (mostre o JSON cru com `curl -s localhost:8080/eventos/1/banner-url` e ajuste o nome no `sed`).

## Fase 5: gabarito
```bash
aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg
MARCADOR=$(aws s3api list-object-versions --bucket bora-banners --prefix publico/rock-in-bora.svg \
  --query "DeleteMarkers[?IsLatest].VersionId" --output text)
aws s3api delete-object --bucket bora-banners --key publico/rock-in-bora.svg --version-id $MARCADOR
aws s3 ls s3://bora-banners/publico/
```
Alternativa também correta: `copy-object` da versão antiga por cima (`--copy-source "bora-banners/publico/rock-in-bora.svg?versionId=..."`), que deixa o marker no histórico. O verificar só confere que o banner voltou.
- **Post-mortem:** fecha a gag da 02.06 ("Tá bom, fui eu"). O Cambista fica **derrotado** pela policy (a app não tem `s3:DeleteObject`, nem a antiga tinha), e o estrago veio de quem **tem** permissão.
- **✋:** **versionamento**. O IAM limita **quem pode**; o versionamento protege contra o erro de quem pode (e contra uma credencial legítima roubada). São defesas complementares: menor privilégio diminui quem pode errar, versionamento deixa desfazer o erro. Se o aluno disser "bucket policy", pergunte: "a Dona Cida (admin) estava barrada por ela?".

## Escada de dicas
**Fase 1 (linha `banner-url`, a pegadinha do módulo):**
1. "Quando a app gera a URL, ela faz alguma chamada de rede ao S3?"
2. "Então quem chama o S3, e quando? Com a permissão de quem?"
3. "Lembra da 02.04, passo 2: a role assinou o `index.html` do `bora-site`, e o download deu AccessDenied com o nome **dela**."
4. `s3:GetObject` em `publico/eventos/{id}/banner`, conferido na hora do download, com a permissão de quem assinou.

Erro típico: o aluno responde "nenhuma ação" e escreve a policy só com `PutObject`. A Fase 3 e o upload funcionam, mas a URL dá 403 na Fase 4. Ótimo momento para deixar acontecer e ler o erro junto (o `User` do XML é a role).

**Fase 2 (Resource):**
1. "Qual parte da chave é igual em todos os banners de evento? E em tudo que é público?"
2. "Lembre do ARN de objeto: `arn:aws:s3:::<bucket>/<chave>`. O `*` vale para o resto da chave."
3. `arn:aws:s3:::bora-banners/publico/eventos/*` para o Put e `arn:aws:s3:::bora-banners/publico/*` para o Get.
4. Esqueleto: dois statements `{ "Sid": "...", "Effect": "Allow", "Action": "s3:____", "Resource": "arn:aws:s3:::bora-banners/____" }`.

**Fase 4 (o `curl "$URL"` não baixou):** 1. "O `echo "$URL"` começa com `https://127.0.0.1:9297/`?" 2. "A app estava de pé? O `quem-sou-eu` respondeu?" 3. "Leia o `Code` e o `User` do XML de erro."

**Fase 5:** 1. "Por que o `ls` não mostra o arquivo, se o versionamento guarda tudo?" 2. "O que o `rm` criou por cima?" 3. `list-object-versions` com `--prefix`. 4. "Apagar o marcador (com `--version-id`) faz a versão de baixo voltar a ser a atual."

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `LimitExceeded` no `create-policy-version` | já existem 5 versões (01.03, experimentos) | `delete-policy-version` de uma não default |
| `MalformedPolicyDocument` | vírgula entre statements, ou `Resource` sem `arn:aws:s3:::` | conferir o JSON |
| Matriz com Put ✅ em `rock-in-bora.svg` | Put em `publico/*` | restringir a `publico/eventos/*` |
| Matriz com Get ❌ em `rock-in-bora.svg` | Get em `publico/eventos/*` | o Get é `publico/*` (requisito do Rafa) |
| Tudo `implicitDeny`, até o que devia passar | vários `--resource-arns` num comando, ou esqueceu `--set-as-default` | um recurso por comando; `list-policy-versions` mostra a default |
| `quem-sou-eu` mostra `user/emulator` | subiu sem `BORA_ROLE_ARN` (ou no PowerShell) | `BORA_ROLE_ARN=... ./mvnw spring-boot:run` no Git Bash/Terminal |
| Upload devolve 500 e o log mostra `AccessDenied ... s3:PutObject` | Put não cobre `publico/eventos/1/banner` | rever o `Resource` |
| `curl: (60) SSL certificate problem` | terminal 2 sem `source scripts/ambiente.sh` (`$AWS_CA_BUNDLE` vazio) | rodar o `ambiente.sh` |
| `curl` devolve XML `SignatureDoesNotMatch`/`AccessDenied` | URL cortada (copiou à mão) ou policy sem Get em `publico/` | usar a variável `$URL` entre aspas |
| `curl: (26) Failed to open/read local data` | rodou o upload de dentro de `borashow/` | o terminal 2 fica na raiz |
| `curl: (7) Failed to connect to localhost port 8080` | a app ainda está subindo, ou caiu (Docker desligado, terminal 1 sem `ambiente.sh`) | olhar o terminal 1: esperar o `Started BorashowApplication` ou ler o erro |

## Desafios
- **🟡 BossBannerTest** (testado no emulador com a policy mínima: 3 verdes. Com a policy antiga `bora-banners/*`, o `naoSobrescreveOBannerPrincipal` quebra (nenhuma exceção: o Put passou), mas o `naoLeORascunho` **continua verde** por causa da bucket policy da 02.05: defesa em profundidade na prática, ótimo para comentar). Usa só os beans `S3Client` e `S3Presigner` e a propriedade do bucket, então não depende dos nomes dos métodos do `BannerService` de cada aluno:

```java
package br.com.borashow;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.S3Exception;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;

import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.catchThrowableOfType;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "bora.aws.role-arn=arn:aws:iam::000000000000:role/borashow-app")
class BossBannerTest {

    @Autowired S3Client s3;
    @Autowired S3Presigner presigner;
    @Value("${bora.s3.bucket-banners}") String bucket;

    @Test
    void sobeEBaixaPelaUrlTemporaria() throws Exception {
        var svg = "<svg xmlns=\"http://www.w3.org/2000/svg\"><text y=\"20\">Boss!</text></svg>";
        s3.putObject(r -> r.bucket(bucket).key("publico/eventos/1/banner").contentType("image/svg+xml"),
                RequestBody.fromString(svg));

        var url = presigner.presignGetObject(r -> r.signatureDuration(Duration.ofMinutes(1))
                .getObjectRequest(g -> g.bucket(bucket).key("publico/eventos/1/banner"))).url();

        try (var http = HttpClient.newHttpClient()) {
            var resposta = http.send(HttpRequest.newBuilder(url.toURI()).build(), HttpResponse.BodyHandlers.ofString());
            assertThat(resposta.statusCode()).isEqualTo(200);
            assertThat(resposta.body()).isEqualTo(svg);
        }
    }

    @Test
    void naoSobrescreveOBannerPrincipal() {
        var erro = catchThrowableOfType(S3Exception.class, () -> s3.putObject(
                r -> r.bucket(bucket).key("publico/rock-in-bora.svg"), RequestBody.fromString("Cambista Robô esteve aqui")));
        assertThat(erro.statusCode()).isEqualTo(403);
    }

    @Test
    void naoLeORascunho() {
        var erro = catchThrowableOfType(S3Exception.class,
                () -> s3.getObjectAsBytes(r -> r.bucket(bucket).key("rascunhos/lineup-secreto.txt")));
        assertThat(erro.statusCode()).isEqualTo(403);
    }
}
```
Pontos de ensino: `url.toURI()` (o `URI.create(url.toString())` também serve: só faz o parse e preserva os escapes; quem re-codificaria o `%2F` da assinatura é o `RestClient`/`RestTemplate` recebendo a URL como **String** de template); o `HttpClient` confia no emulador porque o perfil `emulador` passa o truststore para a JVM dos testes; o teste sobrescreve o `publico/eventos/1/banner` (com versionamento, vira só mais uma versão). Variante mais "ponta a ponta": MockMvc (`org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc` no Boot 4) chamando `PUT /eventos/1/banner` com `MockMultipartFile("arquivo", ...)`.
- **🔴** (testado):
```bash
read -r ROLE_ID ROLE_SECRET ROLE_TOKEN <<< "$(aws sts assume-role \
  --role-arn arn:aws:iam::000000000000:role/borashow-app --role-session-name cambista \
  --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)"
app() { AWS_ACCESS_KEY_ID=$ROLE_ID AWS_SECRET_ACCESS_KEY=$ROLE_SECRET AWS_SESSION_TOKEN=$ROLE_TOKEN "$@"; }
app aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/rock-in-bora.svg
app aws s3api get-object --bucket bora-banners --key rascunhos/lineup-secreto.txt saida-lineup.txt
```
O Put: `AccessDenied ... assumed-role/borashow-app/cambista is not authorized to perform: s3:PutObject ... because no identity-based policy allows the s3:PutObject action`. O Get do rascunho: com a bucket policy da 02.05, `... with an explicit deny in a resource-based policy` (é a que cita a bucket policy: o Deny explícito é avaliado e vence). Não cria arquivo (falha antes); e, se criasse, o `.gitignore` cobre `saida*`. As variáveis só valem naquele terminal; "voltar ao normal" = usar comandos sem `app` (ou fechar o terminal).

## Quiz: respostas
1. Sem prefixo comum, não dá para dar `PutObject` "só nos banners de evento": o `Resource` funciona por prefixo/curinga, e `bora-banners/banner-*` pegaria também qualquer outro arquivo com esse começo (e misturaria com o que mais morar na raiz). Também ficaria difícil listar por evento (02.02), aplicar bucket policy (02.05) ou lifecycle (02.07) por "pasta". Lição: a **chave** do S3 é o seu "esquema": ela decide busca, permissão e custo. Escolha pensando em quem vai precisar acessar o quê.
2. **Não.** A URL carrega só a assinatura; a permissão de quem assinou é conferida **a cada uso**. Sem o `GetObject` da role, a URL passa a dar 403 (e, assinada com credencial temporária, ela também morre quando o crachá expira, mesmo antes dos 10 min).
3. Cada versão paga armazenamento, então "liga e esquece" vira fatura crescente; resposta: versionamento **+ lifecycle** (`NoncurrentVersionExpiration`), como na 02.07. Bônus: delete marker órfão e `AbortIncompleteMultipartUpload`.

## Fechamento do módulo
Badge 🗂️ "Guardião dos Banners". Atualize o PROGRESSO.md com o M02 concluído. Perguntas para a **pilha de revisão**: "Por que o bucket não precisa ser público para o banner aparecer?", "Qual a diferença entre `implicitDeny` e `explicitDeny`?", "Por que Glacier não serve para o banner do show de amanhã?".

## Notas técnicas
- Tempo: ~40 min no total (≈5 de leitura + 2 perguntas de leitura + as fases). As fases somam ~32 min (Fase 1: 4, Fase 2 com a app subindo: 7, Fase 3: 5, Fase 4: 5, Fase 5: 4, mais ticket, quiz, verificar e fechamento). Cortes feitos: app sobe na Fase 2 (espera escondida), 🐚 do `VAR=valor` removido (4ª repetição), ✋ "de quem é a permissão" removido (P1 da 02.04 e quiz 2).
- Opcional, se sobrar tempo (defesa em profundidade + rollback): volte a default para a v1 (`set-default-policy-version`), rode a linha do `rascunhos/` **com** `--resource-policy file://infra/s3/bora-banners-policy.json`, veja o `explicitDeny`, e volte para a versão nova.
- Verificar: o "banner principal recuperado" passa mesmo se o aluno não fizer a Fase 5 (o banner vem da 02.06). Não há como distinguir: apagar o marcador remove o marcador do histórico. Confie no checkpoint.
- Verificar: confere arquivo (sem `s3:*`, com `publico/eventos/`), que a default **não** é a `v1` e não tem `s3:*`, a matriz pelo simulador (um recurso por chamada), a policy ainda anexada à role, o banner do evento 1 (`image/svg+xml`), o banner principal visível e o versionamento ligado. O upload **pela app** não é distinguível de um upload pelo CLI no S3; confie no checkpoint.
- Gabarito: só troca a versão se a matriz não estiver certa; se já houver 5 versões, apaga a não default mais antiga antes. Testado com 5 versões.

# Progresso

**Nível:** 🐣 Estagiário · **XP:** 950 / 1.500

## 📍 Estado atual
_(o Professor Claude atualiza este bloco no fim de TODA sessão, mesmo no meio de uma aula, antes do commit)_

- **Aula atual:** 01.01, Usuários e grupos (início do módulo IAM)
- **Status:** não iniciada
- **Onde parou:** -
- **Pendências do verificar:** -
- **Perguntas de leitura:** não feitas
- **Perguntas finais:** não feitas
- **Última sessão:** 2026-12-29 (máquina: Windows), 00.07 concluída
- ✅ O bloqueio do `commons-codec` no Mac (JFrog da empresa) foi resolvido na 00.05: `<commons-codec.version>1.23.0</commons-codec.version>` nas `<properties>` do `pom.xml`. Se o Windows reclamar de algo parecido, é a mesma família de erro.

> Status possíveis: `não iniciada` · `em andamento` · `concluída`. Uma aula só fica `concluída` quando o `verificar.sh` dá tudo ✅ **e** as 3 perguntas foram feitas. Aí a "Aula atual" passa para a próxima, com status `não iniciada`.

## Módulos
- [x] M00: Boas-vindas e laboratório (7/7)
- [ ] M01: IAM (0/7)

## Aulas
| Aula | Data | Máquina | Verificar | Perguntas | Dicas | Desafio | XP |
|---|---|---|---|---|---|---|---|
| 00.01 | 2026-12-19 | Windows | ✅ 2/2 | 3 parciais (P2 refeita) | 0 | - | 125 |
| 00.02 | 2026-12-19 | Windows | ✅ 4/4 | 3 ✅ (P1 após dica) | 0 | 🟢🟡 | 175 |
| 00.03 | 2026-12-19 | Windows | ✅ 3/3 | P1/P2 parciais, P3 com dica | 3 | 🟢🟡🔴 | 250 |
| 00.04 | 2026-12-21 | Mac | ✅ 3/3 | P1 ✅, P2 ❌, P3 ✅ | 4 | 🟢 (🟡 escrito pelo professor a pedido) | 100 |
| 00.05 | 2026-12-27 | Mac | ✅ 2/2 | P1 parcial, P2 parcial, P3 ✅ | 3 | - | 100 |
| 00.06 | 2026-12-28 | Mac | ✅ 5/5 | P1 parcial, P2 parcial, P3 ❌→✅ (após previsão) | 1 | - | 100 |
| 00.07 | 2026-12-29 | Windows | ✅ 5/5 | P1 parcial, P2 ✅, P3 (a) corrigida/(b) após dica | ~3 | - | 100 |

## Pilha de revisão
_(perguntas que você errou voltam aqui e aparecem nos aquecimentos)_

- (00.01) Console, CLI e SDK: o que têm em comum? → os três são clientes da **mesma API HTTP** da AWS, com requisições assinadas (SigV4).
- (00.01) Região vs. AZ: lembrar o *porquê* (região = geografia/latência/lei; AZ = isolamento de falha, energia e rede independentes).
- (00.02) Por que `!!!` dentro de aspas duplas no bash estraga o valor? → *history expansion*: `!!` vira o comando anterior; texto literal vai em aspas simples.
- (00.03) O que o `[]` faz em `Parameters[].Name`? → passa por **cada item** e aplica o que vem depois (= `stream().map`).
- (00.03) Escreva de cabeça um `--query` que pega o `Arn` do `get-caller-identity` (→ `--query Arn --output text`).
- (00.04) Para que serve o `--debug`? → mostra a requisição/resposta **HTTP** completa (endpoint, operação no body, header `Authorization` com a assinatura, status). Serve para investigar o que de fato foi para a rede; não é para achar erro de digitação.
- (00.04) Como se chama a assinatura `AWS4-HMAC-SHA256`? → **SigV4** (Signature Version 4). Precisou de 3 dicas.
- (00.04) `ParameterNotFound` é um HTTP 404? → não, é **400**; na AWS quem diz o que houve é o **código do erro** (no Java, o tipo da exception), não o status. (Aquecimento da 00.06: acertou o 400 e o `catch (ParameterNotFoundException)`, mas o porquê veio errado ("acertou o caminho mas está inválido"). Frase-chave: *na AWS, quem manda é o código do erro, não o status*.)
- (00.05) Quem roda o `@Min/@Max` do record? → o **`@Valid`** (dispara a Bean Validation). O `@RequestBody` só desserializa o JSON. Errou 2x antes do conceito.
- (00.05) Quem sobe o Postgres? → app: `spring-boot-docker-compose` lê o `compose.yaml`; **testes: Testcontainers**. Pulou a parte dos testes.
- (00.05) 400 vs 409: 400 = requisição **inválida** (o cliente errou); 409 = requisição válida que **conflita com o estado atual** (esgotado / lock otimista).
- (00.05) Por que uma property no `pom.xml` troca a versão do `commons-codec`? → o parent do Spring Boot (BOM `spring-boot-dependencies`) gerencia versões por properties; sobrescrever no seu pom vence.
- (00.05) A 11ª compra com pool de 10 conexões → **espera na fila da Hikari**; passou de 30 s, timeout. Pool reaproveita conexão, não abre/fecha.
- (00.06) De onde o `StsClient.create()` tira as credenciais? → **cadeia padrão**; aqui, `AWS_SHARED_CREDENTIALS_FILE` → `~/.aws/emulator/9297/emulator_credentials`. Respondeu só "uma chave que o ambiente preparou".
- (00.06) Por que endpoint/credenciais fora do código? → o **mesmo artefato** roda em qualquer ambiente sem recompilar e não vaza infra/segredo. Respondeu só "mudo o assert".
- (00.06) `PKIX path building failed` × credencial inválida → PKIX = Java **não confia no certificado** (falha no handshake HTTPS, nem chega na AWS); chave errada = HTTPS ok, a **AWS responde** erro de identidade. Confundiu "chave" com "certificado".
- (00.06) Sem `AWS_ENDPOINT_URL`, o SDK quebra? → não: cai no **endpoint oficial da AWS** (achou que "nada" aconteceria).
- (00.07) **Cadeia de credenciais** (6 elos, "o 1º que responde ganha"): relatou achar difícil, pediu para reforçar aos poucos. Na máquina ganha o **elo 4** (arquivo, `AWS_SHARED_CREDENTIALS_FILE`); no **ECS**, elo 5 (task role). Pegadinha-chave: um `AWS_ACCESS_KEY_ID` esquecido é o **elo 2** e **vence a role** (elo 2 > elo 5) → conta/permissões erradas; é o que o `/infra/quem-sou-eu` denuncia. (Volta de verdade em 01.05/01.06, roles = elos 5 e 6.)
- (00.07) Por que o cliente do SDK é **bean** (uma vez), não `create()` por requisição? → **caro de criar + thread-safe**; tem **pool HTTP** e paga **handshake TLS** na 1ª chamada (ponte: `HikariDataSource`, 00.05). Deu só o motivo "memoriza a credencial"; faltou o pool/TLS. Relatou achar complexo.

## Badges
_(ainda nenhuma)_

## Notas do professor
_(o Professor Claude anota aqui como você aprende melhor: ritmo, onde trava, o que funciona)_

- 2026-12-19: pediu explicitamente correção sem "passar a mão na cabeça". Feedback direto funciona. Lê erros bem (interpretou o NoCredentials sozinho). Tende a responder pela estrutura e esquecer o *porquê*: cobrar a motivação dos conceitos. Pula palpites; insistir de leve.
- 2026-12-19 (00.02): rápido e autônomo, adianta passos e desafios sozinho; deixa perguntas de checagem para trás (precisou ser lembrado 3x da do ARN). Caiu no `!!` do bash duas vezes. 🔴 (SecureString) ficou opcional, não feito.
- 2026-12-19 (00.03): sessão longa (3 aulas, passou dos 30 min planejados). Faz os comandos rápido, mas responde o "o quê" e esquece o "porquê" — cobrar a motivação. Com JMESPath precisou de esqueleto com lacunas (degrau 4); ainda não generaliza sozinho (não ligou `--query Account` → `--query Arn`). Revisar JMESPath no aquecimento da 00.04.
- 2026-12-21 (00.04, 1ª sessão no Mac): setup do Mac feito (AWS CLI via brew, imagem do emulador construída; este Mac **não** tem `~/.aws/`). Previsões rápidas e certas (classifica 🖥️/☁️ bem, ligou `--overwrite` à 00.02 sozinho). Continua respondendo em fragmentos e pulando itens de perguntas com várias partes: cobrar item por item. Pediu para o professor escrever a colinha (`meus-erros.md`): escrito a pedido, com o 🟡 sem XP. Na próxima, pedir que ele complete a colinha com as próprias palavras. Recusou rodar o comando "sem credenciais" no Mac de trabalho, por cautela: ótimo instinto, elogiado.
- ✅ Manutenção do curso feita em 2026-12-21 (achado na 00.04): (a) o `aula.md` da 00.04 manda abrir terminal sem `ambiente.sh`, o que contraria a regra do CLAUDE.md; trocar pela versão segura `AWS_SHARED_CREDENTIALS_FILE= aws sts get-caller-identity`. (b) O AWS CLI 2.44 mostra erros locais como `An error occurred (ParamValidation)`, com parênteses; a resposta da P1 no `professor.md` ("nenhum código entre parênteses") ficou desatualizada: a pista certa é ter ou não `when calling the X operation`.
- 2026-12-27 (00.05, Mac): rodou a app e os testes pelo IntelliJ em vez do `./mvnw`; o verificar pegou a diferença (commons-codec bloqueado pelo JFrog só no Maven do terminal) e ele corrigiu o `pom.xml` sozinho, sem pedir dica. Mas não explicou o porquê, e a explicação veio vaga ("variáveis de ambiente"). Ignorou o aquecimento 3x e pulou partes de perguntas compostas (P1: "nos testes"). Responde o "o quê"; o "porquê" só sai com perguntas de previsão ("o que acontece com a 11ª requisição?"). Isso funcionou melhor que pedir "explique". Errou o papel do `@Valid` 2x: Spring "mágico" é um ponto cego, então vale ponte explícita nas aulas de SDK/beans (00.06/00.07).
- 2026-12-29 (00.07, Windows): 1ª aula com Base teórica lida de verdade — relatou achá-la "meio difícil" mas seguiu. Perguntas de leitura: errou a P1 (disse "quebra no boot", confundiu com a conexão do banco), destravou com a pergunta de previsão "ninguém chamou ainda → procurou credencial?"; **acertou as 3 lacunas da P2** (eu/servidor/certificado) — o ponto cego da 00.06 (credencial × certificado) **fixou**. Mão na massa: esqueceu o `@RequestMapping("/infra")` (corrigiu após pista) e pôs o teste no pacote `infra` → IDE importou o `TestcontainersConfiguration` errado de biblioteca (o do projeto é package-private); foi o momento de ensino planejado, corrigiu com dica. Usou outro Claude para responder o checkpoint dos elos ("elo 4") sem entender — reexpliquei, ainda não encaixou; **ele pediu para reforçar a cadeia aos poucos no dia a dia** em vez de forçar agora. Padrão mantido: dá o "o quê", o "porquê" sai com previsão/lacuna. Conceitos de infra abstrata (cadeia de credenciais, pool/TLS do bean) continuam pesados — tratar como revisão espaçada, não bloquear a aula. Pediu ajuda para instalar as extensões de Java no VS Code (editor atual não preparado) — combinado fazer após fechar a aula.
- 2026-12-28 (00.06, Mac): aula fechada em ~20 min, sem pedir dica. Respondeu o aquecimento desta vez (com o porquê errado). Fez os passos 1 e 2 sozinho e certo. Padrão confirmado: respostas curtas e genéricas ("o ambiente preparou", "carrega as credenciais"); completar frase com lacuna e pergunta de previsão funcionaram bem (destravaram o "de onde" e o PKIX × credencial). Errou a previsão do `-P '!emulador'` (achou que o perfil carregava as variáveis). Na 00.07 (beans), lembrar: rodar pelo terminal, não pelo IntelliJ (o IntelliJ não tem as variáveis do `ambiente.sh` e o SDK iria para a AWS real).

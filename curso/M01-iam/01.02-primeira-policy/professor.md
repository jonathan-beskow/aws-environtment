# 01.02 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Uma policy é um documento com statements; cada statement casa (ou não) com o pedido por `Action` **e** `Resource` (e `Condition`, quando houver). `Effect` diz o que fazer quando casa.
- A policy é um objeto com ARN próprio; `attach` é um **vínculo**, não uma cópia. Na requisição, a AWS junta as policies do usuário **e** dos grupos dele.
- Tipos: identity-based (hoje) × resource-based (S3); AWS managed × customer managed × inline. O simulador avalia sem executar.

**Pergunta 1 (previsão):** "A policy está attached ao grupo `produtores`. Amanhã você muda o conteúdo dela (o "como" é a 01.03). O que acontece com a Dona Cida: precisa fazer attach de novo, ou a mudança já vale para ela?"
- Esperado: a mudança já vale. O attach é um vínculo com a policy, não uma cópia do JSON, e a AWS junta as policies dos grupos **a cada requisição**.
- Erro provável: pensar no attach como cópia ("o grupo ficou com a versão antiga"). Ponte: é uma FK numa tabela de junção, não um `clone()`.

**Pergunta 2 (lacuna):** "Complete: o simulador responde `allowed` quando algum statement com Effect ____ casa com a ____ **e** com o ____."
- Esperado: `Allow`; ação (`Action`); recurso (`Resource`, o ARN).
- Erro provável: esquecer o recurso ("basta a ação bater"). Cobre o "e": ação **e** recurso, as duas.

## Respostas
- **Checkpoint 3:** sim, porque ela está no grupo `produtores` e herda as policies do grupo (a AWS junta as do usuário com as dos grupos a cada requisição).
- **Passo 4:** GetObject → `allowed`; PutObject → `implicitDeny` = ninguém permitiu, então é negado por padrão.
- **🟢:** `implicitDeny`: o `Resource` só cobre `bora-banners/*`.
- **🟡:** `--action-names s3:GetObject s3:DeleteObject` → allowed / implicitDeny.
- **P1 (reformulada):** objeto `publico/banner.png` → `allowed`. O bucket `arn:aws:s3:::bora-banners` → `implicitDeny`: `bora-banners/*` só casa com ARNs que têm `/` e uma chave depois, ou seja, **objetos**; o bucket em si é outro recurso. Gancho direto para o `ListBucket` da 01.03. Se ele só disser "allowed e denied", cobre o porquê.
- **P2:** implicit = ausência de Allow (padrão); explicit Deny = proibição escrita, que vence qualquer Allow.
- **P3:** versionamento (git), revisão em PR, reprodutível, e evita problemas de aspas no terminal (Windows/Mac). É o primeiro passo para infraestrutura como código.

## Escada de dicas
- `MalformedPolicyDocument`: "o JSON é válido? vírgula sobrando? aspas retas?" Dica: colar num validador ou `python -m json.tool infra/iam/produtores-leitura.json`.
- `MalformedPolicyDocument` com JSON aparentemente perfeito: o arquivo foi salvo como "UTF-8 com BOM" (Bloco de Notas antigo, alguns editores no Windows). Salvar como **UTF-8 sem BOM**.
- `Unable to load paramfile file://...`: o terminal não está na raiz do repositório, ou o nome do arquivo está diferente.
- `EntityAlreadyExists` ao recriar a policy: já existe; para mudar o conteúdo usa-se *versão* (aula 01.03).

## Notas
- O bucket ainda nem existe! O IAM não se importa: a policy fala de ARNs. Ótimo ponto de conversa.
- `CIDA=...` é variável só do terminal atual.

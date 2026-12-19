# 01.02 · Notas do professor

## Respostas
- **Checkpoint 3:** sim, porque ela está no grupo `produtores` e herda as policies do grupo.
- **Passo 4:** GetObject → `allowed`; PutObject → `implicitDeny` = ninguém permitiu, então é negado por padrão.
- **🟢:** `implicitDeny`: o `Resource` só cobre `bora-banners/*`.
- **🟡:** `--action-names s3:GetObject s3:DeleteObject` → allowed / implicitDeny.
- **P1:** qualquer objeto (chave) dentro do bucket `bora-banners`.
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

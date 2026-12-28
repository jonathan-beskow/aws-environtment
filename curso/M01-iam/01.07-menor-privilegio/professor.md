# 01.07 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Menor privilégio = só as ações e só os recursos que o trabalho exige; `*` em `Action` ou `Resource` inclui o que você não conhece e o que ainda vai existir.
- **Escalonamento de privilégio:** permissões sobre o próprio IAM (`iam:*`, `CreatePolicyVersion`, `PassRole`, `CreateAccessKey`...) deixam a identidade se dar mais permissão. Uma ação "pequena" pode valer admin.
- Revisão tem método (tarefas → statements → actions → resources → simulador), e a prova exige os casos **negativos**: só testar o que deve passar não distingue a policy certa de uma de admin.

**Pergunta 1 (previsão):** "Uma policy dá à pessoa estagiária **só** `iam:CreatePolicyVersion` em `*`, e ela já tem uma policy gerenciada anexada. Qual o pior que ela consegue fazer?"
- Esperado: criar uma **nova versão** da policy que ela já tem, com `"Action": "*"`, `"Resource": "*"`, marcada como padrão (`--set-as-default`, visto na 01.03 e 01.04). Na requisição seguinte ela é admin.
- Erro provável: "nada, ela só cria versão" (não ligou com a 01.03: a versão padrão é a que vale). Degrau: "qual versão da policy a AWS avalia?".
- ⚠️ **Não demonstre escalonamento ao vivo** (nem este nem a linha `sts:AssumeRole` da tabela). Fica no raciocínio. Em particular, no emulador uma trust com `:root` deixa assumir **mesmo sem** `sts:AssumeRole` na policy de quem chama (CLAUDE.md §6): o resultado não bateria com a AWS real, onde as duas pontas são exigidas.

**Pergunta 2 (lacuna):** "Complete: para provar uma policy no simulador, testo o que ____ passar **e** o que ____ passar. Se eu testar só o primeiro grupo, uma policy ____ também seria aprovada."
- Esperado: **deve** / **não pode** / **de admin** (`*` em tudo, como a do fornecedor).
- Erro provável: completar as duas primeiras e travar na terceira. Pergunte: "a `estagiario-ruim.json` passaria nos dois `allowed` da tabela da Fase 3?".


## Fase 1: respostas
1. Tudo (`Action: *` em `Resource: *`): é administrador.
2. Apagar buckets/tabelas, criar usuários admin para si, ler segredos, subir máquinas caras (conta da AWS real explode), apagar logs para esconder rastros.
3. O Cambista Robô vira dono da conta da BoraShow. 😱

## Gabarito: estagiario.json
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["ssm:GetParameter", "ssm:GetParameters"],
      "Resource": "arn:aws:ssm:us-east-1:000000000000:parameter/borashow/*"
    }
  ]
}
```
Comandos:
```bash
aws iam create-policy --policy-name estagiario-ssm-leitura --policy-document file://infra/iam/estagiario.json
aws iam attach-user-policy --user-name estagiario --policy-arn arn:aws:iam::000000000000:policy/estagiario-ssm-leitura
```

## Escada de dicas (Resource)
1. "Qual a parte do ARN que muda entre `/borashow/cidade` e `/borashow/setores/pista`?" 2. "Como a policy de S3 dizia 'todos os arquivos do bucket'?" 3. `parameter/borashow/*`.
- Pegadinha comum: `parameter//borashow/*` (barra dupla). O nome começa com `/`, mas no ARN fica `parameter/borashow/...`. É um ARN bem formado: salva sem erro e nunca casa (tudo `implicitDeny`).
- Já um `Resource` **sem formato de ARN** (ex.: só `parameter/borashow/*`) é recusado na criação: `MalformedPolicyDocument: Resource parameter/borashow/* must be in ARN format or "*"` (testado no emulador).
- Evitamos `GetParametersByPath` de propósito: o recurso dele é o caminho (`parameter/borashow`), sem `/*`. Se o aluno quiser, é um bom 🔴 extra.

## Desafio 🟡
Grupo = gestão em escala e auditoria; quando chegar outra pessoa estagiária, é só pôr no grupo. O verificar aceita a policy no usuário **ou** no grupo `estagiarios` (ele testa pelo simulador).

## Quiz: respostas
1. Usuário = identidade de longo prazo (pessoa/sistema); grupo = coleção de usuários para dar permissão em lote; role = identidade sem senha, assumida temporariamente; policy = documento JSON de permissões.
2. Não: Deny explícito vence.
3. Com a policy certa: ler a configuração pública de `/borashow/*` (chato, mas contido; segredos de verdade nem ficariam ali como String). Com a do fornecedor: a conta inteira.

Perguntas extras para a **pilha de revisão** (use no aquecimento das próximas aulas): "Por que `ListBucket` e `GetObject` usam ARNs diferentes?", "O que a trust policy controla?", "Por que a aplicação em produção não usa access key fixa?".

## Fase 3
Em `/borashow/cidade`: `GetParameter` e `GetParameters` `allowed`, `Put`/`Delete` `implicitDeny`. Em `/financeiro/...`: tudo `implicitDeny`. `iam:CreateUser`: `implicitDeny`.
- ⚠️ Divergência do emulador: com **vários** `--resource-arns` num comando só, ele devolve um recurso-template (`${Region}...`) e tudo `implicitDeny`. Na AWS real funciona (combina todos). Por isso a aula usa um recurso por comando.

## Fechamento do módulo
Badge 🛡️ "Porteiro da BoraShow". Mencione que nas empresas as pessoas entram pelo **IAM Identity Center (SSO)**, e usuários IAM com chave ficam para casos específicos (e cada vez mais raros). Atualize o PROGRESSO.md com o módulo concluído.

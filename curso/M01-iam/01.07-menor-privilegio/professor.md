# 01.07 · Notas do professor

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
- Pegadinha comum: `parameter//borashow/*` (barra dupla). O nome começa com `/`, mas no ARN fica `parameter/borashow/...`.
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

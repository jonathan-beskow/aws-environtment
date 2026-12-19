# 01.03 · Notas do professor

## Respostas
- **Checkpoint do passo 2:** `arn:aws:iam::000000000000:user/dona-cida`. Se der `user/emulator`, PARE: com variável vazia o CLI cai no arquivo do emulador (admin) e o "hackeado" do passo 3 sobrescreveria o banner de verdade.
- **Passo 3:**
  1. download → funciona (imprime o texto);
  2. `s3 ls` → AccessDenied em `s3:ListAllMyBuckets`;
  3. upload → AccessDenied `s3:PutObject`;
  4. `ls` na pasta → AccessDenied `s3:ListBucket` em `arn:aws:s3:::bora-banners`.
- **Checkpoint do passo 3:** `s3:ListBucket`; a policy só tinha `GetObject` em `bora-banners/*`, e listar é ação sobre o bucket.
- **🟡:** `aws iam list-policy-versions --policy-arn ...`: v1 e v2, padrão `v2` (`IsDefaultVersion: true`).
- **🔴:** sim e sim! Ela lista e lê `rascunhos/lineup-secreto.txt`. Gancho para o Deny na 01.04.
- **P1:** listar é uma operação sobre o bucket (o "diretório"); ler é sobre cada objeto.
- **P2:** robôs varrem o GitHub atrás de chaves em minutos; a conta pode ser usada para minerar cripto, e a fatura vem para a empresa (o Rafa tem pesadelos com isso). Ação: **desativar/apagar a chave na hora** (`delete-access-key`), criar outra, olhar o que foi feito com ela (CloudTrail, módulo de observabilidade). Apagar o commit não basta: a chave já vazou. Por isso chave só em variável do terminal, e em produção, roles.
- **P3:** auditoria e rollback: dá para voltar à versão anterior com `set-default-policy-version`.

## Gabarito: produtores-leitura.json (v2)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {"Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/*"},
    {"Effect": "Allow", "Action": "s3:ListBucket", "Resource": "arn:aws:s3:::bora-banners"}
  ]
}
```

## Erros comuns
| Sintoma | Causa | Saída |
|---|---|---|
| `LimitExceeded` ao criar access key | já tem 2 chaves (rodou o passo 2 várias vezes) | `aws iam list-access-keys --user-name dona-cida` e `delete-access-key --access-key-id ...` |
| `cida` responde como `user/emulator` | variáveis `CIDA_ID` vazias (terminal novo) | refazer o passo 2 |
| `InvalidClientTokenId` | emulador religou: a chave antiga não existe mais | criar nova chave |
| `read: <<<` não funciona | rodando em `sh` | usar bash (Git Bash) ou zsh |
| JSON inválido após editar | faltou vírgula entre os statements | `python -m json.tool` |

## Segurança
Se o aluno tentar salvar a chave num arquivo "para não perder", explique o risco (vazamento no GitHub é causa nº 1 de contas invadidas) e lembre que na vida real se usa SSO/roles. A chave no emulador é inofensiva, mas o hábito é o que importa.

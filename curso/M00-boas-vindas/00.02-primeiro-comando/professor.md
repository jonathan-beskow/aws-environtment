# 00.02 · Notas do professor

## Respostas
- **Checkpoint passo 4:** o ARN do parâmetro tem região (`us-east-1`): `arn:aws:ssm:us-east-1:000000000000:parameter/borashow/boas-vindas`. O SSM é regional; o IAM é global.
- **Passo 5:** `ParameterAlreadyExists`. Proteção contra sobrescrever configuração sem querer. Com `--overwrite`, `Version` vira 2.
- **Desafio 🟡:** `aws ssm get-parameters-by-path --path /borashow`.
- **Desafio 🔴:** sem `--with-decryption` o `Value` vem cifrado (texto ilegível); com ele, vem o valor original. SecureString usa KMS (módulo de segurança). Gancho para a P3.
- **P1:** 4º = região, 5º = conta.
- **P2:** segurança operacional: alterar configuração de produção precisa ser intencional (e fica versionado).
- **P3:** mensagens, flags, URLs, limites. **Não** guardar senha como `String`: o certo é `SecureString` (criptografado) ou Secrets Manager (módulo 9).

## Escada de dicas (passo 3)
1. "Qual é o serviço? E a operação?" 2. "Rode `aws ssm put-parameter help`" 3. "Faltam `--name`, `--value` e `--type`" 4. esqueleto `aws ssm put-parameter --name ____ --value ____ --type String`.

## Erros comuns
- No Git Bash sem o `ambiente.sh`, `/borashow/x` vira `C:/Program Files/Git/borashow/x`. O `ambiente.sh` liga `MSYS_NO_PATHCONV=1` e resolve. Se o aluno vir esse caminho estranho, o terminal não carregou o ambiente.
- Valor com espaço sem aspas → `Unknown options`.
- `aws ssm help` no Git Bash: sair com `q`.

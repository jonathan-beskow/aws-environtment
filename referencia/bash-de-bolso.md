# 🐚 Bash de bolso

O que aparece nas aulas e não é óbvio para quem vem do Java. Vale igual no Git Bash (Windows) e no Terminal do Mac.

| Escrevo | Significa |
|---|---|
| `VAR=valor` | cria uma variável **neste terminal** (sem espaço em volta do `=`!) |
| `echo $VAR` | mostra o valor |
| `export VAR=valor` | variável que também vale para os programas que este terminal abrir (Java, aws...) |
| `$(comando)` | roda o comando e "cola" a saída ali: `CONTA=$(aws sts get-caller-identity --query Account --output text)` |
| `VAR=valor comando` | a variável vale **só para aquele comando** |
| `read -r A B <<< "um dois"` | separa o texto: `A=um`, `B=dois` |
| `nome() { ...; "$@"; }` | função; `"$@"` repassa todos os argumentos que vieram depois do nome |
| `cmd1 \| cmd2` | a saída do `cmd1` vira a entrada do `cmd2` |
| `2>&1` | junta a saída de erro com a saída normal (para o `grep` enxergar) |
| `source arquivo.sh` | roda o script **dentro** deste terminal (as variáveis dele ficam valendo) |
| `\` no fim da linha | o comando continua na linha de baixo |
| `'...'` vs `"..."` | aspas simples: nada é interpretado; duplas: `$VAR` e `$(...)` são trocados pelo valor |
| `!` dentro de `"..."` | no terminal interativo (bash e zsh), `!!` vira **o comando anterior** (*history expansion*): `"Bora!!!"` grava lixo. Texto com `!` vai em aspas simples: `'Bora!!!'` |

## Virar outro usuário (aulas do IAM)

Variáveis somem quando o terminal fecha, e as chaves somem quando o emulador religa. Para recriar a chave e o atalho da Dona Cida (troque o nome para `rafa`, `estagiario`...):

```bash
read -r CIDA_ID CIDA_SECRET <<< "$(aws iam create-access-key --user-name dona-cida \
  --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)"
cida() { AWS_ACCESS_KEY_ID=$CIDA_ID AWS_SECRET_ACCESS_KEY=$CIDA_SECRET "$@"; }
cida aws sts get-caller-identity
```

Confira sempre o `Arn` antes de qualquer escrita: se aparecer `user/emulator`, a variável ficou vazia e você está como admin.

Deu `LimitExceeded`? O usuário já tem 2 chaves. Liste e apague uma:

```bash
aws iam list-access-keys --user-name dona-cida --query "AccessKeyMetadata[].AccessKeyId" --output text
aws iam delete-access-key --user-name dona-cida --access-key-id COLE_O_ID
```

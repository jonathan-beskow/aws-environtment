# 01.03 · Notas do professor

## 📖 Leitura (antes da mão na massa)

**O que o aluno precisa tirar da leitura:**
- Cada requisição vira um contexto (principal, action, resource, condições) e é avaliada **de novo, toda vez**. A chave prova quem é; ela não carrega permissões.
- Listar objetos = `s3:ListBucket` no ARN do **bucket**; ler/gravar = `GetObject`/`PutObject` no ARN do **objeto** (`bucket/chave`). O nome da action nem sempre é o da operação.
- A mensagem de `AccessDenied` devolve o contexto que falhou: quem, action, resource e por quê. Corrige-se copiando action e resource **dela**, não adivinhando.
- Versões: até 5, uma **default** (a que vale para todos); `--set-as-default` ativa; a default é um ponteiro (como o `HEAD`).

**Pergunta 1 (previsão):** "A Dona Cida está com o terminal aberto, usando a mesma access key. Enquanto isso você muda a policy do grupo dela, dando mais permissão. A próxima chamada dela já pode a coisa nova, ou ela precisa de uma chave nova / 'relogar'? Por quê?"
- Esperado: já pode. A avaliação é **por requisição**, contra a versão padrão atual; a chave só autentica. (Na AWS real, alguns segundos de propagação.) É exatamente o que acontece no passo 6.
- Erro provável: pensar como um JWT com authorities embutidas ou uma sessão do Spring com as authorities carregadas no login ("só vale no próximo login"). Use essa ponte para mostrar a diferença.

**Pergunta 2 (lacuna):** "Complete: uma policy customer managed guarda até ____ versões, e a que vale é a ____. Se eu rodar `create-policy-version` **sem** `--set-as-default`, a permissão da Dona Cida ____."
- Esperado: 5; **default**; **não muda** (a versão fica guardada, mas o ponteiro continua na antiga).
- Erro provável: achar que a versão mais nova sempre é a que vale. Ponte: a default é o `HEAD`, não o último commit.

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
- **P1 (reformulada):** `"Action": "s3:DeleteObject"` e `"Resource": "arn:aws:s3:::bora-banners/publico/*"`. Apagar é ação de **objeto**, então o ARN leva `/` e o prefixo. Erros a cobrar: ARN do bucket (nível errado) ou `bora-banners/*` (apagaria os rascunhos também).
- **P2 (reformulada):** não resolve. Leia o **quem** primeiro: o principal é `user/joao`, que não está no grupo `produtores`, então mexer na `produtores-leitura` não muda nada para ele (e o ARN do resource está certo). O caminho é dar ao João a permissão que ele precisa (no grupo dele, ou colocá-lo num grupo adequado), não ampliar a policy de outro grupo. Este é o hábito da leitura: **quem / action / resource / por quê**, nessa ordem. (O antigo cenário de chave commitada saiu daqui: vazamento de chave já é a P3 da 01.01.)
- **P3 (reformulada):** caminho mais rápido e seguro: **apontar a default de volta** para a versão anterior, que já foi testada: `aws iam set-default-policy-version --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura --version-id v1` (ou a versão boa). É instantâneo e não tem risco de errar o JSON com pressa; depois corrige-se com calma e publica-se outra versão. Se ele disser "edito o JSON", pergunte: "e se você errar uma vírgula às 18h?".
- **Linha nova do passo 6** ("mesma chave"): se ele não comentar, pergunte "você precisou criar chave nova para a mudança valer?". Liga direto na pergunta 1 da leitura.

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

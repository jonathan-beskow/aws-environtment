# 01.01 · Usuários e grupos

> ⏱️ ~20 min · 🎯 Criar as identidades da equipe, organizá-las em grupos e conhecer a access key

**Antes de começar:** emulador ligado + `source scripts/ambiente.sh`. Confira: `aws sts get-caller-identity` mostra `000000000000`?

## 🎫 O ticket

> **BORA-10** · de: Rafa
>
> "Hoje todo mundo usa o mesmo login de administrador. Se a Dona Cida apagar um bucket sem querer, como eu descubro quem foi? Cada pessoa precisa ter o **seu** usuário."

## 🔐 IAM em 2 minutos

**IAM** (Identity and Access Management) responde a duas perguntas em **toda** chamada para a AWS:
1. **Quem é você?** (autenticação)
2. **Você pode fazer isso?** (autorização: policies, que vêm na próxima aula)

- **Principal**: quem faz a chamada. Pode ser um usuário, uma role ou até um serviço da AWS.
- **Usuário root**: o dono da conta (o e-mail do cadastro). Poder total. Na vida real, guarda-se no cofre e quase nunca se usa.
- **Usuário IAM**: identidade de longo prazo de uma pessoa ou sistema.
- **Grupo**: um conjunto de usuários. A permissão é dada ao grupo, e quem entra no grupo herda tudo.

☕ **Ponte Java (Spring Security):** usuário IAM ≈ `UserDetails`; grupo ≈ um conjunto de authorities que você dá a vários usuários de uma vez. ⚠️ Cuidado com o nome: **role no IAM não é a role do Spring Security**. Role no IAM é outra coisa, que você conhece na 01.05.

> ✋ **Pare e pense:** o usuário `emulator` que você usou até agora tem poder total. Por que é má ideia a aplicação BoraShow usar um usuário assim?

## ⌨️ Mão na massa

**1. Crie os usuários da equipe:**

```bash
aws iam create-user --user-name dona-cida
aws iam create-user --user-name rafa
```

Olhe o `Arn` na resposta: `arn:aws:iam::000000000000:user/dona-cida`.

**2. Crie os grupos e coloque cada um no seu:**

```bash
aws iam create-group --group-name produtores
aws iam create-group --group-name devs
aws iam add-user-to-group --user-name dona-cida --group-name produtores
aws iam add-user-to-group --user-name rafa --group-name devs
```

O `add-user-to-group` não imprime nada. Na AWS, silêncio = sucesso.

**3. Confira:**

```bash
aws iam get-group --group-name produtores --query "Users[].UserName"
aws iam list-groups-for-user --user-name rafa --query "Groups[].GroupName"
```

> ✋ **Checkpoint:** a Dona Cida já consegue fazer alguma coisa na AWS? (Pense: alguém deu permissão a ela?)

**4. A "senha de programa": access key.** Pessoas entram com senha; programas e o CLI usam uma **access key** (um par: ID + segredo). Crie uma para a Dona Cida só para conhecer:

```bash
aws iam create-access-key --user-name dona-cida
```

Olhe o `SecretAccessKey`: ele aparece **só agora, uma única vez**. Agora liste as chaves dela:

```bash
aws iam list-access-keys --user-name dona-cida
```

> ✋ O segredo apareceu na listagem? Por que a AWS faz assim?

**5. Apague a chave** (copie o `AccessKeyId` da listagem). Na próxima aula você cria outra do jeito seguro.

```bash
aws iam delete-access-key --user-name dona-cida --access-key-id COLE_O_ID_AQUI
```

Cada usuário pode ter no máximo **2** access keys (para dar tempo de trocar uma pela outra).

## 💥 Quebre de propósito

Preveja o erro antes de rodar:

```bash
aws iam create-user --user-name dona-cida
aws iam get-user --user-name dona-sida
```

Os dois são ☁️ erros da AWS. Coloque esses códigos na sua colinha `referencia/meus-erros.md`.

> 🏢 **Na empresa é diferente:** pessoas quase nunca têm usuário IAM com access key. Elas entram pelo **IAM Identity Center (SSO)**, com MFA, e recebem credenciais temporárias (`aws sso login`). Aqui usamos usuários IAM porque é o jeito mais simples de enxergar como as permissões funcionam.

## 🏆 Desafio

- 🟡 O Rafa também vai cuidar dos eventos. Coloque ele **também** no grupo `produtores` e confira com `list-groups-for-user`. (Um usuário pode estar em vários grupos.)

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.01
```

## 🧠 3 perguntas

1. Por que não se usa o usuário root no dia a dia?
2. Entrou uma pessoa nova na produção. Com grupos, quantos comandos você precisa para dar a ela as mesmas permissões da Dona Cida? E sem grupos?
3. Por que a AWS mostra o segredo da access key uma única vez?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.01: usuários, grupos e access keys"
```

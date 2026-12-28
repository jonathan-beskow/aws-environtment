# 01.01 · Usuários e grupos

> ⏱️ ~30 min (≈6 de leitura + ≈22 de prática) · 🎯 Criar as identidades da equipe, organizá-las em grupos e conhecer a access key

**Antes de começar:** emulador ligado + `source scripts/ambiente.sh`. Confira: `aws sts get-caller-identity` mostra `000000000000`?

## 🎫 O ticket

> **BORA-10** · de: Rafa
>
> "Hoje todo mundo usa o mesmo login de administrador. Se a Dona Cida apagar um bucket sem querer, como eu descubro quem foi? Cada pessoa precisa ter o **seu** usuário."

## 📖 Base teórica

### O problema

Até agora tudo foi feito como `user/emulator`, um administrador. Se todo mundo usa o mesmo login, o log diz "admin apagou o bucket" e ninguém sabe **quem**. E se a chave desse login vazar, vaza a conta inteira. O IAM existe para dar a cada pessoa e sistema a **sua** identidade, com o **seu** tamanho de poder.

### Como funciona por baixo

Toda chamada à AWS (console, CLI ou SDK) passa pelo IAM, que responde duas perguntas (passos 2 e 3), nesta ordem:
1. O cliente monta a requisição e a **assina** (SigV4, a 00.04) com o **segredo** da access key. O segredo nunca viaja; viaja só o **AccessKeyId** e a assinatura.
2. **Quem é você?** A AWS acha o dono do AccessKeyId e refaz a assinatura com o segredo que ela guarda. Bateu: isso é **autenticação**. ID desconhecido → `InvalidClientTokenId` (no S3: `InvalidAccessKeyId`); segredo errado → `SignatureDoesNotMatch`.
3. **Você pode fazer isso?** Com o principal identificado, a AWS junta as policies dele (as do usuário **e** as dos grupos onde ele está) e decide: **autorização**. Não pode: `AccessDenied`. (Policies: 01.02 a 01.04.)

☕ **Ponte Spring Security:** passo 2 é o `AuthenticationManager` (resultado: um `Authentication` no `SecurityContext`); passo 3 é o `AuthorizationManager` decidindo com as authorities. Usuário IAM ≈ `UserDetails`; grupo ≈ um pacote de authorities dado a vários usuários de uma vez. ⚠️ **Role do IAM não é a role do Spring Security**: no IAM, role é outra identidade, que você conhece na 01.05.

### Vocabulário

| Termo | O que é | Não confundir com |
|---|---|---|
| Principal | **quem** faz a chamada: usuário, role ou serviço da AWS | grupo: grupo **não** é principal, ninguém "loga como grupo" |
| Usuário root | o dono da conta (e-mail do cadastro); poder total, **não** dá para limitar com policy do IAM | usuário IAM com policy de admin |
| Usuário IAM | identidade de **longo prazo** (pessoa ou sistema) | role (identidade sem senha, credencial temporária: 01.05) |
| Grupo | coleção de usuários; a policy dada a ele vale para todos os membros | pasta ou hierarquia: grupo não contém grupo |
| Senha de console × access key | senha: pessoa no navegador. Access key (ID + segredo): CLI e SDK | certificado (prova quem é o **servidor**, a 00.06) |

**Uma característica que surpreende:** o **ARN** de IAM não tem região: `arn:aws:iam::000000000000:user/dona-cida` (repare no `::` depois de `iam`). O IAM é **global**: o usuário vale em todas as regiões da conta. Já um bucket ou uma fila vivem numa região só.

### O que costuma dar errado

- **Confundir as duas perguntas**: erro de autenticação (a AWS não sabe quem é você) se resolve na **chave**; erro de autorização (sabe, mas você não pode) se resolve na **policy**. Mexer na policy por causa de um erro de chave, ou o contrário, é tempo perdido. Leia o código do erro antes de mexer.
- **Chave de outra pessoa sem perceber**: a cadeia de credenciais (00.06) usa a primeira chave que encontra. Se uma variável de ambiente sobrou de outro teste, o erro "some" ou muda de dono. Confira sempre com `aws sts get-caller-identity`.
- **Nome repetido ou digitado errado**: cada caso tem seu código ☁️; você vai prever quais no 💥.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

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

Repare na divisão de papéis: a policy (próxima aula) vai para o **grupo**, mas quem faz a chamada e aparece no log continua sendo o **usuário**.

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

1. O Rafa diz: "dar `AdministratorAccess` ao usuário IAM `rafa` ou usar o root dá no mesmo, os dois podem tudo". Dá no mesmo? Cite uma coisa que você consegue fazer com o `rafa` admin e não com o root.
2. Entrou uma pessoa nova na produção. Com grupos, quantos comandos você precisa para dar a ela as mesmas permissões da Dona Cida? E sem grupos?
3. Um colega colou a access key dele (ID e segredo) no Slack da equipe e apagou a mensagem 1 minuto depois. Basta? O que você faz, com os comandos de hoje?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.01: usuários, grupos e access keys"
```

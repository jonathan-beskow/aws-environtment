# 01.03 · AccessDenied de verdade

> ⏱️ ~30 min (≈6 de leitura + ≈22 de prática) · 🎯 Agir como outro usuário, tomar um AccessDenied real e corrigir a policy com uma nova versão

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.03`.

## 🎫 O ticket

> **BORA-12** · de: Dona Cida
>
> "Simulador é bonito, mas eu quero **usar**! E aliás, eu não sei o nome dos arquivos de cor... preciso pelo menos **ver a lista** dos banners."

## 📖 Base teórica

### O problema

O simulador (01.02) responde "se ela tentasse, podia?". Hoje ela tenta de verdade e vai tomar `AccessDenied`. Quem sabe ler essa mensagem corrige a policy em um minuto; quem não sabe sai dando `s3:*` e abre um buraco.

### Como funciona por baixo: o contexto da requisição

A AWS transforma **cada** requisição num contexto, e é ele que é comparado com as policies:
1. **Principal**: sai da assinatura (a access key leva a `user/dona-cida`).
2. **Action**: a operação da API traduzida para `serviço:Ação`.
3. **Resource**: o ARN do alvo, montado a partir do pedido (bucket, chave do objeto).
4. **Condições**: IP de origem, horário, MFA, prefixo pedido... (o que um `Condition` consegue testar).

Não existe cache de decisão nem "sessão" com permissões: a chave só prova **quem** é. Mudou a policy, a próxima chamada já é avaliada com ela (na AWS real, leva alguns segundos para propagar).
☕ **Ponte Spring Security:** é o `AuthorizationFilter` rodando em **todo** request, não uma checagem feita uma vez no login.

### Nível de bucket × nível de objeto

| O que você quer | Action no IAM | Resource que ela pede |
|---|---|---|
| Listar os buckets da conta | `s3:ListAllMyBuckets` | `*` |
| Listar os objetos de um bucket (ou de um "prefixo") | `s3:ListBucket` | o **bucket**: `arn:aws:s3:::bora-banners` |
| Baixar um objeto | `s3:GetObject` | o **objeto**: `arn:aws:s3:::bora-banners/publico/banner-rock.txt` |
| Enviar um objeto | `s3:PutObject` | o **objeto** |

Duas pegadinhas: listar é ação **sobre o bucket**, e o ARN do bucket não tem `/` nem chave. E o nome da action nem sempre é o da operação: a API de listar objetos se chama `ListObjectsV2`, mas a action no IAM é `s3:ListBucket`.

### Lendo o AccessDenied

A mensagem devolve o próprio contexto que falhou. O formato é este:

```text
User: <principal> is not authorized to perform: <action> on resource: "<resource>" because no identity-based policy allows the <action> action
```

Leia em quatro partes: **quem** (confira que é quem você acha!), **qual action**, **qual resource** e **por quê**. "no identity-based policy allows" = nenhum `Allow` casou (implicit deny). Um `Deny` escrito muda essa frase (a 01.04).

### Versões de policy

Para corrigir, você vai mudar uma policy que já está em uso. Uma policy customer managed **não é editada no lugar**: ela ganha versões.
- Guarda até **5 versões**, e exatamente **uma é a default**: a que está valendo para todo mundo que tem a policy.
- `create-policy-version` cria uma versão nova; com `--set-as-default`, ela vira a default na mesma hora. Sem ele, a versão fica guardada e nada muda.
- A default é um **ponteiro**, como o `HEAD` do git: trocar para qual versão ele aponta muda a permissão de **todos** os grupos e usuários que têm a policy, de uma vez.

### O que costuma dar errado

- **Adivinhar a action pelo nome do comando**: copie a action e o resource **da mensagem**.
- **Nível errado**: uma action de bucket com um ARN de objeto (ou o contrário) nunca casa. A "correção" é aceita, e o erro continua idêntico.
- **Nenhum erro onde devia ter**: sinal de que você está como admin sem perceber. As variáveis da chave ficaram vazias e a cadeia caiu no arquivo do emulador. Por isso o checkpoint do passo 2 é obrigatório.

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## ⌨️ Mão na massa

**1. Como admin, crie o bucket e dois arquivos** (S3 tem módulo próprio; por enquanto é só um "HD na nuvem"):

```bash
aws s3 mb s3://bora-banners
echo "banner do Rock in Bora" | aws s3 cp - s3://bora-banners/publico/banner-rock.txt
echo "line-up secreto 2028" | aws s3 cp - s3://bora-banners/rascunhos/lineup-secreto.txt
```

O `-` no `cp` significa "leia da entrada", que aqui é o texto do `echo`.

**2. Crie uma access key para a Dona Cida e vire ela.** Desta vez a chave vai **só para variáveis do terminal**, nunca para a tela ou para um arquivo:

```bash
read -r CIDA_ID CIDA_SECRET <<< "$(aws iam create-access-key --user-name dona-cida \
  --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)"
cida() { AWS_ACCESS_KEY_ID=$CIDA_ID AWS_SECRET_ACCESS_KEY=$CIDA_SECRET "$@"; }
cida aws sts get-caller-identity
```

> 🐚 **Bash de bolso** (tem mais em `referencia/bash-de-bolso.md`):
> - `read -r A B <<< "texto"` separa o texto em duas variáveis, `A` e `B`.
> - `VAR=valor comando` cria a variável **só para aquele comando**.
> - `cida() { ...; "$@"; }` é uma função: `cida aws s3 ls` vira `AWS_ACCESS_KEY_ID=... aws s3 ls`. O `"$@"` repassa tudo o que veio depois de `cida`.

☕ **Por que as variáveis vencem o arquivo de credenciais do emulador?** É a cadeia de credenciais da 00.06: **variáveis de ambiente vêm antes do arquivo**.

> ✋ **Checkpoint obrigatório:** o `Arn` mostrou `user/dona-cida`? Se mostrou `user/emulator`, as variáveis ficaram vazias e você está como **admin**: refaça o passo 2 antes de continuar.
>
> E pense: se o **Cambista Robô** pegasse essa chave, o que ele conseguiria fazer hoje? (Resposta: só o que a policy da Dona Cida permite. É por isso que permissão mínima importa.)

**3. Preveja cada resultado antes de rodar:**

```bash
cida aws s3 cp s3://bora-banners/publico/banner-rock.txt -
cida aws s3 ls
echo "hackeado" | cida aws s3 cp - s3://bora-banners/publico/banner-rock.txt
cida aws s3 ls s3://bora-banners/publico/
```

Leia cada `AccessDenied` com calma: **quem** tentou, **qual ação** e em **qual recurso**.

> ✋ Baixar funcionou, mas **listar** o bucket não. Qual ação apareceu na mensagem? Por que a policy não cobre?

## 🔧 Corrigindo: versões de policy

Listar é ação de **bucket** (visto na Base teórica).

**4.** Edite `infra/iam/produtores-leitura.json` e acrescente um **segundo statement** no array `Statement` (atenção à vírgula entre os dois):

```json
{
  "Effect": "Allow",
  "Action": "s3:ListBucket",
  "Resource": "arn:aws:s3:::bora-banners"
}
```

**5.** Publique o arquivo como uma nova **versão** e já a torne a default (veja "Versões de policy" na Base teórica):

```bash
aws iam create-policy-version \
  --policy-arn arn:aws:iam::000000000000:policy/produtores-leitura \
  --policy-document file://infra/iam/produtores-leitura.json --set-as-default
```

**6.** Teste de novo:

```bash
cida aws s3 ls s3://bora-banners/publico/
```

Repare: a Dona Cida usou **a mesma chave** de antes e não "relogou". A permissão mudou porque cada requisição é avaliada de novo, com a versão padrão da policy.

## 🏆 Desafio

- 🟡 Liste as versões da policy (`list-policy-versions`). Qual é a padrão?
- 🔴 A Dona Cida consegue listar a pasta `rascunhos/`? E **ler** o line-up secreto? Teste. 😱 (Guarde o susto: a próxima aula resolve isso.)

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.03
```

## 🧠 3 perguntas

1. A Dona Cida agora precisa **apagar** banners velhos, só dentro de `publico/`. Escreva o statement: qual `Action` e qual `Resource`?
2. Um colega mostra o erro `User: arn:aws:iam::000000000000:user/joao is not authorized to perform: s3:ListBucket on resource: "arn:aws:s3:::bora-banners"` e diz: "vou pôr `ListBucket` na `produtores-leitura`, igual você fez". Isso resolve o problema dele? O que você confere primeiro?
3. Sexta, 18h: você publicou uma versão nova da policy e a Dona Cida passou a ver o que não devia. O Rafa quer o acesso de ontem de volta **agora**. Editar o JSON e publicar mais uma versão, ou existe um caminho mais rápido e seguro? Qual e por quê?

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.03: AccessDenied e versões de policy"
```

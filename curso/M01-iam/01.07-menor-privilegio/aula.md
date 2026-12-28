# 01.07 · 🐉 Boss: menor privilégio

> ⏱️ ~35 min (≈7 de leitura + ≈28 de prática e quiz) · 🎯 Revisar uma policy perigosa e reescrever do jeito certo, provando com o simulador

**Antes de começar:** emulador + `source scripts/ambiente.sh` + `bash scripts/restaurar.sh 01.07`.

## 🎫 O ticket

> **BORA-16** · de: Dona Cida
>
> "Chegou a pessoa estagiária nova! Ela só precisa **ler as configurações** da BoraShow no Parameter Store (aquelas `/borashow/...` que você criou no começo). O fornecedor antigo me mandou a policy pronta, tá no repositório. Pode aplicar?"

## 📖 Base teórica

### O problema
Policy larga demais não dá erro: dá **silêncio**. Tudo funciona, ninguém reclama, e o estrago só aparece quando a credencial vaza ou alguém erra um comando. Por isso a revisão acontece **antes**, lendo o JSON, e é provada com o simulador.

**Menor privilégio:** cada identidade recebe **só** as ações, **só** nos recursos, que o trabalho exige. Nada de `*` "para não dar problema".

### Onde mora o perigo
- `"Action": "*"` ou `"servico:*"`: inclui ações que você nem conhece, e as que a AWS lançar amanhã. `s3:*` traz junto `DeleteBucket` e `PutBucketPolicy`.
- `"Resource": "*"`: a ação vale em **todo** recurso da conta, inclusive os de outros times e os que ainda nem existem.
- **Escalonamento de privilégio:** uma permissão que parece pequena, mas deixa a identidade **se dar** mais permissão. O IAM avalia cada requisição isoladamente (01.04): ele não sabe que aquela ação "abre a porta" para as próximas.

| Permissão | Como vira admin |
|---|---|
| `iam:*`, `iam:AttachUserPolicy`, `iam:PutUserPolicy` | anexa `"Action": "*"` em si mesma |
| `iam:CreatePolicyVersion` | publica uma nova versão padrão (01.03) de uma policy que **já tem**, agora com `*` |
| `iam:CreateAccessKey` em `*` | cria chave para um usuário mais poderoso e vira ele |
| `iam:PassRole` em `*` | entrega uma role poderosa a um serviço que ela cria (você vê isso no módulo de Lambda) |
| `sts:AssumeRole` em `*` | assume qualquer role cuja trust confie na conta inteira (o aperto de mão da 01.05) |

### Como revisar uma policy, passo a passo
1. **Antes do JSON:** escreva a lista de tarefas da pessoa ("ler as configs de `/borashow/`").
2. **Statement por statement:** `Effect`, `Action`, `Resource`. Marque todo `*`.
3. **Cada Action** está na lista de tarefas? Classifique: leitura, escrita, apagar, ou **mexe em permissão** (`iam:`, `sts:`, `*Policy*`). A última categoria só com justificativa forte.
4. **Cada Resource:** dá para trocar `*` por um ARN ou um prefixo (`parameter/borashow/*`)?
5. **Prove com o simulador:** uma tabela do que **deve** passar e do que **não pode** passar, e rode as duas metades. Só o lado `allowed` não prova nada: policy de admin também passa nele.

☕ **Ponte Java:** é o code review de um `SecurityFilterChain` com `.anyRequest().permitAll()`: compila, os testes do caminho feliz passam, e está errado. O simulador é o teste com casos **negativos** (o `@WithMockUser` que espera 403).

### Vocabulário
| Termo | O que é | Não confunda com |
|---|---|---|
| Menor privilégio | só o necessário, só onde é necessário | "só leitura" (ler segredo também é estrago) |
| Escalonamento de privilégio | usar uma permissão para ganhar outras | invasão: aqui a permissão foi **dada** |
| `implicitDeny` no simulador | o resultado **certo** para o que não deve passar | erro do simulador |

### O que costuma dar errado
| Sintoma | Causa |
|---|---|
| tudo que devia passar passou, e ninguém testou o resto | policy de admin disfarçada |
| policy salva sem erro, mas **tudo** dá `implicitDeny` | ARN bem formado, mas apontando para outra coisa (ex.: faltou `parameter/` depois da conta): nunca casa |

> ✋ **Terminou a leitura?** Volte ao chat e avise o professor: ele vai te fazer 2 perguntas rápidas antes da mão na massa.

## 🔍 Fase 1: a revisão (5 min)

Abra `infra/iam/estagiario-ruim.json` e aplique o passo a passo da Base teórica (lista de tarefas do ticket primeiro, depois o JSON). Antes de aplicar qualquer coisa:

> ✋ **Pare e pense:**
> 1. O que essa policy permite?
> 2. Cite 3 estragos que alguém com ela poderia fazer na BoraShow.
> 3. E se o Cambista Robô roubar a access key dessa pessoa?

## ⚔️ Fase 2: a policy certa (10 min)

**1.** Crie o usuário:

```bash
aws iam create-user --user-name estagiario
```

**2.** Escreva **você** o `infra/iam/estagiario.json`. Requisitos:
- ler **um** parâmetro (`ssm:GetParameter`) e **vários de uma vez** (`ssm:GetParameters`);
- **só** debaixo de `/borashow/`;
- **nada** de escrever, apagar ou ver outros serviços.

O ARN de um parâmetro tem região e conta (lembra da 00.02?): `arn:aws:ssm:us-east-1:000000000000:parameter/borashow/cidade`. Agora generalize para "tudo debaixo de `/borashow/`".

**3.** Crie a policy `estagiario-ssm-leitura` e anexe direto no usuário (`attach-user-policy`). Você já sabe os comandos!

## 🧪 Fase 3: a prova (5 min)

Monte uma tabela com o simulador. A policy só passa se o resultado for **exatamente** este:

| Ação | Recurso | Esperado |
|---|---|---|
| `ssm:GetParameter` | `.../parameter/borashow/cidade` | ✅ allowed |
| `ssm:GetParameters` | `.../parameter/borashow/setores/pista` | ✅ allowed |
| `ssm:PutParameter` | `.../parameter/borashow/cidade` | ❌ |
| `ssm:DeleteParameter` | `.../parameter/borashow/cidade` | ❌ |
| `ssm:GetParameter` | `.../parameter/financeiro/senha-banco` | ❌ |
| `iam:CreateUser` | `*` | ❌ |

O simulador aceita **várias ações de uma vez**. Teste as 4 ações de SSM no recurso de dentro de `/borashow`:

```bash
EST=arn:aws:iam::000000000000:user/estagiario
P=arn:aws:ssm:us-east-1:000000000000:parameter
aws iam simulate-principal-policy --policy-source-arn $EST \
  --action-names ssm:GetParameter ssm:GetParameters ssm:PutParameter ssm:DeleteParameter \
  --resource-arns $P/borashow/cidade \
  --query "EvaluationResults[].[EvalActionName,EvalDecision]" --output table
```

Agora repita trocando o recurso por `$P/financeiro/senha-banco`. E o `iam:CreateUser` num comando à parte (`--action-names iam:CreateUser`, sem `--resource-arns`).

> ✋ Confira linha por linha contra a tabela. Alguma combinação "a mais" apareceu permitida?

## 🏆 Desafio

- 🟡 Na vida real, a permissão iria para um **grupo** `estagiarios`, não direto no usuário. Por quê? Faça assim: crie o grupo, mova a policy para ele (`detach-user-policy` + `attach-group-policy`) e coloque o usuário no grupo. A tabela tem que continuar igual.
- 🔴 Vire a pessoa estagiária de verdade (access key em variável, como na 01.03) e leia `/borashow/boas-vindas`. Depois tente o `put-parameter`.

## 🎓 Quiz do chefão (sem consulta!)

1. Usuário, grupo, role e policy: defina cada um em uma frase.
2. Um usuário tem Allow em `s3:*` por um grupo e Deny em `s3:DeleteBucket` por outro. Ele pode apagar um bucket?
3. O Cambista Robô roubou a access key da pessoa estagiária. Com a **sua** policy, qual o pior estrago possível? E com a do fornecedor?

## ✅ Verificar

```bash
bash scripts/verificar.sh 01.07
```

## 🎉 Fim do módulo 1

Você agora sabe **quem pode fazer o quê** na AWS, e isso aparece em todo serviço daqui pra frente. Próximo módulo: **S3**, onde moram os banners (e os ingressos em PDF) da BoraShow. Lá você também conhece a peça que faltou no IAM: o **`Condition`**, que deixa uma permissão valer só em certas situações (por exemplo, esconder `rascunhos/` da listagem).

## 📦 Commit

```bash
git add -A && git commit -m "aula 01.07: boss do menor privilégio"
```

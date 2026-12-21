# 00.04 · Notas do professor

## Respostas da rodada "preveja, rode, leia"
1. `aws stss ...` → `Invalid choice` (🖥️ CLI)
2. `get-parameter` sem nome → `the following arguments are required: --name` (🖥️)
3. `/borashow/nao-existe` → `ParameterNotFound` (☁️)
4. `put-parameter /borashow/cidade` → `ParameterAlreadyExists` (☁️). Lembrar do `--overwrite` da 00.02.
- **Checkpoint debug:** aparecem linhas com `https://127.0.0.1:9297/`. O CLI faz requisições HTTPS para um endpoint; trocando o endpoint, o mesmo CLI fala com a AWS real.
- **Desafio 🟡:** endpoint = emulador desligado (🔌); security token inválido = credenciais velhas porque o emulador religou e o terminal não rodou `source scripts/ambiente.sh` de novo (☁️).
- **P1:** não. É validação local do CLI (🖥️). A prova: não tem `when calling the ... operation` e termina no bloco `usage: aws ...`. Atenção: o AWS CLI 2.44+ escreve `An error occurred (ParamValidation)`, com parênteses, então "não tem parênteses" **não** serve mais como pista.
- **Simulação sem credenciais:** `AWS_SHARED_CREDENTIALS_FILE= aws sts get-caller-identity` → `(NoCredentials) Unable to locate credentials` (🖥️; sem chave não há assinatura SigV4, nada sai). Testado.
- **Pegadinha do 404:** `ParameterNotFound` volta como HTTP **400** (veja com `--debug`). O que importa é o código do erro, não o status.
- **P2:** mostrar a requisição/resposta HTTP completa, para investigar.
- **P3:** `aws sts get-caller-identity` (conferir a conta).

## Cuidados
- O passo do "erro que não aparece" é feito **sem** sair do emulador (variável zerada no comando). Nunca peça um terminal sem `ambiente.sh`, regra do `CLAUDE.md`. Se o aluno recusar até a versão segura no Mac de trabalho, elogie a cautela e mostre o resultado.
- O arquivo `referencia/meus-erros.md` é do aluno: não escreva por ele. Pode sugerir colunas.

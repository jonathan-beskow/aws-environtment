# 00.04 · Notas do professor

## Respostas da rodada "preveja, rode, leia"
1. `aws stss ...` → `Invalid choice` (🖥️ CLI)
2. `get-parameter` sem nome → `the following arguments are required: --name` (🖥️)
3. `/borashow/nao-existe` → `ParameterNotFound` (☁️)
4. `put-parameter /borashow/cidade` → `ParameterAlreadyExists` (☁️). Lembrar do `--overwrite` da 00.02.
- **Checkpoint debug:** aparecem linhas com `https://127.0.0.1:9297/`. O CLI faz requisições HTTPS para um endpoint; trocando o endpoint, o mesmo CLI fala com a AWS real.
- **Desafio 🟡:** endpoint = emulador desligado (🔌); security token inválido = credenciais velhas porque o emulador religou e o terminal não rodou `source scripts/ambiente.sh` de novo (☁️).
- **P1:** não. É validação local do CLI (🖥️); nenhum código de erro da AWS entre parênteses.
- **P2:** mostrar a requisição/resposta HTTP completa, para investigar.
- **P3:** `aws sts get-caller-identity` (conferir a conta).

## Cuidados
- No passo do "terminal novo", se aparecer conta real no Mac: elogie o achado e reforce a regra. O comando `get-caller-identity` é inofensivo (só leitura, não precisa de permissão).
- O arquivo `referencia/meus-erros.md` é do aluno: não escreva por ele. Pode sugerir colunas.

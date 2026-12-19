# 00.03 · Notas do professor

## Respostas
- **Passo 1:** sem `--output text` vem `"000000000000"` (JSON, com aspas); com text vem `000000000000`, que é melhor para script.
- **Checkpoint 5:** evita criar/apagar recurso na conta errada (produção!). Profissionais conferem a conta antes de comandos destrutivos.
- **Desafio 🟡:** `aws ssm get-parameters-by-path --path /borashow/setores --query "length(Parameters)"` → `3`.
- **Desafio 🔴:** `--query "sort(Parameters[].Name)"` ou `--query "sort_by(Parameters,&Name)[].Name"`.
- **P1:** projeta sobre cada item da lista (flatten/map).
- **P2:** sem aspas e sem estrutura; dá para atribuir direto à variável.
- **P3:** `--query Arn`.

## Erros comuns
- `get-parameters-by-path --path /borashow` **não** traz `/borashow/setores/*` (só o primeiro nível). Para tudo: `--recursive`. Bom gancho se o aluno estranhar.
- Aspas trocadas no filtro (`"...?Name=="/x"..."`) quebram o comando no bash. Explique as camadas: terminal → JMESPath.
- No zsh do Mac, `[?` pode ser interpretado como glob se estiver sem aspas (`no matches found`). Sempre com aspas duplas.

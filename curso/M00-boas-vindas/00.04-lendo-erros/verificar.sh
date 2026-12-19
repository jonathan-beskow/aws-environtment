# Aula 00.04
linhas_tabela() { n=$(grep -c '^|' referencia/meus-erros.md 2>/dev/null); echo "${n:-0}"; }
checar "🟢 referencia/meus-erros.md existe" "crie o arquivo (desafio verde)" arquivo referencia/meus-erros.md
checar "🟢 Tem ParameterNotFound na colinha" "inclua o erro do passo 3" arquivo_contem referencia/meus-erros.md ParameterNotFound
checar "🟢 Pelo menos 3 erros na tabela" "cabeçalho + separador + 3 linhas" test "$(linhas_tabela)" -ge 5

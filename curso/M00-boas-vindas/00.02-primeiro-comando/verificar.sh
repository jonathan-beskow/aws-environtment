# Aula 00.02
versao_boas_vindas() { aws ssm get-parameter --name /borashow/boas-vindas --query Parameter.Version --output text 2>/dev/null; }
valor() { aws ssm get-parameter --name "$1" --query Parameter.Value --output text 2>/dev/null; }

checar "Parâmetro /borashow/boas-vindas existe" "passo 3 da aula" aws ssm get-parameter --name /borashow/boas-vindas
checar "Mensagem foi sobrescrita (Version >= 2)" "passo 5: use --overwrite" test "$(versao_boas_vindas)" -ge 2
checar "🟢 /borashow/cidade = Sao Paulo" "desafio verde" igual "$(valor /borashow/cidade)" "Sao Paulo"
checar "🟢 /borashow/artista = Os Paralamas da Nuvem" "desafio verde" igual "$(valor /borashow/artista)" "Os Paralamas da Nuvem"

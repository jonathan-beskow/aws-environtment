# Aula 00.03
valor() { aws ssm get-parameter --name "$1" --query Parameter.Value --output text 2>/dev/null; }
checar "🟢 /borashow/setores/pista = 250" "desafio verde" igual "$(valor /borashow/setores/pista)" "250"
checar "🟢 /borashow/setores/premium = 480" "desafio verde" igual "$(valor /borashow/setores/premium)" "480"
checar "🟢 /borashow/setores/camarote = 900" "desafio verde" igual "$(valor /borashow/setores/camarote)" "900"

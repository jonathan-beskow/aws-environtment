# Aula 00.01 (carregado por scripts/verificar.sh)
checar "Emulador ligado" "rode: bash scripts/emulador.sh" emulador_ok
checar "AWS CLI falando com o emulador (conta 000000000000)" "rode: source scripts/ambiente.sh" ambiente_ok

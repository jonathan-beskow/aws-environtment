#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
aws ssm put-parameter --name /borashow/setores/pista --value 250 --type String --overwrite >/dev/null
aws ssm put-parameter --name /borashow/setores/premium --value 480 --type String --overwrite >/dev/null
aws ssm put-parameter --name /borashow/setores/camarote --value 900 --type String --overwrite >/dev/null

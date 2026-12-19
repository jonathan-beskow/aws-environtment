#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Recria o que a aula 00.02 cria (chamado por scripts/restaurar.sh, com o ambiente já carregado)
aws ssm put-parameter --name /borashow/boas-vindas --value "Bora pro show!" --type String --overwrite >/dev/null
aws ssm put-parameter --name /borashow/boas-vindas --value "Bora pro show! 🎸" --type String --overwrite >/dev/null
aws ssm put-parameter --name /borashow/cidade --value "Sao Paulo" --type String --overwrite >/dev/null
aws ssm put-parameter --name /borashow/artista --value "Os Paralamas da Nuvem" --type String --overwrite >/dev/null

#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
aws iam create-user --user-name dona-cida >/dev/null 2>&1 || true
aws iam create-user --user-name rafa >/dev/null 2>&1 || true
aws iam create-group --group-name produtores >/dev/null 2>&1 || true
aws iam create-group --group-name devs >/dev/null 2>&1 || true
aws iam add-user-to-group --user-name dona-cida --group-name produtores 2>/dev/null || true
aws iam add-user-to-group --user-name rafa --group-name devs 2>/dev/null || true

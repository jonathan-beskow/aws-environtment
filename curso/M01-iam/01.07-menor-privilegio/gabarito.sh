#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
aws iam create-user --user-name estagiario >/dev/null 2>&1 || true
ARN=arn:aws:iam::000000000000:policy/estagiario-ssm-leitura
if ! aws iam get-policy --policy-arn $ARN >/dev/null 2>&1; then
  aws iam create-policy --policy-name estagiario-ssm-leitura --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": ["ssm:GetParameter", "ssm:GetParameters"],
       "Resource": "arn:aws:ssm:us-east-1:000000000000:parameter/borashow/*"}
    ]
  }' >/dev/null
fi
aws iam attach-user-policy --user-name estagiario --policy-arn $ARN 2>/dev/null || true

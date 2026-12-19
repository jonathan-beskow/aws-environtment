#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
ARN=arn:aws:iam::000000000000:policy/produtores-leitura
if ! aws iam get-policy --policy-arn $ARN >/dev/null 2>&1; then
  aws iam create-policy --policy-name produtores-leitura --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/*"}
    ]
  }' >/dev/null
fi
aws iam attach-group-policy --group-name produtores --policy-arn $ARN 2>/dev/null || true

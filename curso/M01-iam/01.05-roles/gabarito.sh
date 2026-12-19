#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Não cria access keys. Só cria a role se ela não existir (a 01.06 muda a trust policy).
if ! aws iam get-role --role-name borashow-app >/dev/null 2>&1; then
  aws iam create-role --role-name borashow-app --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Principal": {"AWS": "arn:aws:iam::000000000000:user/rafa"}, "Action": "sts:AssumeRole"}
    ]
  }' >/dev/null
fi
ARN=arn:aws:iam::000000000000:policy/borashow-app-s3
if ! aws iam get-policy --policy-arn $ARN >/dev/null 2>&1; then
  aws iam create-policy --policy-name borashow-app-s3 --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": ["s3:GetObject", "s3:PutObject"], "Resource": "arn:aws:s3:::bora-banners/*"}
    ]
  }' >/dev/null
fi
aws iam attach-role-policy --role-name borashow-app --policy-arn $ARN 2>/dev/null || true

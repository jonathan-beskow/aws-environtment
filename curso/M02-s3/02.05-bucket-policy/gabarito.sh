#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Bucket policy da 02.05 no bora-banners (o arquivo infra/s3/ é do aluno; aqui vai inline). Idempotente.
aws s3api put-bucket-policy --bucket bora-banners --policy '{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AppNaoLeRascunhos",
      "Effect": "Deny",
      "Principal": {"AWS": "arn:aws:iam::000000000000:role/borashow-app"},
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::bora-banners/rascunhos/*"
    },
    {
      "Sid": "AppNaoListaRascunhos",
      "Effect": "Deny",
      "Principal": {"AWS": "arn:aws:iam::000000000000:role/borashow-app"},
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::bora-banners",
      "Condition": {"StringLike": {"s3:prefix": "rascunhos/*"}}
    }
  ]
}'

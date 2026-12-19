#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# O código Java vem pelo git; aqui só a parte da AWS.
aws iam update-assume-role-policy --role-name borashow-app --policy-document '{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {"AWS": ["arn:aws:iam::000000000000:user/rafa", "arn:aws:iam::000000000000:user/emulator"]},
      "Action": "sts:AssumeRole"
    }
  ]
}'

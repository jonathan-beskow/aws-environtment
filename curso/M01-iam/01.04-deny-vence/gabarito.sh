#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
ARN=arn:aws:iam::000000000000:policy/produtores-leitura
decisao=$(aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::000000000000:user/dona-cida \
  --action-names s3:GetObject --resource-arns arn:aws:s3:::bora-banners/rascunhos/x.txt \
  --query "EvaluationResults[0].EvalDecision" --output text 2>/dev/null)
if [ "$decisao" != "explicitDeny" ]; then
  aws iam create-policy-version --policy-arn $ARN --set-as-default --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/*"},
      {"Effect": "Allow", "Action": "s3:ListBucket", "Resource": "arn:aws:s3:::bora-banners"},
      {"Sid": "NadaDeRascunhos", "Effect": "Deny", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/rascunhos/*"}
    ]
  }' >/dev/null
fi

#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Não cria access keys (limite de 2 por usuário); elas são só do terminal do aluno.
aws s3 mb s3://bora-banners >/dev/null 2>&1 || true
echo "banner do Rock in Bora" | aws s3 cp - s3://bora-banners/publico/banner-rock.txt >/dev/null
echo "line-up secreto 2028" | aws s3 cp - s3://bora-banners/rascunhos/lineup-secreto.txt >/dev/null

ARN=arn:aws:iam::000000000000:policy/produtores-leitura
decisao=$(aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::000000000000:user/dona-cida \
  --action-names s3:ListBucket --resource-arns arn:aws:s3:::bora-banners \
  --query "EvaluationResults[0].EvalDecision" --output text 2>/dev/null)
if [ "$decisao" != "allowed" ]; then
  aws iam create-policy-version --policy-arn $ARN --set-as-default --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::bora-banners/*"},
      {"Effect": "Allow", "Action": "s3:ListBucket", "Resource": "arn:aws:s3:::bora-banners"}
    ]
  }' >/dev/null
fi

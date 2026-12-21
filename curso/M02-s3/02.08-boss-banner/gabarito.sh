#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Policy mínima da app como nova versão default de borashow-app-s3 + banners no lugar. Idempotente.
P=arn:aws:iam::000000000000:policy/borashow-app-s3
APP=arn:aws:iam::000000000000:role/borashow-app
BB=arn:aws:s3:::bora-banners
B=bora-banners
decisao() {
  aws iam simulate-principal-policy --policy-source-arn $APP --action-names "$1" --resource-arns "$2" \
    --query "EvaluationResults[0].EvalDecision" --output text 2>/dev/null
}

if [ "$(decisao s3:PutObject $BB/publico/eventos/1/banner)" != "allowed" ] \
   || [ "$(decisao s3:GetObject $BB/publico/rock-in-bora.svg)" != "allowed" ] \
   || [ "$(decisao s3:PutObject $BB/publico/rock-in-bora.svg)" != "implicitDeny" ] \
   || [ "$(decisao s3:GetObject $BB/rascunhos/lineup-secreto.txt)" != "implicitDeny" ]; then
  # Limite de 5 versões por policy: apaga as não default mais antigas até sobrar espaço.
  for _ in 1 2 3 4 5; do
    total=$(aws iam list-policy-versions --policy-arn $P --query "length(Versions)" --output text 2>/dev/null | tr -d '\r')
    [ "${total:-0}" -lt 5 ] 2>/dev/null && break
    velha=$(aws iam list-policy-versions --policy-arn $P \
      --query "sort_by(Versions[?!IsDefaultVersion], &CreateDate)[0].VersionId" --output text 2>/dev/null | tr -d '\r')
    [ -n "$velha" ] && [ "$velha" != "None" ] || break
    aws iam delete-policy-version --policy-arn $P --version-id "$velha" >/dev/null 2>&1
  done
  aws iam create-policy-version --policy-arn $P --set-as-default --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {"Sid": "SobeBannerDeEvento", "Effect": "Allow", "Action": "s3:PutObject",
       "Resource": "arn:aws:s3:::bora-banners/publico/eventos/*"},
      {"Sid": "LeBannerPublico", "Effect": "Allow", "Action": "s3:GetObject",
       "Resource": "arn:aws:s3:::bora-banners/publico/*"}
    ]
  }' >/dev/null
fi
aws iam attach-role-policy --role-name borashow-app --policy-arn $P 2>/dev/null || true

# Banner do evento 1 (o que o PUT /eventos/1/banner da app grava)
if [ "$(aws s3api head-object --bucket $B --key publico/eventos/1/banner --query ContentType --output text 2>/dev/null)" != "image/svg+xml" ]; then
  echo '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="100"><text x="10" y="60">Rock in Bora 2027</text></svg>' \
    | aws s3 cp - s3://$B/publico/eventos/1/banner --content-type image/svg+xml >/dev/null
fi

# Banner principal visível: se houver um delete marker por cima, apaga o marker (recupera a versão anterior)
if ! aws s3api head-object --bucket $B --key publico/rock-in-bora.svg >/dev/null 2>&1; then
  marcador=$(aws s3api list-object-versions --bucket $B --prefix publico/rock-in-bora.svg \
    --query "DeleteMarkers[?IsLatest && Key=='publico/rock-in-bora.svg'].VersionId | [0]" --output text 2>/dev/null | tr -d '\r')
  if [ -n "$marcador" ] && [ "$marcador" != "None" ]; then
    aws s3api delete-object --bucket $B --key publico/rock-in-bora.svg --version-id "$marcador" >/dev/null 2>&1
  else
    echo '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="100"><text x="10" y="60">Rock in Bora</text></svg>' \
      | aws s3 cp - s3://$B/publico/rock-in-bora.svg --content-type image/svg+xml >/dev/null
  fi
fi

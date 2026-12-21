#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
B=bora-banners
aws s3 mb s3://$B >/dev/null 2>&1 || true

# Passo 1: setlist já em STANDARD_IA
if [ "$(aws s3api head-object --bucket $B --key rascunhos/setlist-2027.txt --query StorageClass --output text 2>/dev/null)" != "STANDARD_IA" ]; then
  echo "setlist 2027: Meu Erro 403, Lanterna dos Logados, Vital e Sua Nuvem" | aws s3 cp - s3://$B/rascunhos/setlist-2027.txt --storage-class STANDARD_IA >/dev/null
fi

# Passo 2: banner de 2025 no acervo, em GLACIER, com restauração pedida
if [ "$(aws s3api head-object --bucket $B --key acervo/rock-in-bora-2025.svg --query StorageClass --output text 2>/dev/null)" != "GLACIER" ]; then
  echo '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="100"><text x="10" y="60">Rock in Bora 2025</text></svg>' \
    | aws s3 cp - s3://$B/acervo/rock-in-bora-2025.svg --storage-class GLACIER --content-type image/svg+xml >/dev/null
fi
aws s3api restore-object --bucket $B --key acervo/rock-in-bora-2025.svg --restore-request Days=1 >/dev/null 2>&1 || true

# Passo 3: nenhum upload pela metade esquecido
aws s3api list-multipart-uploads --bucket $B --query "Uploads[].[Key,UploadId]" --output text 2>/dev/null | tr -d '\r' \
  | while read -r chave id; do
      [ -n "$id" ] && [ "$chave" != "None" ] && aws s3api abort-multipart-upload --bucket $B --key "$chave" --upload-id "$id" >/dev/null 2>&1
    done

# Passos 5 e 6: as 3 regras de lifecycle
aws s3api put-bucket-lifecycle-configuration --bucket $B --lifecycle-configuration '{
  "Rules": [
    {"ID": "limpa-upload-pela-metade", "Status": "Enabled", "Filter": {},
     "AbortIncompleteMultipartUpload": {"DaysAfterInitiation": 7}},
    {"ID": "apaga-versoes-antigas", "Status": "Enabled", "Filter": {},
     "NoncurrentVersionExpiration": {"NoncurrentDays": 30}},
    {"ID": "rascunhos-esfriam", "Status": "Enabled", "Filter": {"Prefix": "rascunhos/"},
     "Transitions": [{"Days": 30, "StorageClass": "STANDARD_IA"}]}
  ]
}' >/dev/null

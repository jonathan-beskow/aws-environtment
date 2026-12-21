#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
B=bora-banners
K=publico/rock-in-bora.svg
aws s3 mb s3://$B >/dev/null 2>&1 || true

# Já está certo? Não reenvia (com versionamento ligado, cada envio criaria uma versão nova).
tipo=$(aws s3api head-object --bucket $B --key $K --query ContentType --output text 2>/dev/null)
evento=$(aws s3api head-object --bucket $B --key $K --query Metadata.evento --output text 2>/dev/null)
if [ "$tipo" = "image/svg+xml" ] && [ "$evento" = "rock-in-bora" ]; then
  exit 0
fi

ARQ=infra/banners/rock-in-bora.svg
META="evento=rock-in-bora,artista=paralamas-da-nuvem"
if [ -f "$ARQ" ]; then
  aws s3 cp "$ARQ" s3://$B/$K --content-type image/svg+xml --metadata "$META" >/dev/null
else
  cat <<'SVG' | aws s3 cp - s3://$B/$K --content-type image/svg+xml --metadata "$META" >/dev/null
<svg xmlns="http://www.w3.org/2000/svg" width="480" height="240">
  <rect width="480" height="240" fill="midnightblue"/>
  <text x="24" y="80" font-size="36" fill="gold">ROCK IN BORA 2027</text>
  <text x="24" y="140" font-size="24" fill="white">Os Paralamas da Nuvem</text>
  <text x="24" y="200" font-size="14" fill="lightgray">Proibida a entrada de Cambista Robô</text>
</svg>
SVG
fi

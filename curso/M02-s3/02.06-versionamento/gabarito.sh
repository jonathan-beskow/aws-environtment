#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# Versionamento ligado no bora-banners + pelo menos 2 versões do banner, com o banner visível. Idempotente.
B=bora-banners
K=publico/rock-in-bora.svg
aws s3 mb s3://$B >/dev/null 2>&1 || true
aws s3api put-bucket-versioning --bucket $B --versioning-configuration Status=Enabled

enviar() {
  if [ -f infra/banners/rock-in-bora.svg ]; then
    aws s3 cp infra/banners/rock-in-bora.svg s3://$B/$K --content-type image/svg+xml \
      --metadata evento=rock-in-bora,artista=paralamas-da-nuvem >/dev/null
  else
    cat <<'SVG' | aws s3 cp - s3://$B/$K --content-type image/svg+xml \
      --metadata evento=rock-in-bora,artista=paralamas-da-nuvem >/dev/null
<svg xmlns="http://www.w3.org/2000/svg" width="480" height="240" viewBox="0 0 480 240">
  <rect width="480" height="240" fill="darkred"/>
  <text x="24" y="70" font-family="sans-serif" font-size="36" font-weight="bold" fill="gold">ROCK IN BORA</text>
  <text x="24" y="112" font-family="sans-serif" font-size="30" font-weight="bold" fill="white">2027</text>
  <text x="24" y="160" font-family="sans-serif" font-size="24" fill="white">Os Paralamas da Nuvem</text>
</svg>
SVG
  fi
}
versoes() {
  aws s3api list-object-versions --bucket $B --prefix $K \
    --query "length(Versions[?Key=='$K'] || \`[]\`)" --output text 2>/dev/null
}

# Banner apagado (delete marker por cima) ou inexistente: reenvia.
aws s3api head-object --bucket $B --key $K >/dev/null 2>&1 || enviar
# Garante pelo menos 2 versões (no máximo 2 envios extras).
for _ in 1 2; do
  n=$(versoes)
  [ "${n:-0}" -ge 2 ] 2>/dev/null && break
  enviar
done

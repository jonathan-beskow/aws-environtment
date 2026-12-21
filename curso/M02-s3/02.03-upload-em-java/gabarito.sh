#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
# O código Java vem pelo git; aqui só o que a aula deixa no S3: o banner do evento 1,
# como o endpoint PUT /eventos/1/banner gravaria (mesma chave, mesmo Content-Type).
aws s3 mb s3://bora-banners >/dev/null 2>&1 || true
if [ -f infra/banners/rock-in-bora.svg ]; then
  aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/eventos/1/banner --content-type image/svg+xml >/dev/null
else
  printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="240">' \
    '  <rect width="480" height="240" fill="midnightblue"/>' \
    '  <text x="24" y="70" font-family="sans-serif" font-size="36" fill="gold">ROCK IN BORA</text>' '</svg>' \
    | aws s3 cp - s3://bora-banners/publico/eventos/1/banner --content-type image/svg+xml >/dev/null
fi

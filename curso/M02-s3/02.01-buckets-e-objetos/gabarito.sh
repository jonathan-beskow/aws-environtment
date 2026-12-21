#!/usr/bin/env bash
# Trava de segurança: só roda contra o emulador (nunca na AWS real)
[ "${AWS_ENDPOINT_URL:-}" = "https://127.0.0.1:9297" ] || { echo "❌ Rode via: bash scripts/restaurar.sh <aula> (terminal não aponta para o emulador)"; exit 1; }
aws s3 mb s3://bora-site >/dev/null 2>&1 || true
if [ -f infra/site/index.html ]; then
  aws s3 cp infra/site/index.html s3://bora-site/index.html --content-type "text/html; charset=utf-8" >/dev/null
else
  printf '%s\n' '<!DOCTYPE html>' '<html lang="pt-BR">' '<head><meta charset="utf-8"><title>BoraShow</title></head>' \
    '<body>' '  <h1>BoraShow: em breve</h1>' '  <p>Primeiro show: Rock in Bora 2027, com Os Paralamas da Nuvem</p>' '</body>' '</html>' \
    | aws s3 cp - s3://bora-site/index.html --content-type "text/html; charset=utf-8" >/dev/null
fi
aws s3 rm s3://bora-site/senha-wifi.txt >/dev/null 2>&1 || true

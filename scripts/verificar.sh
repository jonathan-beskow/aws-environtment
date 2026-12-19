#!/usr/bin/env bash
# Confere se você completou uma aula.   Uso: bash scripts/verificar.sh 01.02
set -u
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
ID="${1:-}"
if [ -z "$ID" ]; then
  echo "uso: bash scripts/verificar.sh <aula>   (ex.: bash scripts/verificar.sh 01.02)"
  exit 1
fi

ARQ=""
for f in "$RAIZ"/curso/*/"$ID"-*/verificar.sh; do
  [ -f "$f" ] && ARQ="$f" && break
done
if [ -z "$ARQ" ]; then
  echo "A aula $ID não tem verificação automática. Peça ao Professor Claude para conferir com você."
  exit 0
fi

cd "$RAIZ" || exit 1
# shellcheck disable=SC1091
if ! source "$RAIZ/scripts/ambiente.sh" >/dev/null 2>&1; then
  # Emulador desligado: isola o terminal para NENHUMA checagem chegar à AWS real
  # (no Mac de trabalho pode haver credenciais da empresa). As checagens vão falhar, como devem.
  echo "⚠️  Emulador desligado: ligue com 'bash scripts/emulador.sh'. As checagens abaixo vão falhar."
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE AWS_DEFAULT_PROFILE
  export AWS_CONFIG_FILE="$RAIZ/.sem-aws" AWS_SHARED_CREDENTIALS_FILE="$RAIZ/.sem-aws"
  export AWS_ENDPOINT_URL="https://127.0.0.1:9297" AWS_REGION=us-east-1 AWS_EC2_METADATA_DISABLED=true
fi
# shellcheck disable=SC1091
source "$RAIZ/scripts/lib.sh"

echo "🔎 Verificando a aula $ID"
# shellcheck disable=SC1090
source "$ARQ"
resultado

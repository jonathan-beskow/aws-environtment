#!/usr/bin/env bash
# O emulador esquece tudo quando desliga (e o outro computador nunca teve seus recursos).
# Este script recria no emulador tudo que as aulas ANTERIORES à indicada criaram.
#
#   bash scripts/restaurar.sh 02.03     recria o que as aulas 00.01 ... 02.02 criaram
set -u
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
ID="${1:-}"
if [ -z "$ID" ]; then
  echo "uso: bash scripts/restaurar.sh <aula-que-você-vai-fazer>   (ex.: bash scripts/restaurar.sh 02.03)"
  exit 1
fi

cd "$RAIZ" || exit 1
# shellcheck disable=SC1091
source "$RAIZ/scripts/ambiente.sh" >/dev/null || { echo "⚠️  Ligue o emulador primeiro: bash scripts/emulador.sh"; exit 1; }

n=0
for g in "$RAIZ"/curso/*/*/gabarito.sh; do
  [ -f "$g" ] || continue
  aula="$(basename "$(dirname "$g")" | cut -c1-5)"
  if [[ "$aula" < "$ID" ]]; then
    printf "↻ %s " "$aula"
    if bash "$g" >/dev/null 2>&1; then echo "ok"; else echo "⚠️  falhou (avise o Professor Claude)"; fi
    n=$((n + 1))
  fi
done
if [ "$n" -eq 0 ]; then echo "Nada para restaurar antes da aula $ID."; else echo "✅ Mundo restaurado até antes da aula $ID."; fi

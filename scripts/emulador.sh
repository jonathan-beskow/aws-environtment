#!/usr/bin/env bash
# Liga e desliga o AWS Emulator (roda dentro do Docker). Funciona no Git Bash (Windows) e no Terminal (Mac).
#
#   bash scripts/emulador.sh             liga (constrói a imagem na 1ª vez) e espera ficar pronto
#   bash scripts/emulador.sh parar       desliga (TUDO que estava nele é apagado)
#   bash scripts/emulador.sh status      mostra se está ligado
#   bash scripts/emulador.sh logs        últimas linhas de log
#   bash scripts/emulador.sh atualizar   reconstrói a imagem com a versão mais nova do emulador
set -u

PORTA="${EMULADOR_PORTA:-9297}"
NOME=aws-emulator
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    BASE="$(cygpath -m "$USERPROFILE")/.aws/emulator"
    export MSYS_NO_PATHCONV=1   # impede o Git Bash de "traduzir" caminhos passados ao docker
    ;;
  *) BASE="$HOME/.aws/emulator" ;;
esac

saude()     { curl -fsS --max-time 2 --cacert "$BASE/$PORTA/ca.pem" "https://127.0.0.1:$PORTA/__admin/health" >/dev/null 2>&1; }
rodando()   { [ -n "$(docker ps -q -f "name=^${NOME}\$")" ]; }
construir() { (cd "$RAIZ/emulador" && docker build "$@" -t aws-emulator .); }

if ! docker info >/dev/null 2>&1; then
  echo "❌ O Docker não está rodando. Abra o Docker Desktop, espere ele ficar pronto e tente de novo."
  exit 1
fi

case "${1:-ligar}" in
  ligar)
    if rodando && saude; then
      echo "✅ O emulador já está ligado em https://127.0.0.1:$PORTA"
      exit 0
    fi
    docker image inspect aws-emulator >/dev/null 2>&1 || { echo "🔨 Construindo a imagem do emulador (só na primeira vez, leva alguns minutos)..."; construir || exit 1; }
    mkdir -p "$BASE"
    docker rm -f "$NOME" >/dev/null 2>&1
    docker run -d --rm --name "$NOME" --memory=2g --memory-swap=2g \
      -p "127.0.0.1:$PORTA:$PORTA" \
      -v "$BASE:/home/emulator/.aws/emulator" \
      aws-emulator -p "$PORTA" --telemetry off >/dev/null || exit 1
    printf "⏳ Ligando o emulador"
    for _ in $(seq 1 60); do
      if saude; then
        echo
        echo "✅ Emulador ligado em https://127.0.0.1:$PORTA"
        echo "   Próximo passo: source scripts/ambiente.sh"
        exit 0
      fi
      printf "."
      sleep 1
    done
    echo
    echo "❌ O emulador não ficou pronto em 60s. Veja o que aconteceu: bash scripts/emulador.sh logs"
    exit 1
    ;;
  parar)
    if docker stop "$NOME" >/dev/null 2>&1; then
      echo "🛑 Emulador desligado. Tudo que estava nele foi apagado (para recriar: bash scripts/restaurar.sh <aula>)."
    else
      echo "O emulador já estava desligado."
    fi
    ;;
  status)
    if rodando && saude; then echo "✅ ligado em https://127.0.0.1:$PORTA"; else echo "⚪ desligado"; fi
    ;;
  logs)
    docker logs --tail 50 "$NOME"
    ;;
  atualizar)
    docker stop "$NOME" >/dev/null 2>&1
    construir --pull --no-cache && echo "✅ Imagem atualizada. Ligue com: bash scripts/emulador.sh"
    ;;
  *)
    echo "uso: bash scripts/emulador.sh [ligar|parar|status|logs|atualizar]"
    exit 1
    ;;
esac

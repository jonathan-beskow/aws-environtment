# Aponta ESTE terminal (AWS CLI, SDKs e o BoraShow) para o AWS Emulator local.
# Uso, na raiz do repositório:   source scripts/ambiente.sh
# Funciona no Git Bash (Windows), no bash e no zsh (Mac). Rode de novo em cada terminal novo
# e sempre que religar o emulador (as credenciais mudam a cada vez que ele liga).

_bora_porta="${EMULADOR_PORTA:-9297}"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    _bora_base="$(cygpath -m "$USERPROFILE")/.aws/emulator"
    # Sem isto, o Git Bash troca argumentos como /bora/flag por C:/Program Files/Git/bora/flag
    export MSYS_NO_PATHCONV=1
    export MSYS2_ARG_CONV_EXCL="*"
    ;;
  *) _bora_base="$HOME/.aws/emulator" ;;
esac
_bora_dir="$_bora_base/$_bora_porta"

if [ ! -f "$_bora_dir/emulator_credentials" ] || \
   ! curl -fsS --max-time 2 --cacert "$_bora_dir/ca.pem" "https://127.0.0.1:$_bora_porta/__admin/health" >/dev/null 2>&1; then
  echo "⚠️  O emulador não está ligado. Ligue com: bash scripts/emulador.sh"
  unset _bora_porta _bora_base _bora_dir
  return 1
fi

# Credenciais reais NUNCA entram aqui: o emulador recusa chaves de verdade.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE AWS_DEFAULT_PROFILE \
      AWS_ROLE_ARN AWS_WEB_IDENTITY_TOKEN_FILE AWS_IGNORE_CONFIGURED_ENDPOINT_URLS
# Endpoints específicos por serviço (AWS_ENDPOINT_URL_S3 etc.) venceriam o do emulador
for _bora_v in $(env | sed -n 's/^\(AWS_ENDPOINT_URL_[A-Z0-9_]*\)=.*/\1/p'); do unset "$_bora_v"; done
unset _bora_v

export AWS_ENDPOINT_URL="https://127.0.0.1:$_bora_porta"
export AWS_SHARED_CREDENTIALS_FILE="$_bora_dir/emulator_credentials"
export AWS_CONFIG_FILE="$_bora_dir/config"
export AWS_CA_BUNDLE="$_bora_dir/ca.pem"
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
export AWS_PAGER=""
# No Windows o AWS CLI (Python) usa cp1252 quando a saída não é um console e quebra com emojis/acentos
export PYTHONUTF8=1
# Usado pelo Maven (perfil "emulador" do BoraShow) para o Java confiar no certificado do emulador
export BORA_EMULADOR_DIR="$_bora_dir"

echo "☁️  Terminal apontado para o emulador ($AWS_ENDPOINT_URL). Teste: aws sts get-caller-identity"
unset _bora_porta _bora_base _bora_dir

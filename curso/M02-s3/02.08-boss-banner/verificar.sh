# Aula 02.08
ARQ=infra/iam/borashow-app-s3.json
POL=arn:aws:iam::000000000000:policy/borashow-app-s3
APP=arn:aws:iam::000000000000:role/borashow-app
BB=arn:aws:s3:::bora-banners
nao() { ! "$@"; }
# só passa se o arquivo existe E não tem curinga (sem o arquivo, não é ✅ à toa)
arquivo_sem_curinga() { arquivo "$ARQ" && ! arquivo_contem "$ARQ" '"s3:\*"\|"\*"'; }
versao_default() { aws iam get-policy --policy-arn $POL --query Policy.DefaultVersionId --output text 2>/dev/null; }
documento_default() {
  aws iam get-policy-version --policy-arn $POL --version-id "$(versao_default)" \
    --query PolicyVersion.Document --output json 2>/dev/null
}
default_sem_curinga() { _doc="$(documento_default)"; [ -n "$_doc" ] && ! contem "$_doc" '"s3:*"' && ! contem "$_doc" '"*"'; }

checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "Arquivo $ARQ" "fase 2, passo 2" arquivo $ARQ
checar "Arquivo restringe a escrita a publico/eventos/" "Resource arn:aws:s3:::bora-banners/publico/eventos/*" arquivo_contem $ARQ "bora-banners/publico/eventos/"
checar "Arquivo sem s3:* nem \"*\"" "menor privilégio: liste as ações" arquivo_sem_curinga
checar "Nova versão é a default (não é mais a v1)" "fase 2, passo 3: create-policy-version ... --set-as-default" nao igual "$(versao_default)" "v1"
checar "Versão default sem curinga" "a versão aplicada não pode ter s3:* nem \"*\"" default_sem_curinga
checar "Policy continua anexada à role" "attach-role-policy (versão nova não desanexa nada)" policy_na_role borashow-app borashow-app-s3
checar "App PODE gravar banner de evento" "PutObject em bora-banners/publico/eventos/*" permitido $APP s3:PutObject $BB/publico/eventos/1/banner
checar "App PODE ler banner de evento" "GetObject em bora-banners/publico/*" permitido $APP s3:GetObject $BB/publico/eventos/1/banner
checar "App PODE ler o banner principal" "GetObject em bora-banners/publico/*" permitido $APP s3:GetObject $BB/publico/rock-in-bora.svg
checar "App NÃO grava fora de publico/eventos/" "o Put não pode ser publico/* nem bora-banners/*" negado $APP s3:PutObject $BB/publico/rock-in-bora.svg
checar "App NÃO lê rascunhos" "o Get é só publico/*" negado $APP s3:GetObject $BB/rascunhos/lineup-secreto.txt
checar "App NÃO grava em rascunhos" "o Put é só publico/eventos/*" negado $APP s3:PutObject $BB/rascunhos/lineup-secreto.txt
checar "App NÃO apaga" "nada de s3:DeleteObject" negado $APP s3:DeleteObject $BB/publico/eventos/1/banner
checar "Banner do evento 1 no S3 (image/svg+xml)" "fase 4: PUT /eventos/1/banner com a app rodando como a role" igual "$(content_type_objeto bora-banners publico/eventos/1/banner)" "image/svg+xml"
checar "Banner principal recuperado" "fase 5: apague o delete marker (list-object-versions + delete-object --version-id)" existe_objeto bora-banners publico/rock-in-bora.svg
checar "Versionamento continua ligado" "a 02.06 ligou; não suspenda" versionamento_ligado bora-banners

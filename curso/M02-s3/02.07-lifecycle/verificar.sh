# Aula 02.07
ARQ=infra/s3/bora-banners-lifecycle.json
# só passa se o arquivo existe E não tem o degrau inválido (sem o arquivo, não é ✅ à toa)
sem_glacier_ir() { arquivo "$ARQ" && ! arquivo_contem "$ARQ" GLACIER_IR; }
regras() {  # regras <consulta JMESPath>  -> imprime o resultado sobre o lifecycle de bora-banners
  aws s3api get-bucket-lifecycle-configuration --bucket bora-banners --query "$1" --output text 2>/dev/null
}
classe_objeto() { aws s3api head-object --bucket bora-banners --key "$1" --query StorageClass --output text 2>/dev/null; }
restauracao_pedida() { contem "$(aws s3api head-object --bucket bora-banners --key "$1" --query Restore --output text 2>/dev/null)" "ongoing-request"; }
uploads_pela_metade() { aws s3api list-multipart-uploads --bucket bora-banners --query "length(Uploads || \`[]\`)" --output text 2>/dev/null; }

checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "Setlist enviado como STANDARD_IA" "passo 1: --storage-class STANDARD_IA" igual "$(classe_objeto rascunhos/setlist-2027.txt)" "STANDARD_IA"
checar "Banner de 2025 no acervo, em GLACIER" "passo 2: --storage-class GLACIER" igual "$(classe_objeto acervo/rock-in-bora-2025.svg)" "GLACIER"
checar "Restauração do acervo pedida" "passo 2: aws s3api restore-object" restauracao_pedida acervo/rock-in-bora-2025.svg
checar "Nenhum upload pela metade esquecido" "passo 3: abort-multipart-upload (list-multipart-uploads mostra o UploadId)" igual "$(uploads_pela_metade)" "0"
checar "Arquivo $ARQ" "passo 4" arquivo $ARQ
checar "Arquivo sem o degrau inválido do 💥" "apague o GLACIER_IR de 10 dias e aplique de novo" sem_glacier_ir
checar "Lifecycle aplicado no bora-banners" "passo 5: put-bucket-lifecycle-configuration" lifecycle_contem bora-banners '"Rules"'
checar "Versões antigas expiram em 30 dias (bucket inteiro)" "regra com NoncurrentVersionExpiration, NoncurrentDays 30 e Filter {}" \
  igual "$(regras "Rules[?Status=='Enabled' && NoncurrentVersionExpiration && !(Filter.Prefix)].NoncurrentVersionExpiration.NoncurrentDays | [0]")" "30"
checar "rascunhos/ vai para STANDARD_IA em 30 dias" "Filter com Prefix rascunhos/ e Transitions [{Days 30, StorageClass STANDARD_IA}]" \
  igual "$(regras "Rules[?Status=='Enabled' && Filter.Prefix=='rascunhos/'].Transitions[] | [?StorageClass=='STANDARD_IA'].Days | [0]")" "30"
checar "Upload pela metade é abortado em 7 dias (bucket inteiro)" "regra com AbortIncompleteMultipartUpload, DaysAfterInitiation 7" \
  igual "$(regras "Rules[?Status=='Enabled' && AbortIncompleteMultipartUpload && !(Filter.Prefix)].AbortIncompleteMultipartUpload.DaysAfterInitiation | [0]")" "7"
checar "Versionamento continua ligado" "a 02.06 ligou; não suspenda" versionamento_ligado bora-banners

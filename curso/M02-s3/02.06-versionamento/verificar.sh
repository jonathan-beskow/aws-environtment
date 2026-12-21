# Aula 02.06
B=bora-banners
K=publico/rock-in-bora.svg
pelo_menos_2_versoes() { [ "$(qtd_versoes $B $K)" -ge 2 ] 2>/dev/null; }
checar "Versionamento Enabled no bora-banners (suspenso não vale!)" "passo 3 (e religue depois do 💥): put-bucket-versioning --versioning-configuration Status=Enabled" versionamento_ligado $B
checar "O banner $K está de volta (sem delete marker por cima)" "passo 6: apague o delete marker com delete-object --version-id" existe_objeto $B $K
checar "Pelo menos 2 versões do banner" "passos 3 e 4: envie, troque o fundo para darkred e envie de novo" pelo_menos_2_versoes
checar "Content-Type continua image/svg+xml" "passo 3: o cp precisa do --content-type image/svg+xml" igual "$(content_type_objeto $B $K)" "image/svg+xml"
checar "Metadado evento=rock-in-bora continua lá" "passo 3: --metadata evento=rock-in-bora,artista=paralamas-da-nuvem" igual "$(metadado_objeto $B $K evento)" "rock-in-bora"

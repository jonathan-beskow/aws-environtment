# Aula 02.05
APP=arn:aws:iam::000000000000:role/borashow-app
POL=infra/s3/bora-banners-policy.json
so_sem_deny() { case "$1" in allowed|implicitDeny) return 0 ;; esac; return 1; }
checar "Block Public Access ligado no bora-banners" "não desligue as travas! (passo 3)" bloqueio_publico_ligado bora-banners
checar "Arquivo $POL" "passo 4: crie a pasta infra/s3/ e o arquivo" arquivo $POL
checar "O arquivo cita a role borashow-app no Principal" "passo 4: Principal = arn:aws:iam::000000000000:role/borashow-app" arquivo_contem $POL "role/borashow-app"
checar "O arquivo tem o Condition com s3:prefix" "passo 5: Condition StringLike s3:prefix rascunhos/*" arquivo_contem $POL "s3:prefix"
checar "Bucket policy aplicada no bora-banners" "passo 6: aws s3api put-bucket-policy ... --policy file://$POL" bucket_policy_contem bora-banners "role/borashow-app"
checar "A app NÃO lê rascunhos/ (explicitDeny pela bucket policy)" "passos 4 e 6: Deny s3:GetObject em bora-banners/rascunhos/*" \
  igual "$(simulacao_com_bucket_policy $APP s3:GetObject arn:aws:s3:::bora-banners/rascunhos/lineup-secreto.txt bora-banners)" explicitDeny
checar "A app NÃO lista rascunhos/ (explicitDeny com Condition)" "passo 5: Deny s3:ListBucket no ARN do bucket, com s3:prefix rascunhos/*" \
  igual "$(simulacao_com_bucket_policy $APP s3:ListBucket arn:aws:s3:::bora-banners bora-banners rascunhos/)" explicitDeny
checar "A app continua lendo publico/ (o Deny não pegou demais)" "o Deny de GetObject é só em rascunhos/*" \
  igual "$(simulacao_com_bucket_policy $APP s3:GetObject arn:aws:s3:::bora-banners/publico/banner-rock.txt bora-banners)" allowed
checar "O Deny de listagem só vale para rascunhos/ (não para publico/)" "faltou o Condition no Deny de ListBucket?" \
  so_sem_deny "$(simulacao_com_bucket_policy $APP s3:ListBucket arn:aws:s3:::bora-banners bora-banners publico/)"

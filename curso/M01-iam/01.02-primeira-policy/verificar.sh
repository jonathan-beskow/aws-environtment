# Aula 01.02
CIDA=arn:aws:iam::000000000000:user/dona-cida
checar "Arquivo infra/iam/produtores-leitura.json" "passo 1" arquivo infra/iam/produtores-leitura.json
checar "Policy produtores-leitura existe" "passo 2" existe_policy produtores-leitura
checar "Policy anexada ao grupo produtores" "passo 3: attach-group-policy" policy_no_grupo produtores produtores-leitura
checar "dona-cida pode baixar de bora-banners" "Action s3:GetObject, Resource arn:aws:s3:::bora-banners/*" permitido $CIDA s3:GetObject arn:aws:s3:::bora-banners/publico/banner.png
checar "dona-cida NÃO pode enviar arquivos" "a policy só deve permitir GetObject" negado $CIDA s3:PutObject arn:aws:s3:::bora-banners/publico/banner.png
checar "dona-cida NÃO pode ler outros buckets" "Resource deve ser só bora-banners/*" negado $CIDA s3:GetObject arn:aws:s3:::bora-financeiro/planilha.xlsx

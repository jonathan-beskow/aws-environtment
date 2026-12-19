# Aula 01.05
ROLE=arn:aws:iam::000000000000:role/borashow-app
trust() { aws iam get-role --role-name borashow-app --query Role.AssumeRolePolicyDocument --output json 2>/dev/null; }
checar "Role borashow-app existe" "passo 2" existe_role borashow-app
checar "Trust policy cita o usuário rafa" "passo 1: Principal AWS = arn:aws:iam::000000000000:user/rafa" contem "$(trust)" "user/rafa"
checar "Policy borashow-app-s3 anexada à role" "passo 3: attach-role-policy" policy_na_role borashow-app borashow-app-s3
checar "Role pode enviar banners" "Action s3:PutObject em arn:aws:s3:::bora-banners/*" permitido $ROLE s3:PutObject arn:aws:s3:::bora-banners/app/x.txt
checar "Role pode baixar banners" "Action s3:GetObject em arn:aws:s3:::bora-banners/*" permitido $ROLE s3:GetObject arn:aws:s3:::bora-banners/app/x.txt
checar "Role NÃO pode apagar o bucket" "não dê s3:* nem DeleteBucket" negado $ROLE s3:DeleteBucket arn:aws:s3:::bora-banners
checar "Arquivo infra/iam/borashow-app-s3.json" "passo 3" arquivo infra/iam/borashow-app-s3.json

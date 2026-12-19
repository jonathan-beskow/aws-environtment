# Aula 01.03
CIDA=arn:aws:iam::000000000000:user/dona-cida
checar "Bucket bora-banners existe" "passo 1: aws s3 mb" existe_bucket bora-banners
checar "Objeto publico/banner-rock.txt" "passo 1" existe_objeto bora-banners publico/banner-rock.txt
checar "Objeto rascunhos/lineup-secreto.txt" "passo 1" existe_objeto bora-banners rascunhos/lineup-secreto.txt
checar "dona-cida pode listar o bucket" "passos 4 e 5: ListBucket no ARN do bucket + create-policy-version --set-as-default" permitido $CIDA s3:ListBucket arn:aws:s3:::bora-banners
checar "dona-cida continua sem poder enviar" "não adicione PutObject" negado $CIDA s3:PutObject arn:aws:s3:::bora-banners/publico/x.txt
checar "O arquivo da policy tem o ListBucket" "passo 4: edite infra/iam/produtores-leitura.json" arquivo_contem infra/iam/produtores-leitura.json "s3:ListBucket"

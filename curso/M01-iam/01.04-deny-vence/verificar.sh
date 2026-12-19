# Aula 01.04
CIDA=arn:aws:iam::000000000000:user/dona-cida
rascunho() { simulacao $CIDA s3:GetObject arn:aws:s3:::bora-banners/rascunhos/lineup-secreto.txt; }
checar "rascunhos/ negado com Deny EXPLÍCITO" "passos 2 e 3: statement Deny + nova versão padrão" igual "$(rascunho)" "explicitDeny"
checar "publico/ continua permitido" "o Deny deve valer só para bora-banners/rascunhos/*" permitido $CIDA s3:GetObject arn:aws:s3:::bora-banners/publico/banner-rock.txt
checar "listar o bucket continua permitido" "mantenha o statement do ListBucket" permitido $CIDA s3:ListBucket arn:aws:s3:::bora-banners
checar "O arquivo da policy tem o Deny" "passo 2" arquivo_contem infra/iam/produtores-leitura.json "Deny"

# Aula 01.07
EST=arn:aws:iam::000000000000:user/estagiario
P=arn:aws:ssm:us-east-1:000000000000:parameter
checar "Usuário estagiario existe" "fase 2, passo 1" existe_usuario estagiario
checar "Arquivo infra/iam/estagiario.json" "fase 2, passo 2" arquivo infra/iam/estagiario.json
checar "Policy estagiario-ssm-leitura existe" "fase 2, passo 3" existe_policy estagiario-ssm-leitura
checar "Pode ler /borashow/cidade (GetParameter)" "Action ssm:GetParameter, Resource .../parameter/borashow/*" permitido $EST ssm:GetParameter $P/borashow/cidade
checar "Pode ler vários (GetParameters)" "inclua ssm:GetParameters" permitido $EST ssm:GetParameters $P/borashow/setores/pista
checar "NÃO pode escrever parâmetros" "só leitura!" negado $EST ssm:PutParameter $P/borashow/cidade
checar "NÃO pode apagar parâmetros" "só leitura!" negado $EST ssm:DeleteParameter $P/borashow/cidade
checar "NÃO pode ler fora de /borashow" "Resource restrito a parameter/borashow/*" negado $EST ssm:GetParameter $P/financeiro/senha-banco
checar "NÃO pode mexer no IAM" "nada de Action *" negado $EST iam:CreateUser "*"
checar "NÃO pode ler o S3" "nada de Action *" negado $EST s3:GetObject arn:aws:s3:::bora-banners/publico/banner-rock.txt

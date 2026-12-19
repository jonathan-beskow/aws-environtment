# Aula 01.06
trust() { aws iam get-role --role-name borashow-app --query Role.AssumeRolePolicyDocument --output json 2>/dev/null; }
checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "Trust policy aceita user/emulator" "passo 1: update-assume-role-policy" contem "$(trust)" "user/emulator"
checar "Trust policy continua aceitando user/rafa" "passo 1: Principal com os dois ARNs" contem "$(trust)" "user/rafa"
checar "Propriedade bora.aws.role-arn" "passo 2" arquivo_contem borashow/src/main/resources/application.properties "bora.aws.role-arn"
checar "AwsConfig usa StsAssumeRoleCredentialsProvider" "passo 3" arquivo_contem borashow/src/main/java/br/com/borashow/infra/AwsConfig.java "StsAssumeRoleCredentialsProvider"
checar "InfraComRoleTest e InfraControllerTest passando" "passo 4: rode os testes e leia o erro" mvn_testes 'InfraControllerTest,InfraComRoleTest'

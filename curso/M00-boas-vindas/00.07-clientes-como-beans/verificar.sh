# Aula 00.07
checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "AwsConfig existe" "passo 1" arquivo borashow/src/main/java/br/com/borashow/infra/AwsConfig.java
checar "InfraController existe" "passo 2" arquivo borashow/src/main/java/br/com/borashow/infra/InfraController.java
checar "Endpoint mapeado em /quem-sou-eu" "use @GetMapping(\"/quem-sou-eu\")" arquivo_contem borashow/src/main/java/br/com/borashow/infra/InfraController.java "quem-sou-eu"
checar "InfraControllerTest passando" "passo 4 (o teste fica no pacote br.com.borashow)" mvn_testes InfraControllerTest

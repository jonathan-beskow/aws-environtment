# Aula 00.06
checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "BOM do AWS SDK no pom.xml" "passo 1: dependencyManagement com software.amazon.awssdk:bom" arquivo_contem borashow/pom.xml "<artifactId>bom</artifactId>"
checar "Dependência do STS no pom.xml" "passo 1: software.amazon.awssdk:sts" arquivo_contem borashow/pom.xml "<artifactId>sts</artifactId>"
checar "QuemSouEuTest existe" "passo 2" arquivo borashow/src/test/java/br/com/borashow/infra/QuemSouEuTest.java
checar "QuemSouEuTest passando contra o emulador" "rode o teste e leia o erro (PKIX? credenciais?)" mvn_testes QuemSouEuTest

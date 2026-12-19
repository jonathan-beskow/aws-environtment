# Aula 00.05
java_do_maven_25() { (cd borashow && ./mvnw -v 2>/dev/null | grep -q "Java version: 25"); }
checar "O Maven Wrapper usa o Java 25" "ajuste o JAVA_HOME (COMECE-AQUI.md, seção 1)" java_do_maven_25
checar "Testes da compra passando (CompraDeIngressosTest)" "rode: cd borashow && ./mvnw test, e leia o erro" mvn_testes CompraDeIngressosTest

# Aula 02.03
JAVA=borashow/src/main/java/br/com/borashow
checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "Dependência do S3 no pom.xml" "passo 1: <artifactId>s3</artifactId> dentro de <dependencies>" arquivo_contem borashow/pom.xml "<artifactId>s3</artifactId>"
checar "Propriedade bora.s3.bucket-banners" "passo 2: application.properties" arquivo_contem borashow/src/main/resources/application.properties "bora.s3.bucket-banners"
checar "Bean S3Client no AwsConfig" "passo 2: igual ao stsClient, trocando o tipo" arquivo_contem $JAVA/infra/AwsConfig.java "S3Client.builder()"
checar "BannerService existe" "passo 3: pacote br.com.borashow.banner" arquivo $JAVA/banner/BannerService.java
checar "BannerService passa o Content-Type para o S3" "passo 3: .contentType(arquivo.getContentType())" arquivo_contem $JAVA/banner/BannerService.java "contentType("
checar "BannerController com o PUT" "passo 4: @PutMapping(\"/banner\")" arquivo_contem $JAVA/banner/BannerController.java "@PutMapping"
checar "BannerControllerTest existe" "passo 5: crie o teste em src/test/java/br/com/borashow" arquivo borashow/src/test/java/br/com/borashow/BannerControllerTest.java
checar "Banner do evento 1 no S3 (publico/eventos/1/banner)" "passo 6: suba a app e mande o curl -X PUT" existe_objeto bora-banners publico/eventos/1/banner
checar "Banner com Content-Type image/svg+xml" "passo 6: o curl manda ;type=image/svg+xml e o serviço repassa" igual "$(content_type_objeto bora-banners publico/eventos/1/banner)" "image/svg+xml"
checar "Role borashow-app continua com a policy borashow-app-s3" "💥: recoloque com aws iam attach-role-policy" policy_na_role borashow-app borashow-app-s3
checar "BannerControllerTest passando (roda como a role)" "passo 5: rode o teste e leia o erro" mvn_testes BannerControllerTest

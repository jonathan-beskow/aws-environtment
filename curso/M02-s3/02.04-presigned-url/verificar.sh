# Aula 02.04
JAVA=borashow/src/main/java/br/com/borashow
checar "Emulador ligado" "bash scripts/emulador.sh" emulador_ok
checar "Banner do evento 1 no S3 (vem da 02.03)" "bash scripts/restaurar.sh 02.04" existe_objeto bora-banners publico/eventos/1/banner
checar "Bean S3Presigner no AwsConfig" "passo 3: no mesmo molde do S3Client" arquivo_contem $JAVA/infra/AwsConfig.java "S3Presigner.builder()"
checar "BannerService assina um GET" "passo 4: presigner.presignGetObject(...)" arquivo_contem $JAVA/banner/BannerService.java "presignGetObject"
checar "BannerController com GET /banner-url" "passo 5: @GetMapping(\"/banner-url\")" arquivo_contem $JAVA/banner/BannerController.java "banner-url"
checar "BannerControllerTest continua no projeto (02.03)" "ele roda junto para provar que o upload não quebrou" arquivo borashow/src/test/java/br/com/borashow/BannerControllerTest.java
checar "BannerUrlTest existe" "passo 6: crie o teste em src/test/java/br/com/borashow" arquivo borashow/src/test/java/br/com/borashow/BannerUrlTest.java
checar "BannerControllerTest e BannerUrlTest passando" "passo 6: rode os testes e leia o erro" mvn_testes 'BannerControllerTest,BannerUrlTest'

# Aula 02.01
# O index.html no bucket tem o mesmo tamanho do arquivo do repositório? (pega "editei e esqueci o sync")
site_sincronizado() {
  _local=$(wc -c < infra/site/index.html 2>/dev/null | tr -d ' \r')
  _nuvem=$(aws s3api head-object --bucket bora-site --key index.html --query ContentLength --output text 2>/dev/null)
  [ -n "$_local" ] && [ "$_local" = "$_nuvem" ]
}
# O bucket existe e a senha NÃO está nele (bucket sumido não conta como "apagou a senha")
senha_apagada() { existe_bucket bora-site && ! existe_objeto bora-site senha-wifi.txt; }

checar "Bucket bora-site existe" "passo 2: aws s3 mb s3://bora-site" existe_bucket bora-site
checar "Arquivo infra/site/index.html no repositório" "passo 3: crie a pasta infra/site e o index.html" arquivo infra/site/index.html
checar "O index.html tem a linha do Rock in Bora" "passo 5: acrescente o <p> do primeiro show" arquivo_contem infra/site/index.html "Rock in Bora"
checar "Objeto index.html no bucket" "passo 4: aws s3 cp infra/site/index.html s3://bora-site/" existe_objeto bora-site index.html
checar "O bucket está igual à sua pasta (sync em dia)" "passo 5: aws s3 sync infra/site/ s3://bora-site/" site_sincronizado
checar "A senha do wifi saiu do site" "passo 6: aws s3 rm s3://bora-site/senha-wifi.txt" senha_apagada

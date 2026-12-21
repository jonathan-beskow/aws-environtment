# Aula 02.02
B=bora-banners
K=publico/rock-in-bora.svg
tipo_svg()         { igual "$(content_type_objeto $B $K)" "image/svg+xml"; }
etiqueta_evento()  { igual "$(metadado_objeto $B $K evento)" "rock-in-bora"; }
etiqueta_artista() { igual "$(metadado_objeto $B $K artista)" "paralamas-da-nuvem"; }

checar "Arquivo infra/banners/rock-in-bora.svg no repositório" "passo 4: mkdir -p infra/banners e o heredoc (ou crie no editor)" arquivo infra/banners/rock-in-bora.svg
checar "O arquivo é o SVG dos Paralamas da Nuvem" "passo 4: copie o conteúdo inteiro, do <svg até o </svg>" arquivo_contem infra/banners/rock-in-bora.svg "Paralamas da Nuvem"
checar "Objeto publico/rock-in-bora.svg no bucket" "passo 6: aws s3 cp infra/banners/rock-in-bora.svg s3://bora-banners/publico/rock-in-bora.svg ..." existe_objeto $B $K
checar "Content-Type é image/svg+xml" "passos 6 e 8: --content-type image/svg+xml (o REPLACE apaga o tipo se você não repetir)" tipo_svg
checar "Metadado evento=rock-in-bora" "passos 6 e 8: --metadata evento=rock-in-bora" etiqueta_evento
checar "Metadado artista=paralamas-da-nuvem" "passo 8: copy-object com --metadata-directive REPLACE" etiqueta_artista

# Aula 01.01
checar "Usuário dona-cida existe" "passo 1" existe_usuario dona-cida
checar "Usuário rafa existe" "passo 1" existe_usuario rafa
checar "Grupo produtores existe" "passo 2" existe_grupo produtores
checar "Grupo devs existe" "passo 2" existe_grupo devs
checar "dona-cida está em produtores" "passo 3" usuario_no_grupo dona-cida produtores
checar "rafa está em devs" "passo 3" usuario_no_grupo rafa devs

# Meus erros

Regra de bolso: tem `when calling the XYZ operation`? A AWS respondeu (☁️). Tem o bloco `usage: aws ...` e nenhuma operação? O CLI barrou antes de sair (🖥️).

| Erro | Onde nasceu | Causa | Como resolver |
|---|---|---|---|
| `ParamValidation` (invalid choice) | 🖥️ CLI | escrita errada do comando (`stss`, sobrou um s) | escrever corretamente o comando |
| `ParamValidation` (arguments are required) | 🖥️ CLI | faltou indicar o argumento, no caso `--name` | indicar o argumento |
| `ParameterNotFound` | ☁️ AWS | o parâmetro não existia | garantir que o parâmetro existe, ou criar antes de buscar |
| `ParameterAlreadyExists` | ☁️ AWS | `put-parameter` num nome que já existe; a AWS não sobrescreve sem você pedir | usar `--overwrite`, de forma consciente |
| `NoCredentials` (Unable to locate credentials) | 🖥️ CLI | sem chave, o CLI não consegue assinar (SigV4) a requisição | rodar `source scripts/ambiente.sh` |
| `Could not connect to the endpoint URL: "https://127.0.0.1:9297/"` | 🔌 conexão | ninguém respondeu no endereço: o emulador está desligado | `bash scripts/emulador.sh` e depois `source scripts/ambiente.sh` |
| `The security token included in the request is invalid` | ☁️ AWS | credenciais velhas: o emulador religou, gerou chaves novas, e o terminal ainda usa as antigas | rodar `source scripts/ambiente.sh` de novo |

# Comece aqui

Bem-vindo à **BoraShow**, a startup de ingressos que vai sobreviver ao próximo Rock in Bora graças a você (e à AWS). ☁️🎸

Este repositório é um curso de AWS em aulas de **~30 minutos** (um pouco de teoria, muita prática). Você estuda no Windows e no Mac, alternando: o git leva o código e o progresso de uma máquina para a outra.

---

## 1. Instalação (uma vez em cada computador)

Você precisa de 5 coisas: **Git**, **Docker Desktop**, **AWS CLI v2**, **JDK 25** e **Claude Code**.

### Windows

No PowerShell (só para instalar; as aulas usam o **Git Bash**):

```powershell
winget install -e --id Git.Git
winget install -e --id Docker.DockerDesktop
winget install -e --id Amazon.AWSCLI
winget install -e --id Amazon.Corretto.25.JDK
```

Depois: reinicie, abra o Docker Desktop uma vez (espere "Engine running") e confira no **Git Bash** que `java -version` mostra 25, `aws --version` mostra `aws-cli/2.x` e `docker info` roda sem erro.

Se `java -version` mostrar outra versão, aponte o Git Bash para o JDK 25 (troque pela pasta que existir na sua máquina):

```bash
echo 'export JAVA_HOME="/c/Program Files/Amazon Corretto/jdk25.0.5_1"' >> ~/.bashrc
echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Mac

Com o [Homebrew](https://brew.sh) instalado, no Terminal:

```bash
brew install git awscli
brew install --cask docker
curl -s "https://get.sdkman.io" | bash
```

Abra o Docker Desktop uma vez pelo Launchpad. O último comando instala o SDKMAN (gerenciador de JDKs). Abra um **Terminal novo**, procure a versão 25 da Amazon (Corretto) e instale usando o identificador exato que aparecer na lista:

```bash
sdk list java | grep -i amzn
sdk install java 25.0.5.1-amzn
```

> No zsh do Mac, `#` no meio de um comando **não** é comentário: por isso os blocos do curso não têm comentários nas linhas de comando.

Confira: `java -version` (25), `aws --version`, `docker info`.

> ⚠️ **Mac de trabalho:** se você já usa AWS na empresa, o seu AWS CLI tem credenciais **reais**. Nas aulas, **sempre** rode `source scripts/ambiente.sh` antes de qualquer comando e confira que `aws sts get-caller-identity` mostra a conta `000000000000` (o emulador). O Professor Claude vai te lembrar disso.

### Claude Code (nas duas máquinas)

Siga a instalação oficial em https://claude.com/claude-code e abra o Claude Code **dentro da pasta deste repositório**. Ele lê o `CLAUDE.md` e vira o seu Professor Claude.

---

## 2. Primeira vez: git e GitHub

```bash
git init
git add -A
git update-index --chmod=+x borashow/mvnw
git commit -m "início do curso AWS BoraShow"
```

Crie um repositório vazio no GitHub e então:

```bash
git remote add origin git@github.com:<seu-usuario>/<seu-repo>.git
git branch -M main
git push -u origin main
```

O `update-index --chmod=+x` marca o `mvnw` como executável. Sem ele, no Mac o `./mvnw` daria `Permission denied`, porque o Windows não grava essa permissão.

No outro computador: `git clone` do mesmo repositório.

---

## 3. Aquecimento (uma vez em cada computador, ~10 min)

Algumas coisas demoram **só na primeira vez**. Faça antes da primeira aula, para a aula não virar espera. Com o Docker aberto, na pasta do repositório:

```bash
bash scripts/emulador.sh
cd borashow
./mvnw -q test
cd ..
```

O primeiro comando constrói a imagem do emulador e o liga. O `./mvnw -q test` baixa o Maven, as dependências e a imagem do Postgres usada nos testes. Se terminar sem erro, está tudo pronto.

---

## 4. Toda vez que for estudar

```bash
git pull
bash scripts/emulador.sh
source scripts/ambiente.sh
```

Nessa ordem: traz o que você fez no outro computador, liga a "AWS de mentirinha" (o Docker precisa estar aberto) e aponta este terminal para ela.

Depois abra o Claude Code na pasta e digite **`/aula`** (ou diga "bora pra aula"). Ele lê o bloco **📍 Estado atual** do `PROGRESSO.md`, te diz onde você parou e retoma dali. Se a aula anterior ficou incompleta, ele termina ela antes de passar para a próxima.

No fim da aula, o Professor Claude te guia no commit:

```bash
git add -A && git commit -m "aula 00.01: ambiente pronto" && git push
```

**Vai parar?** Digite **`/parar`** (ou diga "vou parar por hoje") antes de fechar. O professor anota no `PROGRESSO.md` onde você parou e o que falta, e sugere um commit como `aula 01.03 (em andamento): parei no passo 4`. Faça o `git push` se for continuar no outro computador.

---

## 5. Colinha rápida

| Quero... | Comando |
|---|---|
| ligar / desligar o emulador | `bash scripts/emulador.sh` / `bash scripts/emulador.sh parar` |
| saber se está ligado | `bash scripts/emulador.sh status` |
| apontar o terminal para ele | `source scripts/ambiente.sh` |
| corrigir a aula 01.02 | `bash scripts/verificar.sh 01.02` |
| recriar o que fiz antes da aula 01.02 | `bash scripts/restaurar.sh 01.02` |
| rodar o BoraShow | `cd borashow && ./mvnw spring-boot:run` |
| rodar os testes | `cd borashow && ./mvnw test` |

**Por que existe o `restaurar.sh`?** O emulador guarda tudo só na memória: desligou, apagou. E o outro computador nunca teve seus recursos. O código está no git; os recursos da AWS são recriados pelo script.

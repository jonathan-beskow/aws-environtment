# 00.01 · Bem-vindo à BoraShow

> ⏱️ ~20 min · 🎯 Entender o que é a nuvem e ligar a sua "AWS de mentirinha"

## 🎫 O ticket

> **BORA-0** · de: Dona Cida (PO)
>
> "Seja bem-vindo! No último Rock in Bora o nosso site caiu 3 vezes em 10 minutos, e o Cambista Robô comprou metade da pista. 😤
> O Rafa (CTO) decidiu: vamos para a AWS. Seu primeiro trabalho é montar o laboratório. E nada de gastar dinheiro, viu?"

## ☁️ Nuvem em 3 minutos

- **Antes:** a empresa comprava servidores, colocava numa sala e torcia. Pico de vendas → servidor cai.
- **Nuvem:** você **aluga** computação, armazenamento, filas, bancos... e paga pelo uso. Liga e desliga em minutos.
- **AWS** é o maior provedor de nuvem: uns 200 serviços. Neste curso você vai dominar os ~20 que mais aparecem no dia a dia de um dev.
- **Região** é um grupo de datacenters numa área geográfica: `sa-east-1` (São Paulo), `us-east-1` (Virgínia, EUA).
- **Zona de disponibilidade (AZ)** são datacenters separados *dentro* da região, com energia e rede independentes.
- **Tudo na AWS é uma API.** O site (console), o terminal (AWS CLI) e o seu código Java (SDK) chamam as mesmas APIs HTTP.

☕ **Ponte Java:** pense na AWS como centenas de `@RestController` mantidos pela Amazon. O AWS CLI é um `curl` que já sabe montar e assinar essas requisições.

> ✋ **Pare e pense:** se a BoraShow rodasse numa única AZ e esse datacenter ficasse sem energia, o que aconteceria com as vendas?

## 🧪 A sua AWS de mentirinha

Vamos usar o **AWS Emulator**, ferramenta oficial da AWS que roda dentro do Docker na sua máquina. Ele responde como a AWS de verdade, com uma conta fictícia (`000000000000`) e **sem custo nenhum**.

Detalhe importante: ele guarda tudo **só na memória**. Desligou, esqueceu.

## ⌨️ Mão na massa

**1. Abra o terminal** na pasta do repositório.
- Windows: **Git Bash** (clique direito na pasta → "Open Git Bash here").
- Mac: **Terminal**, e `cd` até a pasta.

**2. O Docker está acordado?**

```bash
docker info
```

Se der erro, abra o Docker Desktop e espere ele ficar pronto.

**3. Ligue o emulador:**

```bash
bash scripts/emulador.sh
```

Se você fez o aquecimento do `COMECE-AQUI.md`, liga em segundos. (Se não fez, ele constrói a imagem agora e leva alguns minutos: aproveite para reler a parte da nuvem.) No Docker Desktop vai aparecer um container chamado `aws-emulator`.

**4. Aponte este terminal para o emulador:**

```bash
source scripts/ambiente.sh
echo $AWS_ENDPOINT_URL
```

`source` roda o script **dentro do terminal atual**, para as variáveis ficarem valendo. Com `bash scripts/ambiente.sh` elas sumiriam quando o script acabasse.

**5. Seu primeiro "oi" para a AWS:**

```bash
aws sts get-caller-identity
```

> ✋ **Checkpoint:** apareceu `"Account": "000000000000"`? Então você acabou de chamar uma API da "AWS". 🎉

## 💥 Quebre de propósito

Desligue o emulador e tente de novo:

```bash
bash scripts/emulador.sh parar
aws sts get-caller-identity
```

Leia o erro com calma. O que ele está dizendo? Agora conserte:

```bash
bash scripts/emulador.sh
source scripts/ambiente.sh
aws sts get-caller-identity
```

> 💡 **Lição:** toda vez que o emulador religa, as credenciais dele mudam. Por isso o `source scripts/ambiente.sh` vem **sempre** depois de ligar o emulador, e também em todo terminal novo.

## ✅ Verificar

```bash
bash scripts/verificar.sh 00.01
```

## 🧠 3 perguntas

1. Qual a diferença entre região e zona de disponibilidade?
2. Console, CLI e SDK: o que eles têm em comum por baixo dos panos?
3. O emulador esquece tudo quando desliga. Por que isso pode até ser bom para quem está estudando?

## 📦 Commit

1. No `DIARIO.md`, escreva uma linha com o que você aprendeu hoje, com as suas palavras.
2. Commit (o repositório git foi criado na seção 2 do `COMECE-AQUI.md`):

```bash
git add -A && git commit -m "aula 00.01: laboratório pronto"
```

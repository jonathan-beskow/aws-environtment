# Certificados e TLS de bolso

A colinha para o que apareceu na 00.06 (`PKIX path building failed`) e vai voltar sempre que um cliente HTTPS reclamar de confiança.

## A ideia em uma frase

HTTPS = HTTP dentro de um túnel **TLS**. Antes de qualquer byte da sua requisição passar, o cliente pergunta ao servidor: **"prova que você é quem diz ser"**. A prova é o **certificado**.

## O aperto de mão (handshake), resumido

1. O cliente abre a conexão e diz qual host quer (`127.0.0.1`, `sts.us-east-1.amazonaws.com`...).
2. O servidor manda o **certificado** dele: nome(s) que ele atende (SAN), chave pública, validade e **quem assinou** (o *issuer*).
3. O cliente sobe a **cadeia**: quem assinou esse certificado? E quem assinou o assinante? Até chegar numa **CA raiz**.
4. Essa raiz está na **lista de confiança** do cliente (o *truststore*)? E o nome do certificado bate com o host pedido? E a data está válida?
5. Tudo ok: as chaves de sessão são combinadas e a requisição HTTP (já assinada com SigV4) segue cifrada.
   Algo falhou: a conexão morre **aqui**. A AWS (ou o emulador) nunca chega a ver a sua requisição.

## Vocabulário

| Termo | O que é | Não confundir com |
|---|---|---|
| Certificado | "RG" do **servidor**: nome + chave pública + assinatura de quem garante | Access key, que é a credencial **sua** (cliente) para a AWS |
| CA (autoridade certificadora) | Quem assina certificados e "garante" por eles (ex.: Amazon Trust Services) | O servidor em si |
| Autoassinado | Certificado cujo *issuer* é ele mesmo: ninguém de fora garante | Certificado inválido (ele é válido, só não é **confiável** por padrão) |
| Truststore | A lista de CAs em que um programa confia. Java: `$JAVA_HOME/lib/security/cacerts` | Keystore, que guarda a chave **privada** de quem serve TLS |
| PEM | Formato texto (`-----BEGIN CERTIFICATE-----`), usado por Python, curl e o AWS CLI | P12 |
| PKCS#12 (`.p12`) | Formato binário de "pacote" de certificados/chaves, que o Java lê como truststore | PEM |
| PKIX | O algoritmo do Java que valida a cadeia até uma CA confiável | Erro de credencial |

## No nosso laboratório

- O emulador gera um certificado **autoassinado novo a cada vez que liga** (`CN=rcgen self signed cert`, SAN `localhost`, `127.0.0.1`, `::1`), e deixa cópias dele em `~/.aws/emulator/9297/`: `ca.pem` e `truststore.p12`.
- **AWS CLI (Python):** confia porque o `ambiente.sh` exporta `AWS_CA_BUNDLE=.../ca.pem`.
- **Java:** confia porque o perfil Maven `emulador` passa `-Djavax.net.ssl.trustStore=.../truststore.p12` para a JVM dos testes e do `spring-boot:run`. Ele liga sozinho quando a variável `BORA_EMULADOR_DIR` existe.
- Por que não colocar isso para todo Java da máquina? Porque o `trustStore` **substitui** o `cacerts` padrão: o próprio Maven deixaria de confiar no Maven Central.
- **Na AWS real** nada disso é necessário: os certificados da AWS são assinados por CAs que já vêm no `cacerts` do Java e no sistema operacional.

## Sintoma → camada

| Mensagem | Camada | Significa |
|---|---|---|
| `PKIX path building failed` / `unable to find valid certification path` | TLS (transporte) | o Java não confia no certificado; a requisição nem saiu |
| `No subject alternative DNS name matching host.docker.internal found` (ou `...matching IP address ...` para IP) | TLS | o certificado não vale para aquele host: o SAN do emulador só cobre `localhost`, `127.0.0.1` e `::1` |
| `SSL: CERTIFICATE_VERIFY_FAILED` (CLI/Python) | TLS | o mesmo PKIX, versão Python: falta o `AWS_CA_BUNDLE` |
| `InvalidClientTokenId` (no S3: `InvalidAccessKeyId`) | identidade (AWS respondeu) | o TLS funcionou; a **access key** não existe (o emulador religou e o terminal ainda tem as chaves antigas? Rode `source scripts/ambiente.sh` de novo) |
| `SignatureDoesNotMatch` | identidade (AWS respondeu) | o ID existe, mas a assinatura não bate: secret errado |
| `AccessDenied` | autorização (AWS respondeu) | quem você é está certo; a policy não deixa |

## Veja você mesmo (só leitura)

```bash
echo | openssl s_client -connect 127.0.0.1:9297 -servername localhost 2>/dev/null | openssl x509 -noout -subject -issuer -ext subjectAltName
```

Repare que `subject` e `issuer` são iguais: é isso que "autoassinado" quer dizer.

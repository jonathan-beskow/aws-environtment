# 00.01 · Notas do professor

## Objetivo
O aluno sai com o emulador ligando, o terminal apontado para ele e o modelo mental "nuvem = APIs alugadas; região ⊃ AZs".

## Condução
- Primeira aula: capriche no acolhimento e apresente a turma (Dona Cida, Rafa, Cambista Robô) em 2 linhas.
- O build da imagem na primeira vez pode levar de 3 a 10 minutos. Aproveite para fazer a pergunta da AZ e explicar "tudo é API" com calma.
- Antes do passo 5, pergunte o que ele acha que vai aparecer.

## Respostas
- **Pare e pense (AZ):** as vendas parariam. Por isso aplicações sérias rodam em 2 ou mais AZs (alta disponibilidade). Vamos voltar a isso no módulo de redes.
- **Quebre de propósito:** na prática (testado 2026-12-19, Windows) aparece `NoCredentials: Unable to locate credentials. You can configure credentials by running "aws login"`. Ao desligar, o arquivo `emulator_credentials` some, e o CLI falha antes de tentar a rede (precisa assinar a requisição). Se o arquivo ainda existisse, viria `Could not connect to the endpoint URL`. **Alerte: não rodar `aws login`** (configura credenciais reais). O erro é uma proteção: o terminal está amarrado ao arquivo do emulador.
- **P1:** região = área geográfica com vários datacenters; AZ = datacenter(s) isolado(s) dentro da região.
- **P2:** todos chamam a mesma API HTTP da AWS, com requisições assinadas (SigV4).
- **P3:** dá para errar à vontade e recomeçar do zero sem custo nem lixo acumulado. Também obriga a automatizar (scripts, depois IaC), um hábito profissional.

## Erros comuns
| Sintoma | Causa | Dica |
|---|---|---|
| `O Docker não está rodando` | Docker Desktop fechado | abrir e esperar "Engine running" |
| Build falha baixando o RPM | rede/proxy | rodar de novo; ver `bash scripts/emulador.sh logs` |
| `source: not found` / variáveis vazias | rodou `bash scripts/ambiente.sh` ou `sh` | usar `source` |
| `get-caller-identity` mostra **outra conta** | `ambiente.sh` não foi carregado e o Mac tem credenciais reais | PARE. Explique o risco e rode `source scripts/ambiente.sh` |
| Mac Apple Silicon: build falha | arquitetura | conferir `uname -m` dentro do build (deve ser aarch64); avisar se o RPM arm não existir |

## XP
+100 pela aula; +25 se não pediu dica.

# Progresso

**Nível:** 🐣 Estagiário · **XP:** 300 / 1.500

## 📍 Estado atual
_(o Professor Claude atualiza este bloco no fim de TODA sessão, mesmo no meio de uma aula, antes do commit)_

- **Aula atual:** 00.03, Filtrando respostas com `--query`
- **Status:** não iniciada
- **Onde parou:** -
- **Pendências do verificar:** -
- **Perguntas finais:** não feitas
- **Última sessão:** 2026-12-19 (máquina: Windows)

> Status possíveis: `não iniciada` · `em andamento` · `concluída`. Uma aula só fica `concluída` quando o `verificar.sh` dá tudo ✅ **e** as 3 perguntas foram feitas. Aí a "Aula atual" passa para a próxima, com status `não iniciada`.

## Módulos
- [ ] M00: Boas-vindas e laboratório (2/7)
- [ ] M01: IAM (0/7)

## Aulas
| Aula | Data | Máquina | Verificar | Perguntas | Dicas | Desafio | XP |
|---|---|---|---|---|---|---|---|
| 00.01 | 2026-12-19 | Windows | ✅ 2/2 | 3 parciais (P2 refeita) | 0 | - | 125 |
| 00.02 | 2026-12-19 | Windows | ✅ 4/4 | 3 ✅ (P1 após dica) | 0 | 🟢🟡 | 175 |

## Pilha de revisão
_(perguntas que você errou voltam aqui e aparecem nos aquecimentos)_

- (00.01) Console, CLI e SDK: o que têm em comum? → os três são clientes da **mesma API HTTP** da AWS, com requisições assinadas (SigV4).
- (00.01) Região vs. AZ: lembrar o *porquê* (região = geografia/latência/lei; AZ = isolamento de falha, energia e rede independentes).
- (00.02) Por que `!!!` dentro de aspas duplas no bash estraga o valor? → *history expansion*: `!!` vira o comando anterior; texto literal vai em aspas simples.

## Badges
_(ainda nenhuma)_

## Notas do professor
_(o Professor Claude anota aqui como você aprende melhor: ritmo, onde trava, o que funciona)_

- 2026-12-19: pediu explicitamente correção sem "passar a mão na cabeça". Feedback direto funciona. Lê erros bem (interpretou o NoCredentials sozinho). Tende a responder pela estrutura e esquecer o *porquê*: cobrar a motivação dos conceitos. Pula palpites; insistir de leve.
- 2026-12-19 (00.02): rápido e autônomo, adianta passos e desafios sozinho; deixa perguntas de checagem para trás (precisou ser lembrado 3x da do ARN). Caiu no `!!` do bash duas vezes. 🔴 (SecureString) ficou opcional, não feito.

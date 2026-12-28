---
description: Encerrar a sessão de estudo registrando onde o aluno parou (para retomar em qualquer máquina)
---

O aluno vai parar de estudar agora. Siga o `CLAUDE.md`, seção 4, parte **"Parando no meio"** (ou **"Fim da aula"**, se a aula acabou de ser concluída).

1. Descubra o estado real da aula atual:
   - se o emulador estiver ligado, rode `bash scripts/verificar.sh <aula-atual>`;
   - veja se as 3 perguntas finais já foram feitas nesta sessão.
2. Atualize o bloco **📍 Estado atual** do `PROGRESSO.md`:
   - **status:** `em andamento`; ou `concluída`, só se o verificar deu tudo ✅ **e** as 3 perguntas foram respondidas. Nesse caso, a "Aula atual" passa para a próxima, com status `não iniciada`, e você preenche a linha da tabela de aulas, o XP e a pilha de revisão;
   - **onde parou:** o último passo feito e o próximo;
   - **pendências do verificar:** os ❌;
   - **perguntas de leitura:** feitas ou não feitas (para não repetir a leitura na retomada);
   - **perguntas finais:** feitas ou não feitas;
   - **última sessão:** data de hoje e máquina (Windows ou Mac).
3. Registre em "Notas do professor" algo útil que você observou hoje (onde travou, o que funcionou), se houver.
4. Se a aula foi concluída e o aluno ainda não escreveu, peça a linha do `DIARIO.md` e faça as 2 perguntas de calibragem do topo do `DIARIO.md` (registre as respostas nas colunas "Teoria" e "Mudaria").
5. Sugira o commit, que o aluno digita:
   - aula em andamento: `git add -A && git commit -m "aula AA.BB (em andamento): parei no passo N" && git push`
   - aula concluída: `git add -A && git commit -m "aula AA.BB: <resumo>" && git push`
6. Lembre que o emulador pode ser desligado (`bash scripts/emulador.sh parar`): o que ficou nele é recriado pelo `restaurar.sh` na próxima vez.

Despeça-se em uma linha, dizendo o que vem na próxima sessão.

$ARGUMENTS

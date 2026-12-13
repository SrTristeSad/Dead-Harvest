# Dead Harvest 0.55 — Travas de portas e portões

- Shift+G alterna a trava de portas de madeira, reforçadas e portões fechados.
- G respeita a trava; o jogador precisa destrancar antes de abrir.
- Verificações existentes de propriedade, alcance e modo de jogo continuam valendo.
- A trava não pode ser acionada em uma porta aberta ou em movimento.
- Reparos, dano, HP, sustentação e navegação não são alterados.
- Interface contextual indica o estado e o comando correspondente.
- Salvamento 19: campo opcional no registro da peça; versões 9–18 permanecem legíveis e peças antigas começam destrancadas.
- Decisão provisória: trava interna gratuita, sem sistema de chaves, códigos ou arrombamento; não há alteração de IA nem de multiplayer.

## Validação

Teste `tests/door_locks_055_test.gd` cobre estados, registros antigos, bloqueio, propriedade, alcance e dano. Execução no Godot pendente.

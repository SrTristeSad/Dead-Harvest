# Dead Harvest 0.33 — Baús e veículos

## Atualização 0.33

- F2 e F1: os baús e porta-malas aceitam todos os 20 tipos de recursos em pilhas, incluindo sementes, vegetais, peixes, ovos e mudas. Retiradas são parciais e limitadas pelo espaço real das mãos/mochila. O restante permanece no armazenamento.
- Equipamentos são guardados e retirados individualmente, preservando material e desgaste. Armas guardadas são descarregadas no mesmo recipiente; se o carregador e a arma não couberem, nada é transferido. Armas continuam únicas por modelo.
- Mantidas as capacidades anteriores em unidades: baú 240, veículos 120/100/360 conforme modelo; ferramentas e armas contam como uma unidade cada. Os recipientes ainda não usam uma grade de slots. A tela mostra espaços usados na mochila e o total guardado.
- O acesso a baús é validado por identidade e distância; o menu fecha quando o jogador sai do alcance. O salvamento 17 aceita versões 9–17 e conserva quantidades antigas válidas, mesmo acima da capacidade.
- Novo teste `tests/storage_slots_033_test.gd`: retirada parcial, recursos agrícolas, desgaste, munição, limite de armazenamento e persistência de payload. Godot indisponível neste ambiente; compilação e testes de execução pendentes.


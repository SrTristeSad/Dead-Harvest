# Dead Harvest 0.52 — Portas funcionais

- Peça nova de parede com porta (ID 9), 14 madeiras e 150 HP, disponível nos três andares sob as regras de suporte existentes.
- G alterna a porta sem custo; colisão e navegação acompanham as posições fechada e aberta a 90 graus. Verificação conservadora do arco bloqueia personagens, veículos e outras peças estruturais.
- Entradas abertas antigas e portões mantêm IDs, comportamento e custo. A porta sustenta pisos/tetos como uma parede.
- Estado aberto/fechado salvo no campo existente das peças (formato 18). Versões antigas não reconhecem a nova peça; faça backup antes de voltar a uma versão anterior.
- Sons de portão reutilizados. A mudança de posição é imediata, não animada. A verificação de obstáculos ainda não cobre todos os móveis/objetos do cenário.
- Corrigido o espaçamento de chaves de prévia para as dez peças; mantidos os índices anteriores.
- Teste `tests/doors_052_test.gd`: geometria, colisão, suporte, abertura, bloqueio, fechamento e custo. Execução pendente: Godot indisponível neste ambiente. Nenhuma validação visual ou de salvamento em execução realizada.

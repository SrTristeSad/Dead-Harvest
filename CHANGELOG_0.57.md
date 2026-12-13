# 0.57 — Destaque visual de interação

- Camada dourada translúcida, reutilizável, sem alterar o material principal dos modelos.
- O alvo vem da mesma decisão que a dica contextual: caixa, veículo, móvel, peça estrutural ou recurso registrado. Não são realçados terreno, inimigos ou objetos atrás do primeiro obstáculo sólido.
- A profundidade permanece habilitada. Overlays existentes não são substituídos; a camada é removida ao trocar de alvo ou sair da interação. A verificação de mira mantém a frequência anterior de 10 Hz; a remoção por mudança de modo ocorre no próximo quadro de física.
- Menus, modo construção, condução, personagem morto, cursor solto e pesca ativa suprimem o efeito. Recursos esgotados, caixas recolhidas, peças destruídas e móveis desmontados limpam o destaque imediatamente.
- Sem novas colisões, luzes, mudanças de mecânica ou alterações ao formato de salvamento 19.
- Cor e opacidade provisórias, sem configuração de acessibilidade individual nesta versão. O efeito não é um contorno e não foi validado visualmente no motor.

## Validação

Testes de seleção estendidos em `tests/interaction_056_test.gd`; testes de aplicação, troca, preservação e remoção do overlay em `tests/interaction_highlight_057_test.gd`. Execução no Godot pendente (motor indisponível no ambiente).

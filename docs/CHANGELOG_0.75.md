# Dead Harvest 0.75 — Atividade dos zumbis e cenário

- Economia de aquisição visual para zumbis ociosos em modo solo: entrada acima de 56 m e saída a 46 m, com margem adicional sobre o alcance de visão. Não se aplica a chefes, combate, investigação, retorno, raids ou rede legada. Movimento, colisão, timers e saúde continuam a cada tick físico.
- Recálculo de rotas de passeio distantes a cada cerca de dois segundos, em vez de 0,65–0,85 s. Alteração da grade, destino ou bloqueio continuam invalidando caminhos. Ao despertar, busca e rota voltam imediatamente ao ritmo normal.
- Animações de zumbis distantes/ociosos em modo manual a cerca de 12 Hz, preservando tempo acumulado e restaurando modo original quando necessário. Ruído e dano despertam imediatamente; clipes e combate não mudam.
- Oito malhas naturais reutilizadas por escala de instância: tronco, três níveis de pinheiro, copa redonda, pedra, arbusto e corpo mineral. Materiais de cores fixas compartilhados. Colisões independentes, dimensões, cores, seeds, recursos e regeneração preservados.
- Testes de cadência, histerese, despertar, percepção real, geometria e reuso de malhas integrados à validação. Nenhuma medição de FPS ou memória foi realizada no Windows; os testes medem operações e recursos compartilhados, não desempenho gráfico real.

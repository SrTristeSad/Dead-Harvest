# 0.62 — Caminhos rurais

- Layout 4 para partidas novas: mesmas posições dos locais do layout 3, com caminhos determinísticos em malha de 2 m. A* cardinal usa terrenos secos, distância das construções existentes e penalidade de altitude; pode deixar trechos isolados quando não existe conexão seca.
- Caminhos com largura nominal de 4 m, bordas suavizadas e textura de terra no shader de terreno. A máscara R8 de 480 × 480 também alimenta o minimapa. Não há novos corpos físicos nem alteração de alturas.
- Vegetação, rochas, minerais e veículos gerados evitam o corredor quando possível. Construção, plantio, navegação dos zumbis e física dos veículos continuam funcionando pelas regras anteriores; sem bônus de velocidade ou bloqueio de construção nas estradas.
- Formato de salvamento 20: layout 4 é regenerado a partir da semente, layouts 1–3 conservam a geração antiga. Novos caminhos não são inseridos em partidas anteriores.
- Limitações: sem pontes, sem garantia de conectividade total e sem asfalto; largura, cor e tolerância de inclinação provisórias. Testes de determinismo, geometria, áreas secas e máscara adicionados, ainda não executados no Godot.

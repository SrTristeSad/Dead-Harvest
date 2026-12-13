# 0.56 — Interações pela mira

- No modo sobrevivência local, caixas de itens e veículos exigem mira direta e alcance. A seleção compara o primeiro impacto físico com caixas virtuais de coleta, sem alterar a física dos itens.
- E e F1 usam a mesma seleção de veículo; T usa a caixa selecionada. A saída do veículo continua independente da mira.
- Móveis usam a mesma consulta, com avisos contextuais para os controles existentes. Colisores de personagens e obstáculos também bloqueiam a consulta.
- Portas e portões abertos podem ser selecionados pelo vão se não houver outro objeto interativo diretamente mirado e o raio não encontrar obstáculo antes do vão. H, G e Shift+G usam o mesmo alvo.
- Oculta dicas quando menus estão abertos ou jogador morreu. E não aciona veículos com cursor liberado.
- Pesca conserva prioridade do aviso de fisgada. Controles e formato de save 19 inalterados. Caminhos de interação legados de rede preservados.
- Teste novo de geometria, seleção e oclusão; execução no Godot pendente. O tamanho virtual da caixa é provisório.

# Dead Harvest 0.73 — Interface de sobrevivência

- HUD separado em componente de apresentação, com barras de vida, saciedade, hidratação, progresso de nível, durabilidade de ferramenta e colete equipado.
- Identificação do item selecionado, munição/recarga, modo construção ou veículo; capacidade física ocupada, pontos de habilidade e avisos contextuais.
- Avisos visuais com limites de 25% para necessidades e 20% para durabilidade; nenhuma mudança nos efeitos de sobrevivência. Aviso de espaços livres não significa necessariamente que todas as pilhas estão cheias.
- Painel de interação com quebra automática de texto, nome de suprimentos/locais, veículos, móveis e quantidades restantes nos recursos, preservando a mesma seleção por mira e alcance. Oculta quando não há dica; não captura o mouse.
- Mantidos os atalhos, inventário, catálogo de fabricação, minimapa, modelos, progressão e formato de salvamento 21.
- Testes de valores, atualização, alertas, ausência de mutação, interação física e integração no mundo adicionados ao fluxo Godot. Validação visual e desempenho em Windows ainda requerem avaliação manual.

## Validação confirmada
Godot 4.6.2: 179 scripts, zero falhas; 22 regressões, 17 verificações do HUD e 92 verificações de mundo aprovadas. https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49179113443 . Aparência e desempenho no Windows pendentes.

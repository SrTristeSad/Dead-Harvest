# Dead Harvest 0.69 — Abrigo e fabricação visual

- Substituídas partículas de chuva sem colisão por gotas em MultiMesh, com raycast vertical no nascimento/reaproveitamento para parar sobre superfícies sólidas. Mantém chuva exterior visível de dentro da casa, sem desligar todo o clima.
- Grade de fabricação por categorias: base e mochila, ferramentas, armas, proteção, alimentação. Ícones, materiais disponíveis/necessários, requisitos de estação, nível, conhecimento e capacidade, seleção e quantidade de ferramentas.
- Bancada, baú, cama, fornalha e dispositivos elétricos aparecem no catálogo. Modo de posicionamento com prévia translúcida, confirmação e cancelamento gratuito. Os atalhos existentes e o catálogo reutilizam a mesma rotina de validação/pagamento.
- Nenhum custo de receita existente alterado, nenhum novo tipo de item ou formato de salvamento. Móveis ainda são construídos diretamente no mundo, não carregados como itens; solo plano ou piso próprio livre.
- Quatro novos ícones SVG próprios. Nenhum pacote externo.
- Testes de catálogo, superfícies de chuva e posicionamento adicionados à validação Godot; resultados registrados após execução. Avaliação visual e desempenho gráfico no Windows pendentes.

## Validação confirmada
- Godot 4.6.2: 171 scripts verificados, nenhuma falha; 12 testes de regressão e 74 verificações de mundo/salvamento aprovados.
- Teste físico de cobertura plana e inclinada: gotas permanecem acima da superfície de colisão; exterior e remoção de cobertura verificados.
- Catálogo: referências de ícones e receitas existentes verificadas; interface de grade, início/cancelamento de posicionamento, rejeição inválida e pagamento de bancada/baú verificados em mundo real.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49176098749 . O teste headless não comprova aparência, interação manual com mouse ou desempenho gráfico no Windows. A altura de colisão de cada gota é atualizada ao gerar novas gotas.

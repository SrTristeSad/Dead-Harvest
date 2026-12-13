# Dead Harvest 0.77 — Primeiros passos

- Guia opcional em sete etapas: mochila, picareta de madeira, picareta de pedra, bancada, baú, fogueira e cama. A sequência considera os dois espaços iniciais e as receitas existentes.
- Materiais e comandos contextuais; indicação de ferramenta ausente/desgastada e espaço insuficiente. Fome/sede críticas têm prioridade durante o guia. Sem recompensa extra, alteração de custo ou restrição ao jogador.
- Painel abaixo do minimapa, ocultado ao abrir interfaces, construir, dirigir ou finalizar o guia. Diário exibe todos os passos e conquistas originais.
- Marcos persistidos em campo opcional starter_guide; saves anteriores inferem progresso de equipamento, móveis e conquistas. Formato 21 preservado. O guia registra conquistas passadas, não exige reconstrução se um móvel for removido.
- Teste de progressão com receitas reais, restauração, migração, avisos e ausência de mutação. Smoke test verifica interface e salvamento/recuperação. Qualidade visual e facilidade de uso em uma partida manual ainda precisam ser avaliadas.

## Validação confirmada
- Godot 4.6.2: 189 scripts verificados, nenhuma falha; 29 testes de regressão aprovados.
- Guia: 23 verificações, zero falhas, incluindo receitas reais da mochila e picaretas, avanço das etapas, avisos, legado e persistência.
- Smoke test de mundo e recuperação de salvamento: 104 verificações, nenhuma falha, incluindo painel inicial e registro/recuperação de marcos.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49180772998 . Testes headless não comprovam aparência ou facilidade de uso de uma partida manual, nem desempenho gráfico no Windows.

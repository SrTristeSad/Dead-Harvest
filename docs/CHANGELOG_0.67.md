# Dead Harvest 0.67 — Eventos de exploração

- Até três esconderijos únicos por mundo; escolha determinística de locais próximos a construções abandonadas. Não altera layouts ou recompensas originais, incluindo mundos já salvos.
- Dois esconderijos comuns e um protegido por dois zumbis, conforme locais disponíveis. Suprimentos reaproveitam os recursos e limites de inventário existentes. Eventos não são acionados enquanto o jogador dirige, usa menus ou está invulnerável.
- Busca espacial limitada, excluindo obstáculos, áreas alagadas, construções do jogador e posições muito próximas ao personagem; caixas fora dos caminhos.
- Marcador verde no minimapa para esconderijos revelados. Os guardas não entram na fila normal de respawn. Limite de 18 inimigos ativos/pendentes para novos guardas.
- Formato 21 preservado com campos opcionais de eventos e identificação da caixa. Guardas sobreviventes de caixas ainda presentes são restaurados quando há posição segura; não se restauram inimigos mortos ou guardas de caixas já esvaziadas.
- Correção anterior de inferência GDScript em `world.gd` (commit 0bce8b8).
- Teste adicionado: `godot --headless --path . -s tests/exploration_events_067_test.gd`. Revisão estática e verificação de arquivos efetuadas; compilação e execução no Godot não realizadas neste ambiente.
- Nenhum asset novo ou script de publicação adicionado. Tag depende de criação autenticada no GitHub.

## 0.67.1 — Revisão de estabilidade

- Tipagem explícita em expressões que recebem valores de scripts ou objetos dinâmicos, mantendo os tipos e cálculos pretendidos.
- Preservadas as correções anteriores de `engine_running` e do conflito de nome `ease()`.
- Restauração de guardas tenta uma posição alternativa segura quando a posição original está ocupada ou próxima ao jogador; entradas inválidas são descartadas.
- Teste de regressão de restauração e comparação aproximada de coordenadas dos móveis.
- Novo teste de carregamento/compilação de todos os scripts, após importar os recursos do projeto.
- Auditoria estática dos 66 scripts de jogo e dos caminhos literais de preload/load, sem referências ausentes identificadas. Godot indisponível no ambiente de edição; execução e compilação reais pendentes.
- Sem mudanças nos layouts, assets, estrutura de inventário ou formato 21 de salvamento.

- A primeira execução real no Godot 4.6.2 pelo GitHub Actions detectou um teste de cidade obsoleto (`TOWN` e `SHOPS`). O teste histórico foi atualizado para validar locais de exploração offline; 164 dos 165 scripts haviam carregado sem falha. Nova execução necessária para validar a correção e os testes de regressão.

- Validação real no Godot 4.6.2 concluída: 165 scripts verificados, zero falhas; seis testes de regressão aprovados (settlement, consumo, interiores, veículos de estrada, casas rurais e eventos). Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49174252029 . Adicionado smoke test de mundo e salvamento ao fluxo de validação; resultado dessa etapa separado da verificação já concluída.

- O primeiro smoke test real iniciou e recarregou o mundo, mas encontrou três falhas em fixtures de munição/mineração: a versão moderna começa sem mochila e sem picareta. O teste agora fabrica uma mochila e fornece a ferramenta antes de verificar as receitas, mantendo as verificações de custos e alcance. Identificado e corrigido também o feedback incorreto de falta de ferro quando o inventário está cheio: regra, botão e mensagem compartilham a mesma validação de capacidade. Acrescentado teste que verifica recusa sem custo e fabricação quando o consumo de ferro libera o slot. Nova execução real necessária para confirmar os resultados.

- Resultado final confirmado no Godot 4.6.2: 165 scripts carregados, nenhuma falha de compilação; sete testes de regressão aprovados; smoke test de 61 verificações, nenhuma falha, incluindo geração do mundo, inventário físico, bancada, mineração, veículos e salvamento/restauração. A última correção do teste seleciona a ferramenta pelo inventário real. Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49174613814. Avaliação visual e desempenho em Windows pendentes.

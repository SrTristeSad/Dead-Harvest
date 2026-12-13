# Dead Harvest 0.74 — Otimização da apresentação

- Cadência independente para o minimapa, aproximadamente 12 atualizações por segundo, sem acumular vários desenhos após uma pausa.
- Reticle compara geometria visual por modo (mira, mineração, direção, recarga); estados visuais idênticos não solicitam redesenho. Configuração de cor, tamanho e estilo continua invalidando o cache. Sem alterações no raio de mira.
- Cache local de reconciliação do inventário físico, com comparação exata de todos os campos usados por CARRY.sync e cópia profunda após a atualização. Mudanças em pilhas, ferramentas, mochila, armas, coletes, capacidade, seleção e totais são detectadas. Nenhuma alteração à função de sincronização original ou às receitas.
- Reutilização de dois StyleBoxFlat para os cartões de inventário; detalhes ocultos deixam de receber atualizações de texto e botões por quadro. A abertura ainda força atualização completa.
- Testes de contagem de redesenhos, equivalência de sincronização com o algoritmo original e regressão de inventário. Integração no smoke test.
- Não altera formato de salvamento, IA, regras de jogo, renderização 3D ou recursos. Contagens de operações não são medições de FPS; desempenho real no Windows e aparência ainda precisam de avaliação manual.

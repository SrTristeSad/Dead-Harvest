# Dead Harvest 0.68 — Distribuição de recursos

## Melhorias
- Planejamento determinístico dos depósitos minerais independente do RNG de combate, veículos e cenário.
- Pequenos veios com até três depósitos, espaçamento mínimo de quatro metros entre quaisquer minerais e preferência de carvão por floresta/bosque, ferro e cobre por bosque/campo.
- Reposição de quotas em pontos individuais válidos quando um veio não couber. Sem fallback que coloque depósitos na origem ou em posições inválidas; terrenos excepcionalmente ocupados podem ter menos depósitos.
- Alvos iniciais de quatro ferros, dois carvões e um cobre no raio de 19–36 metros; o restante fica distribuído pelo mapa.
- Até três árvores e duas pedras suplementares se a geração existente não fornecer fontes suficientes entre 10 e 28 metros da origem. Fontes existentes têm prioridade, sem reconstruir as florestas.
- Reutilizados modelos, colisões, regeneração, custos e capacidade de coleta já existentes.

## Compatibilidade
- Campo opcional resource_layout no formato 21: mundos existentes sem o campo permanecem em layout 1; novos mundos usam layout 2. Coordenadas naturais reproduzidas antes de restaurar construções e recursos. Depósitos e balanços continuam gravados pelo sistema anterior.
- Não modifica terreno, locais exploráveis, estradas, inventário ou receitas.
- Adicionado teste determinístico com cinco sementes e exclusões artificiais, integrado ao smoke test de criação/salvamento/carregamento. Resultados reais registrados após a execução automática.

## Validação confirmada
- Godot 4.6.2: 167 scripts verificados, zero falhas; nove testes de regressão aprovados, incluindo regeneração e distribuição de recursos.
- Cinco sementes de teste atingiram 48 ferros, 18 carvões e 18 cobres com as exclusões testadas.
- Smoke test real: 67 verificações aprovadas, zero falhas, incluindo preservação das coordenadas dos recursos no recarregamento.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49175069209 . Avaliação visual e desempenho no Windows pendentes; o carregamento de um salvamento legado real não foi executado nesta rodada.

# Dead Harvest 0.71 — Percepção e perseguição dos zumbis

- Aquisição visual com campo de visão por tipo, percepção próxima de 3 metros e raio físico. Perseguidor possui visão mais ampla e audição mais sensível; bruto percebe sons a distâncias menores.
- Visão amostrada a cada 0,20–0,32 s; posição conhecida atualizada somente por observação, dano ou ruído. Ataques revalidam alcance, altura e linha de visão no momento do contato.
- Corrida e disparos geram pontos de investigação de alcance limitado. Sons não selecionam um alvo, não atravessam os limites da área de perseguição e não interrompem retorno/cooldown.
- Ao perder contato, zumbis seguem a última posição conhecida e examinam a área por até dois segundos (limitado pela memória existente).
- Navegação usa teste de segmento na grade A*, incluindo a restrição de diagonais, antes de permitir movimento direto. Revisão da grade invalida caminhos após alterações de obstáculos.
- Preservados modelos, animações existentes, tipos, atributos de combate, tempos de memória e perseguição, ataques contra barreiras, geração e salvamentos.
- Testes de percepção, colisão, audição, navegação e tipos integrados ao fluxo de validação. Avaliação visual das animações e desempenho no Windows ainda necessária.

## Validação confirmada
- Godot 4.6.2: 175 scripts verificados, zero falhas; 18 testes de regressão aprovados.
- Teste de percepção 0.71: 24 verificações, zero falhas, incluindo raios físicos, oclusão, audição e navegação.
- Smoke test: 84 verificações, zero falhas, incluindo criação do mundo e restauração do salvamento.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49176898307 . A aparência das animações, perseguições prolongadas em partidas reais e desempenho no Windows ainda precisam de avaliação manual.

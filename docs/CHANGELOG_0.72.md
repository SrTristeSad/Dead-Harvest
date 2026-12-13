# Dead Harvest 0.72 — Animações dos personagens

- Controlador de animação separado, cache de clipes e transições suaves com histerese. Ritmo baseado no deslocamento depois de colisões, reduzindo corrida no lugar.
- Run_Arms para corredores e perseguidores; caminhada para brutos e chefes. Velocidade do clipe considera o porte.
- Idle_Attack/Punch ajustados ao ciclo de ataque; reação ao dano e morte não são substituídas pela locomoção enquanto bloqueadas. Morte não repetitiva. Instante do dano e física não mudam.
- Poses de equipamento em primeira pessoa durante corrida, salto e aterrissagem. Oscilação dos passos reduzida no ar; offsets não alteram a câmera ou o raio de combate.
- Modelos existentes, inventário e salvamentos preservados. Sincronização visual exata de impactos, aparência e desempenho no Windows ainda requerem avaliação manual.
- Novo teste de clipes importados, transições, prioridades e poses. Smoke test verifica binding de animações dos zumbis reais. Execução pelo Godot será registrada após validação.

## Validação confirmada
- Godot 4.6.2: 177 scripts compilados/carregados sem falhas; 20 testes de regressão aprovados.
- Animação: 55 verificações aprovadas, incluindo clipes reais dos dois modelos, transições, repetição, prioridades e poses de equipamento.
- Smoke test: 85 verificações, zero falhas, incluindo associação dos clipes aos zumbis gerados e salvamento/restauração.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49178720113 . A validação headless não comprova aparência, sincronização visual exata dos golpes, nem desempenho gráfico no Windows.

# 0.49 - Audio posicional dos zumbis

- Cinco efeitos originais sintetizados: rosnado, alerta ao adquirir alvo pela visao, ataque, dano e morte.
- Sons 3D com alcance por evento, variacao de tom por tipo de zumbi, oito vozes reutilizaveis e prioridade para eventos de combate. Sons distantes sao ignorados; a morte pode continuar apos remover o ator.
- Intervalos de rosnado defasados e limite de 0,6 s para reacoes de dano por ator. Nenhuma alteracao da IA, dano, velocidade, loot ou salvamentos.
- Sons usam volume geral; nao sao instanciados em headless. Regeneracao via `python tools/generate_zombie_audio.py` (NumPy).
- Teste de prioridades, alcance e tom incluido; execucao no Godot e avaliacao auditiva pendentes.

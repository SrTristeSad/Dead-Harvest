# 0.43 - Consumo de refeicoes

- Animacao cosmetica independente da arma e do inventario, apenas apos consumo confirmado.
- Refeicao e mao sobem, realizam movimento curto e retornam em 0,85 s.
- Aguarda fechamento do menu; ataque, troca de slot, recarga, construcao, morte e veiculo cancelam o efeito.
- Consumo, cura, fome e salvamentos mantem regras anteriores. Bloqueia fallback de fome para jogador morto.
- Mira de arma desativada ao segurar recursos ou durante o efeito.
- Modelo de refeicao existente e luvas procedurais; sem dependencias novas.
- Teste de pose e ausencia de consumo adicional adicionado. Execucao no Godot pendente.

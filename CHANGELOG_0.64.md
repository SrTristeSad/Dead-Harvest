# 0.64 - Interiores dos locais abandonados

- Layout de exploracao 6 para partidas novas: oficina, deposito, acampamento, posto de socorro e mercearia recebem interiores tematicos com modelos existentes.
- Mobilia cenografica com envelopes de colisao e navegacao fixos, corredores livres e objetos decorativos sobre as superficies. Nenhuma nova fonte de loot ou XP.
- Locais, caminhos, ponte, receitas e recompensas permanecem iguais ao layout 5. Salvamentos 1-5 mantem interiores anteriores; formato de salvamento 21 mantido.
- Teste `tests/site_interiors_064_test.gd` verifica dimensoes, corredor, sobreposicao, modelos e estabilidade das coordenadas. Execucao Godot pendente.
- Mobilia nao pode ser movida, destruida ou saqueada diretamente. Envelopes de colisao podem exceder o modelo visual; ajuste visual em jogo pendente.

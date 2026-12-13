# 0.63 — Pontes rurais

- Layout 5 para mundos novos: até uma ponte de madeira no rio, escolhida deterministicamente entre margens secas, planas e livres de locais de exploração. Se não houver candidato válido, permanece a rede de caminhos secos.
- Tabuleiro de 5 m de largura, rampas de 4 m e guarda-corpos no trecho central; geometria e colisão usam os mesmos triângulos. A altura do rio e a malha natural não mudam.
- Caminhos podem usar os dois extremos da ponte como destinos; o trecho sobre água é sempre reto, separado do A* seco. Ponte marcada no minimapa, sem construções/plantio/geração de recursos sobre o tabuleiro. A altura do tabuleiro é usada no contato das rodas, entrada/saída do carro e caixas de itens.
- Salvamento 21: layouts 1–4 permanecem com a geração anterior; o layout 5 reconstrói a ponte a partir da semente. Sem pontes sobre lagos, sem garantia de conectividade de todos os locais, sem destruição da ponte. Geometria e largura provisórias; teste de travessia real no Godot pendente.

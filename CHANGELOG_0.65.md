# 0.65 - Veiculos abandonados nas estradas

- Ate tres dos nove carros iniciais estacionam paralelamente aos caminhos rurais, a 5,5 m do eixo, em trechos retos com terreno plano e seco, sem sobreposicao com estruturas, ponte, depositos ou outros carros. Vagas com separacao minima de 18 m.
- Escolha de vagas usa RNG proprio com semente do mapa. Se nao houver vagas, os carros restantes usam a distribuicao anterior. Sem aumento da contagem inicial.
- Carros de estrada com 10 a 25 unidades de combustivel e pequenos suprimentos no porta-malas (1 comida ou 2 ferro). Continuam utilizaveis e abasteciveis normalmente.
- Somente em partidas novas; formato de salvamento 21 e layout 6 mantidos. A restauracao usa posicoes, combustivel e carga registrados, sem gerar novos carros.
- Teste `tests/roadside_vehicles_065_test.gd` cobre determinismo, afastamento da estrada, espacamento, limites e ausencia de vagas. Execucao no Godot pendente; balanceamento e estacionamento visual provisorios.

# 0.61 — Exploração rural

- Novo layout 3 para partidas novas: até nove locais, com galpão agrícola, posto de vigilância e mercearia saqueada.
- Layouts 1 e 2 mantêm os limites, IDs, algoritmo e modelos originais; o layout 3 reutiliza o prefixo do 2 e acrescenta locais deterministicamente onde há terreno seco e plano.
- Cada novo local usa geometria e objetos do projeto, corredor de acesso à caixa, recompensa própria e XP uma única vez após esvaziar a caixa. Os três projetos desbloqueáveis continuam nos locais originais.
- Galpão: 12 madeiras, 4 sementes de hortaliças, 3 de cenoura e 3 de tomate; 30 XP. Posto: 10 ferros, 8 madeiras e 2 combustíveis; 35 XP. Mercearia: 8 comidas, 2 sementes de hortaliças e 6 madeiras; 30 XP. Valores provisórios.
- Mapa e diário usam a lista de locais existente. Layout 3 é persistido no formato de salvamento 19; layouts antigos não recebem estruturas novas. A quantidade efetiva depende da disponibilidade de terreno.
- Adicionados testes determinísticos de layout, prefixo e recompensas; execução no Godot pendente.

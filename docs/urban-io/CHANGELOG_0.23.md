# Urban IO 0.23 — Rios e lagos

Godot 4.6, GDScript nativo. Sem bots de jogadores. Base 0.22.

## Água e travessia (0.23)
- Um rio sinuoso e um lago raso, com posição, curvas e dimensões definidas pela semente. O centro permanece seco. Leitos esculpidos na própria malha física; margens graduais e superfície animada opaca, sem colisão.
- Água com profundidade máxima de 0,86 m. Travessia a pé, sem natação ou afogamento. Velocidade reduzida gradualmente até 56% para jogadores/zumbis e 32% para carros; plataformas acima da água e áreas secas não sofrem penalidade. O servidor aplica a mesma regra aos jogadores remotos.
- Vegetação, recursos, zumbis e veículos nascem fora da água. Construção bloqueada em áreas alagadas. Minimap com água em azul e aviso de velocidade reduzida no HUD.
- Teste novo: `godot --headless --path . --script tests/water_023_test.gd`. Verifica sementes, continuidade do rio, lago, área inicial seca, restrições e fatores de velocidade. Não executado neste ambiente. Ainda sem barcos, natação, correnteza ou suspensão de veículos.

## Relevo
- Malha de 123 x 123 vértices, amostragem a cada 2 m, colisão triangular correspondente. Colinas procedurais com até 12 pontos geradores, alturas de até aproximadamente 11,5 m e vales/clareiras planas. A semente é compartilhada entre host e clientes.
- Árvores, rochas, recursos, jogadores e zumbis usam a altura do terreno. Carros nascem em áreas planas e continuam com física arcade; não há suspensão adaptativa. Ajuste do ponto de saída do carro no relevo. Minimap com altitude e contornos gerado uma vez por partida.
- Construção permitida somente em clareiras no nível de referência, preservando os encaixes e os três andares da 0.21. Não há natação nem fundações elevadas.
- Teste adicional: `godot --headless --path . --script tests/terrain_022_test.gd`. Testa semente, geometria, construção em áreas planas e equivalência entre altura amostrada e colisão. Não executado neste ambiente.

## Construção inspirada em jogos de sobrevivência com peças encaixáveis
- B alterna o modo construção; V troca a peça; Q gira 90 graus; clique esquerdo confirma. 1 ou 2 volta à picareta/arma. A arma fica oculta e o ataque é bloqueado no modo construção.
- A prévia azul indica construção válida; vermelha mostra bloqueio e motivo. A mira escolhe uma célula de 4 m na direção do jogador; paredes e entradas encaixam nas bordas compartilhadas. Escolha a orientação com Q e o andar com Z (descer) ou X (subir). Madeira continua sendo obtida da árvore permanente (4 por golpe).
- Parede: 8 madeira / 150 HP; entrada sem porta móvel: 10 / 120; piso: 6 / 100; teto: 8 / 120; rampa: 10 / 120.
- Três níveis de construção (térreo e dois andares superiores), com altura de 2,8 m. Tetos e pisos elevados precisam de duas paredes/entradas suas no nível inferior; teto e piso do andar seguinte compartilham o mesmo encaixe. Paredes elevadas precisam de uma plataforma sua de um dos lados da borda; rampas elevadas precisam de uma plataforma sua na célula. Rampas sobem até o nível seguinte e precisam de saída livre: use uma célula vizinha com plataforma no topo. Se a sustentação for destruída, as peças dependentes desabam em cadeia. Limite de 32 peças por jogador e 512 no mundo. Sem estruturas flutuantes, produção automática ou casas pré-construídas.
- Dano de armas e picareta afeta peças; a madeira escurece conforme perde resistência. Zumbis já em perseguição podem tentar atacar uma parede próxima que obstrua a passagem; mantidos os limites de perseguição. O servidor controla custo, posição, duplicatas, distância, colisões e destruição. As peças desaparecem na morte/desconexão do proprietário, como as cabanas da 0.19. Não existe sistema de edição, reparo ou portas móveis nesta versão.
- Arena natural 240 x 240 m, sem ruas, com carros espalhados, ferro permanente, zumbis, chefe e arma lendária, mira aproximada, progressão por escolha e ranking preservados. Continua FPS; não é um battle royale nem uma reprodução de Fortnite.

## Abrir e atualizar
Extraia o projeto completo, abra project.godot no Godot 4.6 e pressione F5. Para atualizar da 0.22, feche editor e servidor, extraia o pacote de atualização em outra pasta e execute ATUALIZAR.bat. O atualizador verifica hashes, faz backup e restaura em caso de falha. Não requer internet. Atualize clientes e servidor juntos (protocolo 23).

## Controles
WASD mover; mouse olhar; Espaço pular; 1 picareta; 2 arma; clique esquerdo atacar/coletar; clique direito mantido mirar; C fabricar munição; R recarregar; F comer; 3/4 evolução; E entrar/sair do carro; B construção; V peça; Q girar; Z/X descer/subir andar; clique esquerdo construir; Escape soltar mouse; F10 voltar ao menu.

## Multiplayer e testes
Jogar sozinho, hospedar ou entrar por IP/porta UDP (24560 por padrão). Servidor dedicado: `godot --headless --path . -- --server --port=24560`. Importe recursos antes de iniciar. Atalhos SERVIDOR.bat e servidor.sh. Não há matchmaking, autenticação ou anti-cheat completo. Testes de construção: `godot --headless --path . --script tests/world_021_test.gd` e `godot --headless --path . --script tests/world_020_test.gd` após importar. Verificação estática e ZIP; testes no motor e PowerShell pendentes, incluindo alinhamento, encaixe, IA, rampas e rede. Custos, limite, dimensões e HP provisórios. A navegação dos zumbis continua no solo (sem subir andares). Árvores e obstáculos do terreno bloqueiam construção também nos níveis superiores. Não há edição, reparo ou portas móveis.

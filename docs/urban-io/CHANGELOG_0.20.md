# Urban IO 0.20 — Construção modular

Godot 4.6, GDScript nativo. Sem bots de jogadores. Base 0.19.

## Construção inspirada em jogos de sobrevivência com peças encaixáveis
- B alterna o modo construção; V troca a peça; Q gira 90 graus; clique esquerdo confirma. 1 ou 2 volta à picareta/arma. A arma fica oculta e o ataque é bloqueado no modo construção.
- A prévia azul indica construção válida; vermelha mostra bloqueio e motivo. A mira escolhe uma célula de 4 m na direção do jogador; paredes e entradas encaixam nas bordas compartilhadas. Escolha a orientação com Q. Madeira continua sendo obtida da árvore permanente (4 por golpe).
- Parede: 8 madeira / 150 HP; entrada sem porta móvel: 10 / 120; piso: 6 / 100; teto: 8 / 120; rampa: 10 / 120.
- Tetos precisam de duas paredes ou entradas do próprio jogador nas bordas da célula. Se o suporte for destruído, o teto cai. Rampas têm colisão inclinada e podem dar acesso ao teto da célula vizinha, sem construção em andares adicionais. Limite de 32 peças por jogador e 512 no mundo. Sem estruturas flutuantes, produção automática ou casas pré-construídas.
- Dano de armas e picareta afeta peças; a madeira escurece conforme perde resistência. Zumbis já em perseguição podem tentar atacar uma parede próxima que obstrua a passagem; mantidos os limites de perseguição. O servidor controla custo, posição, duplicatas, distância, colisões e destruição. As peças desaparecem na morte/desconexão do proprietário, como as cabanas da 0.19. Não existe sistema de edição, reparo ou portas móveis nesta versão.
- Arena natural 240 x 240 m, sem ruas, com carros espalhados, ferro permanente, zumbis, chefe e arma lendária, mira aproximada, progressão por escolha e ranking preservados. Continua FPS; não é um battle royale nem uma reprodução de Fortnite.

## Abrir e atualizar
Extraia o projeto completo, abra project.godot no Godot 4.6 e pressione F5. Para atualizar da 0.19, feche editor e servidor, extraia o pacote de atualização em outra pasta e execute ATUALIZAR.bat. O atualizador verifica hashes, faz backup e restaura em caso de falha. Não requer internet. Atualize clientes e servidor juntos (protocolo 20).

## Controles
WASD mover; mouse olhar; Espaço pular; 1 picareta; 2 arma; clique esquerdo atacar/coletar; clique direito mantido mirar; C fabricar munição; R recarregar; F comer; 3/4 evolução; E entrar/sair do carro; B construção; V peça; Q girar; clique esquerdo construir; Escape soltar mouse; F10 voltar ao menu.

## Multiplayer e testes
Jogar sozinho, hospedar ou entrar por IP/porta UDP (24560 por padrão). Servidor dedicado: `godot --headless --path . -- --server --port=24560`. Importe recursos antes de iniciar. Atalhos SERVIDOR.bat e servidor.sh. Não há matchmaking, autenticação ou anti-cheat completo. Teste novo: `godot --headless --path . --script tests/world_020_test.gd` após importar. Verificação estática e ZIP; testes no motor e PowerShell pendentes, incluindo alinhamento, encaixe, IA, rampas e rede. Custos, limite, dimensões e HP provisórios.

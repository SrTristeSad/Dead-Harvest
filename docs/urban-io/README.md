# Urban IO 0.33 — Suprimentos e saque

Godot 4.6, GDScript nativo. Sem bots de jogadores. Base 0.32.

## Saque e suprimentos (0.33)
- Ao morrer, um jogador deixa uma caixa com todo o ferro, madeira e comida que carregava; não deixa munição, armas, XP ou pontos. A arma lendária mantém a transferência anterior. Desconectar não cria caixa. Os recursos são retirados do inventário morto antes de renascer. Sem recursos, não há caixa.
- Até seis caixas de suprimentos iniciais (8 ferro, 12 madeira, 1 comida), em terra seca, com RNG independente. Não renascem nesta versão. Caixas de morte expiram após 180 s; limite total de 48 caixas, removendo a mais antiga de morte quando necessário.
- Pressione T perto de uma caixa (até 2,8 m), a pé e fora do modo construção. A dica contextual mostra o conteúdo. A caixa mais próxima com linha de visão é recolhida integralmente. O servidor valida vida, distância, obstáculos e existência; não há ganho de XP ou pontos pela transferência, nem duplicação entre dois pedidos. As caixas não têm colisão e não aparecem no minimapa. Caixas de morte ficam no solo ou na superfície da água, inclusive se o jogador cair de uma construção.
- Protocolo 33: atualize clientes e servidor juntos. Testes: `godot --headless --path . --script tests/loot_033_test.gd` e `tests/loot_world_033_test.gd` e `tests/network_smoke.gd`. Validação de execução e visual pendente; Godot e PowerShell indisponíveis neste ambiente. Não há descarte manual nem reposição automática de suprimentos.

## Mochila e barra rápida (0.32)
- Barra permanente com seis cartões de atalho: 1 picareta, 2 arma, B construção, C munição, F comida e Tab mochila. Indica o equipamento ativo, carregador, reserva, madeira, comida e ferro. Os atalhos antigos permanecem.
- Tab abre a mochila; Tab ou Esc fecha. Mostra recursos, vida, arma ativa, arma normal durante evento lendário, tempo restante, carregador e reserva. Botões para fabricar munição, recarregar, comer e equipar picareta/arma/peças. Equipar fecha o painel; fabricar, recarregar e comer mantêm aberto. Os custos e bônus são lidos das regras existentes, incluindo evoluções.
- Selecionar uma peça não consome madeira: o clique de construção posterior é validado pelo servidor. Sem novos itens, slots persistentes, descarte ou arrastar e soltar. O painel não pausa a partida; o movimento, mira, ataques e atalhos de jogo ficam bloqueados enquanto aberto. A condução recebe comandos neutros, mas o carro pode continuar desacelerando.
- O painel e a barra são locais e refletem os snapshots existentes; sem alterações de regras ou formato dos pacotes. Protocolo 32: atualize clientes e servidor juntos. Teste: `godot --headless --path . --script tests/inventory_032_test.gd`. Godot e PowerShell indisponíveis neste ambiente; testes no motor e aparência ainda pendentes.

## Configurações locais (0.31)
- Menu Configurações no lobby e Esc durante a partida. Aplicar e voltar salva; Cancelar e Esc descartam edições não aplicadas; Restaurar padrões prepara os valores padrão. A partida não pausa: jogadores e zumbis continuam agindo. Com o menu aberto, movimento e disparos locais ficam bloqueados, e os atalhos do jogo não são processados.
- Sensibilidade geral 25–300%, sensibilidade relativa de mira 25–200%, volume geral 0–100%, qualidade gráfica, tela cheia e quatro tamanhos de janela (960×540 até 1920×1080, limitados ao espaço do monitor). Os tamanhos são de janela, não resolução interna de renderização. No editor integrado, o sistema operacional pode ignorar mudanças de janela.
- Retícula personalizável: branca, verde, amarela ou ciano; cruz com ponto, somente ponto ou somente cruz; escala de 70–160%. Prévia no menu; indicadores de recarga e acerto preservados. Não altera o raio dos disparos nem as regras autoritativas.
- Preferências em `user://settings.cfg` e `user://graphics.cfg`, com diretório estável UrbanIO para versões futuras. Tentativa de migrar a qualidade gráfica da 0.30 dos diretórios padrão do Godot. Servidor dedicado não abre menu nem aplica áudio/vídeo.
- Protocolo 31, sem alteração na estrutura dos pacotes: atualize clientes e servidor juntos. Teste adicionado: `godot --headless --path . --script tests/settings_031_test.gd`. Não executado neste ambiente (Godot e PowerShell indisponíveis). Validação de interface, áudio e janela no motor pendente.

## Animações de combate (0.30)
- Camada de movimento independente para a arma em primeira pessoa: balanço ao caminhar, respiração discreta, recuo acumulado com limite e intensidade específica das quatro armas, e apresentação da arma ou picareta ao trocar (0,22 s). A mira reduz o balanço e o recuo visual. O movimento da picareta anterior foi preservado.
- A recarga abaixa, inclina e levanta a arma conforme o progresso calculado a partir do relógio autoritativo. O HUD exibe a porcentagem e um anel na mira. A aproximação é suspensa durante a recarga e a apresentação da arma, retornando se o botão direito continuar pressionado. Os tempos de recarga continuam 1,1 s / 0,8 s com melhoria.
- Sem mudança de dano, cadência, velocidade de movimento, direção do raio ou custos. A abertura da retícula durante o recuo é cosmética (não representa dispersão balística). Ainda não há mãos articuladas, carregadores separados, sprint ou novas animações remotas. O multiplayer continua sem bots. O progresso no cliente acompanha os snapshots, podendo avançar em pequenos degraus.
- Teste novo: `godot --headless --path . --script tests/weapon_motion_030_test.gd`; teste de pivôs anterior atualizado. Não executados neste ambiente: Godot e PowerShell indisponíveis. Protocolo 30: atualize clientes e servidor juntos.

## Clima e gráficos (0.29)
- Clima visual determinístico com sol/céu limpo, nublado, chuva e neblina. Começa limpo; a cada 90 segundos alterna períodos limpos com eventos sorteados pela semente. Transições de 12 segundos. O estado usa a semente e o relógio sincronizado existentes, sem mensagens extras de rede ou consumo de RNG do mapa.
- Neblina de distância, céu e luz solar interpolados. Chuva local com CPUParticles3D, sem colisão; pode aparecer sob telhados, por enquanto. O servidor dedicado não cria partículas, céu ou neblina. O HUD exibe o clima. Não altera IA, velocidade, dano, recursos ou física.
- Selecione Baixo/Médio/Alto no menu inicial; durante a partida pressione F6 para alternar. Configuração local persistente em `user://graphics.cfg`. Baixo: 35% da cobertura vegetal, alcance de 35 m, sem chuva visual ou sombras do sol/lanterna. Médio: 100%, 60 m, até 420 partículas de chuva. Alto: 100%, 80 m, até 850 partículas. Neblina e escurecimento do céu continuam em todos os níveis. As plantas já geradas são reutilizadas, sem mudanças no mapa ou nos recursos. A quantidade é um orçamento nominal, não um benchmark.
- Teste novo: `godot --headless --path . --script tests/weather_029_test.gd`. Testa estados, transições, determinismo e presets. Testes de execução, renderização Compatibility, FPS e PowerShell ainda pendentes (Godot e PowerShell indisponíveis neste ambiente). Protocolo 29: atualize clientes e servidor juntos.

## Cobertura vegetal (0.28)
- Grama em tufos, flores amarelas e folhagem baixa tipo samambaia, com tamanhos, orientações e cores variados. Clareiras têm mais flores e grama; florestas têm mais samambaias. Até 220 instâncias por setor, 7.920 no mapa; a quantidade real depende do terreno e dos obstáculos.
- Malhas compartilhadas e MultiMesh por tipo e setor, com distância de exibição de 60 m e margem de 8 m. Sem sombras adicionais, colisão ou objetos individuais por planta. Vento por shader com raízes fixas. O servidor dedicado não cria essa decoração. Textura procedural do chão ganhou variação fina.
- Geração com RNG independente da distribuição de obstáculos, árvores e recursos. Não nasce em água, na clareira inicial ou junto de obstáculos estáticos. Decoração não é coletável e não modifica regras de combate, navegação, construção ou coleta. Pode atravessar pisos construídos posteriormente; ainda não há ajuste dinâmico de cobertura sob estruturas.
- Teste: `godot --headless --path . --script tests/ground_cover_028_test.gd`. Valida determinismo, limites, exclusões, alturas, lotes e ausência de alteração do RNG do mapa. Não executado neste ambiente: Godot indisponível. Aparência, shader e desempenho precisam de validação no motor. Protocolo 28: atualize clientes e servidor juntos.

## Iluminação portátil (0.27)
- L liga/desliga a lanterna a pé; acompanha a câmera e funciona também de dia. Ao dirigir, fica suspensa e volta ao sair. A preferência permanece após renascer.
- Carros ocupados ligam dois faróis automaticamente das 18:00 às 05:59; estacionados ficam apagados. Os faróis acompanham a inclinação visual da carroceria.
- A preferência da lanterna e a inclinação da mira são replicadas com os comandos e snapshots existentes. O servidor dedicado não cria luzes. Para limitar o custo, são exibidas até duas lanternas remotas e os faróis de até dois carros próximos (44 m), além da lanterna local. Sombras apenas na lanterna local; luzes remotas podem atravessar paredes.
- Teste: `godot --headless --path . --script tests/night_lighting_027_test.gd`. Testes no motor e validação visual pendentes. Protocolo 27: atualize clientes e servidor juntos.

## Ciclo solar (0.26)
- A partida começa às 08:00. Um dia completo dura 12 minutos reais (30 segundos por hora de jogo). Céu procedural, luz solar, sombras e luz ambiente mudam gradualmente; amanhecer e entardecer têm tons quentes, a noite tem luz ambiente azulada suficiente para jogar. Relógio e período no HUD.
- O horário é derivado do relógio autoritativo da partida, enviado na entrada e nas atualizações já existentes. O cliente prevê no máximo 0,25 s durante perda de conexão; o relógio visual não retrocede. O servidor dedicado não cria o céu ou a luz. A iluminação é atualizada quatro vezes por segundo. Não altera dano, IA, recursos, progressão nem visibilidade lógica dos zumbis.
- Testes adicionados: `godot --headless --path . --script tests/day_cycle_026_test.gd` e verificação do relógio no `tests/network_smoke.gd`. Não executados neste ambiente. Aparência e duração provisórias. Não há lua, estrelas ou clima dinâmico; lanternas foram adicionadas na 0.27. Protocolo 26: atualize clientes e servidor juntos.

## Veículos (0.25)
- Quatro amostras do relevo próximas às rodas determinam inclinação da carroceria, com limite de aproximadamente 18 graus. Curso visual independente de até 0,20 m por roda. Modelos Kenney originais, sem troca de arte.
- Menor velocidade em subida, frenagem mais rápida antes de inverter a marcha, direção menos brusca em alta velocidade e maior aderência ao solo nas descidas. Velocidade máxima anterior de 13 m/s e regras de atropelamento mantidas.
- A autoridade mantém a caixa de colisão vertical; suspensão e inclinação são visuais, não física rígida de quatro rodas. Sobre rampas elevadas ou no ar, a suspensão não força a carroceria para o terreno. Clientes calculam a aparência a partir da posição interpolada e do relevo compartilhado.
- Teste: `godot --headless --path . --script tests/vehicle_ground_025_test.gd` e `tests/vehicle_authority_test.gd` após importar. Não executados neste ambiente. Protocolo 25: atualize todos os clientes e servidor juntos.

## Manutenção de construções (0.24)
- Fora do modo construção, mire numa peça sua até 4,5 m. G alterna parede/entrada por 2 madeiras; para fechar uma entrada, mire numa das laterais ou na viga superior. Não é uma porta móvel. H repara qualquer peça sua: 1 madeira por até 25 HP faltantes, arredondado para cima; restaura a vida toda se houver madeira suficiente.
- A edição conserva a proporção da vida restante (arredondada para baixo, mínimo 1 HP), o encaixe, o dono, a orientação e o andar. Não desmonta peças sustentadas. Fechar a entrada verifica a presença de jogador, zumbi ou veículo no vão; construção bloqueada não consome madeira. Não há reembolso, XP ou pontos pela manutenção.
- O HUD informa a resistência, custo do reparo, edição disponível e propriedade. O servidor seleciona a peça pela mira e valida distância, propriedade, recursos, ocupação e estado. O cliente apenas solicita a ação; a troca de peça e a vida são replicadas pelo snapshot existente. Protocolo 24: atualize todos os clientes e o servidor juntos.
- Teste: `godot --headless --path . --script tests/maintenance_024_test.gd` (após importar o projeto). Testa custos, vida, propriedade, alcance, suporte, ocupação e replicação. Não executado neste ambiente: Godot e PowerShell indisponíveis. Custos provisórios; não há edição de janelas, rampas ou pisos, nem portas articuladas.

## Água e travessia (0.23)
- Um rio sinuoso e um lago raso, com posição, curvas e dimensões definidas pela semente. O centro permanece seco. Leitos esculpidos na própria malha física; margens graduais e superfície animada opaca, sem colisão.
- Água com profundidade máxima de 0,86 m. Travessia a pé, sem natação ou afogamento. Velocidade reduzida gradualmente até 56% para jogadores/zumbis e 32% para carros; plataformas acima da água e áreas secas não sofrem penalidade. O servidor aplica a mesma regra aos jogadores remotos.
- Vegetação, recursos, zumbis e veículos nascem fora da água. Construção bloqueada em áreas alagadas. Minimap com água em azul e aviso de velocidade reduzida no HUD.
- Teste novo: `godot --headless --path . --script tests/water_023_test.gd`. Verifica sementes, continuidade do rio, lago, área inicial seca, restrições e fatores de velocidade. Não executado neste ambiente. Ainda sem barcos, natação ou correnteza; a suspensão visual foi adicionada na 0.25.

## Relevo
- Malha de 123 x 123 vértices, amostragem a cada 2 m, colisão triangular correspondente. Colinas procedurais com até 12 pontos geradores, alturas de até aproximadamente 11,5 m e vales/clareiras planas. A semente é compartilhada entre host e clientes.
- Árvores, rochas, recursos, jogadores e zumbis usam a altura do terreno. Carros nascem em áreas planas e continuam com física arcade; a suspensão visual da 0.25 acompanha o relevo. Ajuste do ponto de saída do carro no relevo. Minimap com altitude e contornos gerado uma vez por partida.
- Construção permitida somente em clareiras no nível de referência, preservando os encaixes e os três andares da 0.21. Não há natação nem fundações elevadas.
- Teste adicional: `godot --headless --path . --script tests/terrain_022_test.gd`. Testa semente, geometria, construção em áreas planas e equivalência entre altura amostrada e colisão. Não executado neste ambiente.

## Construção inspirada em jogos de sobrevivência com peças encaixáveis
- B alterna o modo construção; V troca a peça; Q gira 90 graus; clique esquerdo confirma. 1 ou 2 volta à picareta/arma. A arma fica oculta e o ataque é bloqueado no modo construção.
- A prévia azul indica construção válida; vermelha mostra bloqueio e motivo. A mira escolhe uma célula de 4 m na direção do jogador; paredes e entradas encaixam nas bordas compartilhadas. Escolha a orientação com Q e o andar com Z (descer) ou X (subir). Madeira continua sendo obtida da árvore permanente (4 por golpe).
- Parede: 8 madeira / 150 HP; entrada sem porta móvel: 10 / 120; piso: 6 / 100; teto: 8 / 120; rampa: 10 / 120.
- Três níveis de construção (térreo e dois andares superiores), com altura de 2,8 m. Tetos e pisos elevados precisam de duas paredes/entradas suas no nível inferior; teto e piso do andar seguinte compartilham o mesmo encaixe. Paredes elevadas precisam de uma plataforma sua de um dos lados da borda; rampas elevadas precisam de uma plataforma sua na célula. Rampas sobem até o nível seguinte e precisam de saída livre: use uma célula vizinha com plataforma no topo. Se a sustentação for destruída, as peças dependentes desabam em cadeia. Limite de 32 peças por jogador e 512 no mundo. Sem estruturas flutuantes, produção automática ou casas pré-construídas.
- Dano de armas e picareta afeta peças; a madeira escurece conforme perde resistência. Zumbis já em perseguição podem tentar atacar uma parede próxima que obstrua a passagem; mantidos os limites de perseguição. O servidor controla custo, posição, duplicatas, distância, colisões e destruição. As peças desaparecem na morte/desconexão do proprietário, como as cabanas da 0.19. Edição de paredes/entradas e reparo disponíveis na 0.24; sem portas móveis.
- Arena natural 240 x 240 m, sem ruas, com carros espalhados, ferro permanente, zumbis, chefe e arma lendária, mira aproximada, progressão por escolha e ranking preservados. Continua FPS; não é um battle royale nem uma reprodução de Fortnite.

## Abrir e atualizar
Extraia o projeto completo, abra project.godot no Godot 4.6 e pressione F5. Para atualizar da 0.32, feche editor e servidor, extraia o pacote de atualização em outra pasta e execute ATUALIZAR.bat. O atualizador verifica hashes, faz backup e restaura em caso de falha. Não requer internet. Atualize clientes e servidor juntos (protocolo 33).

## Controles
WASD mover; mouse olhar; Espaço pular; 1 picareta; 2 arma; clique esquerdo atacar/coletar; clique direito mantido mirar; C fabricar munição; R recarregar; F comer; 3/4 evolução; E entrar/sair do carro; L lanterna; B construção; V peça; Q girar; Z/X descer/subir andar; clique esquerdo construir; G editar parede/entrada e H reparar (fora do modo construção); T recolher suprimentos; Tab mochila; Esc configurações ou fechar mochila; F10 voltar ao menu.

## Multiplayer e testes
Jogar sozinho, hospedar ou entrar por IP/porta UDP (24560 por padrão). Servidor dedicado: `godot --headless --path . -- --server --port=24560`. Importe recursos antes de iniciar. Atalhos SERVIDOR.bat e servidor.sh. Não há matchmaking, autenticação ou anti-cheat completo. Testes de construção: `godot --headless --path . --script tests/world_021_test.gd` e `godot --headless --path . --script tests/world_020_test.gd` após importar. Verificação estática e ZIP; testes no motor e PowerShell pendentes, incluindo alinhamento, encaixe, IA, rampas e rede. Custos, limite, dimensões e HP provisórios. A navegação dos zumbis continua no solo (sem subir andares). Árvores e obstáculos do terreno bloqueiam construção também nos níveis superiores. Não há portas móveis. A edição de paredes/entradas e reparo ainda precisam de validação no motor.

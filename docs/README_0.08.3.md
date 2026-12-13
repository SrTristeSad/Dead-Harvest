# Dead Harvest 0.08 — Sobrevivência rural

Jogo 3D em primeira pessoa, offline, derivado de Urban IO 0.33. Abra project.godot no Godot 4.6, execute com F5 ou use JOGAR.bat no Windows. A importação inicial dos modelos FBX acontece pelo editor. Não é preciso servidor.

## Ciclo de jogo
Comece com quatro sementes, 15 moedas, comida e madeira. Plante em solo plano, aguarde 95 segundos de tempo de jogo, colha e venda no posto comercial (amarelo no minimapa). Compre sementes, comida, água e munição. Recolha madeira e ferro, construa defesas e sobreviva aos zumbis. À noite, grupos adicionais podem atacar estruturas próximas. A morte preserva a propriedade, agricultura, moedas e evolução; recursos comuns podem cair no local da morte. O chefe lendário legado não aparece nesta versão.

## Controles
- WASD, mouse, Espaço: mover e pular. 1 picareta, 2 arma, clique ataca/coleta, direito mira.
- B construção, V seleciona peça (inclui cerca), Q gira, Z/X altura; clique para construir. H repara, G edita parede/entrada.
- I mira no solo para plantar ou aproxima-se da cultura para colher. K monta fogueira por 8 madeira (recuperação lenta de vida). U bebe na margem do rio. F usa comida.
- M abre mercado quando perto do ponto amarelo. T recolhe suprimentos. C fabrica munição; R recarrega; E veículo; L lanterna; Tab mochila; Esc opções/fecha mercado.
- F5 dentro do jogo salva; F10 salva e retorna ao menu. Continue mundo salvo no menu inicial. Salvamento automático a cada 90 segundos. Um único slot, novo jogo substitui o anterior ao salvar. Ao fechar diretamente, mudanças desde o último salvamento podem ser perdidas.

## Estado e limites
- Agricultura com três culturas. Novos mundos têm um povoado de três lojas e até três locais de exploração. Personagens das lojas têm identidade e estado persistente; modelos provisórios, deslocamento por navegação física a partir da v0.07.
- Fogueira, barracas e adereços FBX de Quaternius; pacote CC0 contém 53 modelos, dos quais apenas alguns já são utilizados.
- Salvamento de mapa/seed, relógio, inventário, progressão, construções/HP, plantações, fogueiras, veículos, minério e caixas. Zumbis reaparecem ao carregar; posição em veículo restaura jogador a pé no ponto inicial. Não é persistência integral de cada entidade.
- Cercas, vida de estruturas e ataques implementados; equilíbrio, rotas e colisão exigem teste real. Construção/plantio ainda exigem solo plano. Cidade maior ainda pendente. Relacionamentos, morte de NPCs, pesca e galinhas estão em implementação inicial.
- Godot 4.6 indisponível no ambiente de preparação; não houve execução, teste de importação FBX nem teste de jogabilidade. O arquivo é um projeto-fonte experimental.

## Referências de design
- Valheim: exploração e construção que desbloqueiam progressão (https://valheim.com/faq/).
- Stardew Valley: produção, economia e habilidades (https://www.stardewvalley.net/about/).
- GDC 2019, The Design of Subnautica: curiosidade, descoberta e objetivos leves (https://www.gdcvault.com/play/1025745/The-Design-of-Subnauticann).
- 7 Days to Die: comércio, construção, ameaças e ajustes de dificuldade (https://support.7daystodie.com/hc/en-us/articles/50318172509972-V3-0-Dead-Hot-Summer-Release-Note).

Essas referências orientam as escolhas; não comprovam retenção do nosso jogo. Licenças em licenses/; pacote Survival Pack confirmado CC0 pelo License.txt fornecido. Licenças de todos os assets legados ainda exigem auditoria antes de publicar.

## Novidades 0.03
- Povoado com loja agrícola, armazém e posto médico. M abre o comércio mais próximo; visite os três estabelecimentos.
- Pontos laranja no minimapa indicam locais abandonados com suprimentos únicos; cinza indica coleta concluída. T recolhe caixas.
- Contratos opcionais: venda 6 hortaliças para receber 25 moedas e 3 sementes; explore um local para receber 30 moedas no armazém. Cada prêmio só pode ser recebido uma vez.
- Venda em lote, compra de madeira/ferro e tratamento médico.
- Salvamento v3 registra os contratos, locais recuperados e identificação das caixas. Mundos v2 mantêm o posto antigo e terreno anterior para não sobrepor construções; o povoado e locais novos requerem iniciar um mundo novo. Novo mundo sobrescreve o slot ao salvar; faça backup antes.
- Sem simulação social, sem novos modelos humanos. Não há NPCs mortais ou relacionamentos nesta versão.
- Teste headless de posicionamento incluído em tests/town_003_test.gd (`godot --headless --path . --script tests/town_003_test.gd`). Não executado aqui: Godot indisponível.

## Novidades 0.04
- B/V: portão de madeira (12 madeira, 180 HP) e cerca reforçada (10 madeira + 6 ferro, 240 HP). G abre/fecha o portão ao mirar; fechamento verifica ocupação. A abertura eleva o painel e atualiza a navegação. H repara.
- J mirando o solo: instala armadilha por 4 ferro e 2 madeira ou rearma uma existente. Usa os modelos de armadilha do Survival Pack. Causa 45 de dano a um zumbi e precisa ser rearmada manualmente.
- O seleciona hortaliças, cenouras ou tomates; I mirando o solo planta ou colhe. Cada cultura tem sementes, estoque, tempo e preço próprios. Loja agrícola vende sementes e compra toda a produção pelo preço de cada cultura. Representação visual provisória.
- Ataques noturnos selecionam uma defesa fechada próxima ao jogador, em vez de sempre selecionar a primeira estrutura construída.
- Salvamento v4 mantém portões abertos/fechados, armadilhas armadas/disparadas e culturas. Carregamento de v2/v3 preservado por valores padrão. Faça backup antes de atualizar; versões antigas não leem v4.
- Teste `godot --headless --path . --script tests/harvest_004_test.gd` incluído, não executado: Godot indisponível neste ambiente. Sem teste de jogabilidade ou de colisão real; valores de balanceamento são iniciais.

## Novidades 0.05
- N abre fabricação e cozinha: vara de pesca (6 madeira e 2 ferro), munição e refeições. Cozinhar peixe ou ovo exige uma fogueira próxima e gera uma unidade de comida (F consome).
- P inicia pesca na margem do rio/lago. Aguarde entre 6 e 10 segundos; na fisgada pressione P novamente em até 3 segundos. Movimento, menu ou entrar em veículo interrompe a atividade.
- Loja agrícola vende galinhas por 22 moedas. Y mirando solo livre instala uma galinha com ninho por 4 madeira. Y mirando o ninho alimenta com uma hortaliça; em 75 segundos produz 1 ovo. Y recolhe ovos. Limite de 8 animais por mundo. Ovos são vendidos por 7 e peixes por 6 moedas.
- Galinhas têm 100 HP e podem morrer se um zumbi estiver ao alcance sem barreira. O modelo de galinha é provisório (malhas arredondadas), sem animação de caminhada; não há simulação animal completa.
- Salvamento v5 registra vara, peixe, ovos, animais comprados, ninho, saúde e produção. Carrega saves v2-v4 com valores padrão. Pesca em andamento não é salva. Faça backup antes da atualização.
- Teste de lógica incluído: `godot --headless --path . --script tests/homestead_005_test.gd`. Não executado neste ambiente, sem Godot. Os preços e tempos são provisórios.


## Novidades 0.06 — sobreviventes e relacionamentos
- Clara (agricultura), Miguel (armazém) e Helena (posto médico) são os primeiros NPCs com nome, profissão, vida e afinidade. Nomes e falas provisórios. Todos ainda usam o modelo legado Sam; a aparência não é definitiva.
- F7 perto de um NPC: conversar (+6 afinidade por dia de jogo), dar presente preferido (+4 por dia), cuidar (+20 HP por unidade de comida), pedir namoro (20 afinidade) ou casamento (45 afinidade, namoro prévio). Um relacionamento por vez. Não há separação nesta versão.
- F8, após casamento, mirando solo livre fora da cidade: marcar o lar. O cônjuge trabalha de 08h a 18h e fica no lar à noite. A loja fecha quando ele está ausente. Mudança de local simplificada por turno, sem caminhada real; transição adiada se há zumbis próximos ou interação aberta. O lar deve ser protegido pelo jogador. NPCs marcados em lilás no minimapa.
- Zumbis podem detectar e atacar residentes visíveis, com o mesmo alcance, memória e verificação de obstáculos dos ataques ao jogador. Sem morte aleatória. Perda de vida é persistente. Se um NPC morrer, o relacionamento termina, o estabelecimento fecha, a identidade fica no memorial e o jogo salva. Dois dias de jogo depois, um novo residente assume a profissão com outro nome e afinidade zero; não ressuscita o anterior. A última perda aparece no menu social. Não há combate do jogador contra NPCs nem defesa ativa deles nesta etapa.
- Salvamento v6 mantém identidade, vida, afinidade, namoro/casamento, residência e memorial. Saves v3-v5 com povoado recebem os NPCs automaticamente. Mundos antigos com posto comercial legado não têm o sistema social; para eles é necessário iniciar novo mundo. Faça backup antes de atualizar.
- Teste `godot --headless --path . --script tests/social_006_test.gd` incluído. Godot indisponível aqui; teste não executado, apenas inspeção estática e integridade do ZIP. Balanceamento e colisões precisam de validação jogável.


## Novidades 0.07 — sobreviventes ativos
- NPCs agora usam CharacterBody3D, cápsula física, gravidade, navegação A* do mundo e animações de caminhada/corrida. O cônjuge caminha entre loja e lar. Cercas e portas bloqueiam a passagem; o NPC não abre portões sozinho, portanto deixe uma entrada acessível quando necessário. Sem teleporte de rotina.
- Detectam zumbis próximos com linha de visão, procuram afastar-se por rotas transitáveis e se defendem com golpes corporais de curto alcance (12 HP, recarga de 1,15 s). Não há armas equipáveis para NPCs nesta versão. Ataques dos residentes não geram experiência para o jogador. Atendimento é interrompido quando há perigo ou o comerciante está em trânsito. Retomam suas rotinas após a ameaça.
- F7: nova opção de alternar ajuda na colheita para o cônjuge. Desativada por padrão. Quando estiver no lar sem ameaça, ele procura culturas maduras até 12 m do lar, caminha até elas e colhe apenas se estiver ao alcance, sem parede entre os dois. Colheita e semente vão para o inventário do jogador; não planta automaticamente e não gasta recursos. A colheita manual usa a mesma função e impede duplicação.
- Salvamento v7 registra posição real e preferência de ajuda dos NPCs, além dos campos anteriores; carrega v2-v6 com valores padrão. Rotas e ameaças são recalculadas após abrir o mundo. Faça backup antes de atualizar. Morte permanente, reposição profissional e memorial permanecem.
- Modelos humanos e zumbis continuam provisórios. Navegação planar pode ficar bloqueada por terreno irregular, veículos estacionados ou construções fechadas; não é uma simulação completa de abrigo. As rotas são recalculadas, mas não há garantia de encontrar saída. Testes de locomoção, colisão e balanceamento exigem Godot 4.6.
- Teste de estado: `godot --headless --path . --script tests/resident_007_test.gd`. Não executado neste ambiente (Godot indisponível). Verificação estática do pacote realizada.


## Novidades 0.08 — casa e armazenamento
- F2 mirando no solo plano ou no centro de um piso térreo: constrói baú (12 madeira); F2 mirando no baú abre estoque independente da mochila. Guarda/retira madeira, ferro, comida e munição em lotes de 5 ou tudo; capacidade de 240 unidades por baú. O estoque não entra no saque da morte. O mundo continua ativo durante a interface.
- F3 mirando no solo/piso: cama (16 madeira), ponto de renascimento ativo; F3 mirando em uma cama existente alterna o ponto. Ao morrer, procura uma posição livre junto à cama, com teste de colisão, e retorna ao ponto inicial caso não encontre. Não pula a noite.
- F4 mirando em uma cama ou baú vazio desmonta e devolve metade da madeira. Limite total de 12 móveis. O jogador deve esvaziar o baú antes de desmontar. Móveis usam geometria provisória, têm colisão e bloqueiam a navegação; ainda não têm HP ou ataque direto de zumbis. Posicionamento só térreo.
- N: cozinhar 2 hortaliças ou 2 tomates numa fogueira para obter 1 comida.
- Salvamento v8 registra os móveis, estoque e cama ativa; aceita v2-v7. Faça backup antes de atualizar. Teste `godot --headless --path . --script tests/furniture_008_test.gd` cobre limites/transferências e retorno inicial, mas não foi executado neste ambiente sem Godot. Colisões, interface e retorno junto à cama ainda exigem teste jogável.

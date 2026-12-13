# Dead Harvest 0.04 — Sobrevivência rural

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
- Agricultura simples (uma cultura genérica). Novos mundos têm um povoado de três lojas e até três locais de exploração. Personagens das lojas são provisórios e estáticos.
- Fogueira, barracas e adereços FBX de Quaternius; pacote CC0 contém 53 modelos, dos quais apenas alguns já são utilizados.
- Salvamento de mapa/seed, relógio, inventário, progressão, construções/HP, plantações, fogueiras, veículos, minério e caixas. Zumbis reaparecem ao carregar; posição em veículo restaura jogador a pé no ponto inicial. Não é persistência integral de cada entidade.
- Cercas, vida de estruturas e ataques implementados; equilíbrio, rotas e colisão exigem teste real. Construção/plantio ainda exigem solo plano. Cidade maior, relacionamentos, NPCs mortais, animais e pesca ainda pendentes.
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

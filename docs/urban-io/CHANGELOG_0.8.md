# Urban IO - protótipo 0.7

Nome temporário. FPS 3D arcade inspirado no ciclo de coleta e progressão de MooMoo.io.

## Como abrir (Windows)

1. Instale o Godot 4.6 (versão padrão, não precisa .NET): https://godotengine.org/download/windows/
2. Extraia o ZIP inteiro em uma pasta nova. Não é necessário executar `PREPARAR.bat`: o novo mapa é gerado localmente. O instalador antigo continua opcional (adiciona a fonte do City Builder às praças, quando geradas).
3. Importe `project.godot` no Godot 4.6, aguarde a importação e pressione F5. Não há extensões ou runtimes adicionais.

## Controles

| Tecla | Ação |
|---|---|
| WASD | Caminhar / dirigir |
| Mouse | Mirar |
| Espaço | Pular |
| 1 | Picareta |
| 2 | Arma |
| Botão esquerdo | Minerar ou atacar |
| C | Criar munição do equipamento normal usando ferro |
| R | Recarregar |
| F | Comer (cura 25 HP) |
| 3 / 4 | Escolher rifle ou arma pesada a partir do nível 2 |
| E | Entrar/sair de carro próximo |
| B | Entrar/sair do modo construção |
| V | Alternar barricada/muro (modo construção) |
| Q | Girar estrutura 90 graus |
| Botão esquerdo | Colocar estrutura no modo construção |
| X | Remover estrutura própria apontada, sem reembolso |
| Esc | Liberar mouse |

## Escopo desta versão

- Arena local de teste, sem conexão multiplayer. XP, nível e pontuação individuais; ranking local com seis bots, sem ranking de servidor.
- Ferro reaparece, coletado com picareta. Zumbis dão comida diretamente ao inventário e reaparecem.
- Chefe dá arma lendária por 180 segundos, munição de reserva infinita, recarga obrigatória. Após expirar ou perder portador sem assassino válido, chefe volta após 60 segundos. Marcador vermelho no minimapa.
- Transferência da arma ao assassino usa as regras GDScript compartilhadas por humano e bots; ainda não existe PvP online.
- Veículos arcade experimentais: entrada/saída com verificação de espaço, direção, volume de colisão durante a condução, colisão quando estacionados e dano por impacto calculado a partir da velocidade anterior à colisão. Não há física de rodas, combustível, reparo ou dano ao veículo.
- Zumbis usam visão, memória curta do último ponto visto, patrulha, busca de caminho em uma grade A* e preparação de ataque. Os ataques verificam distância e obstáculos no momento do dano. Animações importadas dos modelos originais, integração não testada visualmente.
- Picareta com acerto crítico na região superior do zumbi; casas simples com entrada e móveis, sem construção de bases.
- Não é uma fusão completa dos repositórios originais: o código do protótipo é novo, inspirado nos sistemas lidos do FPS e City Builder. O instalador importa somente os modelos de cidade originais. Não importa a cena original nem o sistema de construção.

## Código

- `game/rules.gd`: regras nativas, independentes das cenas. Estado dos jogadores, armas, munição, morte, chefe, transferência e timers.
- `game/world.gd`: mundo 3D, integração de recursos, HUD, minimapa e respawn.
- `game/player.gd`: câmera e movimentação.
- `game/actor.gd`: inimigos, percepção, estados de ataque, reação a acertos.
- `game/navigation.gd`: navegação A* na malha horizontal de ruas.
- `tests/navigation_test.gd`: teste de contorno de edifícios e células bloqueadas. Execute `godot --headless --path . --script res://tests/navigation_test.gd`.
- `tests/rules_test.gd`: testes de regras em GDScript. Execute na raiz: `godot --headless --path . --script res://tests/rules_test.gd` (use o executável do Godot instalado no seu PC).

## Verificação e alterações 0.2

- Removida a extensão Lua e a ponte de execução de código por texto. Chamadas diretas às regras GDScript.
- Munição carregada da arma lendária separada da arma normal para evitar munição grátis quando a recompensa expira.
- Revisão estática de referências e arquivos concluída; o Godot não está instalado neste ambiente e o acesso direto aos downloads está indisponível. Os testes nativos e a cena ainda precisam ser executados no motor. Não é um build final nem APK.

## Arte e licenças

Modelos selecionados dos ZIPs Kenney Food, Blaster, Car, Furniture e Quaternius Zombie Apocalypse estão incluídos, com os arquivos originais de licença em `licenses/`. O pacote Zombie contém um texto de licença CC0 que cita outro nome de pacote; o arquivo foi preservado como fornecido. O pacote Ultimate House Interior não foi usado ainda. City Builder: https://github.com/KenneyNL/Starter-Kit-City-Builder . FPS de referência: https://github.com/KenneyNL/Starter-Kit-FPS .

## Alterações 0.3

- Visão com raycast, memória de 6 segundos, patrulha e navegação A* em torno dos edifícios; o chefe usa um alcance de percepção maior, em vez de perseguir globalmente.
- Ataques com preparação e recuperação: se o alvo estiver fora do alcance ou atrás de obstáculo no momento do golpe, não recebe dano.
- Animações Walk, Idle, Run, Idle_Attack, HitReact e Death (nomes confirmados nos arquivos GLTF selecionados). Barras de HP nos inimigos.
- HUD com vida e XP em barras, minimapa com edifícios e carros, indicação de acerto, dano e recarga. Animação provisória da picareta.
- Carros com colisões aproximadas, verificação de espaço para entrar/sair, velocidade pré-impacto. Não é simulação física de veículos.
- Preservados os valores e funções de `rules.gd` da 0.2. Ainda é jogo local; não existe PvP ou ranking online.
- Testes de navegação incluídos, mas não executados: o Godot e um analisador de GDScript não estavam disponíveis. A verificação desta versão foi estática (referências, animações nos GLTF, integridade dos arquivos e alterações no código).
- A cidade original continua dependendo do instalador opcional; não foram adicionados modelos novos nesta atualização. A navegação considera as caixas de colisão fixas dos edifícios, não obstáculos dinâmicos, e não é um sistema de navegação em interiores.

## Versão 0.4 — competição local (offline)

- Seis rivais controlados por IA: Neko, Ghost, Rex, Mika, Bolt e Nova.
- Rivais coletam os mesmos depósitos de ferro, fabricam munição, recarregam, comem, escolhem armas ao alcançar o nível 2 e disputam o chefe. Usam a mesma instância de `rules.gd`; recompensas são creditadas ao autor da eliminação.
- Zumbis e chefe agora procuram adversários humanos ou bots; mantêm perseguição, memória e ataque com verificação de obstáculos.
- Ranking de participantes vivos em tempo real; pontuação reinicia ao morrer. O portador da lendária é marcado no minimapa e no ranking, independentemente de ser bot ou humano.
- Bots renascem após 4 segundos, com proteção de 3 segundos e inventário inicial. Bot não conduz veículo nesta versão. Armas dos bots usam posicionamento provisório, ainda sem encaixe nos ossos das mãos.
- Mantidos os valores anteriores (inclusive duração lendária de 180 s e renascimento do chefe após 60 s), sem Lua.
- Novos arquivos: `game/rival.gd`, `tests/competition_test.gd`.

### Testes no Godot 4.6

Depois de importar o projeto, execute no terminal (ajuste o caminho do executável Godot):

```sh
godot --headless --path . --script res://tests/rules_test.gd
godot --headless --path . --script res://tests/navigation_test.gd
godot --headless --path . --script res://tests/competition_test.gd
```

A versão 0.4 foi revisada estaticamente; não foi possível executar os testes nem a cena neste ambiente, pois o executável do Godot não está instalado. Multiplayer, construção de bases e controles móveis continuam pendentes. Execute PREPARAR.bat para importar os modelos originais da cidade, ou abra o projeto sem esse passo para usar as geometrias provisórias.

## Versão 0.5 — mapa procedural e acerto de cabeça

- Picareta causa 12 HP no corpo e elimina zumbis comuns com um único golpe na região superior da cápsula de colisão (25% superiores). O chefe continua recebendo dano normal. Armas de fogo e economia inalteradas. Marcador vermelho e mensagem de acerto crítico.
- Quatro regiões, com posição escolhida por seed: floresta, bairro residencial, cidade e área industrial. Variação de vias secundárias, dimensões e cores de casas, praças, parques e vegetação. As vias continuam ortogonais e o tamanho total permanece 100 x 100 m para manter o ritmo de combate.
- Casas simples com telhado, entrada aberta, janelas decorativas e móveis Kenney; a IA considera os edifícios obstáculos inteiros na navegação A*, não explora interiores. Árvores e rochas low-poly geradas por código. Dois modelos originais de contêiner Quaternius incluídos.
- Ferro, zumbis, chefe e carros passam a procurar locais abertos respeitando obstáculos e outros atores. Três veículos originais Kenney diferentes, ajustados pelo comprimento e alinhados à rua; física continua experimental.
- `game/map_layout.gd`: gerador determinístico dos bairros/ruas/lotes; `game/combat_zones.gd`: dano da picareta por altura; `tests/map_combat_test.gd`: casos para validar os dois sistemas.
- Opcional: `godot --path . -- --seed=42` repete o layout (posições dos atores ainda variam). O seed é mostrado na mensagem inicial e no terminal.
- Testes: `godot --headless --path . --script res://tests/map_combat_test.gd`. Teste adicionado, mas não executado neste ambiente; Godot não está instalado. Regras da versão 0.4 foram preservadas byte a byte. Encaixe das armas nas mãos, navegação interior, controles móveis e multiplayer ainda pendentes.


## Versão 0.6 — armas, veículos e cenário

- Armas Kenney: verificada a geometria dos quatro GLB em projeção lateral. Os canos já apontam para -Z; removida a rotação de 90 graus da câmera, adicionadas escalas por arma e compensações de empunhadura. Recuo e golpe da picareta usam uma única animação por vez.
- Rivais: os modelos Sam contêm acessórios originais ligados ao esqueleto da mão esquerda; os acessórios não utilizados são ocultados e a arma correspondente à progressão é exibida. Fallback para arma Kenney caso o importador não preserve o nome do acessório. Os modelos dos rivais podem diferir dos modelos em primeira pessoa.
- Veículos: câmera externa com retração por raycast, aceleração e direção suaves, dimensões de colisão a partir do AABB dos modelos, rodas girando conforme deslocamento e esterçamento. Ainda é física arcade com CharacterBody3D, não suspensão real. Câmera e colisão de caminhada restauradas ao sair. Velocidade máxima e dano de atropelamento preservados.
- Casas: janelas abertas com vãos reais, molduras e soleira decorativa; variações de quarto, sala, cozinha e escritório usando 9 modelos adicionais do Furniture Kit original. Colisões dos móveis seguem o tamanho dos modelos. Os bots ainda navegam preferencialmente por fora dos imóveis.
- Floresta: maior densidade de árvores e arbustos decorativos. A geração de distritos e lotes permanece a da 0.5.
- Regras, hit crítico da picareta, IA dos zumbis e layout-base preservados byte a byte. O tiro através das janelas abertas é uma nova possibilidade; controles de carro e aparência foram refinados.
- Teste adicional de importação dos modelos: `godot --headless --path . --script res://tests/asset_import_test.gd` após importar no editor. Os testes GDScript existentes continuam incluídos.
- Verificação realizada: geometria dos GLB das armas, nomes de nós e acessórios nos arquivos GLTF/GLB, integridade dos modelos, referências e comparação dos arquivos de regras. O executável Godot não está disponível neste ambiente, portanto não houve teste em execução nem validação visual da cena. Multiplayer e construção de bases continuam pendentes. Não precisa executar PREPARAR.bat.


## Versão 0.7 — construção de bases

- Barricada metálica (8 ferro, 100 HP) e muro reforçado (16 ferro, 220 HP), peças de 2 m. Prévia verde/vermelha, rotação em 90 graus e encaixe na grade de 1 m. Limite de 12 estruturas simultâneas. Valores provisórios de balanceamento.
- Colisão e linha de visão verificadas antes de gastar ferro. Proibido construir nas ruas, dentro de edifícios, sobre obstáculos, outros atores ou perto do nascimento inicial. Estruturas podem ser destruídas por tiros, picareta, atropelamento e ataques de IA quando bloqueiam o alvo. Não dão XP ou pontos.
- Estruturas pertencem ao jogador local nesta versão, são removidas ao morrer e podem ser desmontadas com X sem reembolso. Bots não constroem ainda. As bases não são persistentes.
- A navegação é recalculada após colocação e destruição, e as estruturas aparecem em dourado no minimapa.
- `game/build_catalog.gd` contém os parâmetros da construção, `game/construction.gd` o controlador de colocação e `game/fortification.gd` a vida e destruição. Os modelos das barricadas são gerados por código, sem novos assets externos.
- Teste novo: `godot --headless --path . --script res://tests/construction_test.gd`. Verificação estática de arquivos e ZIP feita; não foi possível executar o Godot neste ambiente. As regras de combate, progressão, munição e geração do mundo foram mantidas. Multiplayer online, bots construtores e Android continuam pendentes.

## Versão 0.8 — economia da base

- Extrator de ferro: 24 ferro, 140 HP, produz 1 ferro a cada 12 s, estoque máximo 8. Horta: 18 ferro, 80 HP, produz 1 comida a cada 25 s, estoque máximo 4. Valores provisórios; zumbis continuam dando comida e depósitos continuam sendo a fonte inicial de ferro.
- B abre construção, V alterna entre quatro peças, Q gira, clique coloca. T coleta todo o estoque mirando na estrutura própria a até 5 m (fora do veículo). Produção funciona mesmo com modo construção fechado; para quando estoque cheio. Não concede XP ou pontos. O limite de 12 peças permanece compartilhado. Estoque é perdido com a destruição ou morte do dono. Não há produção offline.
- Modelos provisórios de máquina e horta gerados por código, indicadores de estoque e cores no minimapa. Colisão, destruição e navegação reutilizam o sistema da 0.7. Bots ainda não constroem.
- `game/production.gd` e `tests/production_test.gd`: regras independentes e testes de estoque, custo e coleta. Execute `godot --headless --path . --script res://tests/production_test.gd`. Verificação estática; motor Godot não instalado neste ambiente, testes de execução pendentes.

# Verificação — Dead Harvest 0.26

Data: 13/12/2026. Motor executado: **Godot 4.7.2.stable.official.ed1daf0bf**, Linux, modo `--headless`.

## Resultado

**22 scripts de teste passaram.** A importação limpa terminou com código 0 e sem mensagens `ERROR`, `SCRIPT ERROR` ou `WARNING`. O teste do mundo completo fez **43 verificações, sem falhas**, dentro desse conjunto de 22 scripts.

A primeira importação da 0.25 revelou a ausência de três texturas externas. Elas foram recuperadas dos pacotes originais. Depois da recuperação foi descartado o cache de importação incompleto e feita uma importação limpa. O teste de assets verifica agora a textura de cor nos materiais de todos os 15 modelos afetados; verificar somente a existência das malhas não detectava esse problema.

## Testes executados

Cada nome abaixo corresponde a `tests/<nome>_test.gd`.

| Área | Scripts | Resultado |
| --- | --- | --- |
| Progressão e munição | `survival_009`, `ammo_091`, `upgrades_017` | 3 passaram |
| Coleta, metais e equipamento | `resources_010`, `metals_011`, `equipment_012`, `regrowth_020` | 4 passaram |
| Energia e automação | `power_013`, `automation_014` | 2 passaram |
| Inimigos e exploração | `zombie_types_015`, `blueprints_016`, `exploration_018` | 3 passaram |
| Veículos e interface | `vehicles_019`, `hotbar_021`, `objectives_022` | 3 passaram |
| Movimento, mira e mãos | `movement_023`, `aim_024`, `hands_025` | 3 passaram |
| Importação de assets | `asset_import` | Passou, com materiais texturizados |
| Efeitos de contato | `combat_fx_026` | Passou |
| Ataques e bancada no mundo | `combat_world_026` | Passou |
| Mundo completo e persistência | `world_smoke_026` | Passou: 43 verificações |

Todos terminaram com código 0. As saídas finais constam em `tests/results_026.txt`. Os testes históricos de cidade e multiplayer não foram usados como critérios desta entrega.

## O que foi exercitado na integração

O teste de combate usa raios físicos reais contra fontes e um zumbi. Verifica o último golpe da pedra, saldo e renovação da fonte, tiro contra árvore sem coleta, consumo de uma única bala, arma vazia, ferramenta insuficiente no cobre e dano/reação do inimigo. Os efeitos são instanciados diretamente no teste próprio, porque o mundo pula a renderização dos efeitos em modo sem janela.

O teste da bancada chama os callbacks reais dos menus. Confirma que a ausência da mesa e o menu básico bloqueiam munição; uma mesa próxima permite o lote de 24 balas por 5 ferros; afastar-se ou remover a mesa bloqueia uma ação pendente da interface.

O teste do mundo completo usa a semente 26026. Inicia uma partida, avança 30 frames de física, equipa arma e ferramenta, coleta, usa bancada e fornalha, salva duas vezes com backup, descarrega a cena e executa o caminho de continuar a partida. Confere XP, habilidades, projetos, equipamento, munição, materiais, saldo de fonte, baú, estações, combustível e carga de veículo; avança mais 12 frames depois da restauração. O formato de salvamento permanece v10.

Os saves de teste ficam em um diretório temporário separado. O teste completo recusa executar se `XDG_DATA_HOME` e o diretório de dados do Godot não estiverem dentro desse local isolado. Essa recusa também foi verificada, com código de saída 2 antes de carregar a partida.

## Reproduzir

Importe o projeto uma vez:

```bash
godot --headless --editor --path . --import
```

Execute um teste simples, por exemplo:

```bash
godot --headless --path . -s tests/combat_world_026_test.gd
godot --headless --path . -s tests/combat_fx_026_test.gd
godot --headless --path . -s tests/asset_import_test.gd
```

O teste completo de salvamento abaixo foi preparado para Linux e exige isolamento. Não remova sua checagem de segurança para executá-lo contra os dados da sua partida:

```bash
XDG_DATA_HOME=/tmp/dead_harvest_checks/smoke026 godot --headless --path . -s tests/world_smoke_026_test.gd -- --seed=26026
```

Nos testes simples em Windows, substitua `godot` pelo caminho do executável. Para jogar, abra o projeto e pressione F5, ou use `JOGAR.bat`.

## Limites desta verificação

- Não houve inspeção visual em uma janela renderizada, audição dos sons ou medição de desempenho no Windows/Android. A validação confirma código, importação, materiais, regras e integração; não mede a sensação dos controles.
- O mundo completo foi verificado com uma semente, sem simular uma campanha longa ou todas as combinações de construção.
- A restauração foi testada com um save criado pelos testes. Não foi fornecida uma partida pessoal do usuário para verificar.
- O ambiente fornecia Godot 4.7.2. Não foi executado Godot 4.6 nesta entrega, nem produzido executável exportado para Windows/Android.

# Dead Harvest

Jogo de sobrevivência rural em primeira pessoa, ambientado em um apocalipse zumbi. Combina liberdade de construção e combate inspirados em Rust com agricultura, comércio e relacionamentos inspirados em Stardew Valley.

## Direção estabelecida

- Godot 4, GDScript, mundo 3D e gráficos estilizados.
- Single-player, totalmente offline; sem multiplayer obrigatório, PvP ou servidores.
- O jogador começa sem propriedade e pode escolher onde construir ou recuperar construções abandonadas.
- Construções modulares, cercas e portões destrutíveis. Zumbis podem romper defesas e invadir a fazenda.
- Agricultura, coleta, mineração de recursos, exploração e veículos.
- Cidade próxima com NPCs, compra de sementes e venda de produtos.
- Relacionamentos opcionais, namoro e casamento. NPCs podem morrer permanentemente, inclusive os de profissões essenciais. A perda de serviços tem consequências; uma possível reposição profissional não ressuscita a pessoa.
- Progressão por produção, comércio, exploração, combate e melhoria da propriedade.
- Evitar simulação de mundo excessivamente complexa e tarefas repetitivas sem recompensa.
- Salvamento local. O mundo não avança enquanto o jogo está fechado.

## Base técnica

Reaproveitar o que for adequado do Urban IO 0.31 (Godot 4.6), sem alterar o projeto original. A importação do código e dos assets depende da disponibilidade do pacote original e da verificação de suas licenças. A escavação livre do terreno não faz parte do escopo inicial; pode ser reconsiderada.

## Primeira meta jogável (proposta)

1. Importar e auditar movimentação, combate, terreno, recursos, construções e IA do Urban IO.
2. Isolar dependências de rede e adaptar o jogo a salvamento local.
3. Implementar plantio, crescimento, colheita, inventário e comércio básico.
4. Integrar cercas destrutíveis, ataques zumbis e reparos.
5. Adicionar os primeiros NPCs com interação e consequências persistentes.

## Estado atual

Documento inicial de direção. Código do Urban IO ainda não importado; nenhuma build jogável ou teste de execução foi realizado neste repositório.

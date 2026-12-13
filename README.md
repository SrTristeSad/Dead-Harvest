# Dead Harvest 0.01 — Fundação offline

Derivado do Urban IO 0.33 fornecido pelo autor. Godot 4.6, GDScript, 3D em primeira pessoa. O projeto original não foi alterado.

## Executar
Abra `project.godot` no Godot 4.6 e pressione F5. Selecione Novo mundo. Não é necessário servidor, login ou download de modelos. `JOGAR.bat` também pode abrir o projeto se `godot` estiver no PATH ou se você indicar o executável.

## Nesta versão
- Menu apenas offline; inicialização de servidor desabilitada. Código legado de rede mantido temporariamente para compatibilidade interna, sem opções de conexão no jogo.
- Diretório próprio `user://` para configurações, separado de Urban IO.
- Ranking ocultado; XP e evolução antigos ainda existem como mecânicas provisórias.
- Construções locais não são apagadas quando o jogador morre. A perda de recursos, reinício de evolução e respawn ainda seguem as regras legadas.
- Mantidos terreno procedural, FPS, armas, coleta, construções, veículos, zumbis, iluminação, clima e inventário existentes.

## Controles
WASD, mouse, Espaço; 1 picareta, 2 arma; botão esquerdo ataca/constrói, direito mira; E veículo; B construção, V peça, Q gira, Z/X altura; H reparar, G editar; T saque; Tab mochila; R recarga; F comida; L lanterna; Esc opções; F10 menu (descarta mundo atual).

## Próximas etapas
Salvar mundo local e propriedades; retirar progressão competitiva residual; adicionar cercas e portões, plantio e colheita, cidade com comércio, NPCs e relacionamentos com morte permanente. Não implementados nesta versão. O terreno ainda não é escavável e a construção original exige terreno adequado; liberdade de localização ainda precisa de expansão.

## Validação e licenças
Os avisos CC0 fornecidos para Kenney e Quaternius foram mantidos em `licenses/`. Os arquivos de origem e notas estão preservados em `docs/urban-io/`; a correspondência exata de todos os modelos e sons com suas licenças ainda precisa ser auditada antes da publicação integral. Testes de rede legados não são critérios de aceitação de Dead Harvest. Verificação estática realizada; Godot não está instalado no ambiente de preparação, portanto a execução real não foi validada.

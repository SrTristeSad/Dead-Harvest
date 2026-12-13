# Dead Harvest 0.66 — Casas rurais residenciais

## Adicionado
- Layout de exploração 7: até duas novas residências, IDs 9 e 10, mantendo os IDs e o prefixo de geração dos nove locais anteriores. A geração pode produzir menos locais conforme os limites de terreno.
- Duas ambientações residenciais com móveis Kenney já existentes e objetos do pacote de sobrevivência já licenciado. Telhados inclinados, fachadas com janelas abertas, sala/cozinha e quarto com passagem de dois metros.
- Suprimentos no fundo da residência; recuperação, XP, minimapa, colisão e navegação reutilizam os sistemas existentes. Móveis de cenário não são baús interativos.
- Os layouts 1–6 e o formato de salvamento 21 permanecem inalterados.

## Corrigido
- PUBLICAR.bat, PUBLICAR_COMMIT.bat e PUBLICAR_GITHUB.md não apontam mais para Dead-Harvest-2.
- Testes históricos ajustados para os novos IDs válidos; teste de smoke atualizado para o formato de salvamento 21 já utilizado pela versão 0.65.

## Validação
- Revisão estática de integração, compatibilidade dos layouts, geometria e caminhos dos assets.
- Novo teste `tests/rural_houses_066_test.gd`: planejamento determinístico, prefixo legado, colisão planar, corredor, rota A* até a caixa e recursos existentes.
- Godot não disponível no ambiente de desenvolvimento: importação, compilação, testes automatizados GDScript e avaliação visual ainda precisam ser executados.
- Tag v0.66: requer criação por Git autenticado se não houver ferramenta de publicação de tags.

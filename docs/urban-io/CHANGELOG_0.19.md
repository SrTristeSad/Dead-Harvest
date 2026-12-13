# Urban IO 0.19 — Madeira e abrigos

Godot 4.6, GDScript nativo. Sem bots de jogadores. Base 0.18.

## Mudanças
- Árvores permanentes rendem 4 madeira por golpe de picareta, com XP e pontos. O HUD mostra a madeira. B constrói uma cabana de madeira por 40 madeira (10 golpes), cerca de 6 m à frente, em terreno livre; custo e limite validados pelo servidor. Uma cabana por jogador vivo, removida ao morrer ou desconectar. Paredes e telhado sólidos, entrada aberta, sem portas, produção automática ou editor modular. Não há demolição ou dano às cabanas nesta versão.
- Arena de 240 x 240 m, sem casas pré-construídas, ruas, portas, bases modulares, barricadas ou produção passiva. Florestas, bosques, clareiras, rochas e vegetação procedurais por seed; terreno plano com variação de cor. Os nove carros aparecem espalhados em locais livres, com orientação variada. Ferro permanente, 10 zumbis, chefe, comida e ranking preservados.
- Clique direito mantido: mira aproximada, FOV de 80 para 48 graus, sensibilidade reduzida e arma deslocada em direção ao centro. A retícula desenhada acompanha a mira; ao dirigir some. A picareta utiliza um ponto. É zoom cosmético com alinhamento aproximado da arma, não mira de ferro calibrada; o raycast de combate continua no centro da câmera e o dano/cadência não mudam.
- Removida a mão procedural 0.17. Não há mão de substituição nesta versão. Modelos originais das armas preservados.
- Evoluções do nível 7 substituídas: Prospector (+2 ferro por golpe, cumulativo com Minerador) ou Socorrista (+15 HP por comida, cumulativo com Médico). São valores provisórios. Mantidas as demais escolhas e a progressão.
- Servidor aceita apenas a nova construção de cabana, sem comandos antigos de bases, produção ou portas. Cabanas e inventário de madeira são replicados. Protocolo 19, atualize todos os clientes e servidor juntos.

## Abrir e atualizar
Extraia o projeto completo, abra project.godot no Godot 4.6 e pressione F5. Para atualizar da 0.18, extraia o pacote de atualização em outra pasta, feche o editor/servidor e execute ATUALIZAR.bat. O atualizador verifica hashes, faz backup dos arquivos modificados e removidos e restaura em caso de falha. Não requer internet.

## Controles
WASD mover; mouse olhar; Espaço pular; 1 picareta; 2 arma; clique esquerdo atacar; clique direito mantido mirar; C fabricar munição; R recarregar; F comer; 3/4 evolução; E entrar/sair do carro; B construir cabana; Escape soltar mouse; F10 voltar ao menu.

## Multiplayer
Jogar sozinho, hospedar ou entrar por IP/porta UDP (24560 por padrão). Servidor dedicado: `godot --headless --path . -- --server --port=24560`. Importe recursos antes de iniciar. Atalhos SERVIDOR.bat e servidor.sh. Não há matchmaking, autenticação, anti-cheat completo ou testes de carga; use com jogadores conhecidos. Veja CHANGELOG_0.18.md para histórico.

## Verificação
Testes de mundo, mira, evolução, rede e combate disponíveis em tests/. Exemplo: `godot --headless --path . --script tests/world_019_test.gd` após importar. Testes antigos de casas/produção foram removidos ou adaptados para não exigir funções retiradas. Revisão estática e integridade dos ZIPs; Godot e PowerShell não disponíveis neste ambiente. Testes de execução, alinhamento visual, shader e multiplayer pendentes. A geometria continua plana, não há terreno elevado nem streaming de setores. Modelos antigos de casas e móveis permanecem no pacote de assets, não são carregados no mundo.

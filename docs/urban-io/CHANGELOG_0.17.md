# Urban IO 0.17 — Perseguição limitada e empunhadura FPS

Godot 4.6 / GDScript nativo. Base 0.16. Sem bots de jogadores e sem Lua.

## Novidades 0.17

- Zumbis comuns detectam jogadores a até 18 m, abandonam a perseguição após 14 s, ao perder contato por 4 s ou ao ultrapassar o raio de 34 m de sua região. Ao alcançar a última posição sem reencontrar o alvo, também desistem. Retornam pela navegação A*, cancelam ataques pendentes e só detectam jogadores novamente 5 s após voltar. Se não houver caminho por 3 s, retomam a patrulha em sua posição alcançável. Alternam caminhada e espera ao patrulhar. O chefe tem limites próprios (42 m de detecção, 24 s de perseguição, memória de 6 s, raio de 60 m e pausa de 7 s). Não recuperam vida ao desistir. Ataques sofridos não reiniciam a duração da perseguição nem interrompem a pausa de retorno.
- Mão direita enluvada com dedos, palma, punho e manga low-poly gerados em GDScript, sem novas dependências. Posição independente para pistola, rifle, pesada, lendária e picareta. A mão acompanha as animações existentes de recuo e golpe, e some juntamente com a arma ao dirigir/construir. Não é uma malha esquelética; sem animação independente de dedos ou recarga. O encaixe visual precisa ser conferido dentro do motor.
- Mapa 240 × 240 m, população, veículos, portas, mineração, recursos e progressão preservados. Protocolo 17: atualize servidor e clientes juntos.
- Atualizador Windows de 0.16 para 0.17: extraia em outra pasta, feche o jogo/editor/servidor, execute ATUALIZAR.bat e indique a pasta antiga. Backup e verificação por hash. Não requer internet.
- Teste adicional: `godot --headless --path . --script tests/world_017_test.gd` (após importar). Verifica estado de retorno, pausa, limites e componentes de mão. Teste escrito, não executado: não há Godot ou PowerShell neste ambiente. Teste visual, integração da IA e multiplayer ainda pendentes.

# Urban IO 0.16 — Mundo ampliado, portas e perseguição (experimental)

Godot 4.6 / GDScript nativo. Sem bots de jogadores, Lua ou plugins. Base: versão 0.15. Modelos e progressão até nível 7 preservados.

## Novidades da 0.16

- Mapa 240 × 240 m (6,25 vezes a área anterior), 36 quadras, 10 ruas principais/secundárias, quatro distritos, floresta maior. Limites físicos, minimapa, construção, posições de nascimento e navegação foram adaptados. 48 depósitos permanentes de ferro e nove carros; 10 zumbis comuns, espaçamento mínimo de 22 m ao nascer e renascimento de 35 s. Chefe preservado.
- Atropelamento: contato frontal/lateral efetivo a partir de 5 m/s elimina zumbis comuns e jogadores a pé sem proteção; dano, comida, XP, pontuação e transferência da lendária seguem as regras existentes. Chefe recebe 50 de dano por impacto, com intervalo de 0,8 s por carro. Motoristas de outros carros não são eliminados por contato direto entre veículos. Todos os resultados são validados pela autoridade.
- Portas: G mirando na folha ou no vão da porta a até 3 m (3,5 m na folha). A abertura para dentro verifica o setor real de giro em vez de bloquear todo o círculo em torno da dobradiça. Se houver alguém no trajeto, a porta não fecha/abre. Colisão continua sendo alterada imediatamente e visual animado em 0,28 s. Identificadores estáveis por seed e estado replicado.
- IA: zumbis só detectam alvos válidos, perseguem o agressor após receber dano, mantêm memória de 8 s (chefe 10 s), recalculam a rota quando o alvo muda ou ficam presos, e usam navegação mais fina de 0,75 m. Portas abertas e móveis entram no planejamento; o chefe usa uma malha com margem maior e evita interiores. Zumbis não abrem portas fechadas. Alcance de detecção 23 m (chefe 42 m). Sem mudança no dano dos ataques.
- Protocolo 16: servidor e clientes devem ser atualizados juntos. Atualizador Windows para 0.15 → 0.16: extraia o pacote em pasta separada e execute ATUALIZAR.bat após fechar o Godot. Não baixa da internet. Backup e verificação por hash.
- Teste novo: `godot --headless --path . --script tests/world_016_test.gd`, após importar recursos. Verifica dimensões, navegação distante, abertura/fechamento, bloqueio de giro e regras de atropelamento. Os testes anteriores foram ajustados para as novas dimensões e contagens. Não foi possível executar Godot nem PowerShell neste ambiente: comportamento, FPS e rede precisam de validação prática. Mapa maior aumenta custo de geração, memória e renderização; não há streaming de setores ainda.

## Como abrir

Extraia o ZIP, importe `project.godot` no Godot 4.6 e pressione F5. Aguarde a importação de todos os recursos.

- Jogar sozinho: mundo completo, sem adversários artificiais. Zumbis e chefe continuam ativos. Todos os controles anteriores, inclusive veículos.
- Hospedar partida: escolha seu apelido e a porta UDP (24560 por padrão); a janela que hospeda também participa como jogador real.
- Entrar em partida: digite o IP do anfitrião, a porta e seu apelido. Em duas instâncias no mesmo PC, use 127.0.0.1. Na LAN, use o IP privado do anfitrião. F10 volta ao menu e encerra a sessão atual.

Para jogar pela internet, é necessário que a porta UDP esteja acessível no firewall/roteador/VPS. Não há serviço de matchmaking, relay, autenticação ou descoberta pública.

## Servidor dedicado

O servidor dedicado não entra no ranking. Nenhum jogador é criado até a conexão de um cliente humano. Use o mesmo projeto importado e uma instalação Godot 4.6 acessível. Em Linux/Windows, primeiro importe os recursos:

```
godot --headless --path . --editor --import
```

Inicie o servidor na pasta do projeto:

```
godot --headless --path . -- --server --port=24560
```

`servidor.sh` e `SERVIDOR.bat` são atalhos. Se Godot não estiver no PATH, configure a variável GODOT_EXE com o caminho completo do executável. Exemplo Linux: `GODOT_EXE=/opt/godot ./servidor.sh --port=24560`.

Na primeira versão da rede, o limite configurado é de 16 clientes por servidor (provisório, sem testes de carga). Use somente em ambiente de teste com jogadores conhecidos. Sem persistência de contas, autenticação, criptografia de transporte, proteção contra ataques de rede ou anti-cheat completo.

## O que mudou

- Removido `rival.gd` e a criação/respawn de seis bots. O ranking se alimenta exclusivamente de participantes humanos. `network_avatar.gd` representa comandos recebidos de um cliente real; não escolhe alvos nem coleta autonomamente.
- Servidor autoritativo ENet: clientes enviam direção, mira, salto, disparo e pedidos de ação. A simulação do movimento, alcance e colisão, dano, custo, inventário, munição, XP, pontuação, morte e prêmio lendário acontece na autoridade.
- Mesmo mapa procedural por seed; snapshots de jogadores, zumbis, chefe, ferro, carros, estruturas e produção. Comandos de movimento em 25 Hz; snapshots em 10 Hz. Comandos discretos com validação e limite simples de frequência.
- Construções pertencem ao jogador que pagou. Só ele recolhe produção ou desmonta diretamente suas estruturas. Morte/desconexão remove apenas as estruturas daquele jogador. O portador que desconecta perde a lendária; o ciclo de respawn do chefe é mantido.
- Munição, coleta, níveis, zumbis, recompensa e tempo da lendária permanecem com as regras da 0.8. Em rede, os clientes renascem imediatamente com proteção de 3 segundos, assim como a regra original do jogador local.
- Veículos: E solicita entrada/saída na autoridade; WASD dirige. O mesmo controlador físico atende solo, anfitrião e clientes do servidor dedicado. O servidor valida proximidade, espaço e motorista exclusivo. A morte ou desconexão libera o carro. Posição, orientação, rodas, velocidade e ocupação seguem no snapshot. Construção e disparos ficam indisponíveis ao volante; o dano por atropelamento é calculado na autoridade.
- Protocolo 15: versões anteriores são incompatíveis. Atualize servidor e clientes juntos. Ainda não há predição de movimento local nem compensação histórica de latência para disparos. O protótipo online ainda precisa de testes reais.

## Controles

WASD mover, mouse mirar, espaço pular. 1 picareta, 2 arma, clique esquerdo atacar, C criar munição, R recarregar, F comer, 3/4 escolher a próxima evolução. G abrir/fechar porta mirando nela. E carro (solo e rede), B construção, V trocar estrutura, Q girar, X desmontar, T recolher produção. Escape libera mouse; F10 retorna ao menu.

## Testes

Os testes existentes de regras continuam em `tests/`. O teste de competição usa identidades sintéticas apenas como dados de teste, não como bots em partidas. Após importar recursos, rode cada script com `godot --headless --path . --script tests/rules_test.gd` (substitua pelo nome desejado). `tests/network_smoke.gd` inicia um processo dedicado separado na porta 24561, conecta um cliente e verifica seed, ausência de bots, snapshots e rejeição de crafting sem ferro. Rode `godot --headless --path . --script tests/network_smoke.gd`. A porta precisa estar livre.

Nesta entrega, o Godot não estava disponível no ambiente de desenvolvimento; testes GDScript e conexão real ainda não foram executados. O ZIP e as referências foram checados estaticamente. Consulte `CHANGELOG_0.9.md` e `CHANGELOG_0.8.md` para o histórico. Teste adicional: `godot --headless --path . --script tests/vehicle_authority_test.gd` verifica ocupação exclusiva, troca de forma de colisão e liberação. Também não foi executado neste ambiente.

## Teste manual em duas janelas

Hospede uma partida, entre com outra instância 0.11 via 127.0.0.1 e aproxime ambos os jogadores de um veículo. Pressione E em uma janela, dirija com WASD e observe a outra. Tente assumir o mesmo veículo com o segundo jogador: a solicitação deve ser recusada. Saia com E e tente novamente; teste também desconectar ao volante e reconectar. Os veículos continuam com física arcade, um ocupante e sem dano estrutural próprio.


## Novidades da 0.11

- Jogadores remotos, zumbis e carros usam um buffer de até 12 poses com timestamp do servidor; reprodução com atraso nominal de 150 ms, interpolação de posição, ângulo e rodas. Não há extrapolação após o último estado recebido.
- Jogador local e carro que ele dirige seguem a última posição autorizada com suavização exponencial (24/s), sem o buffer de 150 ms adicional. A câmera continua com mira local imediata; a movimentação ainda depende da rede e não é predita.
- Motorista e carro compartilham a mesma pose visual. Trocas de ocupação, renascimentos e teletransportes limpam o histórico ou reposicionam imediatamente o personagem. O contador de renascimento é transmitido no snapshot.
- Pacotes de estado antigos são descartados. O relógio de interpolação ajusta gradualmente sua velocidade para acompanhar o servidor. Após 1 segundo sem estado, é mostrado um aviso; ao retomar, aparece uma mensagem de recuperação.
- Os temporizadores de envio preservam a fração de tempo restante: entradas em aproximadamente 25 Hz e snapshots em 10 Hz.
- Nenhuma regra de dano, economia, armas, XP ou IA foi alterada. Sem bots de jogadores.

### Testes adicionais

`godot --headless --path . --script tests/pose_buffer_test.gd` verifica posição interpolada, rotação pelo arco curto, descarte de pacotes antigos, ausência de extrapolação, teletransporte e limite do buffer.

Teste manual: abra duas instâncias 0.12, mova um jogador e observe o outro; dirija um carro, entre/saia, morra e confira o renascimento. Em uma rede com latência, confira se a movimentação permanece suave e se o aviso de conexão aparece ao interromper o tráfego. Não confunda suavização com redução do ping. A atualização foi revisada estaticamente; o motor não estava disponível para executar os testes.


## Novidades da 0.12

- Disparos e golpes usam uma única resolução autoritativa para solo, anfitrião e clientes. O servidor conserva os valores de alcance, dano, cadência, munição e recompensas. Não há raycast de dano no cliente.
- Recuo visual local antecipado quando o último inventário recebido permite disparar. A confirmação de dano e o marcador de acerto continuam exclusivamente autoritativos. Uma previsão cosmética pode ocorrer sem disparo confirmado se o inventário estiver desatualizado ou se a cadência do servidor bloquear o comando.
- O clique rápido usa um contador monotônico repetido nos pacotes de entrada, de modo que uma pressão curta entre amostras pode ser processada uma vez. Cliques feitos durante cooldown não ficam em fila; vários cliques entre pacotes podem ser agrupados.
- Rastros de disparo, flashes e impactos simples em 3D. Marcador amarelo para acertos confirmados, vermelho para crítico da picareta, impacto neutro em parede ou jogador protegido. O atirador recebe confirmação confiável, outros clientes recebem efeitos descartáveis no canal 3, alinhados ao relógio de interpolação. Efeitos atrasados são descartados; o número de instâncias é limitado a 96 por cliente. Servidor headless não instancia efeitos gráficos.
- Sem alteração em modelos originais, geração procedural, regras de economia, IA, construções, veículos ou duração da lendária. Sem bots de jogadores, sem Lua. Efeitos são geometria provisória, sem novos áudios ou animações esqueléticas de tiro.

### Testes da 0.12

- `godot --headless --path . --script tests/combat_authority_test.gd`: testa dano entre anfitrião e cliente representado em cena, proteção de renascimento, bloqueio por parede, consumo de uma bala, cooldown, carregador vazio e rejeição da resolução no cliente.
- `godot --headless --path . --script tests/network_smoke.gd`: inclui envio de clique curto e reenvio do mesmo contador, verificando o consumo único da munição.
- Em duas janelas da 0.12, desative a proteção de nascimento aguardando três segundos. Atire em um jogador, em uma parede e no ar; confira consumo de munição, marcador, rastros e impactos nas duas janelas. Teste a picareta na cabeça e no corpo de zumbis, depósitos de ferro, veículos e a arma lendária.
- Verificação nesta entrega: ZIP, referências estáticas e comparação dos arquivos preservados. Godot não disponível no ambiente: testes acima não foram executados e a aparência e o funcionamento real da rede ainda precisam ser validados.


## Novidades da 0.13

- Seis zumbis comuns no mapa, mais um chefe. Nascimentos separados por pelo menos 12 m de outros zumbis e 14 m de jogadores, com nova tentativa se não houver espaço. Após morrer, o zumbi comum renasce depois de 35 s, em outro ponto disponível. O chefe mantém suas regras anteriores. A perseguição dos zumbis continua podendo reuni-los.
- Depósitos de ferro permanentes, sem contador de durabilidade ou remoção. Cada golpe válido continua dando 4 ferro (6 com a escolha Minerador). O intervalo da picareta permanece 0,45 s e o crítico na cabeça dos zumbis comuns foi preservado.
- Picareta com cabeça metálica de duas pontas e animação de preparação, golpe e recuperação. A animação em primeira pessoa é cosmética; o dano ainda é resolvido no instante do ataque pelo servidor.
- Portas sólidas nas casas e nos prédios gerados com entrada. Mire na folha da porta e pressione G a até 3 m; a porta abre ou fecha, desde que não haja personagem ou veículo perto do vão. Portas usam identificadores estáveis por seed e seu estado é replicado pelo servidor. A interação é instantânea, sem animação de dobradiça. Zumbis não abrem portas; o navegador continua planejando rotas externas, como antes. Não foram adicionadas portas ao catálogo de construção do jogador.
- Ao alcançar um nível, escolha uma melhoria com 3 ou 4 no painel superior; as escolhas pendentes ficam disponíveis e devem ser feitas em ordem. Nível 2: Rifle ou Pesada (mesma regra de troca de arma anterior). Nível 3: Minerador (+2 ferro/golpe) ou Médico (+10 HP/comida). Nível 4: Suprimentos (+8 balas/criação) ou Recarga rápida (0,8 s). Nível 5: Resistência (+25 HP atual e máximo) ou Velocidade (+20% movimento a pé). Escolhas são exclusivas por nível e reiniciam ao morrer. Não é necessário clicar em um menu nem pausar a partida. A troca de arma normal continua indisponível enquanto a lendária estiver ativa.
- Protocolo 13: atualize clientes e servidor juntos. Sem bots de jogadores e sem Lua.

### Atualização no Windows

Feche o Godot e o servidor. Extraia a versão 0.13 ou o ZIP de atualização em uma pasta **separada**. Execute `ATUALIZAR.bat`, informe a pasta da versão 0.12 que contém `project.godot` e confirme. O atualizador verifica a versão de origem e os arquivos necessários, cria uma pasta de backup ao lado do projeto e copia apenas os arquivos listados. Não apaga outros arquivos nem os modelos existentes. Em caso de erro durante a cópia, tenta restaurar os arquivos alterados. O ZIP completo também pode ser aberto diretamente como um projeto novo. A atualização não instala o Godot nem atualiza automaticamente pela internet. Configurações do usuário no Godot são separadas por nome de projeto, que muda com a versão.

### Testes da 0.13

- `godot --headless --path . --script tests/evolution_test.gd`: escolhas pendentes, bloqueio de escolhas futuras/duplicadas, efeitos, morte e lendária.
- `godot --headless --path . --script tests/world_013_test.gd`: coleta repetida sem remoção do depósito e portas com estado/colisão; verificação da configuração de densidade.
- Teste manual: mine um depósito mais de quatro vezes, escolha melhorias nos níveis 2–5, abra e feche portas pelos dois lados e repita em duas instâncias 0.13. Confira os zumbis em diferentes seeds. Teste o atualizador em uma cópia da 0.12.
- Godot e Windows/PowerShell não disponíveis neste ambiente. Testes de execução, aparência, interação e multiplayer ainda não executados. Valores novos são provisórios.


## Novidades da 0.14

- Portas com animação visual de dobradiça de 0,28 s, acabamento em painéis e verificação conservadora do espaço em torno da dobradiça. A colisão muda imediatamente na autoridade; a imagem acompanha em 0,28 s. Sem reversão durante a animação na autoridade. A replicação usa o estado já existente.
- Evoluções em dois cartões separados, usando 3/4, com vantagens e histórico dos benefícios passivos no HUD. Sem alterações nos níveis, custos ou efeitos.
- Ao mirar em depósitos ou portas, aparece a indicação de interação e quantidade prevista de ferro. O servidor continua validando o golpe e o alcance; a indicação não concede recursos.
- Mineração confirmada cria sete fragmentos visuais que desaparecem automaticamente. Nenhuma mudança nos depósitos permanentes, quantidade de ferro, dano ou população de zumbis.
- Protocolo 14: atualizar todos os participantes. Sem Lua, sem bots. Modelos existentes intactos.
- Atualização: extrair o pacote 0.14 em outra pasta, fechar o Godot e executar ATUALIZAR.bat, apontando para a pasta da versão 0.13. Backup e conferência por hash. Não é um atualizador online.
- Testes: `godot --headless --path . --script tests/world_014_test.gd` verifica as transições visuais, bloqueio da área da porta, cartões, histórico e descarte dos efeitos. Godot e PowerShell indisponíveis no ambiente desta entrega; teste não executado. Verificação estática e integridade dos arquivos apenas.

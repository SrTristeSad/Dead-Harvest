# Dead Harvest 0.89 — Atualização visual

A integração está no código, mas os arquivos binários dos modelos foram preparados em um ZIP separado (`Dead-Harvest_Assets_0.89.zip`). Extraia-o na raiz do projeto, preservando `assets/visual_upgrade/`, e reabra no Godot 4.6.2. Sem o pacote, o jogo conserva os modelos anteriores.

- 8 aparências de infectados com roupas de trabalhador, fazendeiro, civil, punk e soldado, homens e mulheres. Modelos GLB derivados de Ultimate Modular Men/Women (Quaternius). Materiais dessaturados e pele alterada. Seleção determinística por tipo/posição inicial, sem mudar o RNG de gameplay.
- Clips Idle, Walk, Run, Run_Arms, Idle_Attack, Punch, HitReact e Death. Poses de braços de UAL2 Standard (Zombie_Idle_Loop, Zombie_Walk_Fwd_Loop e Zombie_Scratch) adaptadas offline aos rigs modulares; locomoção inferior e morte/reação nativas. O código verifica todos os clips antes de aceitar o modelo. Não se trata de retarget integral da biblioteca.
- Sedan, hatchback e pickup FBX da RGS Dev preservam os três índices de veículos salvos. Rodas separadas identificadas por nome, orientação verificada e raio calculado pelo modelo. O sistema de direção e suspensão permanece; dimensões da colisão seguem o modelo normalizado. Se a validação das rodas falhar, usa o carro antigo.
- Prévia 3D opcional do sobrevivente masculino no inventário. Modelo feminino preparado para uso futuro. Câmera e mãos em primeira pessoa preservadas.
- Licenças CC0 verificadas nos quatro ZIPs originais; manifesto de arquivos e licenças estão no pacote externo. Nenhum asset pago.
- Corrigido o teste da 0.88.4 para comparar o custo de lote com o saldo real de madeira; validação dessa correção aprovada (49193925942).
- Os GLBs e o ZIP foram verificados estruturalmente fora do motor. Testes de código com fallback e fixtures de rodas acrescentados. Importação dos novos modelos, qualidade da animação retargetada e apresentação em jogo ainda precisam de teste Godot com os assets instalados. A CI atual não possui os binários.

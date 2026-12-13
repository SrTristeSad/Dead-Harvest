# Dead Harvest 0.76 — Salvamento e recuperação

- Separação do armazenamento em componente próprio: verificação de tamanho, estrutura e integridade SHA-256, sem desserialização de objetos. O primeiro Variant permanece o dicionário original, com campo opcional save_revision e 32 bytes de integridade no final. Leitura legada 9–21 preservada.
- Gravação em arquivo temporário alternável, releitura antes de promoção e preservação da revisão anterior válida no backup. Não gira um principal corrompido sobre um backup válido. Cópias temporárias completas são recuperáveis; arquivos incompletos são ignorados.
- Escolha da revisão válida mais recente. Menu distingue recuperação, ausência e arquivos inválidos; continuar não inicia uma nova partida se a validação falhar. Confirmação de novo mundo quando existem arquivos do slot.
- Compatibilidade baseada nos formatos históricos verificados no repositório. Limite de 32 MiB por arquivo para leitura defensiva. O mecanismo é tolerante a interrupções de escrita comuns, mas não garante recuperação de perda física simultânea de todas as cópias; não substitui backup externo.
- Testes isolados de arquivos legados, checksum, rotação, corrupção, escrita interrompida e recuperação de um mundo completo adicionados ao fluxo Godot. Testes de interface manual e falha física de armazenamento não executados nesta etapa.

## Validação confirmada
- Godot 4.6.2: 187 scripts, zero falhas; 27 testes de regressão aprovados.
- Recuperação: 32 verificações aprovadas, incluindo formato legado 9 simulado, revisão, checksum, corrupção e temporários válidos/incompletos.
- Smoke test: 100 verificações, zero falhas, incluindo recuperação de mundo completo por temporário verificado após truncamento simulado do principal.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49180399271 . Testes headless em Linux, sem simular falha física de energia ou testar manualmente o menu e o comportamento em Windows. Não foi executada uma partida histórica real de cada schema legado.

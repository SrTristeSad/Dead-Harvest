# Dead Harvest 0.35 — Arraste entre inventários

- F2 (baú) e F1 (porta-malas): arraste uma pilha ou equipamento para qualquer área da grade oposta, inclusive quando vazia. Clique continua disponível.
- O seletor de quantidade vale para clique e arraste: uma unidade, metade ou pilha inteira. Equipamentos são transferidos individualmente. Arraste cancelado não deve consumir itens; a transferência é feita apenas após soltar sobre o painel oposto.
- O arraste usa as regras existentes de capacidade, conservação de munição, durabilidade e acesso ao recipiente. Payloads de outra sessão, lado incorreto ou conteúdo desatualizado são rejeitados. A posição final é escolhida pela organização automática existente; não é uma transferência para um slot específico.
- Mantidas capacidades, receitas, formato de salvamento 17 e arquivos de versões anteriores. Novo teste `tests/storage_drag_035_test.gd` cobre validação de payloads, alvos vazios, ambos os sentidos e prevenção do clique após arraste. Testes de transferência anteriores continuam disponíveis. Godot indisponível neste ambiente; compilação, interação real e testes de execução pendentes.

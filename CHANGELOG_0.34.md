# Dead Harvest 0.34 — Grade de armazenamento

- F2 (baú) e F1 (porta-malas): nova interface com duas grades de itens, uma para as mãos/mochila e outra para o recipiente. Ícones, quantidades, descrição e desgaste dos equipamentos.
- Clique numa pilha para transferir uma unidade, metade (arredondada para cima) ou a pilha inteira; equipamentos são transferidos individualmente. A transferência usa o espaço realmente disponível. A pilha selecionada é debitada antes de sincronizar as quantidades.
- O recipiente ainda usa capacidade em unidades e as pilhas à direita são uma representação visual das quantidades existentes, não espaços persistentes. Não há arraste entre recipientes nesta versão. As reservas legadas continuam acessíveis e a capacidade anterior não foi alterada.
- A transferência continua validando a distância e a identidade do recipiente. Cards desatualizados são rejeitados antes de transferir. Armas continuam sendo descarregadas ao guardar.
- Mantido o formato de salvamento 17, sem necessidade de migração adicional. Novo teste `tests/storage_grid_034_test.gd` cobre projeção das pilhas, transferência parcial, limites e excedentes. Godot indisponível no ambiente; compilação, teste de execução e conferência visual pendentes.

# Dead Harvest 0.79 — Organização do armazenamento

- Busca no recipiente, independente de maiúsculas e acentos, filtros de materiais, alimentos, cultivo, munição/combustível e equipamentos; ordenação por quantidade ou nome. Mantém índices originais de equipamento.
- Quantidade exata para pilhas, além das três opções anteriores. Capacidade do recipiente em barra e contagem de cartões exibidos.
- Guardar todos os recursos e retirar recursos filtrados em lote. Equipamentos não são incluídos; munição de reserva pode ser transferida, mas a carregada na arma permanece intacta. Operações usam as regras existentes e informam unidades restantes.
- Baús e porta-malas compartilham as melhorias, sem mudar capacidade, formato de armazenamento ou salvamento. Filtros apenas organizam a visualização, não mudam o conteúdo.
- Regressões de armazenamento, arrastar e soltar, conservação de recursos e teste de interface integrada ao mundo. Aparência e operação manual no Windows ainda pendentes.

## Validação confirmada
- Godot 4.6.2: 193 scripts verificados, nenhuma falha; 37 testes de regressão aprovados.
- Organização 0.79: 20 verificações, zero falhas; conservação de recursos, capacidade, busca, filtros, ordenação e equipamentos preservados. Testes históricos de armazenamento e arrastar/soltar aprovados.
- Mundo e salvamento: 110 verificações, zero falhas, incluindo busca no baú real, retirada filtrada, transferência de quantidade personalizada e restauração do conteúdo.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49181681400 . Testes headless; aparência e interação manual no Windows ainda não avaliadas.

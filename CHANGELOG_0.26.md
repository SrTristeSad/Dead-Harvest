# Dead Harvest 0.26

## Impactos

Madeira, pedra, ferro, carvão e cobre agora têm fragmentos com cor, tamanho e duração próprios. O tipo de superfície é registrado antes da coleta remover a fonte esgotada. Tiros contra recursos e golpes com ferramentas insuficientes também mostram o material atingido, sem conceder coleta ou ignorar os requisitos existentes.

Acertos em personagens têm um efeito curto que acompanha a reação de dano já presente. Traços, clarões, contato e fragmentos desaparecem em tempos separados. O som termina independentemente dos elementos visuais. Cada contato emite até sete fragmentos, sem colisores, alterações de dano ou marcas permanentes.

## Texturas e interface

Restauradas as texturas originais `colormap.png` dos pacotes Blaster Kit 2.1, Car Kit 3.1 e Food Kit 2.0. Os 15 GLB que as utilizam e as respectivas licenças coincidem byte a byte com os arquivos de origem. A procedência está em `licenses/texture-restoration-026.md`.

O título do menu usa o nome definido em `project.godot`, eliminando o número antigo fixado no código.

## Continuidade

Munição continua sendo fabricada na bancada física: mire nela de perto e use **F8**. O menu básico e a mochila não fabricam munição. O afastamento ou a remoção da bancada bloqueiam a ação mesmo se um callback antigo da interface for acionado.

Mantidos formato de salvamento v10, diretório de dados `DeadHarvest`, receitas, custos, dano, progressão, modelos e controles. Os testes incluem a preservação de munição, equipamento, estações, baú, recursos e veículos após salvar e reabrir.

## Executar

1. Extraia o ZIP completo em uma pasta nova.
2. Abra `project.godot` no Godot 4 e aguarde a importação dos recursos.
3. Pressione **F5** e escolha **Continuar** ou **Novo jogo**.

A validação desta entrega foi realizada no Godot **4.7.2** em modo sem janela. Consulte `docs/VALIDACAO_0.26.md`; aparência, áudio e desempenho em jogo não foram avaliados manualmente.

# Texturas originais recuperadas na versão 0.26

Os modelos GLB já presentes no projeto referenciam `Textures/colormap.png`
relativamente à pasta de cada pacote. Esses três arquivos não acompanhavam a
versão 0.25. Foram recuperados diretamente dos pacotes originais de Kenney em
13/12/2026, sem redesenho, conversão ou alteração de pixels.

| Pacote | Origem oficial | Arquivo restaurado | Tamanho |
| --- | --- | --- | --- |
| Blaster Kit 2.1 | https://kenney.nl/assets/blaster-kit | `assets/blaster/Textures/colormap.png` | 10.223 bytes |
| Car Kit 3.1 | https://kenney.nl/assets/car-kit | `assets/car/Textures/colormap.png` | 12.371 bytes |
| Food Kit 2.0 | https://kenney.nl/assets/food-kit | `assets/food/Textures/colormap.png` | 10.715 bytes |

Os 5 modelos de armas/caixa, 7 modelos de veículos/destroços e 3 modelos de
alimentos existentes foram comparados byte a byte com os respectivos GLB dos
pacotes oficiais. Todos coincidiram. Os arquivos de licença existentes
`Kenney-blaster.txt`, `Kenney-car.txt` e `Kenney-food.txt` também coincidiram
exatamente com os `License.txt` desses pacotes, sob CC0.

Todas as texturas têm resolução de 512 × 512 pixels. Nenhum modelo ou licença
existente foi substituído.

## SHA-256 dos arquivos restaurados

```text
4d0867c3c3c8c539106f91fbc0987d0e1b7d2811362d1daed593169c7d3b0fdc  assets/blaster/Textures/colormap.png
f3622a03a20c6696065cae9cbe391351be873508af190c2ebd1d420c055787a5  assets/car/Textures/colormap.png
75baf74d9483a0fc56ac21ceba346fbe16fc24a2a1bf0524c53e6bbe802e1153  assets/food/Textures/colormap.png
```

A validação acima verifica a procedência e a integridade dos arquivos. A
importação e a renderização no Godot devem ser verificadas separadamente.

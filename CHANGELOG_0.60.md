# Dead Harvest 0.60 — Texturas das construções

- Dois mapas de albedo originais em PNG RGB, 256 × 256, gerados deterministicamente com ruído periódico. Gerador editável em `tools/generate_construction_textures.py` (NumPy/Pillow apenas para regeneração, não para jogar).
- UVs por dimensões físicas de cada tábua, viga ou placa, com veios no eixo tangente mais longo; aplicados aos modelos agrupados e folhas das portas.
- Madeira e metal compartilham seus respectivos recursos de textura; materiais individuais continuam permitindo desgaste sem alterar outras peças. Prévia translúcida permanece sem textura.
- Não altera geometria de colisão, receitas, navegação, protocolo ou salvamento 19.
- Teste `tests/build_textures_060_test.gd` cobre UVs, dimensões, compartilhamento e materiais. Execução no Godot pendente. Texturas sintéticas provisórias, sem mapa normal ou inspeção em jogo.

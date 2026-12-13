# 0.51 - Audio de construcoes

- Seis efeitos sinteticos originais: abrir/fechar portao, construir, reparar/editar, destruir/desmontar e abrir bau.
- Seis fontes posicionais reutilizaveis, com distancia maxima e prioridade de destruicao.
- Sons vinculados a acoes confirmadas; carregamento, previews e tentativas invalidas nao disparam efeitos. Colapsos compartilham o limite de fontes.
- As entradas das paredes ainda nao possuem portas moveis. Nenhuma mudanca em receitas, colisao, IA ou salvamento.
- Regeneracao: `python tools/generate_structure_audio.py` (NumPy). Testes no Godot e avaliacao auditiva pendentes.

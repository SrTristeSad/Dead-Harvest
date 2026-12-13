# 0.58 - Encaixe de construções

- Encaixe relativo à borda da peça selecionada, com orientação manual Q.
- Projeção de mira considera a altura real do teto; mira vertical não força direção para frente.
- Raycast de construção em peças já existentes, apenas durante o processamento físico da prévia.
- Extensão de pisos e tetos mirando até 45 cm da borda de uma laje no mesmo nível; canto empatado prioriza eixo X. O centro da laje continua selecionando a célula ocupada.
- Clique utiliza exatamente a célula mostrada pela prévia; alteração de peça, rotação ou andar aguarda nova prévia. Menus ocultam a prévia e impedem envio de construção.
- Regras de custo, suporte, distância e ocupação continuam na autoridade. Nenhuma alteração de IDs, receitas, salvamento 19 ou protocolo.
- Testes geométricos adicionados; execução e avaliação visual no Godot pendentes.

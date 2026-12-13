# Dead Harvest 0.53 — Portas animadas

- Animação de 90 graus com duração nominal de 0,45 s, executada em passos de física limitados a 0,05 s. A colisão acompanha o modelo.
- Verifica o arco inteiro antes de iniciar e o trecho seguinte durante o movimento. Se houver obstáculo, pausa e retoma quando o trecho estiver livre. Inclui móveis, recursos com colisão e corpos de personagens, além dos obstáculos anteriores.
- G não reinicia nem inverte uma porta em movimento. HUD indica movimento ou bloqueio.
- Navegação reserva o arco durante a transição; recalcula no início e término, não a cada quadro. É uma aproximação conservadora por retângulo.
- Mantém formato 18 e acrescenta um campo opcional ao registro das portas em movimento (ângulo e alvo). Portas antigas continuam restauradas pelo estado booleano. Versões antigas ignoram o ângulo intermediário; faça backup antes de voltar.
- Receitas, resistência, portões e entradas abertas inalterados. O áudio de portão ainda é reutilizado e toca no início da animação, mesmo se ela pausar.
- Testes: atualizado doors_052_test.gd para a nova interação; doors_053_test.gd cobre animação, colisão, pausa por móvel, retomada e restauração da posição. Não executados: Godot indisponível. Nenhum teste visual ou de execução confirmado.

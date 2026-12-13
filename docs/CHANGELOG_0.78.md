# Dead Harvest 0.78 — Construção e encaixes

- Contorno 3D da célula e da projeção de peças de borda; indicador de direção nas peças centrais. Malha visual sem colisão e sem sombra, reutilizada enquanto a seleção não muda. Cor verde/avermelhada segundo a validação original.
- Ao mirar em pisos/tetos, seleção precisa da célula e de suas bordas no andar correto. Q conserva orientação e dobradiça; borda paralela oposta usa a célula adjacente equivalente. Extensão de lajes continua pela borda.
- Painel de construção com materiais possuídos/necessários, contagem de apoio para teto/piso superior e motivo de rejeição. Catálogo existente mostra os mesmos custos; Shift+V volta uma peça.
- Prévia inválida não envia solicitação. Validação final de custo, distância, colisão e suporte continua na autoridade. Regras de construção, modelos, resistência, formato de salvamento e colapso estrutural inalterados.
- Testes de encaixe, guia visual, custos e construção real de paredes/teto integrados à validação. Aparência e controle manual com mouse no Windows ainda pendentes.

## Validação confirmada
- Godot 4.6.2: 191 scripts verificados, nenhuma falha; 32 testes de regressão aprovados.
- Encaixes e visuais anteriores: zero falhas. Construção 0.78: 775 verificações, incluindo geometria do guia, custos, apoio, rejeição de posição inválida e construção real de paredes/teto.
- Mundo offline e recuperação de salvamento: 104 verificações, zero falhas.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49181319595 . Validação headless não comprova aparência visual nem controle manual com mouse em Windows.

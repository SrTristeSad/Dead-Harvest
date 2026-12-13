# Dead Harvest 0.70 — Novos locais rurais

- Layout de exploração 8, com até 13 locais: IDs 11 (posto de combustível) e 12 (escola rural).
- Posto com duas bombas, ilhas, cobertura física, área de serviço e suprimentos (8 combustível, 8 ferro, 2 comida).
- Escola com carteiras, cadeiras, mesa do professor, estante, quadro, janelas e telhado físico; suprimentos (10 madeira, 4 comida, 2 sementes de hortaliças).
- Corredor central livre, móveis e paredes com colisão e navegação. Caixa única no fundo de cada local. Sem sistema de abastecimento funcional nas bombas nem comércio; são construções abandonadas.
- Reutilização dos modelos já presentes no projeto; nenhuma dependência externa ou asset novo.
- Preservação da sequência de geração dos layouts 1–7, formato de salvamento 21 e recuperação original das caixas. A quantidade efetiva depende do terreno.
- Teste de distribuição com oito sementes, prefixos legados, navegação e referências dos modelos. Teste de mundo verifica colisão dos telhados, caixas e coordenadas após recarregar.
- Atualização dos testes históricos para os novos IDs válidos. Resultados de execução serão registrados separadamente após a validação Godot.

## Validação confirmada
- Godot 4.6.2: 173 scripts verificados, zero falhas; 15 testes de regressão aprovados.
- Oito sementes testadas produziram 13 locais, preservando o prefixo do layout 7.
- Testes de geometria, mobiliário, navegação e recursos aprovados. Smoke test: 84 verificações, zero falhas, incluindo cobertura física dos dois novos locais, caixas únicas e coordenadas restauradas.
- Execução: https://github.com/SrTristeSad/Dead-Harvest/actions/runs/49176449939 . Testes headless não comprovam aparência gráfica ou desempenho em Windows.

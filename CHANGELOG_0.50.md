# 0.50 - Audio dos veiculos

- Tres efeitos sinteticos originais: partida, motor continuo e rodagem.
- Uma fonte por efeito (tres fontes 3D no total), apenas para o veiculo ocupado localmente. Motor varia com velocidade e acelerador efetivo; rodagem usa deslocamento real. Diferenca de tom entre os tres modelos.
- Motor silencia sem combustivel; rodagem permanece enquanto houver deslocamento. Ao sair, os sons sao interrompidos. Volume geral existente; nenhuma alteracao na fisica, consumo, carga, IA ou salvamento.
- Regeneracao via `python tools/generate_vehicle_audio.py` (NumPy). Teste de alvos de audio incluido; execucao no Godot e avaliacao auditiva pendentes.

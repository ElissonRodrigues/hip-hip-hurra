# Ferramentas

Nada desta pasta vai para o APK.

- `voice/`: treino do reconhecedor de "hip hip" (`addons/hurra_voice/model.bin`). Precisa de numpy e torch.
  1. Gerar as falas de `phrases/*.jsonl` com o Piper (vozes `en_US-libritts_r-medium`, `pt_BR-faber`, `pt_BR-cadu` e `pt_BR-jeff`,
     em huggingface.co/rhasspy/piper-voices; o número no nome do arquivo é o `--length_scale`) e converter para
     wav de 16 kHz mono em `g16/`. Frases comuns extras ficam em `b16/`.
  2. Baixar em `msc/` o conjunto mini_speech_commands do TensorFlow (palavras ditas por pessoas).
  3. `python3 train.py split 9 && python3 evaluate.py split` mede com vozes fora do treino.
  4. `python3 train.py final 9 && python3 export.py model_final.pkl ../../addons/hurra_voice/model.bin`.
- `../tests/samples/`: gravações que o `build.sh` confere a cada APK.
  Para incluir uma gravação do celular em `positive/` (diz "hip hip") ou `negative/` (não diz):
  `ffmpeg -i gravacao.m4a -ar 16000 -ac 1 -c:a pcm_s16le -bitexact -map_metadata -1 ../tests/samples/positive/nome.wav`
- `images/hair.py`: texturas de cabelo. Espera em `cab/<avatar>/` os avatares da Microsoft Rocketbox listados em `hair_avatars.txt`.
- `images/makeup.py`: maquiagens e asa da fada.
- `images/butterfly.py`: asa da borboleta.
- `generate_fall.gd`: animação de queda.
- `costume/`: macacão das fantasias (`character/*/costume.res`), feito do corpo de cada personagem.
  Precisa de numpy, scipy e scikit-image: `PYTHON=<python com elas> godot --headless --path . -s tools/costume/mesh.gd`.
  Pano da fada (`character/*/fairy.png`), numa máquina com tela: `godot --path . -s tools/costume/bake_fairy.gd`.
- `dances/retarget.gd`: danças (`character/*/animations/dance_*.res`), das gravações da CMU em `character/CREDITS-CMU.md`.
  Na russa, só tronco e braços vêm da gravação; as pernas são calculadas.
  Uma gravação serve para todos os personagens. Dança nova: uma linha em `DANCES` do script, uma em `DANCES` de
  `character/character.gd` e a música em `audio/`.
  Baixar os `.bvh` citados no script: `BVH=<pasta deles> godot --headless --path . -s tools/dances/retarget.gd`.

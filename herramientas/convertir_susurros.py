# Pasa los susurros grabados (mp3) a WAV mono de 22 050 Hz, para que el juego pueda
# cortarlos en pedazos (pensamientos.gd). Se corre con Blender, que trae la
# biblioteca de audio "aud":
#   blender -b --python herramientas/convertir_susurros.py -- <entrada.mp3> <salida.wav> [<entrada> <salida> ...]

import sys
import aud

argumentos = sys.argv[sys.argv.index("--") + 1:]
for entrada, salida in zip(argumentos[0::2], argumentos[1::2]):
    sonido = aud.Sound(entrada).rechannel(1).resample(22050, False)
    sonido.write(salida, rate=22050, channels=aud.CHANNELS_MONO, format=aud.FORMAT_S16,
                 container=aud.CONTAINER_WAV, codec=aud.CODEC_PCM)
    print("convertido", salida)

# Lya 1.8.1 · bostezo y rascarse (PLAN-1.8.1, punto 18)

**Toxic las aprobó tal como están en la hoja (17/12) y ya están en el addon** (ver «Lo que se hizo en
el addon», abajo). La hoja: `docs/notas-1.8.1/lya-poses/hoja.png`.
En la misma carpeta están las tiras de cada pose (`bostezo.png`, `rascarse.png`) y su animación
(`bostezo.gif`, `rascarse.gif`, a 128 sobre el juego y con sus tiempos reales). Todo se arma con
`.venv/Scripts/python -I tools/lya_hd.py --poses`, que no toca `src/`.

La hoja usa fotos del juego (`marca/fondos/`) a tamaño real de una pantalla de 1920 × 1080, con Lya
a 64 (la de fábrica) y a 128 (la más grande). Junto a las nuevas van tres de hoy: quieta, sentada y
estirarse (su bostezo de pie). Las poses están en el estilo B, «Ilustración lisa», el de hoy.

## Cómo se ve cada pose

### Bostezo: cuando llevas un rato quieto (4 cuadros)

Ella se sienta y bosteza. Hoy ya bosteza de pie al final de «estirarse» (`estirarse3`), así que este
bostezo es otro: sentada, más grande y con un final de sueño.

1. `bostezo1`: alza un poco la nariz, abre la boca (18°), aprieta los ojos y echa las orejas atrás.
2. `bostezo2`: la boca bien abierta (54°), con la lengua enroscada y los colmillos. Echa la cabeza atrás
   y se le infla el pecho.
3. `bostezo3`: cierra la boca y se relame (la lengua afuera), con los ojos cerrados.
4. `bostezo4`: se queda con ojos de sueño (el párpado a media asta).

Cada cuadro dura 0,22 s y la pose sale una sola vez: 1, cinco veces el 2, 1, dos veces el 3 y cinco
veces el 4. Son 14 pasos, 3,1 s.

Lo que se agregó al dibujo: dos aperturas de boca (`ABRE`: `bostezo-medio` y `bostezo-grande`) y dos
ojos (`apretados` y `somnolientos`). El `bostezo` de estirarse sigue igual.

### Rascarse: de vez en cuando, en reposo (4 cuadros)

Se sienta y se rasca detrás de la oreja con la pata de atrás. Encaja con su frase de hoy, «*se rasca
la oreja*» (Frases.lua), que hoy sale con la pose sentada.

1. `rascarse1`: sube la pata hasta media altura y ladea la cabeza, con los ojos abiertos.
2. `rascarse2`: la pata llega detrás de la oreja, que cae hacia ella. Alza la nariz de gusto, cierra
   los ojos contenta y salen dos rayitas del rasqueo (se tiñen con el acento, como las de la cola).
3. `rascarse3`: la pata baja un poco (el otro tiempo del rasqueo), con la lengua afuera y las rayitas
   del otro lado.
4. `rascarse4`: la pata vuelve al suelo y se queda sentada y contenta, con la lengua afuera.

Cada cuadro dura 0,10 s (10 por segundo, lo más rápido que pasa Lya, igual que al correr) y la pose
sale una sola vez: 1, seis veces 2-3, 1 y ocho veces el 4. Son 22 pasos, 2,2 s.

La pata que rasca va en una capa propia (`PATA_ALTA`), delante de la pañoleta y detrás de la cabeza.
Los pliegues y el rombo de la pañoleta no se pintan encima de ella. El rombo nunca queda tapado.

**A tamaño 64 hay que decidirlo en el juego.** El bostezo se lee bien: la boca roja abierta. En el
rascarse se lee el bulto de la pata detrás de la oreja, y lo demás lo dice el movimiento (en el GIF se
nota). La pata negra sobre el cuerpo negro solo se distingue bien a 96 o más.

## Cuadros y tamaño

| | Hoy | Con estas |
|---|---|---|
| Poses | 14 | **16** |
| Cuadros en la hoja | 53 | **61** (+ bostezo 4, + rascarse 4) |
| Celdas de la hoja (8 × 8, una cada 128 texeles) | 64 | 64, **quedan 3 libres** |
| Cada cuadro | 120 × 108 texeles con margen vacío | igual (ninguno nuevo toca su orilla) |
| Hojas en memoria (2 TGA de 1024 × 1024, 32 bits) | 8 MiB | **8 MiB, las mismas** |
| En el zip (deflate 9, como `empaquetar.py`) | 295 KiB | 339 KiB (+44 KiB) |

**¿Caben? Sí.** Caben en las hojas de hoy y no hace falta otra. Lo medí así:

- `medir_181` pega los 8 cuadros en las celdas 53 a 60 de las hojas del juego (en memoria), revisa las
  orillas y mide el zip.
- Simulé `--juego` con ORDEN alargado, escribiendo a una carpeta temporal y no a `src/`. Salieron 61
  cuadros, y las 53 celdas de hoy quedaron idénticas, pixel a pixel, a la hoja del juego.
- Antes y después de los cambios, los 53 cuadros de hoy salen idénticos de `cuadros_juego()`.

## Lo que se tocó para la hoja

En `tools/lya_hd.py`:

- **Dibujo:** `ABRE`, los ojos `apretados` y `somnolientos`, la capa `PATA_ALTA` (con los pliegues de
  la pañoleta debajo, sus dedos y sin rayitas de pelo), `rascando()` y `_rasca()`.
- **Los cuadros:** `cuadros_181()`, `NUEVAS_181` y `POSES_181`.
- **La hoja:** `hoja_poses_181`, `bloque_181`, `medir_181`, `animacion_181` y el modo `--poses`.
- **`hojas_juego`:** suma `cuadros_181()` solo cuando ORDEN de `Lya.lua` trae `bostezo1` (ya lo trae).

## Lo que se hizo en el addon

### Las hojas

`.venv/Scripts/python -I tools/lya_hd.py --juego` escribió `src/Alfa_Lya/Media/lya-cuerpo.tga` y
`lya-cuerpo-borde.tga` con 61 cuadros. Comparadas celda por celda con las de HEAD, solo cambian las
celdas 53 a 60, las nuevas: las 53 de antes quedaron idénticas. La colita no cambió. Siguen siendo dos
hojas de 1024 × 1024 (8 MiB).

### `src/Alfa_Lya/Lya.lua`

- ORDEN suma las 8 celdas después de `"olfatear3"` y POSES suma `bostezo` (0,22 s, 14 pasos, una vez)
  y `rascarse` (0,10 s, 22 pasos, una vez). El comentario de arriba dice 61 cuadros y las dos poses.
- **El freno:** `CADA_TANTO = { bostezo = 600, rascarse = 600 }`. `UI.Pose` devuelve `false` dentro
  de los 10 min y anota la hora (`GetTime`) cuando sí sale. Lo pregunta `UI.Toca(nombre)`.
- **Entre globos:** `rascarse` entra a `DEL_MOMENTO`. La del momento se elige entre las que ya pueden
  salir (`delMomento()`), y con «Menos movimiento» nunca sale rascarse, porque es rápida.
- **Al hablar:** la lista de las de una vez suma `bostezo` y `rascarse`. Si su frase pide una que tiene
  el freno puesto, hace la de antes (`EN_SU_LUGAR`: bostezo → estirarse, rascarse → sentada), así lo
  dicho y lo hecho no chocan.

### `src/Alfa_Lya/Cerebro.lua`

`revisarQuieta()` corre en el latido, justo después de `revisarSueno()`. Si tu posición
(`N.MiPosicion()`) no cambió en 2 min (`QUIETO_BOSTEZO = 120`, con 0,03 de tolerancia en las
coordenadas 0-100), pide `UI.Pose("bostezo")`. No lo pide si estás en combate o muerto, ni si ella
habla o está dormida. Sin posición (pantalla de carga, una mazmorra sin mapa) no cuenta como quieto, y
un valor secreto cuenta como sin posición (`num()`). Si bosteza, ese latido ya no hace otra cosa.

El latido es cada 60 s, así que el bostezo llega entre los 2 y los 3 min de estar quieto. La escalera
queda así: quieto 2-3 min, bosteza; 5 min descansando o ausente, se duerme.

### `src/Alfa_Lya/Voz.lua`

En `Vz.POSE_ACCION`, «bosteza» → `bostezo` y «se rasca la oreja» → `rascarse`. «se estira y bosteza»
sigue en `estirarse`.

No hay textos nuevos para el jugador, así que no hace falta `textos.py generar`.

## La prueba: `tools/banco/prueba_181_lya_poses.lua`

Tiene 7 pasos y falla con HEAD en los pasos 1 a 6 (`python -I tools/falla_antes.py`):

1. ORDEN trae las 8 después de `olfatear3`, las 53 de antes siguen en su lugar, y la hoja tiene los
   cuadros nuevos enteros y con la orilla limpia (61 de 64).
2. Con un reloj de animación de mentira, cada pose pinta sus 4 cuadros y ninguno ajeno. Vuelve tras
   14 y 22 pasos, a 0,22 y 0,10 s por cuadro.
3. El freno: sale; a los 30 s y a los 9 min y medio, no; pasados los 10 min, sí. Sentada no tiene freno.
4. Entre 80 poses del momento, alguna es rascarse. Ya rascada, en 9 min no vuelve a salir al azar. Con
   «Menos movimiento», nunca.
5. Con el latido de verdad: caminando no bosteza, ni al minuto de pararte. Tampoco en pelea, muerto,
   hablando ni ausente (se duerme). Ya sin nada de eso, bosteza; no otra vez en 9 min, y sí pasados
   los 10. Sin posición, no.
6. «*bosteza*» bosteza y «*se rasca la oreja*» se rasca; la misma frase al minuto hace estirarse y
   sentada. «*se estira y bosteza*» sigue en estirarse, y con «Menos movimiento» no hay pose.
7. El ratón sigue siendo del jugador.

Probé cada condición del bostezo quitándola del armado. Quitar la de muerto, la de hablar o la de los
2 min hace fallar el paso 5. El caso de la pelea lo cubre además el reloj del núcleo, que no corre el
latido en pelea.

Con `ALFA_DIST=C:/Users/FER15/AppData/Local/Temp/alfa181/lya` pasan, sin errores:

- `prueba_181_lya_poses` y `prueba_180_lya_aspecto` (que ya ve 61 cuadros).
- `prueba_180_lya_voz` (sus frases con acción ya dicen `ambiente10=rascarse` y `ambiente16=bostezo`).
- Las de Lya de antes: `prueba_143_lya`, `prueba_127_lya` a `prueba_130_lya` y `prueba_138_mundo`.
- Las generales: `prueba.lua`, `prueba_140_dia`, `prueba_141_raton`, `prueba_156_recursos` y
  `prueba_172_paginas`.
- Las herramientas que no escriben: `revisar.py Alfa_Lya`, `latidos.py`, `trampas.py` (también con
  `--secretos`) y `globales.py`.

## Lo que hace falta de fuera (herramientas que reescriben archivos compartidos)

- `python -I tools/mapa.py`: `--revisar` dice «MAPA atrasado», porque hay líneas nuevas en `Alfa_Lya` y
  una prueba nueva que la toca (también por los otros equipos).
- `tools/notas_version.py --revisar` da un AVISO: «Lya no trae nada de la 1.8.1 en Lo nuevo para ti»
  (`src/Alfa_Lya/LoNuevo.lua`, `Ln.PUNTOS`). No lo agregué porque no estaba en lo aprobado y sería un
  texto nuevo con sus 9 idiomas. Si se quiere, una línea:
  «Cuando te quedas quieto un rato, a veces bostezo; y de vez en cuando me rasco detrás de la oreja.»
  Iría con `version = "1.8.1", icono = "ic-lobo"`, el inglés en `Alfa_Lya/Textos.lua`, los 7 idiomas
  en `textos/<loc>/Alfa_1.8.1-lya.json` y después `textos.py generar`.
- `tools/prueba.py` completo, al juntar los equipos.

## Qué debe mirar Toxic en el juego

1. **Rascarse a 64:** ¿se entiende que se rasca detrás de la oreja? A 96 o más la pata se distingue
   mejor; a 64 lo dice sobre todo el movimiento.
2. **El bostezo:** quédate quieto 2 o 3 minutos fuera de combate (en una ciudad, pescando, esperando
   el grifo). Lya se sienta, bosteza grande, se relame y se queda con ojos de sueño. Si sigues ahí
   5 minutos descansando, se duerme como siempre.
3. **Que no canse:** cada una sale como mucho una vez cada 10 min. Rascarse sale sola entre globos,
   de vez en cuando.
4. **Su voz:** cuando dice «*bosteza* Cazar contigo…» bosteza sentada, y con «*se rasca la oreja*…» se
   rasca. Si lo dice otra vez antes de 10 min, hace la pose de antes (estirarse o sentada).
5. **En pelea y con «Menos movimiento»:** no bosteza en pelea. Con «Menos movimiento» no se rasca sola
   y al hablar no hace pose, como las demás.

## Ideas que no entran

Decidido el 17/12, no entran en esta versión:

- El bostezo entre las poses de la noche (`HoraReal.lua`) y del ánimo «cansada» (`Animo.lua`).
- Usar las 3 celdas libres para un parpadeo del bostezo o un cuadro más de rascarse.

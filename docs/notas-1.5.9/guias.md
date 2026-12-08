# 1.5.9 — Equipo 3 (guías): las guías de nivel rehechas con los datos de la 1.5.8

Solo herramientas y lo generado (`tools/guias.py`, `src/Alfa_Guias*`, `tools/guias_resumen.json`); nada del juego a
mano. Sin textos nuevos, sin ajustes ni migraciones. Scripts de medida en `docs/notas-1.5.9/guias/`.

**Estado: punto 1 terminado, probado y puesto en `src/`.** D2: ver abajo.

## Punto 1. Por qué subía la caza, y el arreglo

### La causa (no eran los vuelos de Forever)
Las notas de la 1.5.8 culpaban a «los 20 vuelos y 7 maestros de vuelo de Forever». **No es eso:** ninguna ruta, ni antes
ni ahora, aprende ni usa uno de esos maestros (`vuelos_nuevos.py`: 0 de ~165 vuelos por ruta). Separando lo que cambió
(`porque.py partes`, con la regla de la 1.5.8):

| `src/Alfa_Viajes` | Humano | Enano |
|---|---|---|
| el de la 1.5.7 | 37,2 % | 40,1 % |
| + solo los maestros y vuelos de Forever | 37,2 % | 40,2 % |
| + solo las yardas nuevas de los vuelos | 37,2 % | 40,1 % |
| **+ solo el lugar nuevo de los maestros de siempre** | **41,5 %** | 40,1 % |
| el de la 1.5.8 | 41,5 % | 40,2 % |

- **Humano:** basta el lugar de los maestros (el de Ventormenta se corrió 14 yd; los demás, décimas). Un cambio así
  desvía la ruta: deja 31 misiones (casi todas de las Tierras de la Peste del Este, 52-60) y llega a Kalimdor del 56
  al 59 sin nada que hacer.
- **Enano y gnomo:** ya estaban en 40,1 % por los datos de misiones de la 1.5.8.
- **Por qué un cambio chico hacía tanto daño: el tope de caza tenía una fuga.** El planificador caza a lo más
  `CAZAR_ANTES` niveles antes de cruzar, pero la cuenta (y los 12 niveles de «compromiso» sin volver a cruzar) se
  reiniciaba cada vez que **miraba** un pueblo del otro continente (`Jugador.pueblo`), aunque luego siguiera donde estaba.
  El tope no paraba nunca: en la traza (`traza.py humano --desde 40`) la cuenta vuelve a 0 a media caza, sin cruzar, al
  45, 50, 52 y 58.

### El arreglo (`tools/guias.py`)
- La cuenta empieza cuando **cruzas de verdad** (`Jugador.cruzo`, en `ir`). `COMPROMISO_AL_CRUZAR = False` da la regla de
  la 1.5.8, para comparar.
- `CAZAR_ANTES` 2 → 3: el 2 se había afinado con la fuga (de hecho, sin tope). Se probaron 21 combinaciones
  (`barrido.py`; 14 + 7). Con el tope ya firme:

| `CAZAR_ANTES` | Horas (plan) | Caza máx. | Cruces (media / máx.) |
|---|---|---|---|
| 1 | 168,6 | 36,1 % | 18,4 / 20 |
| 2 | 160,6 | 36,5 % | 11,5 / 12 |
| **3** | **158,4** | **38,5 %** | **8,6 / 9** |
| 4 | 156,0 | 41,6 % (pasa el tope) | 7,0 / 7 |
| 5 | 156,1 | 44,1 % (pasa el tope) | 6,4 / 7 |

  Es un intercambio: cazar más ahorra viajes. El 3 es lo más que cabe bajo el 40 %. Los vecinos (`VALE_CRUZAR` 1,25 y 2;
  `BANDA` 14) dan 158,3-158,9 h: no es un punto suelto.
- **El tope del 40 % no se tocó.**

### ¿Aguanta el siguiente cambio de datos?
`porque.py azar 24`: 24 veces las 8 rutas con los maestros movidos al azar hasta 15 yd y los vuelos ±1 %.

| | Pasa del 40 % | Peor caza | Humano |
|---|---|---|---|
| Regla de la 1.5.8 | **24 de 24** | 45,8 % | 151,8-161,3 h (desv. 4,0) |
| Regla nueva | **0 de 24** | 38,6 % | 155,7-158,0 h (desv. 0,6) |

Solo mueve vuelos: un cambio grande de misiones no está probado así (lo cuida `--revisar`).

### Antes y después
«De verdad» = cada caminata medida con el buscador de la flecha (`contar159.py`, como `d1_contar.py` de la 1.5.7).

| Ruta | Con la regla de la 1.5.8: horas / caza | Nueva: horas de verdad / caza | Cruces (nueva) |
|---|---|---|---|
| Humano | 151,3 / **41,5 %** | 156,2 / 38,2 % | 8 |
| Enano y gnomo | 163,1 / **40,2 %** | 155,5 / 38,5 % | 8 |
| Elfo de la noche | 162,9 / 37,7 % | 163,7 / 37,7 % | 9 |
| Skyborne (A) | 160,2 / 38,9 % | 157,2 / 38,2 % | 8 |
| Orco y trol | 154,7 / 36,0 % | 156,0 / 33,2 % | 9 |
| Tauren | 154,9 / 36,5 % | 155,9 / 32,7 % | 9 |
| No-muerto | 157,1 / 35,4 % | 158,3 / 31,1 % | 9 |
| Skyborne (H) | 157,2 / 38,0 % | 156,3 / 33,0 % | 9 |
| **Media** | **157,7** | **157,4** | 8,6 |

- **Las horas no bajan con el punto 1** (157,7 → 157,4; la 1.5.7 publicada, 158,4 con el Senderos de entonces): lo que
  gana es que las 8 rutas cumplen y dejan de depender de la suerte. El humano sale con **más** horas que sin arreglar
  (151,3 → 156,2): es el precio de no cazar el 41,5 %.
- Las vueltas a un pueblo ya dejado quedan igual (298 → 293 por ruta). Ojo: es una cuenta más estricta que las «98-137»
  de la 1.5.7 (aquí cuenta cada llegada a un pueblo ya dejado en el tramo); solo se compara consigo misma.

### Pruebas
- **Falló primero:** el generador de la 1.5.8 con sus datos: `--revisar` 3 problemas (humano, enano y gnomo pasan el
  40 %). Con lo nuevo, **0**.
- Con las guías nuevas puestas en `dist159-guias`: `prueba_150_jugador` 0 errores (caza 24-32 %, tope 35; cruces 8-11,
  tope 14; 0 atorados), `prueba_156_guias`, `prueba_157_guias`, `prueba_134_guias` y `prueba_150_motor_guias` (sola): 0.
- **A media guía** (`analisis157_guias_aldia.lua`, de las publicadas a estas): 6 casos, **0 omisiones a mano**; el paso
  vivo queda en el 1-13 y «Ponerte al día» aparta 0-6 metas (pregunta en 1 de 6: orco de nivel 30).
- `tools/banco/prueba_159_guias.lua` (nueva): nunca más de 3 «Llega a nivel» seguidos sin entregar, y que las vueltas no
  crezcan (tope 340). **No falla con HEAD**: las guías de la 1.5.7 no tenían el problema, lo tenía el generador.
- `--revisar` tiene la cuenta nueva de vueltas (`TOPE_VUELTAS = 340`, para que no crezcan).

## Punto 2. D2 (por pueblos)
En curso; `python -I tools/guias.py --d2` (a pedido: sin `--d2` salen las del punto 1).

## Para el coordinador
- Regenerar (si cambian los datos): `python -I tools/guias.py` y `python -I tools/legal.py --huellas`.
- `legal.py --huellas` anotó también `src/Alfa_Mazmorras_Planos/LICENSE-VMaNGOS.txt` (equipo planos): comprobé que es
  copia exacta del aviso ya revisado.
- `docs/notas-1.5.8/integracion.md` (punto 10) dice que la causa son los vuelos de Forever; es lo de arriba.
- `poner_guias.py` (pone guías de prueba en el build) solo puede borrar `dist159-guias/Alfa_Guias*`: destino fijo y cada
  carpeta se comprueba.

## Para revisar en el juego (Toxic)
1. A media guía: al entrar, tu guía sigue (mismo nombre); lo que hiciste sale hecho y puede pedirte primero algo que la
   de antes dejaba para después.
2. Humano de 55-60: la guía ya pasa por las Tierras de la Peste del Este antes de ponerte a cazar.

## CHANGELOG
- **Español:** «Las guías de subir de nivel se rehicieron con los datos de la 1.5.8. Ya no te dejan cazando varios
  niveles seguidos cuando en el otro continente hay misiones para ti. Si vas a media guía, sigue igual: lo que hiciste
  sale hecho.»
- **English:** "The leveling guides were rebuilt with the 1.5.8 data. They no longer leave you grinding several levels in
  a row while there are quests for you on the other continent. If you're midway through a guide, nothing breaks: what you
  did shows as done."

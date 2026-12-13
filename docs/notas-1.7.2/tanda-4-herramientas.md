# 1.7.2, tanda 4: herramientas (47 a 50)

Sin textos nuevos para el juego (no hay `textos4-herramientas.json`). Las medidas se tomaron con la PC en uso: Toxic jugaba otro juego
y los equipos «coordinador» y «oro» corrían escenas a la vez. Donde importa, se dice.

## 48. Lo que guardó tu juego, en un resumen

    python -I -X utf8 tools/leer_juego.py              (--detalle: por sesión y por página)

- **5 s** con la cuenta real. Solo lee: la prueba compara cada archivo antes y después.
- Dice: versión y sesiones, errores y bloqueos (los de esta versión, aparte de los de antes), tirones, trabajo de fondo, memoria,
  experiencia y oro por hora de cada día, vueltas de oro (lo prometido, lo ganado, lo apartado para la subasta, el rato quieto y por qué
  acabó), lo que falta confirmar, lo aprendido de Forever, qué usas y qué pesa en el archivo.
- Vacío, a medio escribir, de otra versión o con campos de otra forma: lee la copia `.bak` y lo dice, o dice qué no trae. No truena.
- Sin nombres: ni tuyo, ni de otros, ni del reino, ni de misiones.
- Comprobado a mano contra el archivo: 9 632 y 4 131 de experiencia por hora (09/12 y 11/12), oro, 33 misiones y 18 clics en tu lista.

Prueba: `tools/prueba_leer_juego.py` (50 casos), dentro de `prueba.py`.

**Lo que dice hoy:** lo último jugado es la 1.7.1, sin errores ni bloqueos; el trabajo de fondo más largo, 19,8 ms («hacer:mirar»); la
memoria creció de 49,6 a 68 MB en 2 h 43 min, casi todo en Nucleo. La 1.7.2 todavía no se juega.

## 47. Qué usas de Alfa

Sale en la sección 7 del mismo comando: **2 días medidos**, y con menos de 7 el resumen dice que no alcanza para decidir. No se quitó nada.

Salió una falla: `N.Uso` guardaba como «botón» el título de cada misión y el nombre de cada lobo. En la cuenta real, 17 de 19 botones de
«Mis misiones» eran títulos; con tope de 60 por página, en una semana ya no cabían los botones de verdad. Ahora cada lista es un solo
botón («Tus misiones», «La Jauría», «Seguir»). Los nombres ya guardados se quedan; el resumen los junta sin escribirlos.

Prueba: `prueba_172_uso.lua` (falla con `895f0c39`).

## 49. `tools/prueba.py`: de 1 380 a 425 s, sin fallas por la PC ocupada

| | Antes | Ahora |
|---|---|---|
| Tiempo, con la PC en uso | 1 380 s | **425 s** y 440 s (dos corridas) |
| Fallas falsas por tiempo | 3 | **0** en dos corridas |
| Escenas | 460 | 467 (ninguna se quitó) |
| Topes de tiempo | | los mismos |

Los 760 s del plan son con la PC libre; no se pudo repetir así. Los 1 380 s se midieron con la PC más cargada que las de ahora (otros
programas usaban el 38 y el 40 %): parte de la mejora es eso. Lo que no depende de la carga: antes había unos 15 minutos de trabajos en fila,
de uno en uno; ahora no queda ninguno.

**Qué pesaba y qué cambió:**

1. **En fila → a la vez.** Las 13 escenas que miden milisegundos iban solas al principio, 31 revisiones de Python una tras otra (375 s) y la
   serie 1.5.0 al final (325 s). Ahora todo va en la misma fila, lo más largo primero. Una revisión suelta:
   `python -I tools/prueba.py --guardian trampas`.
2. **El reloj del banco mide trabajo, no espera** (`run.py`, `reloj_de_trabajo`). Con el de la pared, si otro programa le quitaba el
   procesador, la espera se le cobraba a Alfa. Ejemplo, entrar al juego con la PC ocupada, dos corridas seguidas: 894 ms con el
   de antes (falla, tope 734) y 555 con el nuevo.
   `BANCO_RELOJ=pared` usa el de antes.
3. **Lo que falla solo por tiempo se repite solo al final**, hasta dos veces, y se escribe («REPETIDA SOLA: …»). Lo que falla por otra cosa
   no se repite nunca. En las dos corridas completas no hizo falta ni una vez.
4. **Revisiones más rápidas, con el mismo resultado:** texturas, de 77 a 5 s; trampas, de 31 a 4 s. La nueva forma de partir el código se comparó con
   la de antes en 62 958 textos (los archivos del proyecto y textos al azar): 0 diferencias.

**Un Alfa lento sigue fallando.** `tools/prueba_prisa.py` le mete trabajo de más a una copia y exige que la escena falle, y que falle otra vez al
repetirla:

| Trabajo de más | Tope | Da | Al repetir |
|---|---|---|---|
| 0,5 ms por evaluación de la guía | 0,55 ms | 0,85 ms, falla | 0,90 ms, falla |
| 400 ms al entrar | 734 ms | 933 ms, falla | 927 ms, falla |
| 6 ms por cuadro de la flecha | 4 ms | 52 de 52 cuadros, falla | 53 de 53, falla |

El primer caso corre siempre dentro de `prueba.py` («PRISA»). También se probó `prueba.py` entero, con pocas escenas, contra una copia lenta
(«también falla sola; no es la PC, es Alfa», termina en 1) y contra la normal (termina en 0).

**Lo que este reloj no ve:** el rato que Windows tarda en leer el disco. Antes tampoco servía para eso (el banco lee los archivos desde
Python), pero conviene saberlo. Y dos programas en el mismo núcleo aún se estorban algo (se vio hasta un tercio más): para eso está la repetición.

## 50. Los primeros 10 minutos de alguien nuevo

Nivel 1, cuenta sin datos, humano y orco: termina la configuración, toma misiones, pelea, vende y llega al nivel 3 sin volver a tocar Alfa.

| | Antes | Ahora | Meta |
|---|---|---|---|
| En pantalla, sin pedirlo | 4 | **3** | 3 |
| Ventanas | 1 | **1** | 1 |
| Renglones en su propio chat | 5 | 5 | (aparte) |

| Segundo | Qué sale |
|---|---|
| 7 | la ventana de configuración |
| ~~41~~ | ~~Lya: «¡Hola! Soy Lya…»~~ (ya se había presentado en la configuración) |
| 98 | Lya: «¿Te enseño lo esencial en un minuto?» |
| 320 y 552 | «¡Nivel 2!» y «¡Nivel 3!» |
| 108, 288, 434, 584 | en el chat: «… está lista para entregar» |
| 318 | en el chat: «Vendí 3 cosas que no te servían» |

**Con franqueza:** si los renglones del chat cuentan como mensajes, son 8 y la meta no se cumple. Se dejaron aparte porque Toxic pidió los de
misiones (1.2.5) y el de la venta contesta a hablar con el comerciante. La prueba les pone su propio tope (5).

Dos arreglos:

- Lya no se presenta dos veces (`Alfa_Lya/Esencial.lua`).
- «Te falta la última de 4 para terminar la cadena» le salía a todo humano en su lista de avisos, y era falso: a esa última misión la abren dos, y la
  otra no estaba hecha (`Alfa_Rutas/Cadena.lua`).

Prueba: `prueba_172_primeros.lua` (falla con `895f0c39`). `PRIMEROS=cierra` (cierra la configuración: 2 en pantalla y 1 ventana), `PRIMEROS=nada`,
`PRIMEROS_RAZA=Orco`.

### Para decidir con Toxic (no se tocó)

1. **(Hecho el 12/12, con el sí de Toxic: vuelve sola una vez; `prueba_172_configura.lua`.)** **Quien ignora la configuración la ve volver tras cada pelea: 13 veces en 10 minutos.** Es a propósito (es obligatoria), pero el que la cierra
   con la ✕ no la vuelve a ver: solo le pasa a quien no la toca. Propuesta: que vuelva sola una vez y luego espere a que abra Alfa.
2. «Está lista para entregar» cuatro veces en 10 minutos. Propuesta: a menos de nivel 5, solo la primera.

## Archivos fuera del encargo (cambios chicos)

`Alfa_Lya/Esencial.lua` y `Alfa_Rutas/Cadena.lua` (punto 50); `Alfa_Rutas/Pagina.lua`, `Alfa_Manada/Pagina.lua`, `Alfa_Manada/Companeros.lua` y
`Alfa_Nucleo/Kit/Bloques.lua` (punto 47); `tools/trampas.py`, `tools/texturas.py`, `tools/renombrar.py` (más rápidos) y `tools/serie150.py` (partida en trabajos).

## Para el coordinador

- **Dos escenas viejas fallan con lo de hoy (`306c8c8c`)**, solas y acompañadas. Por eso las dos corridas completas terminan en «con problemas»; no
  son de tiempo ni de estos cambios y no se tocaron:
  - `prueba_140_oficios` («no avisó del torio barato»): el aviso ahora espera hasta 3 s a que el juego diga el nombre (`Buscados.lua`); la escena no
    espera tanto. Falta ver si basta con darle esos segundos.
  - `prueba_150_social` («el asistente no dice que el censo…»): busca «Lobos con Alfa», que salió de `M.NotaComparte()` al acortar el texto.
- `docs/MAPA.md`: correr `tools/mapa.py` al final (hay herramientas nuevas).
- Conviene decir en `docs/VERSIONES.md` y `CLAUDE.md`: leer el juego con `tools/leer_juego.py` antes de abrir versión, y que `prueba.py` repite lo
  que falla por tiempo.

## Sin comprobar

- Nada de esto se vio en el juego. El segundo en que sale cada cosa (punto 50) es del banco.
- `prueba.py` con la PC libre.
- El reloj nuevo solo se probó en esta PC (Windows). En otro sistema usa el del hilo de Python.

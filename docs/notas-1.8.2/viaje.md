# 1.8.2: la flecha (mejoras 32 y 33)

Plan: `docs/PLAN-1.8.2.md`, §32 «El mapa a pie, listo antes» y §33 «Menos búsquedas repetidas». Todo en
`motor/Alfa/Viaje/` más las medidas que guarda `src/Alfa_Nucleo/Medidas.lua` (un bloque aparte, `M.FLECHA`) y lo que
dice `tools/leer_juego.py`. Sin textos nuevos para el jugador (nada que traducir).

## 33. Menos búsquedas repetidas

**Primero se contó por qué vuelve a buscar.** Las medidas de la flecha (`V.MedidasFlecha`, Atorado.lua) traen siete
claves nuevas, que se guardan con la sesión (`M.FLECHA`) y lee `tools/leer_juego.py` («Por qué volvió a buscar…»):

| Clave | Qué cuenta | Dónde |
|---|---|---|
| `reSalio` | te saliste del camino (sin vista recta) | Seguir.lua, `caminoNuevo` |
| `reFallo` | no había camino y te moviste | Seguir.lua |
| `reSenal` | algo cambió sin moverte (saliste de un edificio, otro piso) | Seguir.lua |
| `reAtorado` | atorado o al morir: se cierra el tramo y se busca otro | Atorado.lua, `cerrarYOtro` |
| `reVacias` | de las anteriores, las que no buscaron nada | Seguir.lua (lo que cuenta el buscador: `Se.medidas.buscadas`) |
| `reTarde` | el camino llegó cuando ya no estabas cerca: se rehace | Buscador.lua, `rehacerSiToca` |
| `reDestino` | se pidió otra vez un destino que el buscador ya tenía | Seguir.lua |

`rebuscas` = `reSalio + reFallo + reSenal + reAtorado` (lo revisa la escena). `reTarde` y `reDestino` van aparte: no
son vueltas de la flecha.

**Lo que salió (banco, `prueba_182_rebuscas`: un tauren de 20 cazando en Los Baldíos, Tuercespina y Arathi, con
peleas, pasos fuera del camino, regresos y el mismo destino otra vez):** 27 vueltas a buscar en 6 caminos (4,5 por
camino, lo mismo que el juego de Toxic: 675 en 154 caminos). Las 27 eran «te saliste» y **22 no buscaban nada**: la
flecha pedía cada segundo y el buscador contestaba «sigues cerca de tu camino» (`cercaDe` sobre TODO el camino) sin
buscar. Por qué no estaban de acuerdo: el seguidor de la flecha (Seguidor.lua) nunca salta hacia adelante, y el
buscador te veía cerca de una parte de más adelante (cortaste una vuelta del camino) o de lo ya caminado (regresaste).
Con la flecha mirando atrás y el buscador diciendo «vas bien», se pedía lo mismo una y otra vez.

**El arreglo (una sola respuesta para los dos):** `rehace()` en Buscador.lua decide si pedir otra vez rehace el camino;
la usan `V.PedirCamino` y la flecha antes de pedir (`V.RehariaCamino(r, x, y, hasta)`). `hasta` es el tramo por donde va
la flecha: estar junto a lo ya caminado es seguir en el camino (no se pide: la flecha ya te lleva hacia adelante), y
estar cerca de una parte de más adelante ya no cuenta como «en el camino»: se busca desde ti (antes la flecha te
regresaba a la parte de atrás). Lo mira una vez por segundo como mucho.

| Banco (`prueba_182_rebuscas`) | 1.8.1 | 1.8.2 |
|---|---|---|
| Vueltas a buscar por camino | 4,5 (27 en 6) | **0,8** (5 en 6) |
| Las que no buscaban nada | 22 | **0** |
| Los Baldíos / Tuercespina / Arathi | 4 / 19 / 4 | 1 / 3 / 1 |
| Te sales 50 yd: la flecha corrige a los | 0,1 s | 0,1 s (0 muestras hacia atrás) |

KPI del plan: 4,5 → 2 o menos por camino, sin perder la ruta al salirse: **cumplido en el banco (0,8)**.

## 32. El mapa a pie, listo antes

**Lo que se midió antes de tocar nada.** El «2,6 s» del plan era la SUMA de todas las esperas del mapa a pie de las
sesiones (en el juego de Toxic, 2,7 s en 4 sesiones); el peor camino esperó **1,6 s**, todo esperando el mapa a pie. En
el banco, lo mismo en los dos casos: al entrar con una ruta, 1,57 s (`prueba_181_flecha_entrar`), y tras el barco a
Theramore, 1,60 s (`prueba_181_flecha_tiempo`, A).

**El arreglo.** Quien sabe el plan (Seguir.lua, `preverMapa`, en cada plan nuevo o tramo nuevo) dice qué pedirá la
flecha: la franja de donde estás, las de las puntas de la caminata de ahora y de la que sigue (la de después del barco,
el portal, el vuelo o la piedra) y el grafo de puertas del continente si esa caminata es larga (`Bu.CORTA`, 1 200 yd:
lo corto se busca sin puertas). Senderos.lua (`Se.Prever`) lo carga en el fondo, una cosa cada 0,5 s, con las mismas
reglas que la flecha (`Se.PuedeCargarFlecha`: a los 3 s de entrar, 1,5 s tras una pantalla de carga, nunca en pelea ni
encima de una animación de Alfa) y con el cuadro de fondo libre (`N.Tarea`; si no, espera hasta 10 cuadros). Una sola
tarea a la vez. Solo esas franjas, no el continente; los pedazos no se decodifican antes (el buscador los suelta a los
30 s: sería trabajo tirado).

| Banco | 1.8.1 | 1.8.2 |
|---|---|---|
| Tras el barco a Theramore: espera del mapa a pie | 1,60 s | **0,00 s** |
| Tras el barco: hallar el camino, en total | 2,30 s | **1,10 s** |
| Al entrar con una ruta: espera del mapa a pie | 1,57 s | 1,57 s (la regla de los 3 s) |
| Al entrar con una ruta: hallar el camino (3 vueltas con y sin lo de antes) | 2,4-2,7 s | 2,4-2,7 s |
| El peor camino del banco (en plena pelea, `prueba_181_flecha_tiempo` B) | 2,8-3,4 s | 2,8-3,4 s (es pelea, no datos) |
| Franjas de Kalimdor cargadas en el muelle de Menethil | 1 de 5 + puertas | 2 de 5 + puertas |
| Memoria a los 12 s de entrar (`prueba_181_flecha_entrar`) | 69,1 MB | 68,4-69,1 MB |
| Memoria tras el barco (`prueba_182_mapa_antes`) | 76,9 MB | 75,6-75,9 MB |
| Destino puesto en plena pelea: su franja | se carga al llegar | sin cargar en la pelea; 0,8 s después de acabar |

KPI del plan: espera del mapa a pie en el peor camino 2,6 → 0,5 s o menos: **tras una pantalla de carga, cumplido
(1,60 → 0,00 s)**. **Al entrar no baja**: la flecha pide su camino antes de los 3 s y nada se carga antes (la regla de la
1.8.1 para que entrar no pese; no se tocó). Peor camino 7,0 → 4 s o menos: en el banco, el peor es 3,4 s (en pelea).

**La memoria (modelo 2O).** Al entrar no cambia nada (la franja de donde estás ya se cargaba). En el muelle sube lo
mismo que en la 1.8.1 (+20 MB: el plan ya medía la caminata de Kalimdor con su grafo de puertas); lo cargado antes es
lo que la flecha cargaría al bajar del barco. Lo que sí es nuevo: si cambias de plan y no vas, esa franja (~1,2 MB del
paquete) se queda hasta el próximo /reload, como cualquier franja.

## Archivos

- `motor/Alfa/Viaje/Buscador.lua`: `cercaDe(r, x, y, hasta)`, `rehace()`, `V.RehariaCamino`, `Bu.CORTA`, `reTarde`.
- `motor/Alfa/Viaje/Seguir.lua`: las razones de cada vuelta, `V.RehariaCamino` antes de pedir, `preverMapa()`.
- `motor/Alfa/Viaje/Senderos.lua`: `Se.Prever`, `Se.Previstos`, la tarea de fondo `tickPrevia`, `Se.medidas.previas`.
- `motor/Alfa/Viaje/Atorado.lua`: las siete claves y `reAtorado`.
- `src/Alfa_Nucleo/Medidas.lua`: un bloque que suma las siete claves a `M.FLECHA` (Frente 1: nada más se tocó).
- `tools/leer_juego.py`: la línea «Por qué volvió a buscar…» (sesiones de antes: «se cuentan desde la 1.8.2»).
- `tools/banco/prueba_182_rebuscas.lua` y `prueba_182_mapa_antes.lua` (las dos fallan con la 1.8.1).
- `tools/banco/prueba_181_flecha_tiempo.lua`: su paso A apaga `Se.Prever` para seguir midiendo que la espera se
  cuente como espera (sin rato de cargar antes); lo cargado antes lo mide `prueba_182_mapa_antes`.

## Lo que solo se ve en el juego

- `/alfa rendimiento` y `tools/leer_juego.py` tras jugar: «volvió a buscar» por camino (de 4,4 en la 1.8.1) y cuántas
  «no buscaron nada» (debería ser 0 o casi).
- Bajar de un barco o salir de un portal con una ruta puesta: la flecha debe tomar el camino sin esperar el mapa a pie
  («El peor, … esperando el mapa a pie» debería bajar de 1,6 s).
- Cortar una vuelta del camino (atajar por el campo): la flecha debe seguir desde donde estás y no mandarte de regreso.
- Que el muelle no dé un tirón: lo cargado antes va de una cosa en una, cada 0,5 s, fuera de pelea.

## Pruebas corridas

Pasan: `prueba_182_rebuscas`, `prueba_182_mapa_antes`, `prueba_182_flecha_perdida`, `prueba_181_flecha_entrar`,
`prueba_181_flecha_tiempo`, `prueba_181_un_camino`, `prueba_181_datos_minimapa`, `prueba_171_flecha_clic`,
`prueba_150_senderos` y las 14 `prueba_158_*`. `tools/falla_antes.py`: las dos nuevas fallan con la 1.8.1.
`tools/trampas.py` en 0; `tools/revisar.py` sin errores. `docs/MAPA.md` queda para la integración
(`python -I tools/mapa.py`: lo comparten todos los frentes).

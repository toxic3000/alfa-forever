# 1.8.0 · Frente 4: la flecha te lleva mejor (puntos 11, 12 y 13)

Equipo «flecha». Solo **por dónde te lleva**: el dibujo de la flecha no se tocó (es de otro equipo).

Cómo se midió: `tools/banco/analisis159b_nav_flecha.lua` con las 76 caminatas de la Alianza (las de siempre), el
caminante que choca con el mapa a pie y 20 cuadros por segundo. La 1.7.9 (HEAD) y esta rama con **el mismo
instrumento** (ver «El instrumento», abajo: el de antes contaba mal las llegadas).

| Medida (76 caminatas) | 1.7.9 | 1.8.0 |
|---|---|---|
| Llegan | 66 | **73** (meta: 72) |
| Atorado más de 20 s (sin salir de 10 yd) | 7 caminatas, lo más 194 s | 4 caminatas, lo más 53 s |
| Contra la pared | 921 s, 14,4 % del tiempo | 411 s, 7,0 % |
| La mira de la flecha por la pared | 21,6 % | 9,9 % |
| Primer camino p50 / p90 / peor | 1,05 / 1,85 / 3,35 s | 1,05 / 1,45 / 2,35 s |
| Hacia atrás (la flecha contra tu rumbo) | 178 de 62 363 | 1 454 de 58 072 (2,5 %: tras cerrar un tramo, volver es el camino bueno) |

## 11. Medirla en tu juego

**Qué cambió.** `motor/Alfa/Viaje/Atorado.lua` (nuevo, en `Viaje.xml` después de `Seguir.lua`) lleva la cuenta en
`V.MedidasFlecha()`: caminos pedidos (`buscas`), vueltos a pedir (`rebuscas`), tomados (`caminos`), sin camino
(`sinCamino`), hallados y su tiempo (`hallados`, `tiempoSuma`, `tiempoMax`: de pedirlo a tenerlo), atorado (`atorado`
= 10 s, `atorado20` = 20 s, `atoradoMax`), lo cerrado (`cierres`, `otroPiso`, `muertes`, `porAquiNo`, `celdas`).
Todo se cuenta **al cambiar de estado** (`Seguir.lua`: al pedir, al tomar, sin camino; `Atorado.lua`: al cerrar un
episodio), nunca por cuadro. Al salir, `src/Alfa_Nucleo/Medidas.lua` (`salir`) copia lo que no es cero a
`actual.flecha` de la entrada de esa sesión (`M.FLECHA` = las claves; el anillo de entradas ya tiene su tope).
`tools/leer_juego.py`, en «La flecha», agrega tres renglones: «Por dónde te lleva» (caminos y su tiempo promedio y
peor), «Atorado» y «Otro camino»; sin datos: «nada medido todavía (se cuenta desde la 1.8.0)».

**KPI.** Sesiones de tu juego con la flecha medida: 0 → las que juegues con la 1.8.0 (en el banco se guarda y se lee:
`prueba_180_flecha` paso «lo medido», `tools/prueba_leer_juego.py` casos flechaCamino/flechaSinCamino/flechaCaminoRaro).

## 12. Atorado: otro camino

**Qué cambió.**
- `Senderos.lua`: celdas cerradas para ti (`Se.Cerrar(mapa, {R1, C1, ...}, segundos)`, `Se.Cerrada`, `Se.Cierres`,
  `Se.OlvidarCierres`, `Se.CerradasDe`). No es un muro: entrar a una celda cerrada cuesta `CIERRE_YD` = 120 yd de más
  (si no hay otro paso, el destino sigue al alcance) y la recta del alisado no la cruza. Se vencen solas (30 min) y
  `Se.Olvidar` no las borra. `Buscador.lua` (`arriba`, el nivel de puertas) cobra lo mismo.
- `Atorado.lua`, `At.Paso` (desde el final de `porCamino` en `Seguir.lua`, 4 veces por segundo como mucho): caminas
  (`IsPlayerMoving` o tu velocidad), hacia la mira (a 75° o menos) y sin acercarte 3 yd en 8 s → se cierra lo de
  adelante (12 yd por el camino y 10 yd hacia la mira, sin tu celda ni la de la meta) y se pide otro camino. En una
  celda de varios pisos primero se prueba el siguiente piso (`Pi.OtroPiso` en `Piso.lua`: el juego no da tu altura y la
  flecha te puede creer en otro), y solo después se cierra. No cuenta en pelea, en vuelo, en un vehículo, a bordo,
  escribiendo en el chat ni quieto; 5 s haciendo otra cosa cierran el episodio.
- Morir siguiéndola (`PLAYER_DEAD` con 15 s o menos desde que caminabas con la flecha): se cierran las 3 × 3 celdas
  donde caíste, menos la de la meta.
- «Por aquí no» en el clic derecho de la flecha (`src/Alfa_Rutas/Flecha.lua`, `V.PorAquiNo`): cierra 40 yd de adelante
  y busca otro. Solo con un destino y un tramo a pie (`V.PuedePorAquiNo`). Cuenta su uso (`Fl.USO_CLAVES`).

**KPI.** Llegan 66/76 → **73/76** (meta 72). Atorado más de 20 s en el banco: 7 caminatas (194 s) → 4 (53 s); en tu
juego, medir → 0 (`atorado20` en `leer_juego.py`).
Las 3 que no llegan (W1873, W150, W439) se atoran donde el mapa a pie dice que se pasa y el caminante del banco no
puede: pisos a 2-5 yd uno de otro y esquinas en diagonal (W1873 queda a 10 yd de la meta en el piso 502 y la meta está
en el 507). Con el piso correcto y lo cerrado no hay otro paso en el mapa; es el modelo de choque del banco, no un
camino que el juego no deje pasar (no se puede saber sin jugarlas).

## 13. Cerros y cuevas

**Qué cambió.**
- **La meta a su altura:** un destino que da su PNJ y no su altura (Recolección «Llévame» a un servicio, Desuello) toma
  la de los datos de Alfa en ese lugar (`P.AlturaPnj` en `Viaje.lua`, `AlfaDatos.Altura`), solo si ya están cargados
  (aquí no se carga nada). Las guías ya la daban.
- **Sin altura, no la cima:** en `cercanos` (`Senderos.lua`), si la celda del destino tiene el terreno con otro piso a
  más de 15 yd debajo (la mina o la cueva bajo el cerro), la meta son los pisos de abajo y los de 2 anillos alrededor
  que tienen el cerro encima (`bajoTierra`); la búsqueda llega al más cercano a pie. La veta de oro de Las Estepas
  Ardientes sin altura: 492 yd hasta la cima → **104 yd por la boca de la mina** (lo mismo que con su altura). Sin cima
  con cueva debajo, nada cambia. Las vetas de Páramos de Poniente y Tanaris tienen una sola capa en su celda: sin
  altura no hay cómo saber si están arriba o abajo (siguen yendo arriba; ver «Para después»).
- **El aviso antes:** `At.AvisoAdelante` (en `porCamino`, `g.avisa`) ubica una vez por camino la boca de la cueva
  (`V.CuevaDe`) y el principio de cada cuesta empinada (`V.CerrosDe`, nuevo en `Se.Puntos`: 2 nodos seguidos de 35° o
  más sostenidos, o uno de 40°, de la pendiente que ya trae el paquete); a 35 yd o menos antes sale en el renglón del
  tiempo de la flecha (`avisoCamino` en `Arrow.lua`, la misma tabla `AVISO_BAJA`): «entra a la cueva» / «cuesta
  empinada». Va después de «déjate caer» y «salta al agua»; la cueva gana a una cuesta igual de cerca. Ningún mensaje
  nuevo. El paquete no guarda la altura del terreno, así que de una cuesta se sabe que es cuesta, no si sube o baja.
  En las 76 caminatas: la cueva salió 2 veces y la cuesta 3 (la búsqueda ya rodea las cuestas: salen donde no hay otra).

**KPI.** Sin uno numérico en el plan; medido arriba (492 → 104 yd; aviso a 24 yd de la boca, una vez).

## Cómo se probó

- `tools/banco/prueba_180_flecha.lua` (11 pasos): lo cerrado se rodea y se abre a su tiempo; 8 s atorado cierra y busca
  otro (y llegas); quieto o peleando no cuenta; «Por aquí no» (y sin destino no se ofrece); morir siguiéndola sí, morir
  quieto no; lo medido y su guardado al salir; la veta sin altura por la boca de la mina; la altura del PNJ (y sin datos
  cargados ni se pide); el aviso de la cueva antes de entrar, una vez; el de la cuesta y su orden.
  **Falla con HEAD** (`python -I tools/falla_antes.py prueba_180_flecha.lua`: «sí falla con HEAD»).
- Escenas de la flecha, todas bien con esta rama: `prueba_139_flecha`, `141_viaje`, `149_flecha/viaje/viaje_borde`,
  `150_flecha/o3b_flecha/senderos`, `1510_thandol`, `152_senderos`, `155_seguir/senderos/viajes`, los 15 `158_*`,
  `162_cuevas/pisos`, `171_flecha_clic`, `179_seguimiento_flecha`, `143_rutas`, `146_datos_propios`, `175_menos_mar`,
  `145_opt`. `tools/prueba_leer_juego.py`: 0 fallas en 108 casos.
- Guardianes: `globales.py` 0, `trampas.py` 0, `revisar.py` sin errores, `mensajes.py` y `ajustes_vivos.py` 0 nuevos,
  `textos.py estado` 0 faltan.
- **Lo que atrapó la prueba:** `vigentes` (lo cerrado de un mapa) se usaba en `Se.Buscar` y en la recta antes de
  declararse: en el juego era un global nil y **toda búsqueda tronaba**; el banco lo tapaba con su comodín de globales.
  Se subió junto a `cerradas`. (`globales.py`, que corre en `prueba.py`, también lo marca.)

## Costo

- Un cuadro caminando por un camino de Senderos (60 c/s, 20 s, Elwynn y la mina; dos corridas): media 0,079 → 0,069
  ms, p99 0,47 → 0,41 ms, el peor (el de la búsqueda, igual en la 1.7.9) 2,15 / 6,15 → 2,40 / 4,91 ms.
  `prueba_158_buscador`: 0 cuadros de más de 4 ms.
- Basura: `prueba_145_opt` «FLECHA 1 min caminando» 20 KB (tope 30) igual que la 1.7.9; caminando por Senderos, la
  basura total del banco es la misma (12 124 → 12 131 KB/min, casi toda del propio banco).
- Por cuadro solo se suma una comparación (`AvisoAdelante`: la ubicación se arma una vez por camino) y `At.Paso` con
  su freno de 0,25 s; lo nuevo vive en tablas (`P.Atorado`, `ca.avisos`): `Arrow.lua` no suma locales.

## Qué mirar en el juego

1. Camina con la flecha contra una cerca o un poste: a los 8 s cambia de camino (y una vez más si sigue). Al terminar,
   `python -I tools/leer_juego.py` → «La flecha»: caminos, tiempo, atorado, otro camino.
2. Clic derecho en la flecha → «Por aquí no»: cambia de camino al momento.
3. Una veta o un PNJ en una mina (Las Estepas Ardientes): la flecha va a la boca, y unos 35 yd antes el renglón del
   tiempo dice «entra a la cueva», una sola vez.
4. Que nada de esto salga peleando, hablando o quieto.

## El instrumento

`analisis159b_nav_flecha.lua` contaba mal: el destino se soltaba al llegar (`NAV_ARRIVED`) antes de la muestra y la
caminata salía «NO» (con el instrumento de antes, la 1.7.9 daba 56/76; con el arreglado, 66/76). Ahora escucha
`NAV_ARRIVED` (`NAV_LLEGADA_VIEJA=1`: como antes), el caminante nada donde todo piso es agua honda (`IsSwimming`;
`NAV_SIN_NADO=1`: como antes), cada caminata empieza sin lo cerrado de la anterior, y suma «atorado más de 20 s (10 yd
a la redonda)», lo que contó la flecha y sus avisos de cueva y cuesta. Corrida: `NAV_LISTA=<caminatas> NAV_CUANTAS=76`
(sin el tope de 5 min de `escena.py`).

## Para regenerar (no se corrió aquí)

- `.venv/Scripts/python -I tools/textos.py generar`: 5 textos nuevos en 7 idiomas (`textos/<loc>/Alfa_1.8.0-flecha.json`;
  el inglés en `motor/Alfa/Viaje/Textos.lua` y `src/Alfa_Rutas/Textos.lua`).
- `python -I tools/mapa.py`: archivo nuevo `motor/Alfa/Viaje/Atorado.lua` y API nueva (`V.MedidasFlecha`,
  `V.PorAquiNo`, `V.PuedePorAquiNo`, `V.CerrosDe`, `Se.Cerrar`…).
- No hace falta `fabrica.py` ni `indice_ajustes.py` (ningún ajuste nuevo).

## Para después

- La altura de cada nodo de recolección (`tools/nodos.py` desde VMaNGOS, `position_z`): las vetas dentro de minas de una
  sola capa en su celda irían a su piso y no a la cima.
- El caminante del banco no cruza algunos lados que Senderos da por buenos (pisos a 2-5 yd, esquinas en diagonal): con
  un modelo de choque más fiel se sabría si esas 3 caminatas son del banco o del mapa.

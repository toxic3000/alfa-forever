# 1.5.6 — Equipo 2: el mapa y el minimapa

Puntos del plan: **B1 (con la migración 10), B3, R5, R8 (mi parte) y L5**. Prueba nueva:
`tools/banco/prueba_156_mapa.lua` (14 pasos). Con `tools/falla_antes.py` **falla con HEAD** (36 líneas:
B1 ×4, B3, R5 y los de L5) y pasa con lo de ahora. Armado y medido en `dist156-mapa-solo` (HEAD + solo mis
archivos, para no mezclar lo de los otros equipos) y comprobado también en `dist156-mapa` (la carpeta de
trabajo entera).

## Qué hice

### B1 · «Limpiar mapa» es del mapa, no del minimapa
- **Causa:** el modo limpio suprimía las capas de los módulos y el `alCambiar` de Recolección copiaba ese
  estado («activa», con el modo limpio) en su ajuste `recoleccion.<tipo>`; y `R.TipoActivo` era el mismo
  filtro para el mapa y el minimapa. Además, el modo limpio apagaba de verdad las capas del motor que solo
  son del minimapa (en el WTF de Toxic: «Misiones en el minimapa»).
- `src/Alfa_Mundo/Capas.lua`:
  - `Capas.Activa(e, "minimapa")` no mira el modo limpio; `AlfaMundo.CapaActiva(id, "minimapa")`,
    `AlfaMundo.CapaGuardada(id)` y `AlfaMundo.GuardarCapa(id, on)` (tu elección, como el interruptor del panel).
  - `alCambiar(activa, guardada)`: el segundo valor es lo que elegiste; se avisa también si solo cambió eso.
  - Lo que **solo es del minimapa** no lo toca el modo limpio: las del motor con `minimapa = true` (misiones,
    raros, tesoros, viajes y servicios en el minimapa) y las de módulos que lo dicen al registrarse
    (`minimapa = true`; «Entradas en el minimapa» de Mazmorras va en `SOLO_MINIMAPA`). `Capas.Limpiable(e)`.
  - «Limpiar mapa» avisa `ALFA_CAMBIO_MASIVO` (true/false, `mundo.limpio`) alrededor de los ajustes que mueve.
- `src/Alfa_Recoleccion/`: `Recoleccion.lua` guarda `guardada` (no `activa`) y la página enseña tu elección
  (`R.TipoElegido`); `ponerTipo` usa `GuardarCapa` (`R.PonerTipo`). `Nodos.lua`: dos filtros, `visibles`
  (mapas) y `visiblesMini` (minimapa); `R.Muestra(idx, i, mini)`, `R.Cercanos` (el minimapa) con el del
  minimapa, `R.AlgunoVisible(mini)`, el sueño con tu elección. `Minimapa.lua` usa el del minimapa.
- **«Lo más usado»** (`src/Alfa_Bienvenida/Usados.lua`): dos frenos. Mientras dura un `ALFA_CAMBIO_MASIVO`
  solo cuenta la clave que de verdad decidiste (`mundo.limpio`); y lo de un mismo cuadro se junta: más de
  `Us.LOTE` = 5 claves en un cuadro no cuentan (restablecer una página, un perfil, el asistente…). Un mismo
  ajuste repetido en el cuadro cuenta una vez.
- **Migración 10** (`Capas.Reparar156(db, usados)`, registrada al final de `Capas.lua`). La regla, para no
  tocar nada que apagaste tú:
  1. Un tipo de recolección en `false` vuelve a prenderse (en el minimapa) **solo si las tres cosas dicen que
     lo apagó el modo limpio**: el mapa sigue limpio (`mundo.limpio`), el tipo está en lo que ocultó
     (`mundo.suprimidas["recoleccion.<tipo>"] = true`) y tu elección en su capa sigue prendida
     (`mundo.capas.recoleccion_<tipo>`, o su valor de fábrica). Si lo apagaste tú (página o capas), la capa
     quedó en false o salió de `suprimidas`: no se toca. En el mapa sigue oculto mientras esté limpio.
  2. Lo que solo es del minimapa y el modo limpio apagó (está en `mundo.antes`) vuelve a como estaba **si
     sigue apagado** (si lo prendiste tú, ya había salido de `antes`); sale de `antes`. Las de módulos solo
     del minimapa salen de `suprimidas`.
  3. «Lo más usado»: un lote de **más de 5 claves con el mismo segundo** no es tuyo. A cada clave se le resta
     el número que más se repite en el lote (las veces que se repitió el clic) y la que queda en 0 se borra;
     `mundo.limpio` se queda. En el WTF de Toxic: de 35 claves quedan 7 (`ui.shown` 45, las 4 de
     `pantallas.*`, `pesca.jauria`, `mundo.limpio`); `mundo.raros` (n = 1 en el lote) también se va.
  La prueba la corre sobre **una copia** armada con las claves y cuentas de su WTF (sin nombres) y con tres
  casos de «lo apagaste tú»; otra vuelta no cambia nada. `prueba_149_cuentas` (12 cuentas viejas, 2 fases) y
  `prueba_ajustes` (3 fases) pasan.

### B3 · El tope de pines se reparte
- `src/Alfa_Mundo/Marcas.lua`: primero lo que sale siempre (lo esencial de los módulos, `SIEMPRE`, y los
  pines fijos: tus marcadores y prioridad ≥ 3, como antes). Después **todas las demás capas a la vista se
  reparten el resto** (`juntar` / `repartir`): las chicas (vuelos, salidas, posadas) salen enteras y lo que
  sobra se reparte igual entre las grandes (orden por cuántas tiene a la vista); dentro de cada una, **lo más
  cerca del centro de la vista primero**, por 16 anillos de igual área (sin ordenar ni tablas nuevas).
- La cuenta de mundo a vista se hace una vez por cuadro (`medirVista`), no una llamada `aVista` por pin.

### R5 · Abrir el mapa sin tirones y con menos basura
- **La recolección no se tira al cerrar** (`src/Alfa_Recoleccion/MapaMundo.lua`): cerrado, `MM.Refrescar`
  no hace nada; lo armado por zona (`porZona`) y la capa publicada se quedan (solo las dibuja el mapa de
  Alfa). Se rehace solo si cambian los nodos (**solo esa zona**: `MM.OlvidarZona`) o los filtros (y solo si
  algo cambió de verdad: `R.Refiltrar` avisa `"filtros", cambio`; una subida de habilidad ya no rehace nada).
- **Armar por partes**: `preparar` arma las zonas que faltan con el presupuesto de `N.Tarea`; cargar la base
  de nodos es un pedazo solo; lo que falta sigue en el cuadro siguiente (`N.Una`, el reloj de Alfa) y se
  publica todo junto. Nunca en el cuadro en que se abre la ventana.
- **Pines más ligeros** (`src/Alfa_Mundo/Pines.lua`): un pin nace con fondo e ícono; brillo, aro, texto,
  insignia, flechita y nombre nacen al usarse (`Pn.Parte`). Marcas crea a lo más **60 pines nuevos por
  cuadro** (`CREAR_POR_CUADRO`, solo desde la ventana) y completa el resto en el siguiente (`Mc.Completar`,
  sin mover el lienzo).
- **Índices del mapa** (`Peligros.lua`, `Servicios.lua`, `MisionesColor.lua`): los ids se leen por partes
  (`AD.PrepararIds`) en el primer paso (antes, al pedir el índice: el tirón de 11 ms), usando
  `AlfaDatos.Ids` sin copiar si existe; y con `libre` se arman con los mapas cerrados.
- **Rato libre** (`Ventana.lua`, `V.PrepararEnLibre`): **si ya usas el mapa de Alfa** (`mundo.usaMapa`, se
  anota al abrirlo), 40 s después de entrar (`N.AlLibre` pesado, fuera de combate) se piden esos índices y lo
  que otros módulos registren (`AlfaMundo.AlPrepararMapa`: los nodos de tu zona). Solo si los datos de Alfa ya
  los cargó la guía (nunca los carga por su cuenta; reintenta 3 veces cada minuto). Quien no usa el mapa no
  paga nada.
- **Quieto, sin basura**:
  - `Pines.lua` `Pn.Capa`: una capa vacía que se vuelve a publicar vacía no avisa ni rehace nada; `Marcas`
    no cuenta «vacía → vacía» como cambio (La Jauría publicaba 3 capas vacías por segundo y el mapa abierto
    se recolocaba entero cada segundo: 29 veces en 30 s → 0).
  - `Trayecto.lua`: la ruta se mira solo si cambió su versión, el tramo o el camino que halló la flecha (su
    tabla), o cada 2 s **mientras** la caminata espera su camino; y se rearma solo si su clave cambió (antes se
    armaba entera —una tabla por punto— cada 2 s para compararla). La ficha (distancia y tiempo) no arma
    textos si recibe lo mismo que la vez anterior.
  - `LineaJuego.lua`: el vistazo de 0,5 s despierta al motor del minimapa solo si cambió la ruta o te
    movieron sin caminar (barco, elevador); antes lo despertaba siempre.

### R8 (mi parte) · Una posición por cuadro
- `src/Alfa_Mundo/Datos.lua`: `Geo.MiMapa()` / `Geo.MiMundo()` usan `N.MiPosicion` / `N.MiPosicionMundo` del
  equipo 8 (sin tablas nuevas; sin ellas, el cliente). Las lecturas por cuadro de mis archivos pasan por ahí:
  `Geo.Jugador`, el minimapa de `Pines.lua`, `LineaJuego.lua`, `Trayecto.lua`, `Rastro.lua`,
  `DistanciaPines.lua`, `VueloCerca.lua`, y en Recolección `Minimapa.lua` y `R.PosicionJugador`.

### L5 · Lo mismo dos veces
- **«Tu grupo» ×2** (`Marcas.lua`, `grupoDeLaManada`): con «Tu grupo» de La Jauría a la vista (el mismo
  compañero, con su nombre y su clic), el punto de aquí no sale. Sin esa capa (apagada, modo limpio, sin La
  Jauría), el punto como siempre.
- **Barcos ×2** (`Pines.lua`, `CUBRE`): en el mapa del juego un muelle de `maps.docks` no sale si hay uno de
  `rutas.barcos` (el mismo, con su cuenta atrás) a menos de 60 yd. Y el cuadro de cada muelle de
  `maps.docks` dice cuándo sale de ahí (`N.Viaje.Horarios().Caption`, leído al pasar el ratón, sin rehacer
  la capa): sirve en el mapa de Alfa, donde la cuenta atrás de Rutas no sale.
- **Tesoros ×2**: en el mapa de Alfa ya no se enciman (el reparto dibuja primero la capa chica y la otra se
  salta por la regla de encimados). En el mapa del juego y el minimapa siguen los dos (ver «No se pudo»).

## Antes y después (banco; los ms varían ±20-30 % con la máquina compartida, las KB y las cuentas no)

| Qué | Antes (HEAD) | Después | Escena |
|---|---|---|---|
| Minimapa con «Limpiar mapa»: grupos visibles / puntos dibujados | 61 → **0** / 10 → **0** | 61 → 61 / 10 → 10 | `prueba_156_mapa` |
| `recoleccion.*` guardado tras «Limpiar mapa» | `false` | sin tocar | `prueba_156_mapa` |
| «Lo más usado» tras 3 × `/alfa limpio` | 18 claves | 1 (`mundo.limpio`) | `_mapa_usados`, `prueba_156_mapa` |
| Migración 10 sobre la cuenta de Toxic | — | 4 tipos, 1 capa del minimapa, 28 claves falsas fuera | `prueba_156_mapa` |
| Mapa a zoom 7 sobre ti: hierbas / minería / tesoros / pesca | 160 / **0** / 117 / 13 | 89 / 89 / 89 / 23 | `_economia-mundo_mapa` |
| Minería dibujada: distancia media al centro (px²) contra todas las candidatas | — | 15 535 contra 102 634 | `prueba_156_mapa` (fiel) |
| 1.ª apertura con recolección: la llamada | 25,4 ms | 1,0 ms | `_economia-mundo_mapa` |
| … peor cuadro | 27,3 ms | 16,9 ms | ídem |
| … piezas nuevas | 2 850 | 1 245 | ídem y `_rendimiento_mapa_marcos` |
| … pines nuevos en un cuadro, a lo más | 290 | 60 | `prueba_156_mapa` |
| 1.ª apertura (cuenta nueva), llamada más larga: `Ventana.lua:718` / recolección | 21,7 ms / 24,6 ms | 6,5 ms / 6,5 ms | `_rendimiento_pagina MEDIR_PAGINA=mapa` (carpeta entera) |
| … 40 vueltas tras abrir: Alfa / basura | 1 249 ms / 81,6 MB | 783 ms / 70,6 MB | ídem |
| Reabrir el mapa: la llamada / basura | 10,5 ms / 6 306 KB | 0,6 ms / 1 147 KB | `_economia-mundo_mapa` |
| Reabrir: versión de la capa de hierbas | se rehacía | igual (no se rehace) | `prueba_156_mapa` |
| Textos del mapa abierto (fuga) | 980 | 178 | `_errores_mapa_fuga` |
| Mapa abierto y quieto 30 s: `Mc.Colocar` | 29 | 0 | `medida156_mapa_capas` |
| Mapa abierto y quieto: basura de líneas de Alfa (KB/min) | 28 769 | 17 927 | `medida156_mapa_lineas` (fiel) |
| … de ella, de mis archivos (Marcas, Trayecto, Seguir por Trayecto) | ~5 800 | ~420 | ídem |
| Todo cerrado y quieto: basura de líneas de Alfa (KB/min) | 12 546 | 7 079 | ídem |
| … Trayecto + LineaJuego + V.Trazos | ~1 700 | 0 | ídem |
| Minuto quieto: basura de Alfa (KB/min) | 5 557 | 3 679 | `_rendimiento_quieto` |
| Minuto con el mapa de Alfa abierto (cuenta nueva: índices con el mapa abierto) | 23 820 KB, 505 ms | 17 529 KB, 417 ms | ídem |
| … `Ventana.lua:718` en ese minuto | 3 352 KB, 274 ms | 1 431 KB, 165 ms | ídem |
| Quien ya usa el mapa, 1.er minuto con él abierto: abrir / peor cuadro / Alfa / basura | 10 ms / 43 ms / 3 589 ms / 60,5 MB | 3 ms / 11 ms / 1 069 ms / 29,3 MB | `medida156_mapa_usuario` (fiel) |
| Ruta quieta: veces que se arma en 10 s | 5 | 0 (y 1 al rehacerla la flecha) | `prueba_156_mapa` |
| Posición del jugador por cuadro, quieto (sin el caché del equipo 8) | 1,5 | 0,8 | `_rendimiento_posicion` |
| «Tu grupo»: puntos además del pin de La Jauría | 1 | 0 | `_mapa_grupo`, `prueba_156_mapa` |
| Muelles encimados en el mapa del juego | 12 de 12 | 0 | `prueba_156_mapa` |

Con el caché del equipo 8 prendido en el banco (`BANCO_POSICION_CUADRO=true`), las preguntas de posición del
mapa abierto bajan a una por cuadro (de 13,3 a 5,0 MB/min de basura del banco en `Cliente.lua`).

## Pruebas
- **Nueva**: `prueba_156_mapa.lua` (14 pasos). `falla_antes.py`: falla con HEAD (B1 ×4, B3, R5).
- **Viejas, todas las que tocan Mundo, Recolección o Usados** (72 escenas: `prueba_117` … `prueba_155_*`,
  `prueba_121`, `prueba_151_mapa*`, `prueba_155_mapa_vivo`, `prueba_154_caza`, `prueba_155_caza`,
  `prueba_147_recoleccion`, `prueba_150_recoleccion`, `prueba_150_o3b_mapa`, `prueba_150_terreno`…, más
  `prueba_letras`): 0 fallas nuevas contra HEAD con `dist156-mapa-solo`, y las del mapa también con la carpeta
  entera. `prueba_ajustes` (3 fases), `prueba_149_cuentas` (12 cuentas × 2), `prueba_147_fabrica`: bien.
  `prueba_botones` con `BANCO_PAGINAS=mundo,recoleccion`: lo mismo que HEAD (SHOW_DISCORD y un botón de Lya,
  de otros equipos). `revisar.py`, `sin_polestar.py` (0), `trampas.py` y `latidos.py`: sin nada nuevo.
- **Una prueba vieja cambiada a propósito**: `prueba_118.lua`, paso «al cerrar el mapa sus capas quedan
  vacías» → «al cerrar el mapa nada se dibuja y lo armado se queda» (R5 lo pide: no tirar lo armado).
- Medidas nuevas (no son `prueba_`, `prueba.py` no las corre): `medida156_mapa_lineas.lua`,
  `medida156_mapa_capas.lua`, `medida156_mapa_usuario.lua`.

## Lo que no se pudo (y por qué)
- **Un solo motor de minimapa**: quedan **tres** — `Pines.lua` (las capas de N.Pines), `Recoleccion/Minimapa.lua`
  (sus nodos, con su índice por celdas y su aspecto) y `LineaJuego.lua` (la ruta). Los tres ya comparten la
  posición por cuadro y duermen quietos (el de la ruta ya no se despierta solo cada 0,5 s). Juntarlos (la
  recolección como capa de N.Pines) toca el aspecto, el cuadro y las pruebas de Recolección: M-L con riesgo;
  propuesto para la 1.5.7.
- **Tesoros ×2 en el mapa del juego y en el minimapa**: son dos motores distintos (Recolección pinta los suyos;
  los raros/tesoros vistos van por N.Pines). Con el motor único de arriba se resuelve con la misma regla
  `CUBRE`. Tampoco fundí los dos interruptores: cambiaría qué ve quien solo tiene uno prendido (decisión de Toxic).
- **Recolección no duerme con la configuración de fábrica** (`_recoleccion_sueno`, C1): con los tesoros
  prendidos el minimapa de Recolección sigue despierto. Quieto ya cuesta poco (89 KB/min en esa escena);
  se va con el motor único.
- La escena de análisis `analisis156_economia-mundo_recoleccion_limpio.lua` sigue diciendo «falla»: mide la
  visibilidad **del mapa** (`R.GrupoVisible(g)`), que en modo limpio sí debe ser 0; la del minimapa es
  `R.GrupoVisible(g, true)` y queda en 61. No es `prueba_`.
- Las capas de módulos que son de los dos (La Jauría, Rutas) siguen ocultándose también en el minimapa con
  el modo limpio: cada módulo pinta su minimapa por su cuenta; con `CapaActiva(id, "minimapa")` ya pueden
  separarlo (ver abajo).

## Para el coordinador
1. **Equipo 4** (`src/Alfa_Manada/Mapa.lua`, ~228-300): `manada.jauria`, `manada.grupo` y
   `manada.llamados` se publican **cada segundo** aunque estén vacías (30 veces en 30 s en
   `medida156_mapa_capas`). Ya no cuesta (Pines.lua salta «vacía → vacía»), pero sobra: que `Mapa.Refrescar`
   no publique si la firma es la misma y que `PintarLlamados` no publique vacía otra vez. Y si quieren que el
   modo limpio no esconda a la manada del minimapa: en `capaActiva` usar `AlfaMundo.CapaActiva(id, "minimapa")`
   para lo del minimapa.
2. **Equipo 6** (`src/Alfa_Mazmorras/Capa.lua`, `registrar`, ~130): agregar `minimapa = true` al spec de
   `mazmorras.entradas` (hoy va en `Capas.SOLO_MINIMAPA` para que funcione ya).
3. **Equipo 5** (`src/Alfa_Rutas/Barcos.lua`): con `CUBRE` el mapa del juego dibuja solo su muelle (el de la
   cuenta atrás) donde coinciden. Si un día se quiere una sola capa, que Rutas deje de publicar la suya y
   `PinesViaje.lua` ya enseña la salida en el cuadro.
4. **Equipo 8**: `docs/MAPA.md` está atrasado por las pruebas nuevas de todos: correr `python -I tools/mapa.py`
   al final. Si sirve, una fila en `SINTOMAS`: «El minimapa no enseña hierbas o minas → `/alfa recoleccion`;
   `src/Alfa_Mundo/Capas.lua` (el modo limpio es solo del mapa; migración 10)».
5. Evento nuevo **`ALFA_CAMBIO_MASIVO`** (`si`, `clave`): quien aplica muchos ajustes de un clic (restablecer una
   página, perfiles, el asistente) puede emitirlo para que «Lo más usado» cuente solo `clave`. Sin él, el
   freno de 5 claves por cuadro ya lo cubre.
6. La migración 10 escribe en `AlfaDB.settings` (`mundo`, `recoleccion`, las del minimapa del motor) y en
   `AlfaNucleoDB.bienvenida.usados`; el respaldo de antes de migrar es el de siempre (`N.AntesDeMigrar`).
7. Sin textos nuevos para el jugador (nada para `textos/`), sin ajustes nuevos (nada para `fabrica.py`):
   `mundo.usaMapa` es un dato (`N.Datos("mundo")`), no un ajuste.

## Para revisar en el juego
1. Con el mapa en «Limpiar mapa» (como está tu cuenta): **el minimapa enseña hierbas y minas** apenas entras
   (la migración 10 corre sola) y el mapa de Alfa y el de la M siguen limpios. «Misiones en el minimapa»
   volvió como la tenías.
2. Ajustes > «Lo más usado»: ya no salen «Tus entrenadores», «Peligros», «Por descubrir»…; tocar «Limpiar
   mapa» varias veces no los vuelve a meter.
3. Mapa de Alfa sobre tu zona con herboristería y minería: **salen hierbas y minerales** repartidos alrededor
   de ti (los más cercanos primero), y los tesoros también.
4. Abrir la M de Alfa (después de haberla usado una vez y de 1 minuto en el juego): **abre sin tropezón**;
   cerrarla y abrirla otra vez es instantáneo. Con el mapa abierto y quieto, `/alfa rendimiento` debería
   enseñar a Alfa más tranquila que antes.
5. En grupo con alguien de la manada: cada compañero sale **una vez** en el mapa de Alfa (con su nombre).
   En el mapa del juego, cada muelle una vez; en el mapa de Alfa, el cuadro de un muelle dice cuándo sale.
6. Con una ruta a pie: la línea en el minimapa y en el mapa sigue al día cuando la flecha rehace su camino.

## CHANGELOG
- **Español:**
  - «Limpiar mapa» ya solo limpia el mapa: tu minimapa vuelve a enseñar hierbas, minas y lo que tenías en él,
    y si ya lo habías usado, Alfa lo arregla sola al entrar (sin tocar lo que apagaste tú).
  - «Lo más usado» enseña lo que de verdad cambias: un clic que mueve muchas cosas a la vez cuenta como uno.
  - El mapa de Alfa reparte sus íconos: con hierbas y minería ves las dos, las más cercanas primero.
  - El mapa de Alfa abre sin tropezones, se reabre al instante y trabaja menos mientras lo tienes abierto.
  - Tu grupo y cada muelle salen una sola vez en el mapa; el cuadro de un muelle dice cuándo sale el barco.
- **English:**
  - "Clean map" now only cleans the map: your minimap shows herbs, ore and everything you had on it again, and
    if you had used it before, Alfa fixes it on its own when you log in (without touching what you turned off).
  - "Most used" shows what you really change: one click that changes many things counts as one.
  - The Alfa map shares out its icons: with herbalism and mining you see both, closest first.
  - The Alfa map opens without hitches, reopens instantly and does less work while it is open.
  - Your group and each dock show up only once on the map; a dock's tooltip tells you when the boat leaves.

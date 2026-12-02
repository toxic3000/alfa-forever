# 1.5.5 — Equipo G (segunda ronda): la flecha que sigue y regresa

Encargo: NAV3, NAV6, NAV4 (Hoy), NAV11 y NAV12 de `docs/notas-1.5.5/analisis-navegacion.md`. Build propio
`ALFA_DIST=dist155-g`. Prueba nueva `tools/banco/prueba_155_seguir.lua` (11 pasos).

## Lo que se hizo

### NAV3 — la red de antes, el último recurso (`motor/Alfa/Viaje/Seguir.lua`)
Antes, si el mapa a pie (Senderos) fallaba una vez («sinCamino», «lejos», un error), la flecha seguía la red de antes
(caminos de bots) hasta salirse 160 yd de ella y **nunca** volvía a preguntar, salvo con el paquete aún por cargar.
Ahora un camino de la red que salió **por un fallo** se vuelve a pedir a los Senderos cuando algo puede cambiar la
respuesta (`reintentarRed`, `anotarRed`, `S.red`):
- te moviste **60 yd** desde donde se pidió (otra salida);
- cambiaste de **piso** (tu altura, 6 yd) o **entraste/saliste** (bajo techo, `IsIndoors`);
- pasaron **20 s**, solo si el fallo fue de paso (combate, la entrada, un error): desde el mismo lugar «sinCamino» y
  «lejos» dan lo mismo, así que con esos no hay reintento por tiempo.

Antes de buscar de veras se pregunta a los Senderos **sin buscar** (`V.Sendero(..., { leer = true })`, la opción que
ya tenían): si su memoria de fallos ya cubre ese lugar o ya están buscando, no se busca y se espera otra señal. Cada vez
que vuelve a fallar, las yardas y la espera se **doblan** (60 → 120 → 240 → 480 yd; 20 → 40 → 80 → 160 s). Nunca en
combate, nunca en el repaso sin flecha, y las señales se miran a lo más cada 0,5 s (unas restas; nada por cuadro).
Cuando los Senderos sí encuentran, se olvida todo (`S.red = nil`).
- **Coordinación con C:** no se tocó `Senderos.lua`. Se usa lo que ya expone: `V.Sendero` con `op.leer`, `V.FuenteCamino`,
  `V.SenderosPendiente` y `P.Senderos.Adentro`. Cuánto tiempo recuerdan un fallo (180 s / 36 celdas «sinCamino»,
  120 s / 30 celdas «lejos») sigue siendo de C: la flecha pregunta con criterio y ellos contestan de su memoria.
- El repaso sin flecha a la vista (`S.sinBuscar`) ya no camina derecho: sigue el camino que la flecha ya tenía (sin
  buscar ninguno), para que Hoy y el mapa digan lo que queda por el camino también con la flecha oculta.
- `/alfa viaje` dice ahora por dónde camina la flecha (`V.CaminoDeLaFlecha()`, `Comando.lua`): el mapa a pie, los
  caminos generales (y que lo vuelve a intentar al moverte) o derecho mientras se calcula. 3 textos nuevos.

### NAV6 — la flecha vuelve a la guía (`motor/Alfa/Viaje/Viaje.lua`)
`Viaje.lua` oye ahora los mensajes de la guía propia: **`ALFA_GUIA_PASO`** (otro paso vivo, `MotorPasos.lua:721`) y
**`ALFA_GUIA`** (otra guía, `Motor.lua:383/849`) → `P.GuiaAvanzo`. `STEP_CHANGED`/`GUIDE_CHANGED` (del motor viejo, nadie
los manda) siguen soltando todo como antes (lo vigila `prueba_150_flecha`).

**La regla** (para lo que puso otro módulo: «Llévame», «Guíame», un clic en el mapa, un pin; lo de la guía —marco
`"guia"` o `AlfaGuia.EsMiDestino`— lo maneja ella):
1. **La guía avanza y ya no vas hacia allá** (ya llegaste alguna vez, o lo pusiste hace más de 2 min y en los últimos
   2 min no te acercaste 15 yd): se suelta y la flecha vuelve a la guía, callada (como con el motor viejo).
2. **La guía avanza y vas en camino** (un «Llévame» en curso): **se queda**, marcado. Al llegar termina («En X: la flecha
   vuelve a la guía.»); si dejas de ir (2 min sin acercarte), también («La flecha vuelve a la guía.»). Textos que ya
   existían y ya estaban traducidos.
3. **Si la guía no avanza, nada cambia**: lo puesto a mano se queda aunque llegues (una ruta para juntar, «Siguiente
   lugar», un punto del mapa, como siempre).
4. **Nunca así**: lo retenido (seguir a un lobo, `V.Retener`) y lo sostenido (el camino a tu cuerpo). Un viaje con
   `V.Empezar` sigue terminando solo al llegar.

«Acercarte» se mide con lo que dice la flecha (`V.UltimaMuestra`): 15 yd menos que lo mejor del tramo de ahora; pasar
al tramo siguiente, ir en vuelo o esperar en el muelle (`instruction`) también cuentan. Se mira en el repaso de cada
segundo (`P.SeguirMarcha`, registrado en `V.AlRepaso` la primera vez que alguien pone un destino). `V.EnCamino([t])`.
- Hoy (`src/Alfa_Inicio/Inicio.lua`) también oía solo `STEP_CHANGED`/`GUIDE_CHANGED`: ahora también `ALFA_GUIA`,
  `ALFA_GUIA_PASO` y `ALFA_GUIA_FIN` (se rehace al momento y no a los 3 s de su revisión completa).

### NAV4 — Hoy dice lo que la flecha (`Seguir.lua`, `src/Alfa_Inicio/Inicio.lua`, `src/Alfa_Mundo/Trayecto.lua`)
- `V.UltimaMuestra([vigente]) -> estado, yardas, medido, segundos, norte, oeste, edad | nil` (vigente 3 s; los tres
  primeros, la firma que pidió el coordinador y que ya leen Trayecto y el rastreador de F2): la última
  muestra de la flecha. Con la flecha a la vista, las yardas y el tiempo son **los que ella pintó** (o su tarjeta del
  muelle: `V.FlechaEnsena`, que llama `Arrow.lua`); si no, los de la muestra con `V.SegundosFlecha`. `norte, oeste`: de
  ti a donde acaban esas yardas (el destino o el fin del tramo a pie), para el rumbo. Otro destino la olvida (el mismo
  que se mueve o cambia de nombre, no).
- Si alguien cambia `V.Muestra` (otro addon, el banco), `V.UltimaMuestra` la envuelve una vez para seguir anotando: lo
  que hacía `Trayecto.lua` por su cuenta. Así `prueba_155_mapa_vivo` (de A, con su `Muestra` falsa) pasa sin tocarla.
- **Hoy** (`distanciaFlecha`, `P.DistanciaFlecha`): caminando, la distancia es la de la flecha y el rumbo hacia donde
  acaba; sin muestra caminando, lo de antes (`AlfaRuta.Distancia`).
- **Ficha del mapa** (`Trayecto.lua`, solo `muestraFlecha`/`Tr.ComoLaFlecha`): toma también el tiempo que dice la flecha
  (4.º valor; `false` = la flecha no dice tiempo). Trayecto ya no envuelve nada.
- **Un solo envoltorio:** `V.UltimaMuestra` existe desde que carga el motor (antes que `src/`), así que ni
  `Trayecto.lua` (`envolverMuestra`) ni el rastreador de F2 (`Rs.InstalarMuestra`) se instalan; la prueba lo revisa
  (`V.Muestra` y `V.UltimaMuestra` salen de `Seguir.lua`). El rastreador (`Rs.ComoLaFlecha`, de F2) y Hoy (`Inicio.lua`,
  mío) leen la misma muestra; Hoy pide primero la de la flecha y, sin muestra caminando, `AlfaRuta.Distancia` (la de F2).

### NAV11 — una sola cuenta del tiempo (`motor/Alfa/Viaje/Velocidad.lua`)
- `V.Segundos(yardas, op)`: lo que tardas. `op.recta = true` → yardas en línea recta, × `V.RODEO` (1,25); `op.estado`
  (`"pie"`, `"montado"`…; sin él, el de ahora) u `op.velocidad`.
- `V.SegundosEntre(a, b, op) -> segundos, yardas`: de a a b en recta × 1,25 a tu paso (puntos `{c,wx,wy}`, `{map,x,y[,f]}`
  o nil = tú; otro continente: nil). Barata: para listas y «≈ 4 min»; lo que se elige, con `V.Estimar`.
- `V.SegundosFlecha(yardas, medido)`: lo que diría la flecha (con tramos, `Remaining`; sola, a tu paso).
- Cambiados a la cuenta única: `Seguimiento.Remaining` (`Seguir.lua`), el estimado de la flecha parada y el de cierre
  (`Arrow.lua`, `tiempoSinRuta`), el «~X» al muelle de la tarjeta (`Arrow.DatosTarjeta`). Sin tablas nuevas por muestra
  (opciones reusadas: `prueba_145_opt` 43 KB en un minuto, tope 60).
- **Pedido del coordinador: el mismo tiempo en la flecha, la ficha y el rastreador.** La flecha sin tramos y sin un
  camino medido (derecho) contaba la recta × 1 (desde la 1.3.7c), mientras la ficha del mapa, el rastreador y la misma
  flecha con tramos cuentan × 1,25. Ahora la flecha parada también cuenta × 1,25 en recta (por un camino medido, × 1);
  `V.SegundosFlecha` igual. **Escenas viejas ajustadas a propósito** (solo el número esperado): `prueba_149_eta`
  (`esperado` = recta × `V.RODEO` / tu paso) y `prueba_137c_mundo` (240 yd parado: 34 s → **43 s** a pie, 21 s → **27 s**
  montado). Moviéndote, la flecha sigue usando cuánto te acercas (C49); ese número lo leen la ficha y Hoy por
  `V.UltimaMuestra` (4.º valor); el rastreador todavía saca el suyo (ver «Para el coordinador»).
- La tarjeta del muelle contaba «llegas en» con la caminata siempre × 1,25 aunque fuera por el camino: ahora con
  `medido`, como la flecha.

### Hoy, «¿Cuánto tiempo tienes?» con una guía de oficio (pedido del coordinador; `src/Alfa_Inicio/Tiempo.lua`)
`T.MinPorMision` sacaba los minutos por misión de `AlfaRuta.Estimado()` entre los pasos que quedan × 3: con una guía de
oficio activa (su tiempo es de juntar y fabricar) salían «20 min por misión». Ahora, si `AlfaRuta.PorcentajeOficio()` (de
F1) no es nil, se salta ese ritmo y se usan los minutos de siempre (`MIN_MISION`, fuente «normal»); con el diario de
misiones (5 o más) manda el diario, como antes. La tarjeta de la guía en Hoy (`tiempoQueFalta`) sigue con
`AlfaRuta.Estimado()` tal cual lo da F1. Paso 10 de la prueba.

### NAV12 — cada cuánto se actualiza cada cosa
| Qué | Cada cuánto | 1.5.5 |
|---|---|---|
| Flecha (muestra: distancia, rumbo, tiempo) | 0,05 s cerca; 0,12 s a más de 400 yd; 0,25 s parado; 0,15 s en otros modos (`Arrow.lua` `CADA`) | publica lo que pinta (`V.FlechaEnsena`) |
| Tarjeta del viaje (camino al muelle, a bordo) | 0,25 s (`pintarCamino`/`pintarViaje`) | publica lo que pinta |
| Ficha del mapa de Alfa | latido de 0,1 s; redibujo al moverte 4 yd | lee lo publicado: cambia cuando cambia la flecha o su tarjeta (≤ 0,1 s después) |
| Hoy | 1 s (distancia), 3 s (tarjeta completa) | lee lo publicado; `ALFA_GUIA*` rehace al momento |
| Rastreador | 1 s | sigue con la recta (es de F; ver abajo) |
| Camino a pie | al empezar, al salirte 45 yd (Senderos) / 160 yd (red), 2 s como mucho | + reintento con criterio (señales cada 0,5 s) |
| Plan de tramos | revisa cada 3 s caminando; rehace a 30 s y 50 yd | igual |
| Repaso sin flecha | 1 s (muestra si nadie tomó una en 1,5 s) | sigue el camino que ya había |
| «¿Vas hacia allá?» (NAV6) | 1 s, en el repaso | nuevo |
Sin relojes nuevos ni trabajo de más: la flecha, su tarjeta, la ficha y Hoy dicen el mismo número porque leen lo mismo.

## Archivos
`motor/Alfa/Viaje/Seguir.lua`, `Viaje.lua`, `Velocidad.lua`, `Comando.lua`, `Textos.lua`; `motor/Alfa/Nav/Arrow.lua`;
`src/Alfa_Inicio/Inicio.lua`, `Tiempo.lua`; `src/Alfa_Mundo/Trayecto.lua` (solo `muestraFlecha` y `Tr.ComoLaFlecha`);
`textos/<loc>/Alfa_1.5.5-seguir.json` (7 idiomas, 3 textos) y `textos.py generar` (reescribe `src/Alfa_Nucleo/Idiomas/*.lua`,
con lo de todos); `tools/banco/prueba_155_seguir.lua`; `tools/banco/prueba_149_eta.lua` y `prueba_137c_mundo.lua`
(solo el tiempo esperado de la flecha derecho, × 1,25, por el pedido del coordinador). Sin ajustes nuevos.

## Prueba
`tools/banco/prueba_155_seguir.lua`, 11 pasos: (1) el mapa a pie falla una vez, a 30 yd no se vuelve a buscar, a 70 yd sí
y gana; (2) sin bucles: «lejos» que el mapa a pie recuerda → parado 10 min y caminando 200 yd, ni una búsqueda más; si lo
olvida, 3-5 búsquedas en 490 yd (cada vez más espacio); en pelea, ninguna; (3) al salir de un edificio y al subir de piso
se vuelve a pedir; (4) un fallo de paso se vuelve a pedir a los ~20 s sin moverte, y `/alfa viaje` lo sabe; (5) la guía
avanza y la flecha vuelve a ella tras un «Llévame» terminado; (6) un «Llévame» en curso no se pisa y al llegar la flecha
vuelve a la guía; (7) lo puesto hace rato sin acercarte se suelta, lo que dejas de seguir se suelta en el repaso, lo
retenido no, y `STEP_CHANGED` sigue soltando todo; (8) Hoy y la ficha del mapa dicen la distancia y el tiempo de la flecha
(por el camino, no la recta), también al moverte, y derecho y parado la flecha, la ficha y el rastreador dicen el mismo
tiempo (la recta × 1,25); (9) `V.Segundos`/`V.SegundosEntre`/`V.SegundosFlecha` y `Remaining`
con la cuenta única, y un solo envoltorio de la muestra; (10) Hoy: una guía de oficio no da minutos por misión (una de
misiones sí); (11) el ratón.
- `python -I tools/falla_antes.py --ver prueba_155_seguir.lua`: **sí falla con HEAD** (27 líneas, pasos 1 a 10).
- Con lo de ahora (`ALFA_DIST=dist155-g`): 11 pasos, 0 errores.

## Escenas viejas (dist155-g)
- Pedidas: prueba_155_viajes, prueba_155_mapa_vivo (sin tocarla: pasa con la envoltura de `V.UltimaMuestra`),
  prueba_151_navegacion, prueba_150_flecha, prueba_149_viaje, prueba_150_rutas_sanas, prueba_145_opt (flecha 43 KB/min,
  tope 60), prueba_150_carga_entrada (440-600 ms, tope 734; con otras corridas a la vez llegó a 850-1050 ms, igual en
  dist155-c con el mismo código: ruido de la máquina), y `tools/serie150.py --dist dist155-g --solo 3` (serie150_viaje:
  Alianza y Horda, fases 1 y 2 sobre el mismo BANCO_GUARDADAS, y con TomTom): bien. Todas 0 errores.
- Ajustadas a propósito (el tiempo de la flecha derecho, × 1,25): prueba_149_eta y prueba_137c_mundo: 0 errores.
- De la 1.5.5: prueba_155_motor, _misiones, _planes, _datos, _senderos, _caza: 0 errores.
- Las que usan Hoy, la flecha o el viaje: prueba_116, 121, 122, 126, 128, 129_inicio, 129_nucleo, 129_optim,
  131_bolsas, 132_hoy, 133_entrada, 133_hoy, 133_rutas, 135_rendimiento, 137_cierre, 137_hoy, 137_nivel, 137_revision,
  137b_bugs, 138_avisos, 139_bandos, 139_calidad, 139_interfaz, 139_misiones, 139_modulos, 140_acomodar, 140_dia,
  140_interfaz, 140_mundo, 140_pantallas, 140_revision2, 140_social, 140_ventana, 141_materiales, 141_mover, 141_viaje,
  142_ficha, 142_portada, 142_rutas, 143_lya, 143_nucleo, 143_rutas, 143_uxa, 146_nivel, 147_c, 147_nucleo,
  147_recoleccion, 147_rutas, 148_sesion, 149_c, 149_flecha, 149_viaje_borde, 150_bolsas_sin_datos, 150_jugador,
  150_motor_guias, 150_mundo, 150_o3b_mapa, 150_o3b_way, 150_o3c_rutas, 150_recoleccion, 150_senderos, 150_social,
  150_titulos_fiel, 150_ux_ficha, 150_ventana_e, 151_bugs_visual, 151_mapa, 151_misiones, 152_senderos, 153_zephras,
  154_naves: 0 errores.

## Guardianes
`revisar.py` sin errores (701 archivos), `sin_polestar.py` 0, `trampas.py` 0 nuevas, `globales.py` 0, `latidos.py` 0,
`legal.py` 0, `fabrica.py` 907 rutas, 0 cambiadas, 2 nuevas que no son mías (no agregué ajustes), `textos.py estado`:
mis 3 textos en los 7 idiomas (faltan 5 de `Alfa_Rutas`, de F, en curso), `aldia` 0 atrasados.

## Para el coordinador
- **Rastreador (F2, `Rs.ComoLaFlecha` en `src/Alfa_Rutas/Rastreador.lua`):** ya lee `V.UltimaMuestra` (las yardas
  coinciden) y, parado, su tiempo coincide (la prueba lo compara: ±1 s). Para que coincida **también caminando** (la
  flecha usa cuánto te acercas) y con la tarjeta del muelle, que tome el 4.º valor de `V.UltimaMuestra` (número =
  segundos que pintó la flecha, `false` = no dice tiempo) antes de su cuenta, como `Trayecto.lua`. Su `instalarMuestra`
  ya no hace nada (la de N.Viaje existe al cargar); se puede dejar como respaldo. Sugerencia menor: el rumbo puede usar
  `norte, oeste` (5.º y 6.º), hacia donde acaban esas yardas (en un viaje con tramos, el fin del tramo a pie).
- **ETAs que quedan en archivos ajenos (NAV11)**, con su cambio sugerido a la cuenta única:
  - `src/Alfa_Rutas/Base.lua:248-266` `M.LineaRecta` (recta / 7, sin rodeo; la usan Viaje, Datos, Indice, DeDonde, Grifo,
    Conseguir, CercaBuscar, Plan, Cerrar) → `N.Viaje.SegundosEntre(a, b)` (× 1,25 a tu paso; cambia los «≈ X min» un 25 %).
  - `src/Alfa_Rutas/CercaMisiones.lua:176` `e.d / 7` → `N.Viaje.Segundos(e.d, { recta = true })`.
  - `src/Alfa_Rutas/Cerrar.lua:535` y `:539` (× 1,25 y «1 % del mapa ≈ 35 yd») → `N.Viaje.SegundosEntre(a, b)`
    (yardas de verdad por `MapaAMundo`); `:588` y `CerrarTodo.lua:801` (× 35 para agrupar) → yardas de `SegundosEntre`.
  - `src/Alfa_Rutas/Grifo.lua:37-38, 86-88, 138` (A_PIE 7, RODEO 1,25) → `N.Viaje.Segundos(d, { recta = true })`.
  - `src/Alfa_Rutas/Conseguir.lua:1110` (`espacio / 7`) → `N.Viaje.Segundos(espacio)`.
  - `src/Alfa_Recoleccion/Llevar.lua:482, 526` (`Ll.RODEO`) y `Ruta.lua:32-39` (A_PIE/MONTADO) → `N.Viaje.Segundos`.
  - `src/Alfa_Enciclopedia/Datos.lua:520, 626` y `src/Alfa_Mazmorras/Datos.lua:853, 880` (recta / 7, para ordenar y
    decir el tiempo) → `N.Viaje.SegundosEntre(desde, hasta)`. `src/Alfa_Comercio/Reponer.lua:414` (respaldo `yd / 7`) →
    `N.Viaje.Segundos(yd, { recta = true })`. No los toqué: no son de mi lista y sus pruebas miran segundos exactos.
  - `src/Alfa_Mundo/Trayecto.lua:520` y `:588` (× 1,25 / velocidad, solo cuando no hay muestra de la flecha; ya dan lo
    mismo que la cuenta única) → `N.Viaje.Segundos(d, { recta = true })` / `N.Viaje.SegundosFlecha(dist, medido)`.
  - `src/Alfa_Rutas/Rastreador.lua` `Rs.ComoLaFlecha` (× 1,25 / velocidad) y `Rs.Distancia` (`d / vel`, sin muestra) →
    el 4.º valor de `V.UltimaMuestra` / `N.Viaje.SegundosFlecha(dist, medido)`.
- **Ruta para juntar (E, `src/Alfa_Recoleccion/Ruta.lua`):** con NAV6, si la guía avanza estando ya en un nodo (llegaste)
  o tras 2 min sin acercarte, su destino se suelta y la ruta deja de guiar (su `vigilar` lo nota). En la 1.4.x se soltaba
  siempre al cambiar de paso; de la 1.5.0 a la 1.5.4, nunca. Si se quiere que una ruta para juntar pedida por el jugador
  no se suelte nunca con la guía, que llame `N.Viaje.Retener(ruta.objetivo)` al apuntar (no si `ruta.deGuia`).
- `tools/mapa.py` puede decir «MAPA atrasado»: funciones nuevas `V.UltimaMuestra`, `V.FlechaEnsena`, `V.SegundosFlecha`,
  `V.Segundos`, `V.SegundosEntre`, `V.EnCamino`, `V.CaminoDeLaFlecha`, `P.GuiaAvanzo`, `P.SeguirMarcha`, `P.SoltarAMano`.
- `src/Alfa_Nucleo/Idiomas/*.lua` los reescribió `textos.py generar` (traen también lo de los demás equipos).

## Lo que no se pudo (o se dejó a propósito)
- **El rastreador** (F) y las ETAs de archivos ajenos: arriba, con su cambio.
- **«lejos» con un tope mayor o en dos mitades** (la sugerencia del análisis): es la búsqueda de los Senderos (C). La
  flecha solo vuelve a preguntar; con «lejos» y la memoria de C, al acercarte 250-480 yd.
- **«Hacia: X» en Hoy** con un viaje de varios tramos sigue diciendo el destino final, aunque la distancia sea la del
  tramo a pie de ahora (la de la flecha).

## Para revisar en el juego
1. En Ventormenta (o Forjaz), «Llévame» a algo fuera de la ciudad: si la flecha empieza por los caminos generales
   (`/alfa viaje` → «Camino a pie: por los caminos generales…»), camina unas 60 yd o sal del edificio: la flecha debe
   cambiar a las calles (`/alfa viaje` → «por el mapa a pie de Alfa»).
2. Con una guía, usa «Llévame» de Comercio (o un clic en el mapa) hacia algo cercano, llega, y luego cumple el paso de la
   guía: la flecha vuelve sola a la guía.
3. Con una guía, «Llévame» a algo lejos y, mientras vas, cumple un paso: la flecha sigue al «Llévame»; al llegar dice
   «En X: la flecha vuelve a la guía.» y vuelve.
4. Siguiendo a un lobo (La Jauría), avanza la guía: la flecha sigue al lobo.
5. Con el mapa de Alfa abierto y Hoy a la vista, camina: la flecha, la ficha del mapa y Hoy dicen la misma distancia (y
   la ficha el mismo tiempo), cambiando a la vez.
6. Caminando a un muelle con la tarjeta del barco: la ficha del mapa dice el mismo «llegas en» que la tarjeta.

## CHANGELOG
- ES: La flecha ya no se queda en un rodeo: si al empezar no halló paso por las calles (en una ciudad, un edificio o una cueva), lo vuelve a intentar al caminar, al subir o bajar de piso y al entrar o salir, sin gastar de más.
- EN: The arrow no longer gets stuck on a detour: if it couldn't find a way through the streets at first (in a city, a building or a cave), it tries again as you walk, change floors or go in or out, without extra load.
- ES: Cuando la guía avanza, la flecha vuelve a ella: lo que pusiste con «Llévame», «Guíame» o un clic en el mapa se suelta si ya llegaste o ya no vas para allá; si vas en camino, te lleva hasta ahí y luego vuelve a la guía. Seguir a un lobo de la manada no se suelta.
- EN: When the guide moves on, the arrow goes back to it: what you set with "Take me there", "Guide me" or a map click is let go if you already got there or are no longer heading there; if you're on your way, it takes you there and then returns to the guide. Following a pack member is never dropped.
- ES: Hoy, la flecha y la cajita del mapa dicen la misma distancia y el mismo tiempo, por el camino que de verdad vas a caminar, y cambian a la vez.
- EN: Today, the arrow and the map's little box show the same distance and the same time, along the path you'll really walk, and they change together.
- ES: Parada y sin camino calculado, la flecha cuenta el tiempo como el resto de Alfa (lo que de veras se camina), así que dice lo mismo que el mapa y la guía.
- EN: When you're standing still and no path is worked out yet, the arrow counts the time like the rest of Alfa (what you'll really walk), so it matches the map and the guide.
- ES: En Hoy, «¿Cuánto tiempo tienes?» ya no calcula los minutos por misión con el tiempo de una guía de oficio.
- EN: In Today, "How much time do you have?" no longer works out minutes per quest from a profession guide's time.
- ES: `/alfa viaje` dice por dónde te lleva la flecha a pie.
- EN: `/alfa viaje` tells you which way the arrow is walking you.

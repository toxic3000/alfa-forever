# 1.5.5 — Equipo H1 (tercera ronda): los detalles de Rutas y de Hoy

Encargo: cerrar lo pendiente en `src/Alfa_Rutas` (salvo `Oficios*.lua`, del equipo H3) y `src/Alfa_Inicio`, de las notas
de esta versión: `seguir.md` («Para el coordinador»: el 4.º valor de `V.UltimaMuestra` y las ETAs de NAV11),
`planes.md` («Para F2 / el coordinador»: PL18 y PL20), `motor.md` y `analisis-planes.md` (PL16-22).
Build propio: `ALFA_DIST=dist155-h1`. Prueba nueva: `tools/banco/prueba_155_detalles.lua` (7 pasos).

## Lo que se cerró

### 1. El rastreador dice lo que la flecha, también caminando (`Rastreador.lua`)
- `Rs.ComoLaFlecha()` toma el **4.º valor** de `N.Viaje.UltimaMuestra()` (los segundos que pintó la flecha o su tarjeta
  del muelle): un número se usa tal cual; `false` = la flecha no dice tiempo, y el rastreador tampoco lo dice (antes
  sacaba el suyo). Caminando, la flecha cuenta cuánto te acercas (C49): ahora el rastreador dice el mismo «54 s» y no
  «1 min 36 s». Sin lo pintado, `V.SegundosFlecha` (lo que diría la flecha).
- Devuelve además **norte, oeste** (5.º y 6.º): `Rs.Distancia` pone el rumbo hacia donde acaban esas yardas (en un viaje
  con tramos, el fin del tramo a pie: el muelle), no la recta al destino final.
- Sin muestra de la flecha: la cuenta de todo Alfa (`M.SegundosRecta`, la recta × 1,25 a tu paso), no la recta / tu
  paso de ahora (que parado valía 7).
- `-> yardas, segundos | false, norte, oeste | nil`. `instalarMuestra` se deja como respaldo (no hace nada: la de N.Viaje
  existe al cargar; `prueba_155_seguir` lo vigila).

### 2. NAV11: una sola cuenta del tiempo en Rutas (`Base.lua` y sus usuarios)
- `M.LineaRecta(a, b)` = `V.SegundosEntre(a, b)`: la recta × 1,25 (lo que de veras se camina) a tu paso, con
  `V.Segundos`. Tu paso se lee **una vez por cuadro** (`segundosPorYarda`, guardado por `GetTime()`): una lista de cientos
  de puntos no llama cientos de veces al juego y **se ordena igual que antes** (todo se multiplica por el mismo número;
  solo cambian los minutos). Otro continente sigue siendo `M.LEJOS`; una recta del mismo continente nunca llega a
  `M.LEJOS` (tope `M.LEJOS - 1`, ni nadando a 4,7 yd/s), para que nadie la tome por otro continente.
- Nuevas: `M.Yardas(a, b) -> yardas | nil, otroContinente` (con coordenadas del mundo), `M.YardasMapa(a, b)` (y, sin
  coordenadas del mundo, en el mismo mapa por su tamaño con `C_Map.GetMapWorldSize`; si el juego no lo dice, 1 % ≈ 35 yd
  como antes) y `M.SegundosRecta(yardas)`.
- Cambiados: `CercaMisiones.lua` («a unos X» de «Misiones para ti»: `M.SegundosRecta`), `Cerrar.lua` (el resumen
  «unos 55 min» de una recta sin camino medido y su «1 % ≈ 35 yd» → `M.Yardas`/`M.YardasMapa` + `M.SegundosRecta`;
  juntar dos pasos cercanos sin coordenadas del mundo → `M.YardasMapa`), `CerrarTodo.lua` (los puntitos entre paradas sin
  coordenadas del mundo → `M.YardasMapa`), `Grifo.lua` (sin su 7 yd/s y 1,25 propios: `M.LineaRecta` ya trae el rodeo;
  la vuelta propia con `M.SegundosRecta`), `Conseguir.lua` (de un enemigo al siguiente en «Quiero oro: cazar»:
  `V.Segundos(espacio, { estado = "pie" })` — se caza a pie: abrir el plan montado no cambia qué enemigo conviene).
- **Lo que convertía segundos en yardas** (y se habría roto): `Datos.lua` `BD.Altura` y `BD.Distancia`, `DeDonde.lua`
  (`segundos × 7`) → `M.Yardas`. `BD.Distancia` de otro continente sigue «muy lejos» (`BD.MUY_LEJOS` = 25200, lo de antes).
- Efecto para el jugador: los «≈ X min» de «Llévame a…», «Misiones para ti», «Cerrar mis misiones», «Toma el grifo» y
  «Quiero oro» son los de la flecha (a pie, un 25 % más que antes; montado, menos). El umbral «Queda lejos» de Cerrar (600 s)
  y «lo cercano se mide en recta» (240 s) siguen en segundos de verdad.

### 3. PL18: lo ya fundido cuenta como mena (`Conseguir.lua` `Cs.Metas`, `Planes.lua`)
- `Cs.Metas` llena cada meta con `equivale = { [lo que se hace con él] = cuántos vale }` sacado de las recetas del plan
  (reactivos ÷ lo que rinde; en cadena se multiplica: una barra de bronce vale media mena de cobre) y `base = { [item] = n }`
  (lo que ya tenías de eso al armar el plan: bolsas, banco y otros personajes; eso no salió de lo que juntas).
- `Pl.Cuantos(m)` = tus bolsas + lo ya hecho con ellos (`(n − base) × vale`, hacia abajo); `Pl.Estado` lo usa (el texto
  dice «30 de 40, contando lo que ya hiciste con ellos») y la meta se cumple con lo fundido; `Pl.Falta(m)`: lo que de
  verdad falta, y «¿Dónde?» (`Cs.Ir`) arma la ruta de juntar para eso y no para las 40.
- `Pl.NuevaMeta` conserva y limpia `equivale`/`base` (números; nunca el mismo objeto). Un plan viejo (sin `equivale`)
  sigue como antes.

### 4. PL20: un oficio en su tope dice cómo se aprende el rango que sigue (`Asistente.lua`, `Contrato.lua`, `Alfa_Inicio/Ficha.lua`)
- `As.TopeOficio(linea[, rango, tope])` → `{ rango, nombre, tope, nivel, como, donde? }`; `como`: `instructor`, `libro`,
  `mision`, `mazmorra` (quien lo enseña está dentro: dice la zona de la entrada) o `nivel` (te falta nivel: Artesano pide 35).
  Sale de lo que arma la guía del oficio (`OficiosGuia.Ctx`: sus `trenes`) **solo si los datos de Alfa ya están
  cargados** (nunca los carga, nunca en combate; guardado en la sesión por oficio, tope y nivel); si no, la regla clásica:
  Cocina, Primeros auxilios y Pesca suben Experto con un libro y Artesano con una misión. Pesca (356) no tiene guía:
  usa la regla clásica (o los datos, si H3 la agrega a `OficiosDatos`).
- Asistente, «Profesiones»: «Llegaste a tu tope (150): el rango Experto se aprende con un libro.» (antes «toca ir con el
  instructor» para todos). `As.TextoTope(t, oficio)`.
- Ficha, «Lo que sigue»: con un oficio topado, primero «Cocina en su tope (150): el rango Experto se aprende con un libro.»
  con «Guíame» (abre su guía de oficio, `AlfaRuta.GuiaOficio`) o «Ver» (Comercio) si no tiene guía. Antes no decía nada
  justo cuando había que ir a aprender el rango. `AlfaRuta.TopeOficio(linea, oficio, rango, tope) -> texto, t`.

### 5. La Biblioteca dice cuántos pasos y cuánto te toma (`Biblioteca.lua`)
- `B.TiempoDe` y el detalle («N pasos») leían `g.stepCount`, que nadie llena desde la 1.5.0: nunca salían. Ahora
  `B.PasosDe(g)`: lo último que se contó al abrirla (`AlfaGuia.Progreso`), sus pasos armados o, con su paquete ya cargado,
  sus renglones (como los lee el motor: sin líneas vacías, `--` ni `Z`; guardado por versión). **Nunca arma pasos ni carga
  un paquete**: una guía de un paquete aún sin cargar y nunca abierta sigue sin tiempo.
- Ya empezada: «Te quedan ≈ 1 h a tu ritmo» (lo que falta). Una guía de oficio ya armada: lo que te falta de ella
  (`Hora.EstimadoPasos(0, id)` → `OficiosGuia.Estimado`).

### 6. Hoy: el tramo de ahora en un viaje de varios tramos (`Alfa_Inicio/Inicio.lua`)
- `P.TramoAhora(final)` (de `N.Viaje.Tramos`): caminando al muelle, «Hacia: Puerto de Menethil · luego Auberdine»; a
  bordo, «Hacia: Auberdine · luego <tu destino>»; en el último tramo (o un viaje de uno), el destino de siempre. Los
  nombres son los de la flecha (el muelle aprendido o el área del juego, el maestro de vuelo); sin nombre, qué es («el
  muelle», «el maestro de vuelo», «el portal»…). Antes decía el destino final aunque la distancia fuera la del muelle.

## Textos
13 textos nuevos (9 en Rutas, 4 en Inicio, más el inglés de 5 que ya existían en otros módulos: «el muelle», «el maestro de
vuelo», «el portal», «el elevador», «Guíame»), con su inglés en `src/Alfa_Rutas/Textos.lua` y `src/Alfa_Inicio/Textos.lua`
y las 7 traducciones en `textos/<loc>/Alfa_1.5.5-detalles.json` (12 claves; las otras 5 ya estaban traducidas).
`textos.py generar` corrido; `estado`: los míos completos (los 26 que faltan son de la guía de Pesca de H3, en curso).

## Archivos
`src/Alfa_Rutas/Base.lua`, `Rastreador.lua`, `CercaMisiones.lua`, `Cerrar.lua`, `CerrarTodo.lua`, `Grifo.lua`,
`Conseguir.lua` (solo `Cs.Metas`, `Cs.Ir` y la caza), `Planes.lua`, `Datos.lua`, `DeDonde.lua`, `Asistente.lua`,
`Contrato.lua`, `Biblioteca.lua`, `Textos.lua`; `src/Alfa_Inicio/Inicio.lua`, `Ficha.lua`, `Textos.lua`;
`textos/<loc>/Alfa_1.5.5-detalles.json`; `tools/banco/prueba_155_detalles.lua` (nueva); `tools/banco/prueba_149_rutas.lua`
y `prueba_138_mundo.lua` (ajustadas a propósito, abajo). Finales de línea conservados (CRLF donde había). Sin ajustes nuevos.

## Prueba
`tools/banco/prueba_155_detalles.lua`, 7 pasos: (1) caminando hacia la Abadía, la flecha y el rastreador dicen el mismo
tiempo; con la muestra, su tiempo, su `false` y su rumbo (al oeste); sin muestra, la cuenta de N.Viaje; (2) `M.LineaRecta` =
`V.SegundosEntre` a pie y montado, otro continente `M.LEJOS`, `BD.Distancia` en yardas, lo más cerca sigue siendo lo más
cerca, «Toma el grifo» montado con la cuenta de N.Viaje, `M.YardasMapa` por el tamaño del mapa; (3) 40 barras de cobre:
10 menas + 20 barras = 30 de 40, 20 + 20 = hecha, `Pl.Falta` 0, las barras que ya tenías no cuentan, el bronce vale media
mena; (4) Cocina/Pesca libro, Primeros auxilios misión, Minería instructor, Herrería «pide nivel 35», el asistente y la
ficha lo dicen; (5) la Biblioteca: 4 pasos, su tiempo y el de la guía de Cocina; (6) Hoy: «Hacia» caminando al muelle, a
bordo, en el último tramo y sin nombre de muelle; (7) el ratón.
- **Falla con el código de antes**: con el build de esta carpeta antes de mis cambios (lo de los otros equipos ya puesto):
  22 errores en los pasos 1 a 6. `python -I tools/falla_antes.py prueba_155_detalles.lua`: **sí falla con HEAD** (22 líneas,
  pasos 1 a 6).
- Con lo de ahora (`ALFA_DIST=dist155-h1`): 7 pasos, 0 errores.

## Escenas viejas (dist155-h1)
95 escenas, todas en 0 errores (después del último cambio): prueba_155_detalles, _seguir, _motor, _planes, _misiones,
_mapa_vivo, _pesca; prueba_149_eta, 137c_mundo, 142_ficha, letras; las de Rutas (127, 128, 129, 130, 131, 132, 133, 137,
142, 143, 147, 148, 149_rutas, 150_o3c_rutas, 150_rutas_datos, 150_rutas_sanas, prueba_rutas); y las que usan Hoy, la
ficha, el asistente, los planes, Conseguir, el grifo o la Biblioteca: 122, 124, 126, 129_inicio, 129_optim, 130_curacion,
132_ajustes, 132_hoy, 133_entrada, 133_hoy, 134_guias, 137_hoy, 137_mundo, 137_nivel, 137_revision, 137b_notificaciones,
137c_bugs, 138_mundo, 138_pantallas, 138_revision, 139_calidad, 139_interfaz, 139_misiones, 139_misiones2, 139_modulos,
139_oficios, 139_revision, 140_bugs, 140_dia, 140_interfaz, 140_misiones, 140_oficios, 140_pantallas, 140_social,
140_velocidad, 140_ventana, 141_materiales, 141_misiones, 142_economia, 142_objetos, 142_portada, 143_oro, 143_uxb,
145_opt, 145_oro, 146_nivel, 148_d_mazmorras, 148_g, 149_viaje, 150_carga_entrada, 150_comandos_motor,
150_datos_mazmorras, 150_jugador, 150_motor_guias, 150_o3b_way, 150_o3c_oficios, 150_paridad146, 150_planes, 150_social,
150_titulos_fiel, 150_ux_ficha, 151_bugs_visual, 151_mapa, 151_misiones, 151_oficios, humedales, nucleo.
`prueba_botones` con `BANCO_PAGINAS=inicio,rutas,questing`: 308 botones, 0 con error (38 «sin efecto», para revisar a mano
como siempre).
- **Ajustadas a propósito** (solo el número esperado, comentado en cada una):
  - `prueba_149_rutas` («NAV: tu lugar y la línea recta son propios»): esperaba la recta / 7; ahora
    `V.Segundos(yd, { recta = true })`.
  - `prueba_138_mundo` («Toma el grifo: la ruta del motor ya vuela»): su puente le daba a `Rutas.LineaRecta` los 343 s de
    `A.DirectTravelCost` (la recta / 7) y el grifo le sumaba el 1,25; ahora `LineaRecta` ya trae el 1,25 y el puente le da
    los 428 s. El ahorro esperado (428 − 200) no cambió.
- **`prueba_145_opt`** (basura de la línea de la flecha del rastreador, tope 8 KB/min) llegó a 9,0 KB: con la cuenta de todo
  Alfa el tiempo sale más a menudo (a 340 yd ya pasa del minuto) y cada segundo se armaba el texto «distancia · tiempo»
  aunque se escribieran por separado. Ahora ese texto junto solo se arma si no caben en su columna (`escribirFlecha`):
  5,7 KB (antes de mis cambios, 6,0).

## Guardianes
`revisar.py` sin errores (701 archivos), `sin_polestar.py` 0, `trampas.py` 0 nuevas, `globales.py` 0, `latidos.py` 0,
`fabrica.py` 907 rutas, 0 cambiadas (las 2 nuevas no son mías), `textos.py estado`: lo mío completo, `aldia` corrido con
`generar`. `legal.py`: 1 aviso que no es mío (`src/Alfa_Datos_Objetos/Fuentes.lua` cambió: H2 debe correr
`legal.py --huellas`). `mapa.py --revisar`: «MAPA atrasado» (funciones nuevas de todos; correr `python -I tools/mapa.py` al juntar).

## Para el coordinador
- **Funciones nuevas** (para `docs/MAPA.md`): `M.Yardas`, `M.YardasMapa`, `M.SegundosRecta`, `Pl.Cuantos`, `Pl.Falta`,
  `Cs.Equivalencias`, `As.TopeOficio`, `As.TextoTope`, `As.Opciones`, `AlfaRuta.TopeOficio`, `B.PasosDe`, `P.TramoAhora`,
  `P.InsigniasPaso`.
- **NAV11 que queda fuera de mi lista** (sin tocar): `MotorPasos.lua:945` (`A_PIE = 7` para elegir de dónde juntar: la recta
  a pie + la espera de que caiga; los 4 mejores se reordenan con `N.Viaje.Estimar`). Cambiarlo a `M.SegundosRecta` mueve el
  balance caminar/esperar que F2 afinó con `prueba_155_motor`; lo dejo para F2. Los de otras carpetas (Recolección,
  Enciclopedia, Mazmorras, Comercio, `Trayecto.lua`) siguen en la lista de `seguir.md`.
- **Pesca en `OficiosDatos` (H3)**: si la guía de Pesca entra en `D.OFICIOS[356]`, `As.TopeOficio` ya usará sus `trenes` y la
  ficha ofrecerá «Guíame» para Pesca sin cambiar nada aquí.
- Dos escenas viejas ajustadas a propósito (`prueba_149_rutas`, `prueba_138_mundo`): ver «Escenas viejas».
- El rastreador: la línea «distancia · tiempo» en un solo texto se arma ahora en `escribirFlecha` (solo si no caben en su
  columna); `textoFlecha` devuelve la distancia como primer valor también cuando hay tiempo.

## Lo que no se pudo (o se dejó a propósito)
- **El tiempo de una guía sin abrir de un paquete sin cargar** (la Biblioteca): contar sus pasos pediría cargar el paquete
  (`Alfa_Guias_<Facción>_<tramo>`) o que `tools/guias.py` escriba el número de pasos en el catálogo (`Alfa_Guias/Catalogo.lua`,
  no son de mi área). Propuesta: un 11.º campo en cada fila del catálogo con sus pasos, y `G.Catalogo` lo guarda en la ficha
  (`f.pasos`); `B.PasosDe` ya lo tomaría si `G.Info` lo pasa como `stepCount`.
- **PL18 con otro personaje**: `base` es de quien armó el plan (como ya lo era `cantidad`). Si sigue el plan otro personaje,
  lo que ese tenga de barras desde el principio cuenta como fundido.
- **PL18 con barras en el banco**: lo que traes del banco antes del paso «Sacar de lo guardado» no cuenta como mena hasta
  pasar lo que el plan ya contaba (cuenta de menos, nunca de más: a lo más juntas unas de más, como antes).

## Para revisar en el juego
1. Con una guía y la flecha a algo a unos 500 yd, camina: el rastreador dice el mismo tiempo que la flecha (y cambia con
   ella); parado, igual. Cerca (menos de 40 yd), la flecha no dice tiempo y el rastreador tampoco.
2. «Llévame a…» (lista de lugares) y «Misiones para ti»: el «≈ X min» de la fila es el que dice la flecha al elegirlo.
3. «Un plan para conseguir 20 barras de cobre»: junta 10 menas, fúndelas y sigue juntando: la meta de juntar dice
   «10 de 20, contando lo que ya hiciste con ellos» y no vuelve a pedir las 20.
4. Cocina (o Primeros auxilios) en 150/150: el Asistente («¿Qué quieres hacer?» → Profesiones) y tu ficha («Lo que sigue»)
   dicen que el rango Experto se aprende con un libro; en 225/225, que Artesano es con una misión.
5. La Biblioteca: el detalle de tu guía de ahora dice «N pasos» y «Te quedan ≈ X a tu ritmo».
6. Un «Llévame» que tome el barco (Menethil → Auberdine): en Hoy, «Hacia: <el muelle> · luego Auberdine» mientras caminas
   al muelle, y el destino al bajar del barco.

## CHANGELOG
- ES: El rastreador dice el mismo tiempo y el mismo rumbo que la flecha, también mientras caminas y cuando vas al muelle.
- EN: The tracker shows the same time and direction as the arrow, also while you walk and when you're heading to the dock.
- ES: Los «≈ X min» de «Llévame a…», «Misiones para ti», «Cerrar mis misiones» y «Toma el grifo» son los de la flecha (lo que de veras se camina, a tu paso).
- EN: The "≈ X min" in "Take me to…", "Quests for you", "Close my quests" and "Take the gryphon" match the arrow (what you'll really walk, at your pace).
- ES: En «Un plan para conseguir…», lo que ya fundiste o hiciste cuenta: si fundes a medias, ya no te pide juntar todo otra vez.
- EN: In "A plan to get…", what you already smelted or made counts: if you smelt halfway, it no longer asks you to gather everything again.
- ES: Con un oficio en su tope, el Asistente y tu ficha dicen cómo aprender el rango que sigue: con el instructor, con un libro (Cocina, Primeros auxilios, Pesca) o con una misión.
- EN: With a profession at its cap, the Assistant and your character sheet tell you how to learn the next rank: from a trainer, from a book (Cooking, First Aid, Fishing) or through a quest.
- ES: La Biblioteca vuelve a decir cuántos pasos tiene cada guía y cuánto te toma (o cuánto te queda) a tu ritmo.
- EN: The Library shows again how many steps each guide has and how long it takes you (or how much is left) at your pace.
- ES: En Hoy, un viaje en barco o en grifo dice el tramo de ahora: «Hacia: el muelle de Menethil · luego Auberdine».
- EN: On Today, a trip by boat or gryphon shows the current leg: "To: Menethil's dock · then Auberdine".

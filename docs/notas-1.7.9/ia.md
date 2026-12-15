# 1.7.9, equipo «ia» (ronda 1): mejoras 71-76, 78 y 80

Pruebas nuevas: `tools/banco/prueba_179_ia_jefes.lua`, `prueba_179_ia_caidas.lua`, `prueba_179_ia_ruta.lua`,
`prueba_179_ia_historias.lua` y `prueba_179_ia_grupo.lua`. Las cinco pasan con el código de ahora y
`tools/falla_antes.py` dice que las cinco **sí fallan con HEAD** (46e74128).

Textos nuevos: inglés en `docs/notas-1.7.9/en-ia.json`, traducciones en `textos/<loc>/Alfa_1.7.9-ia.json`.

## 71. Lya y la tarjeta del jefe dicen el mismo papel

- **Qué cambió:** `src/Alfa_Mazmorras/EnVivo.lua` publica `AlfaMazmorras.Papel()` (el mismo `Ev.Papel` de la
  tarjeta: buscador, tu ajuste `mazmorras.enVivoRol`, tu clase y tu forma). `src/Alfa_Lya/Jefes.lua`
  (`Je.Papel`) se lo pregunta primero; lo de Lya (buscador o clase) queda de respaldo si Mazmorras no cargó.
- **Medido:** 4 casos (guerrero en defensiva, guerrero en batalla, druida oso, sacerdote): antes 2 de 4 con
  papeles distintos (el guerrero en defensiva y el oso salían «daño» para Lya), ahora 0 de 4.
- **En el juego:** en grupo, en postura defensiva, Lya ya no te dice consejos de daño.

## 72. Si vas solo a la mazmorra, consejos para uno

- **Qué cambió:** papel nuevo «solo» cuando no estás en grupo, sin contar los primeros 10 s tras entrar (la
  lista del grupo llega después de la pantalla de carga): `Je.Solo` en Lya y `Aj.Solo` en
  `src/Alfa_Mazmorras/AntesDelJefe.lua`. Con «solo», `Aj.ConsejoJefe` y `Aj.Consejo` eligen entre los consejos
  de todos y de tanque solo los que no hablan de tanque, grupo, sanador, cura, todos, los demás ni compañeros
  (`Aj.ParaUno`, lista `Aj.GRUPALES`). Si no hay ninguno, Lya usa tres consejos suyos para uno (y uno para el
  jefe final). Sin avisos nuevos.
- **Medido:** tres jefes seguidos yendo solo: 0 de 3 consejos nombran tanque o grupo (antes salía «Deja que el
  tanque lo tome…» para un guerrero en batalla).
- **Ojo:** la tarjeta del jefe (EnVivo) sigue diciendo tu papel de clase («Tanqueas» / «Haces daño»): solo Lya
  y el consejo de Antes del jefe cambian con «solo». La brújula no cambia.
- **En el juego:** entra solo a una mazmorra y mira el «Ahora sigue X» de Lya: nada de tanque ni de grupo.

## 73. Cuando un jefe te gana yendo solo: su nivel y el tuyo

- **Qué cambió:** `src/Alfa_Mazmorras/Intentos.lua`. Yendo solo (`Iv.Solo`, el de Antes del jefe), el aviso
  dice «Caíste ante X» y «Respira, espera a tener maná y vuelve» (singular). Desde la segunda caída ante el
  mismo jefe en la vuelta (`Iv.CAIDAS_NIVEL = 2`) agrega una línea con `Iv.LineaNivel`: «Es nivel 42 de élite
  y eres 37: vuelve en 3-4 niveles» (3 o más niveles arriba de ti), o «yendo solo, mejor con un amigo» (élite
  de tu nivel o hasta 2 arriba). El nivel es el del jefe en los datos de la mazmorra (`jefe.nivel`); si es
  élite se mira en `AlfaDatos.Info` **solo si ya está cargado** (nunca se carga aquí). Sin nivel, solo el
  singular. En grupo, igual que antes.
- **Probado:** prueba_179_ia_caidas (primera caída en singular, segunda con el nivel, sin nivel, en grupo).
- **En el juego:** cae dos veces ante un jefe yendo solo: el segundo aviso dice su nivel y el tuyo. El KPI (la
  tercera caída seguida ante el mismo jefe) se puede contar con el historial de `Iv.Historial`.

## 74. Tras varias caídas, «¿Qué me tumbó?» en vez de pedir a la manada

- **Qué cambió:** `src/Alfa_Lya/Momentos.lua` (`Mo.Consolar`, nuevo `Mo.HayManada`): «Pedir ayuda a la
  manada» solo sale si `AlfaManada.HayQuienCerca()` (la misma regla que la tarjeta de élite, 1.7.7 mejora 13).
  Si no, «¿Qué me tumbó?» (abre tu última caída con `AlfaCombate.VerCaida(true)`), solo si hay una caída
  guardada: `AlfaCombate.HayCaida()` nuevo en `src/Alfa_Combate/Caida.lua`. Si un lobo te oye, vuelve la manada.
- **Medido:** sin nadie en la Red, botones que llevan a nada: 1 de 2 -> 0 de 2.
- **En el juego:** tras 3 caídas en 10 min, Lya se sienta a tu lado con «Llévame a reparar» y «¿Qué me tumbó?».

## 75. «Tu ruta» calcula con tu ritmo, no con 25 s fijos

- **Qué cambió:** `src/Alfa_Rutas/Cerrar.lua`: el trabajo de cada parada (60 s por misión + 25 s por cosa que
  pide, tope 600) se multiplica por `Cr.Ritmo()` = `Hora.Factor()` (lo que tardas de verdad ÷ lo planeado,
  ya acotado a 0,5-3, y 1 con menos de 5 medidas; ya aparta AFK y vuelos). El camino no cambia (ya va a tu
  paso). Se lee una vez por segundo. `src/Alfa_Rutas/Rinde.lua`: `R.DeCaza` usa el mismo factor (los dos lados
  con el mismo reloj). `Cr.Trabajo` y `Cr.OlvidarRitmo` para el banco. Hora.lua no se tocó (ya tenía todo).
- **Probado:** prueba_179_ia_ruta (3 medidas: 160 s como siempre; el doble de lento: 320 s y cazar rinde la
  mitad por hora; muy rápido: 80 s; muy lento: 480 s). prueba_172_rinde sigue igual.
- **2.º orden:** con un ritmo lento, más misiones pueden salir «dan poco» (y al revés); es lo que se quería.
- **KPI:** el error entre minutos prometidos y reales se empieza a medir en el juego (meta 20 % o menos).

## 76. Las historias de Lya ocupan menos

- **Qué cambió:** `src/Alfa_Lya/Historias.lua`. Con `lya.historias = "nunca"` no se guardan los textos de las
  misiones (d, o, p, r): solo título, zona y quién te la dio o la recibe; tampoco se mueve la misión elegida
  del registro para leerla. El tope baja de 150 000 a 60 000 letras. La mudanza 1 de los datos de Lya
  (`N.MigracionDatos("lya", 1, H.Mudanza1)`) recorta lo de antes una vez (se van las más viejas; con «nunca»,
  todos los textos), con una copia antes en `AlfaRespaldosDB.limpieza.nucleo["lya.historias"]` (se borra sola
  a los 14 días con la limpieza).
- **Medido:** 300 historias como las de Toxic: 159 492 -> 59 584 letras (quedan 112, las más recientes).
- **En el juego:** mira el tamaño de `AlfaNucleoDB` (lya.historias) con `tools/leer_juego.py` tras entrar una
  vez: debe bajar a ~80 KB o menos. La ventana Historias muestra menos misiones viejas.

## 77. Al nivel 40, Lya ofrece el plan de la montura

- **Qué cambió:** `src/Alfa_Lya/Sugerencias.lua` y `src/Alfa_Rutas/Planes.lua`. En el 40, el globo de Lya de
  «Camino a tu montura» trae «Prepáralo» y **«Seguir el plan de la montura»** (en lugar de «Ahora no», que
  sigue en Hoy, «Para ti ahora»). Un clic pone en marcha la plantilla «Mi primera montura» de Planes (el oro, el
  nivel, la flecha a tu entrenador de equitación) con su aviso «Plan en marcha». Si en el 40 ya tienes esos
  ajustes así (no hay nada que preparar), sale un globo corto con solo el plan y «Ahora no».
  No se ofrece si ya sabes montar (la plantilla no sale), si ya sigues ese plan, ni en otros niveles.
  Seguirlo no cambia ajustes (eso sigue siendo «Prepáralo»). Si ya tenías un plan de la montura igual y sin
  terminar, sigue ese (no arma otro); si era distinto, se renueva como en Planes (con «Deshacer»).
  Nuevo en Planes: `Pl.Plantilla(clave)` (una plantilla sola, sin armar las demás), `Pl.SiguesPlantilla(clave)`,
  `Pl.SeguirPlantilla(clave)`, y en `AlfaPlanes`: `Plantilla/SiguesPlantilla/SeguirPlantilla`. En Lya:
  `Su.PlanMontura(nivel)` y `Su.OfrecerPlan(nivel)`.
- **Probado:** `prueba_179_ia_montura.lua` (5 casos: botón y clic, ya lo sigues, sin ajustes, ya sabes montar,
  nivel 20), 0 errores; falla con HEAD. De antes, 0 errores: prueba_143_lya, prueba_159b_planes,
  prueba_170_plan, prueba_1511_planes, prueba_179_optimizacion_planes.
- **Se ve distinto:** el globo de Lya del nivel 40 cambia su segundo botón. **En el juego:** al llegar a 40 sin
  equitación, toca «Seguir el plan de la montura» en el globo: debe salir «Plan en marcha: Mi primera montura»
  y el plan en el recuadro.

## 78. Misión de élite o de grupo: según tu nivel

- **Qué cambió:** `src/Alfa_Rutas/Grupo.lua` (`Gr.NivelElite`: el nivel de la misión del juego si la llevas
  o de los datos, y el tuyo). 5 o más niveles arriba: la tarjeta no sale. De 2 a 4 arriba: «Es de nivel 30 y
  tú eres 33: a tu nivel se puede solo, con cuidado». Si no, la de siempre con los dos niveles al principio.
  Sin niveles conocidos, la de hoy.
- **Se ve distinto:** el texto de la tarjeta del recuadro lleva los niveles; con niveles de sobra no sale.
- **Probado:** prueba_179_ia_grupo (4 casos). prueba_129_rutas y prueba_131/142_rutas siguen igual.

## 80. La manada descansa cuando nadie más usa Alfa

- **Qué cambió:** `src/Alfa_Manada/Red.lua`: `R.Callada()` (10 min sin oír a ningún lobo, el mismo
  `SOLO_TRAS` de la 1.4.8) y, al oír a alguien tras el silencio, `M.Despertar()`. `src/Alfa_Manada/Util.lua`:
  en el reloj único de la manada (`M.Cada`), con la manada callada solo corren las tareas propias
  (`M.PROPIAS`: recordar tu cita, rezagados de tu grupo, a quien vigilas, salir del grupo tras tu guarida; o
  `M.Cada(clave, seg, fn, { propia = true })`). Las demás duermen sin perder su vuelta y corren en el
  segundo siguiente al primer mensaje. `M.Tareas()` dice `propia` y `dormida`; `M.Dormidas()` cuántas.
- **Medido:** sin lobos, de 17 tareas siguen 3 (citaRecordar, vigilarCalma, rezagados) y duermen 14.
- **Al entrar** cuenta como recién oído (como antes): los primeros 10 min corre todo.
- **En el juego:** nada se ve distinto; en `/alfa rendimiento` debe haber menos trabajo de la manada jugando
  sin nadie con Alfa.

## Pruebas corridas (todas con `ALFA_DIST=dist-179-ia`)

Nuevas: las cinco `prueba_179_ia_*.lua`, 0 errores; falla_antes: las cinco fallan con HEAD.
De antes, 0 errores: prueba_143_lya, prueba_142_combate, prueba_156_forever, prueba_172_rinde,
prueba_148_d_mazmorras, prueba_129_rutas, prueba_139_misiones, prueba_132_manada, prueba_127_lya,
prueba_157_jauria, prueba_129_optim, prueba_127/128/129/130/131/133/143_manada, prueba_140/142/150_social,
prueba_147_mazmorras_combate, prueba_157_mazmorras, prueba_150_datos_mazmorras, prueba_128/129/130_lya,
prueba_131_rutas, prueba_142_rutas. Guardianes: revisar.py sin errores, trampas.py 0, mensajes.py 0 nuevos,
ajustes_vivos.py 0 nuevos.

**Nota para integrar:** el `src/Alfa_Rutas/Rastreador.lua` del árbol (de otro equipo, a medio hacer) no
cargaba en el banco («main function has more than 200 local variables», línea 4592). Para probar, en mi
`dist-179-ia` lo cambié por el de HEAD después de armar; el código fuente no lo toqué.

## 79. «Ponte esto»: saber por qué no salió ni una vez (ronda 5)

**Qué pasaba:** en unas 6 h de juego (mucho en mazmorras) `leer_juego.py` decía «Mejoras de equipo: nada medido».
Solo se anotaba la oferta que salía; si no salía ninguna, no se sabía si no hubo piezas mejores o si algo las calló.

**Qué cambió (solo medir, nada se frena ni se ofrece distinto):**
- `src/Alfa_Builds/Puntaje.lua`: `N.Equipo.Decidir(id, que)` anota la decisión de cada pieza nueva en
  `N.DatosPersonaje("builds").decisionEquipo = { l = últimos 30 {t, id, q}, n = cuentas por motivo, apagada = desde cuándo }`.
  Motivos: `ofrecida`, `cola` (detrás de otra oferta), `pelea`, `calma` (el aviso esperó o se calló), `peor`, `poco`
  (menos de `gear.minUpgrade`), `igual`, `nivel`, `nopuedes`, `sindatos`, `aparte` («Esta no», guía, basura), `dosmanos`,
  `apagado`. Una pieza = una decisión por sesión; la de después corrige a la de antes (cola/pelea/calma → ofrecida) sin
  contar dos veces, y «ofrecida» ya no se cambia. `N.Equipo.PorQueNo(enlace)` da el motivo (nil = es mejora).
  `N.Equipo.AnotarApagada()` (al entrar y al cambiar `qol.wearOffer`/`gear.enabled`): con la oferta apagada las piezas ni
  se miran, así que se anota desde cuándo. Registro aparte del de las ofertas (1.7.7), para no empujarlo fuera del tope.
- `src/Alfa_Comodidades/Mejoras.lua` (`Mj.Revisar`, el vigía de siempre) y `src/Alfa_Bolsas/Mejora.lua` (`mirarBolsas`,
  el respaldo sin Comodidades): cada pieza nueva que se puede poner pasa por `Decidir` (a la cola o el motivo).
- `src/Alfa_Bolsas/Mejora.lua` (`mostrar`): en pelea anota `pelea`; tras `K.Aviso`, `ofrecida` si salió o `calma` si
  esperó/se calló, y con `alMostrar` pasa a `ofrecida` cuando sale después (al terminar la calma o la pelea).
- `tools/leer_juego.py` (`parte_decision`, dentro de «Mejoras de equipo»): «Piezas nuevas que llegaron: N, cada una con su
  decisión: …», «Ninguna se ofreció; lo que más pasó: …», la última pieza y si la oferta está apagada.

**Cómo se probó:** `tools/banco/prueba_179_ia_decision.lua` (peor, nivel, ofrecida sin contar doble, calma→ofrecida,
pelea→ofrecida, motivos de `PorQueNo` con `poco` e `igual`, apagada y tope de 30): 7 pasos, 0 errores; `falla_antes.py`:
**sí falla con HEAD**. Siguen bien `prueba_177_equipo_medir`, `prueba_177_talentos_ponte`, `prueba_177_equipo_al_subir`,
`prueba_177_equipo_placas`, `prueba_157_bolsas` y `prueba_150_comodidades`. `tools/prueba_leer_juego.py`: 0 fallas en 95
casos (dos nuevos: lo que dice y que aguanta otra forma). `trampas.py` 0; `revisar.py` sin errores.

**En el juego no se ve nada distinto.** Lo que debe mirar Toxic: tras jugar un rato (y `/reload` o salir), correr
`python -I -X utf8 tools/leer_juego.py` y ver la línea «Piezas nuevas que llegaron». Si sale mucho `sindatos`, ahí está la
causa: una pieza que llega sin que el juego conozca aún sus datos no se vuelve a mirar cuando llegan (eso sería la
siguiente mejora, ya con la medida en la mano).

## Revisión de la 80 y la 74 (lo que encontró el revisor)

Los tres hallazgos eran ciertos; los tres, arreglados con su prueba.

- **80, tus metas y tus hazañas dormían.** `manada.logros` es la única tarea que revisa las metas de la semana de peces y de mazmorras (`Lo.RevisarMetas`), y `manada.hazanas` cuenta tus compañeros y tu mentor: las dos son solo tuyas, pero no estaban en `M.PROPIAS` (`src/Alfa_Manada/Util.lua`). Yendo solo, «Pescador de la semana» o «Explorador de las profundidades» no salían mientras nadie hablara por la Red. Ahora están en `M.PROPIAS`.
- **80, el lobo que dejó de hablar no se olvidaba.** `manada.limpieza` (`G.Limpiar`) olvida a un lobo a los 900 s sin oírlo (`OLVIDA`, Gente.lua), pero la manada se calla a los 600 s: dormida, la limpieza no llegaba nunca y el lobo se quedaba en la lista y en `cuantos`. También va en `M.PROPIAS` (con la lista vacía no cuesta nada).
- **74, «¿Qué me tumbó?» con la caída de ayer.** `AlfaCombate.HayCaida()` solo miraba si había una caída guardada. Ahora `HayCaida(segundos)` = `Ca.Reciente` (`src/Alfa_Combate/Caida.lua`): solo si la última caída fue en los últimos 10 min (`Ca.RECIENTE = 600`, la ventana del consuelo de Lya). Una caída sin hora guardada no cuenta. Si las tres caídas de ahora fueron por altura o ahogado, Lya ya no ofrece el botón.

Prueba: `prueba_179_ia_grupo` revisa que las tres tareas no duerman con la manada callada, que `Lo.RevisarMetas` corra en silencio y que un lobo oído hace 950 s salga de la lista; ahora siguen 6 tareas (antes 3) y duermen 11. `prueba_179_ia_caidas` tiene un paso con la caída de ayer y otro con una caída sin hora. Con solo estos tres arreglos deshechos en una copia del build: 5 errores en `ia_grupo` y 2 en `ia_caidas`; con ellos, 0. También pasan `prueba_131_manada`, `prueba_132_manada`, `prueba_140_social`, `prueba_142_combate` y `prueba_143_combate`.

En el juego: nada cambia en pantalla. Si Toxic va solo y pesca 50 peces en la semana, la meta sale en el minuto siguiente aunque no haya nadie con Alfa.

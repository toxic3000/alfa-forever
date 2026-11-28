# 1.4.3 — área lya (Lya y Hoy)

Prueba: `tools/banco/prueba_143_lya.lua` (17 pasos, 0 errores). Escenas viejas que siguen bien: `prueba_142_portada`, `prueba_142_ficha`, `prueba_140_dia`, `prueba_140_diario`, `prueba_127/128/129/130_lya`, `prueba_129_inicio`, `prueba_132/133/137_hoy`. `revisar.py` sin errores, `humo.py` 0 errores, `globales.py` 0. Textos: `textos/<loc>/Alfa_1.4.3-lya.json` (199 claves × 7 idiomas, huecos revisados).

## (a) Mejoras y arreglos

| N.º | Qué | Archivos |
|---|---|---|
| 71 | Un dato, una plática o un comentario del momento (clases `charla`, `dato`, `momento`; frases `animo`, `carino`, `ambiente`) no se repite en 7 días. Lo pedido con clic, sí. Charla tampoco elige lo dicho esta semana. | `Alfa_Lya/Memoria.lua`, `Cerebro.lua` (`Ce.Decir` → `"semana"`), `Charla.lua` (`elegir(..., semana)`) |
| 76 | Ánimo visible: contenta (subir, reto, logro, salchicha; 30 min), preocupada (2 caídas en 15 min), cansada (23-5 h o 3 h de sesión), tranquila. Se ve en sus poses entre globos, en su cuadro al pasar el ratón y en la insignia de su página. `lya.animo`. | `Animo.lua`, `Lya.lua` (`UI.Pose`, OnEnter), `Pagina.lua`, `Retos.lua`, `Momentos.lua` |
| 79 | Descanso: «traes descanso» (≥ 50 %), «se te acabó» (tras 45 min, con «Llévame a la posada» = `AlfaCerca.Ir("innkeeper")` y su nombre si ya se sabe), «ya está lleno» en la posada. Una vez cada uno. `/alfa lya descanso`. En Hoy, clic en «Descansado» lleva a la posada. `lya.descanso`. | `Descanso.lua`, `Inicio.lua` |
| 77 | Logros de Alfa (24, sin logros del juego): misiones, días de caza, niveles, mazmorras, guías, raros, oro, salchichas, retos, historias, peces, páginas. Lo que ya tenías queda ganado sin festejo; uno nuevo lo festeja Lya (importante). Sección en su página y ventana `/alfa logros`. `lya.logros`. | `Logros.lua`, `Pagina.lua` |
| 22 | Lo esencial en un minuto: con nivel 1-2 y tras presentarse, Lya ofrece 4 globos (flecha, Hoy, ella, mapa M). `/alfa lya esencial`; en Hoy hasta nivel 3. No toca `Alfa_Bienvenida/Recorrido.lua`. | `Esencial.lua`, `Inicio/ParaTi.lua` |
| 27 | Al llegar a 10, 20, 40 y 60, tras el aullido, Lya ofrece prender ajustes de ese nivel (solo los que existen y no tienes así) con «Prepáralo» / «Ahora no» y luego «Como estaba». Lo no contestado sale en Hoy. | `Sugerencias.lua`, `Cerebro.lua` |
| 21 | «Lo nuevo para ti»: puntos con etiquetas (`clases`, `oficios`, `sanador`, `nivelMin/Max`, `modulo`, `peso`), ordenados y filtrados por tu personaje. Hoy muestra 2 los primeros 7 días de la versión. **Para Núcleo:** la bienvenida puede pasar los suyos: `AlfaLya.LoNuevoParaTi(puntos, n)`. | `LoNuevo.lua`, `ParaTi.lua` |
| 72 | Lya comenta tu ficha al abrirla: montura cerca/lista, equipo gastado, oficio por topar rango o al máximo, descanso lleno o un cumplido. Una vez por tema al día. | `TuFicha.lua`, `Inicio/Ficha.lua` |
| 74 | Tu montura en Hoy (desde 30; la épica desde 55): niveles y oro que faltan, barra de oro, costo aproximado (~100 / ~1000 de oro). Paladín y brujo: montura de clase, sin oro. Con equitación 75/150 ya no sale. También en «Lo que sigue» de la ficha. `inicio.montura`. `AlfaInicio.Montura()`. | `Inicio/Montura.lua`, `ParaTi.lua`, `Ficha.lua` |
| 73 | «Tu plan de 30 minutos» en «Para ti ahora»: los 3 primeros pasos de `Tiempo.Armar(30)` y «Empezar». No sale con un plan en marcha. | `ParaTi.lua` |
| 60 | «Oro por hora» en Hoy en números: `AlfaComercio.OroPorHora()` (número o `{porHora, caza, recoleccion, pesca, segundos}`) y si no, `AlfaBolsas.Sesion()`. Sale tras 10 min con algo ganado. | `Inicio.lua` (`P.OroPorHora`, `AlfaInicio.OroPorHora`) |
| 75 | Un consejo por jefe en mazmorra de grupo, fuera de combate (al entrar y tras cada jefe): «Ahora sigue X (2 de 5). …». Jefe de `AlfaMazmorras.Dentro()`; consejo de `AlfaMazmorras.ConsejoJefe(key, n, papel)` si existe (no existe hoy: **para Combate/Mazmorras**), si no, uno de Lya por papel. `lya.jefes`. | `Jefes.lua` |
| 78 | Tu historia para Discord: «Copiar para Discord» en «Tu historia» y `/alfa lya historia copiar`; sin nombre/reino (`N.SinPrivado`), sin colores ni enlaces, sin dinero. | `Compartir.lua`, `VentanaTemporada.lua` (`Vt.CuadroCopiar`), `Pagina.lua` |
| 80 | «Cuánto habla Lya»: Platica mucho / Platica poco / Solo lo importante, con la línea que dice qué hace el nivel elegido. | `Pagina.lua` |
| — | «Para ti ahora», parte nueva de Hoy (también en «Acomodar Hoy»). | `Inicio.lua`, `Acomodo.lua`, `ParaTi.lua` |
| bug | El globo de Lya se aparta de buzón, subasta, comerciante, banco, comercio y banco de hermandad (pedido del agente de Comercio). | `Lya.lua` (`UI.Acomodar`, `UI.TapaJuego`) |
| bug | `local _, x = UnitClass and UnitClass("player")` solo da el nombre: en `Comida.lua`, sin `UnitPowerMax`, nadie «necesitaba agua». La prueba falla con el código viejo. | `Inicio/Comida.lua` |

### Líneas para el CHANGELOG

- 71 — Lya ya no te repite un dato en la misma semana. / Lya no longer repeats a fact in the same week.
- 76 — Lya tiene días: se le nota contenta cuando subes, cansada de noche y preocupada si caes seguido. / Lya has her days: you can tell she's happy when you level up, tired at night and worried if you keep falling.
- 79 — Lya te avisa de tu descanso y, cuando se acaba, te lleva a la posada más cercana. / Lya tells you about your rest and, when it runs out, takes you to the closest inn.
- 77 — Tus logros de Alfa: lo que vas juntando con Lya, con su propia página (/alfa logros). / Your Alfa achievements: what you collect with Lya, with their own page (/alfa logros).
- 22 — ¿Recién empiezas? Lya te enseña lo esencial en un minuto. / Just starting? Lya shows you the essentials in a minute.
- 27 — Al llegar a 10, 20, 40 y 60, Lya te prepara Alfa para lo que viene, con un clic (y lo deja como estaba si no te gusta). / At 10, 20, 40 and 60, Lya gets Alfa ready for what's coming with one click (and puts it back if you don't like it).
- 21 — Lo nuevo para ti: Hoy te enseña lo de la versión que te sirve por tu clase, tus oficios y tu nivel. / New for you: Today shows what's new in this version for your class, professions and level.
- 72 — Lya comenta tu ficha: «¡ya casi tienes tu montura!». / Lya comments on your card: "your mount is almost yours!".
- 74 — Tu montura en Hoy: cuánto te falta de nivel y de oro, y cuánto cuesta. / Your mount in Today: how many levels and how much gold you still need, and what it costs.
- 73 — «Tu plan de 30 minutos» en Hoy, a un clic. / "Your 30-minute plan" in Today, one click away.
- 60 — Tu oro por hora de la sesión, en Hoy. / Your gold per hour this session, in Today.
- 75 — En las mazmorras, Lya te da un consejo para el siguiente jefe, nunca en combate. / In dungeons, Lya gives you a tip for the next boss, never in combat.
- 78 — Copia tu historia para presumirla en Discord, sin tu nombre ni tu reino. / Copy your story to show it off on Discord, without your name or realm.
- 80 — Eliges cuánto habla Lya con tres niveles claros. / Choose how much Lya talks with three clear levels.
- bug — El globo de Lya ya no tapa el buzón, la subasta ni los comerciantes. / Lya's bubble no longer covers the mailbox, auction house or vendors.
- bug — Hoy vuelve a recordar el agua a las clases con maná cuando el juego no da tu maná. / Today reminds mana classes about water again when the game doesn't report your mana.

## (b) Lo que no se pudo o quedó a medias

- 21: la lista completa de lo nuevo de la 1.4.3 la tiene la bienvenida (Núcleo); Lya solo conoce lo suyo y lo de Hoy. Para que filtre todo, Núcleo debe pasar sus puntos con etiquetas a `AlfaLya.LoNuevoParaTi`.
- 75: sin `AlfaMazmorras.ConsejoJefe`, el consejo es genérico por papel (no por jefe). Falta esa función en Mazmorras (no la toqué).
- 74: los precios de la montura son aproximados (~100 y ~1000 de oro; cambian con la reputación) y saber si ya tienes montura depende de que el juego dé la equitación (línea 762).
- 22: no señala con un marco cada cosa (eso es de `Recorrido.lua`); solo explica.
- No probé el corte de textos en alemán/ruso con el banco en otro idioma.
- Bugs iguales en archivos de otros (no los toqué): `Alfa_Bienvenida/Perfiles.lua:362`, `Alfa_Bolsas/Datos.lua:136`, `Alfa_Rutas/Ciudades.lua:76` (`local _, x = UnitClass and UnitClass(...)`: la clase sale nil).
- En mi build tuve que poner, solo en `dist-lya`, archivos vacíos que listaban tocs de otros agentes sin existir aún (`Alfa_Nucleo/Compat.lua`, `Alfa_Bienvenida/Rendimiento.lua`) y el `Perfiles.lua` de HEAD (el de `src` tenía `gsub("", "")` y una cadena rota en la línea 232, de otro agente).

## (c) Para CLAUDE.md

- **1.4.3 (Lya y Hoy):** Lya: `Memoria.lua` (71: `Ce.Decir` devuelve `"semana"` para clase charla/dato/momento dicha en 7 días; `c.semana = true/false` fuerza), `Animo.lua` (`An.Estado/Pose/Linea/Alegrar`, `lya.animo`), `Descanso.lua` (`lya.descanso`), `Logros.lua` (`/alfa logros`, `N.Cada("lya.logros")`, lo de antes se gana sin festejo), `Esencial.lua`, `Sugerencias.lua` (`Su.NIVELES` rutas de ajustes por nivel, «Como estaba»), `LoNuevo.lua` (etiquetas `clases/oficios/sanador/nivelMin/nivelMax/modulo/peso`), `Jefes.lua` (`AlfaMazmorras.ConsejoJefe` opcional, `lya.jefes`), `TuFicha.lua`, `Compartir.lua`; API en `Contrato143.lua`. Cerebro: `Ce.EnLatido(clave, fn)` (lo de los módulos en el latido, fn → true si habló) y `Ce.Comandos[palabra]` (`/alfa lya <palabra>`). Globo: `UI.Acomodar` se aparta de `UI.VENTANAS_JUEGO` (`UI.TapaJuego()`). Hoy: parte «Para ti ahora» (`ParaTi.lua`, id `paraTi` en Acomodo), `Montura.lua` (`inicio.montura`, `AlfaInicio.Montura`), `P.OroPorHora` (`AlfaInicio.OroPorHora`). Prueba `prueba_143_lya.lua`.
- **Ojo:** `local _, x = UnitClass and UnitClass("player")` da solo el primer valor; usa `select(2, UnitClass("player"))`.
- **Ojo (herramientas):** en Bash, las `\` de un heredoc de Python llegan cambiadas: escribe el script a un archivo con Write y córrelo.

## (d) Para probar en el juego

1. Personaje nuevo nivel 1: tras la presentación, «¿Te enseño lo esencial…?»; «Enséñame» da 4 globos con Siguiente/Saltar; en Hoy, «Lo esencial en un minuto».
2. Subir a 20 (o 10/40/60): tras el aullido, la oferta de ajustes; «Prepáralo» y luego «Como estaba».
3. Pasar el ratón sobre Lya tras subir de nivel («Hoy está contenta…»); de noche (23 h) más sentada y estirándose.
4. Entrar con descanso alto; jugar hasta gastarlo (45 min o más): «Llévame a la posada» pone la flecha.
5. `/alfa logros`; Hoy > «Para ti ahora» (plan de 30 min con «Empezar», montura en nivel 30-39) y «Oro por hora» en Hoy en números.
6. `/alfa ficha`: Lya comenta una cosa (una vez por tema al día).
7. Mazmorra: tras cada jefe, fuera de combate, «Ahora sigue …».
8. Su página: «Copiar para Discord» en Tu historia (sin tu nombre), «Cuánto habla Lya» con sus 3 niveles.
9. Abre el buzón, la subasta o un comerciante mientras Lya habla: el globo se va al otro lado (en 1024x768 con escala 1,2).

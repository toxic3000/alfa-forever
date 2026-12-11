# Plan de la 1.7.0 — «Oro, botín y manada»

Pedido de Toxic (10/12/2026), todo en **una sola versión**:
1. **Economía:** que Alfa diga qué vender, qué comprar, a qué zona ir y qué ruta hacer para sacar oro, y que sea más intuitiva.
2. **Mazmorras:** abrir el mapa adentro, acercarlo, ver dónde está cada jefe y qué suelta; y ver lo que suelta **cualquier
   criatura** con su porcentaje («este jabalí puede soltar esto y esto»), para que las rutas sean más precisas.
3. **Grupos:** que sea más fácil armarlos y llevarlos; idea tomada de un buscador por misión de otro addon (solo la
   idea: código, arte y textos propios).
4. **Anuncios:** carteles con fondo del juego, un título grande, una captura de Alfa con su llamada y el logo abajo.
5. **Ruta y recuadro** (sumado el 10/12, tras jugarla): la ruta más corta para aceptar, hacer y entregar; un solo
   recuadro claro, con los botones dentro; y que lo ya entregado no regrese (frente **R**).

Con la vara de siempre: pulcro, probado, con baterías nuevas y con Toxic jugándola antes de publicar.

## Método
El mismo de la 1.6.1 (`docs/PLAN-1.6.1.md`):
1. **Fórmula del problema** por frente: proceso → síntoma → evidencia → impacto → solución actual y su límite → hipótesis
   de causa. **H** = hecho que otro puede verificar; **I** = interpretación.
2. **Los cinco modelos** por frente: Mapa ≠ Territorio (Korzybski), Primeros principios (Feynman), Segundo orden
   (Marks), Inversión (Munger), Círculo de competencia (Buffett).
3. **Un KPI con línea base y meta** por mejora, medido en el juego cuando se puede (`/alfa rendimiento`,
   `AlfaNucleoDB`).

Cada mejora lleva un número (**T**, **D**, **E**, **M**, **G**, **R**, **A**, **C**) para seguirla en commits, notas y pruebas.

## El mapa
```
                                  Alfa 1.7.0
                              Oro, botín y manada
   ┌──────────────┬──────────────┬─────┴────────┬──────────────┬──────────────┐
 Territorio       Datos          Economía       Mazmorras      Grupos         Anuncios
 (T: va primero)  (D: cimiento)  (E)            y botín (M)    (G)            (A)
                     └── alimenta E y M ──┘
```

## Lo que hay hoy (H, revisión del código y de lo que guardó el juego el 10/12)

| Frente | Ya existe | Lo que falta o falla |
|---|---|---|
| Economía | Escaneo completo de la subasta (`Subasta.lua`, el último: 09/12, **279 171 subastas de 7 030 objetos**); 4 000 precios con 14 días de historia y escalera de las 10 más baratas; consejo por objeto (comerciante, subasta, desencantar, receta o guardar, margen 10 %) en el cuadro de cada objeto; Gangas, Reventa, Buscados, Reponer, Semana, «Hacer oro» (301 lugares de caza), «Un plan para conseguir…», oro por hora por actividad | **4 cuentas distintas del valor** de un objeto (con y sin depósito, fresco o viejo); **4 contadores** del oro de la sesión (B11, abierto desde la 1.5.6); «Hacer oro» cuenta **solo el precio del comerciante**; no hay vueltas de varias paradas; las rutas de recolección se ordenan por nodos, no por lo que valen; las cifras de Forever (comisión 5 %, depósito 15 %, espera de 15 min) **no se han confirmado**; los precios pesan **646 KB de 905 KB** de lo guardado; el pedazo de fondo más largo de la última sesión fue **12,8 ms en `Precios.lua:187`** (tope 8 ms); la página «Vender y subastar» tiene 9 secciones |
| Datos de botín | `AD.Botin`: **253 jefes** (hasta 40 objetos ≥ 1 %); `AD.LoQueSuelta`: 3 897 de 7 752 criaturas, pero **incompleto** (solo los 15 que más sueltan cada objeto; 1 389 objetos «de todo el mundo» reducidos a un rango de nivel); lo aprendido en el juego (`aprende.b`, fuera de mazmorras) | Las bases libres tienen **4 164 criaturas con tabla de botín** (45 046 objetos ≥ 1 %, 10,8 por criatura), **2 987 con oro** (mín./máx.), 896 desollables y 1 563 robables: no se empacan. Dentro de mazmorras solo se anota el botín de los jefes |
| Mazmorras | Plano propio de **26 mazmorras** (`MapaDentro.lua`) con **zoom** (rueda y +/−, ×1,25 por paso, hasta ×4) y arrastre; jefes numerados con su camino, el siguiente resaltado, el vencido apagado; clic en un jefe = modelo 3D + **8 objetos** con su % (`PinJefe.lua`) | **Nunca se ha probado en una mazmorra real** (Toxic: «no he entrado»); la posición dentro (`UnitPosition`, H7) sigue sin confirmar; sin paredes (cuadrícula); las 4 de Forever sin plano (2959, 2998, 2999, 3065); 26 de 226 jefes sin lugar; el panel del jefe no se desplaza, sin cantidades ni oro; los enemigos menores no salen |
| Lo que suelta una criatura | Una línea en su cuadro (**solo el objeto más probable**, `Enciclopedia/Blanco.lua`) y la página de la criatura en la Enciclopedia (lista completa de lo parcial) | No hay forma directa de abrir «lo que suelta mi blanco»; la línea del cuadro solo sale si los datos ya estaban cargados |
| Grupos | Red oculta por facción con freno (`Red.lua`, 1 por s, nunca en instancias); `1M` = tus misiones (solo números, **sin avance**); Gente ordenada por distancia; aviso «X también hace Y»; Ficha, Susurrar, Invitar (`C_PartyInfo.InviteUnit`, sin restricción); en grupo: panel, avance por misión (`AlfaGrupo.Progreso`), ruta del grupo, pedir misiones, botín que otro necesita | No hay búsqueda **bajo pedido** de «¿quién hace esta misión?»; el avance de quien no está en tu grupo no viaja; ningún mensaje lleva el idioma; el rastreador no tiene botón por objetivo ni enseña el avance de tu grupo; sin herramientas de líder |
| Anuncios | `tools/cartel.py`: 1676×1120 (3:2), degradado verde, luna, lobo y 4 íconos con letra Inter; `anunciar.py` lo manda con 4 botones | Sin fondo de juego, sin letra con serifa (solo Inter, Fira Sans, Open Sans), sin capturas ni llamada; las capturas del banco no traen arte del juego y algunas son viejas (dicen 1.4.2); hay **127 capturas reales** (1920×1080) en `_forever_/Screenshots` que ninguna herramienta usa |

**Medidas de la última sesión (10/12, 1.6.1, 23 min; línea base de estabilidad):** pico 158,7 ms; trabajo de fondo
más largo 12,8 ms (`Precios.lua:187`); memoria 57–61 MB; carga de `Alfa_Datos` 60 ms y de `Alfa_Datos_Objetos` 24 ms.
`bienvenida.usados`: 10 claves, **ninguna** de Comercio, Mazmorras o Manada (no se sabe qué usa el jugador ahí).

## La tensión de esta versión
La 1.5.9 nació de «menos es más»: versiones con decenas de cambios, hechas por muchos equipos a la vez y publicadas sin
jugarse, salieron con errores (**H**, `docs/notas-1.5.9/`). Esta versión vuelve a ser grande. Las reglas para que no se
repita:
1. **Nada nuevo en el menú:** los siete nombres se quedan. Lo nuevo vive dentro de lo que ya hay (Oficios y oro, el mapa,
   el rastreador, la Enciclopedia, Manada). La única ventana nueva es la del buscador de grupo.
2. **Primero el territorio (T), luego el código.** Varias piezas que se piden ya existen pero nunca se vieron en el juego.
3. **Un frente a la vez**, cada uno cerrado con su prueba que falla primero y con un punto de juego de Toxic antes del
   siguiente. Nada se publica hasta jugar los cuatro.
4. **Menos avisos, no más:** lo nuevo de grupo reemplaza el aviso «X también hace Y» por un número en el rastreador.

---

## Frente T — Ver el territorio (va primero; lo hace Toxic, una sesión)
Korzybski + Buffett: el banco no es el juego, y hay cosas que **no sabemos** y deciden el diseño.

| # | Qué se mira en el juego | Qué decide |
|---|---|---|
| T1 | Entrar a una mazmorra de su nivel con `docs/notas-1.7.0/pruebas-juego.md`: tecla M, plano, zoom, clic en un jefe, `/alfa confirmar` (posición dentro, H7) | Si el plano sirve sin paredes; si «Estás aquí» es real o aproximado (M2, M5, M6) |
| T2 | En la subasta: publicar un objeto barato y leer el depósito y la comisión que da el juego (sonda de solo lectura nueva en `/alfa confirmar`) | Las cifras de E3 |
| T3 | `/alfa lobos` en una hora de mucha gente: cuántos con Alfa se ven | Si el buscador de grupo tendrá a quién encontrar (G) |
| T4 | Sonda de solo lectura: si el buscador de grupos de Forever lista grupos por misión (`C_LFGList.GetSearchResults` tras una búsqueda hecha por él) | Si G7 entra |

**KPI:** dudas de diseño resueltas con el juego — base 0 de 4 → meta 4 de 4 antes de tocar M y G.
**Mientras tanto** se trabaja D (no depende de T).

---

## Frente D — Datos de botín (cimiento de E y M)

**Problema.** Proceso: Alfa dice qué suelta algo y dónde conviene juntarlo. Síntoma: para un enemigo común dice un solo
objeto, o una lista incompleta (**H**). Evidencia: `AD.LoQueSuelta` se arma al revés desde «quién suelta cada objeto»,
con tope de 15 por objeto, y lo «de todo el mundo» se reduce a un rango (**H**). Impacto: rutas de materiales y de oro
que eligen mal el enemigo (**I**). Solución actual y límite: tablas completas solo para 253 jefes. Hipótesis de causa:
el paquete se pensó para objetos de misión, no para criaturas (**I**, muy probable).

| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| D1 | **Botín de toda criatura**: paquete nuevo a pedido `Alfa_Datos_Botin` (`tools/botin.py`, aparte de `datos.py` para no rehacer los demás datos): cada criatura con su tabla completa (≥ 1 % y lo de misión), cantidad mín./máx., **oro mín./máx.**, desuello y robo aparte; lo «de todo el mundo» en una sola línea por calidad («Un verde al azar de nivel 20-25: 4 %») | Criaturas con tabla completa: 253 → **4 164** (+ las aprendidas de Forever). **Hecho (10/12): 4 611** (4 373 de VMaNGOS + 238 de CMaNGOS) | `prueba_170_botin_datos.lua` (el jabalí Colmillo de Piedra 113 trae todo; falla con HEAD) |
| D2 | **Guardián del botín** `tools/botin.py --revisar` (en `prueba.py`): % entre 0 y 100, grupos que no pasan de 100, referencias anidadas, y concordancia VMaNGOS ↔ CMaNGOS en una muestra | Concordancia: sin medir → reportada en la nota; error si un % sale de rango. **Hecho: 91 %** (27 122 de 29 807 objetos de 1 % o más, ±25 %) | `botin.py --revisar` en `prueba.py` (BOTIN) |
| D3 | **Lo que se aprende en el juego**, para todas: anotar también enemigos menores dentro de mazmorras (sin leer secretos); mostrar siempre «visto por ti: 3 de 12» junto al % de la base. **Hecho:** se cuenta dentro y también en combate (son ~40 escrituras, nada se manda); una ventana con algo secreto no cuenta; el lugar, nunca dentro. `AD.SueltaConLoVisto` | Criaturas de Forever (id ≥ 200000) con botín conocido: medir base → crece sola | `prueba_170_botin_datos.lua` (paso D3) y `prueba_147_aprende.lua` (regla nueva) |
| D4 | **Peso medido**: el paquete nunca carga en combate ni al entrar. **Cambio honesto:** no se suelta a los 300 s: pesa 642 KB en memoria (menos que lo que se ganaría soltándolo y volviéndolo a leer) | Texto < 700 KB; carga < 40 ms; memoria extra < 5 MB. **Medido en el banco: 643 KB, 4 ms, 642 KB**; en el juego, en la fase 0 con `/alfa rendimiento` | `prueba_170_botin_datos.lua` (pasos de combate y peso) |

**Los cinco modelos**
- **Mapa ≠ Territorio:** los % de las bases vienen de servidores hechos por la comunidad, no de Blizzard. Forever puede
  ser distinto. Por eso todo % dice «aprox.» y al lado va lo que tú has visto.
- **Primeros principios:** H: 4 164 tablas, 45 046 objetos ≥ 1 %. I: que con eso las rutas mejoran (se mide en M9).
- **Segundo orden:** más datos = más memoria y más tiempo de carga → paquete aparte, a pedido, que se suelta.
- **Inversión:** falla si carga en combate, si un % sale mal sumado (referencias de referencias) o si lo aprendido con
  3 cadáveres pisa la base (`Ap.BOTIN_SEGURO = 10` se queda).
- **Círculo de competencia:** sabemos armar paquetes (`datos.py` lo hace desde la 1.4.6); no sabemos las tasas reales
  de Forever: se aprenden.

---

## Frente E — Economía: «¿Qué vendo, qué compro, dónde hago oro?»

**Problema.** Proceso: el jugador quiere oro y abre «Oficios y oro» (4 páginas) o Planes. Síntoma (**H**): lo que ayuda
está repartido (9 secciones en «Vender y subastar», «Hacer oro» en Mis oficios y en Planes, consejos en el cuadro de cada
objeto); el mismo objeto puede valer distinto en dos pantallas (4 cuentas); «Hacer oro» no usa los precios de tu reino.
Evidencia: revisión del código (10/12) y `docs/notas-1.5.9/retro-menu.md` §5 («Hacer oro» pide una cantidad; la ruta se
armó dos veces y la segunda no pasó de un minuto). Impacto (**I**): el jugador no sabe qué hacer para sacar oro aunque Alfa tenga la
respuesta; dos cifras distintas le quitan confianza. Solución actual y límite: el consejo por objeto es bueno pero es de
uno en uno y hay que pasar el ratón. Hipótesis de causa (**I**): se fue creciendo desde la 1.2 sin una sola cuenta del
valor ni una puerta de entrada.

### Correcciones primero (lo que ya existe y está mal o pesa)
| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| E1 | **Una sola cuenta del valor**: `AlfaComercio.Valor(objeto, op)` → neto, dónde conviene, qué tan fresco y qué tan seguro (días vistos de 14, cuántas a la venta). La usan Consejo, Conseguir, OroHora, Pesca, Bolsas y «Hacer oro» | Fórmulas del valor en el código: **4 → 1** (guardián que cuenta, como `sin_polestar.py`). **Hecho (10/12): 1** (`Alfa_Comercio/Valor.lua`; `tools/valor.py` en `prueba.py`: 5 archivos leen el precio de la subasta y 8 el dinero, todos con su razón en `tools/valor.json`). Un precio de más de 14 días ya no manda a subastar; «Hacer oro» ya no resta el depósito (vuelve al vender) | `prueba_170_valor.lua`: un objeto, seis pantallas, una cifra (falla con HEAD: 22 líneas) |
| E2 | **Un solo oro de la sesión** (`N.Oro`, como `N.Experiencia`) | Contadores: **4 → 1**. **Hecho: 1** (`Alfa_Nucleo/Oro.lua`, mensaje `ALFA_ORO` con su origen). Cambio que se ve: Hoy y Lya ya no cuentan como ganado el oro del correo (sale aparte) | `prueba_170_oro_sesion.lua` (falla con HEAD: Hoy decía «ganaste 57 200» con 52 000 del correo) |
| E3 | **Confirmar las cifras de Forever**: comisión, depósito, espera entre escaneos, tablas de desencantar (sondas de T2) | Confirmadas: **0 de 4 → 4 de 4**. **Sondas hechas** (`Alfa_Comercio/Sondas.lua`, solo leen: la carta de venta, cada escaneo y lo que sale al desencantar; `/alfa comercio cifras`); **confirmar es en el juego**, en la sesión T2 | `prueba_170_cifras.lua` (falla con HEAD) y el punto «Las cifras de la subasta de Forever» en `/alfa confirmar` |
| E4 | **Precios más ligeros**: historia de 14 días solo para lo que tienes, fabricas, juntas, buscas o se vende seguido; lo demás, el último precio. Partir la tarea de `Precios.lua:187` | Guardado: **646 KB → < 300 KB**; pedazo más largo: **12,8 ms → < 8 ms**. **Medido en el banco** (14 días escaneando 7 000 objetos): **707 → 184 KB**, **9 → 3 ms**, 200 → 20 precios entre miradas al reloj; en el juego, con `/alfa rendimiento` en la fase 0 | `prueba_170_precios_peso.lua`. **Cambio honesto:** con datos hechos con la forma de los reales (el escaneo del 09/12: 7 030 objetos), no con `tools/banco/cuentas/` (esas cuentas no traen precios) |
| E5 | **Contar qué se usa** en Oficios y oro (como Planes en la 1.6.1), solo en tu PC | Botones con uso anotado: **0 → todos**. **Hecho: todos** (`N.Uso`, `Alfa_Nucleo/Uso.lua`: cada botón y tarjeta del Kit de las 4 páginas; 37 a la vista en el banco) | `prueba_170_usados.lua` (falla con HEAD) |

### Lo nuevo
| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| E6 | **La puerta: tres preguntas.** «Mis oficios» abre con tres tarjetas, cada una con su cifra y un botón: **¿Qué vendo?** («Lo que traes vale 12 o»), **¿Qué compro?** («3 ofertas para ti»), **¿Dónde hago oro?** («Panteras, a 6 min: ~5 o por hora»). Lo demás baja un nivel. Los nombres del menú no cambian | Clics para saber qué hacer con lo que traes: medir en el banco (hoy ~3) → **1** | `prueba_170_puerta.lua` + `prueba_botones` |
| E7 | **¿Qué vendo?, en el momento**: al abrir un comerciante o la subasta, una sola tarjeta: qué va al comerciante, qué a la subasta, qué guardar para tu oficio, con «Vender lo del comerciante» (la venta única de `Mercader.lua`). Una voz (`N.AlLibre`), nunca en combate | Tarjetas por visita: 0 → 1 como mucho | `prueba_170_vender_momento.lua` |
| E8 | **Precio para publicar realista**: hoy sugiere el más bajo visto. Nuevo: ignora 1-2 subastas sueltas muy abajo (escalera `b`), dice la tendencia de 14 días y avisa si hay demasiadas a la venta | Subastas tuyas que vuelven sin venderse (de las cartas, `Semana.lua`): medir → bajar | `prueba_170_publicar.lua` |
| E9 | **¿Qué compro?, en una lista**: Gangas + Reventa + Buscados + **comprar o juntar** («juntarlo te toma 25 min; en la subasta cuesta 1 o: cómpralo»), con tu oro por hora medido | Pantallas para ver ofertas: 3 → 1 | `prueba_170_comprar.lua` |
| E10 | **«Hacer oro» con los precios de tu reino**: los lugares de caza cuentan el botín completo (D1) al precio de la subasta si se vende, al del comerciante si no, más desuello si desuellas; dice los 3 objetos que más dejan. Reparte entre los 3 mejores para no mandar a todos al mismo lugar | Diferencia entre lo que estima y lo que mide `OroHora` en el juego: **sin medir → ±30 %** en 3 sesiones de Toxic | `prueba_170_hacer_oro.lua` (precios de prueba; nunca tierra del otro bando ni élites) |
| E11 | **Vueltas de oro**: «Hacer oro un rato» (30 o 60 min, **sin pedir cantidad**): 2-4 paradas (caza, nodos si juntas, y cerrar en el comerciante o la subasta), aviso de peligro **antes** de salir, «Parada 2 de 4» en el rastreador. La recolección se ordena por lo que vale | Vueltas terminadas: hoy no se anota (la última duró menos de 1 min) → **la mayoría** (se anota inicio y fin) | `prueba_170_vuelta_oro.lua` |
| E12 | **El % en el rastreador**: en objetivos de «junta X», «lo suelta Y · 82 %» con los datos completos (revisar si ya sale con `DeDonde.lua`; si no, agregarlo) | Objetivos de botín con su %: medir → todos los que tengan dato | `prueba_170_rastreador_pct.lua` |

**Los cinco modelos**
- **Mapa ≠ Territorio:** las pruebas usan precios inventados; tu reino tiene 279 171 subastas. Desde la 1.5.9 nadie ha
  comparado lo que dice «Hacer oro» con lo que de verdad ganaste («¿La cifra se parece?» sigue pendiente). E10 se mide
  contra `OroHora` en tu juego.
- **Primeros principios:** H: 4 cuentas, 4 contadores, 646 KB, 301 lugares a precio de comerciante. I: «el jugador no
  sabe qué hacer» es la lectura de Toxic; E5 dará el dato.
- **Segundo orden:** si Alfa manda a todos al mismo lugar o a subastar lo mismo, el lugar se llena y el precio baja. Por
  eso E10 reparte entre los 3 mejores y E8 dice cuántas hay a la venta.
- **Inversión:** falla con precios viejos (se dice qué tan fresco es y no se recomienda subastar sin precio reciente),
  con una comisión mal puesta (todo sale mal por igual: E3 va antes) o si la tarjeta de E7 se vuelve un aviso más (una
  voz, una vez por visita, se apaga).
- **Círculo de competencia:** sabemos qué hay a la venta, **no qué se vende**: la subasta no da ventas. Alfa nunca dirá
  «se vende rápido»; dirá «hay 40 a la venta».

---

## Frente M — Mazmorras y botín: «Qué hay adentro y qué suelta cada uno»

**Problema.** Proceso: entrar a una mazmorra y querer saber dónde están los jefes y qué dan; querer saber qué suelta un
enemigo para farmear. Síntoma: Toxic cree que no hay zoom ni jefes (**I**: no ha entrado). Evidencia: el plano con zoom,
jefes y botín existe desde la 1.5.7 (**H**); nunca se vio en el juego (**H**); el panel del jefe enseña 8 objetos; el
cuadro de una criatura enseña uno (**H**). Impacto: lo hecho no se conoce y lo que falta (paredes, enemigos, posición) no
se sabe si importa (**I**). Solución actual y límite: un plano honesto sin paredes, armado y probado solo en el banco.
Hipótesis de causa: se construyó sin el territorio (Forever no trae planos de mazmorra, **H**, 1.5.7).

| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| M1 | **T1 primero** (arriba). Lo que vea Toxic ordena M2–M6 | — | `pruebas-juego.md` |
| M2 | **Zoom mejor**: hasta ×8, acercar donde está el ratón, doble clic para acercar, «Ver todo», nombres que no se encimen al acercar | Mazmorras donde los pines no se tapan a ningún zoom: medir → **26 de 26** | `prueba_170_plano.lua` (cada plano, cada zoom) |
| M3 | **Ficha del jefe completa**: todo el botín con desplazamiento, cantidad, oro que deja, valor en tu reino, filtros **Todo / Para mí / De misión**, «ya lo tienes» y «te sirve» (`N.Equipo`, puntaje de tu clase) | Objetos a la vista por jefe: **8 → todos** | `prueba_170_ficha_jefe.lua` |
| M4 | **Enemigos en el plano**: los grupos de enemigos de las bases (mismas coordenadas que los jefes) como puntos chicos; clic = lo que sueltan. Con un interruptor en la leyenda | Mazmorras con sus enemigos: **0 → 26** | `prueba_170_plano.lua` |
| M5 | **Las 4 de Forever y los 26 jefes sin lugar**: aprender posiciones si T1 confirma la posición dentro; si no, la lista sin plano lo dice claro | Jefes con lugar: 200 de 226 → todos los que el juego deje | `prueba_170_plano_forever.lua` |
| M6 | **Paredes** (rama `aparcado/1.5.9`: `tools/planos.py`, siluetas): **se quedan aparcadas** salvo que T1 diga que el plano no se entiende sin ellas. Si entran, se revisan completas antes | Decisión de Toxic tras T1 | `prueba_159_planos.lua` de esa rama |
| M7 | **Lo que suelta cualquier criatura**: botón «Mi blanco» en la Enciclopedia, tecla propia y `/alfa botin`; abre la página de la criatura (no una ventana nueva) con todo su botín, «visto por ti», cantidad, valor, oro por muerte, desuello, dónde hay más y «Llévame» | Criaturas con ficha completa: **253 → 4 164** | `prueba_170_ficha_criatura.lua` (en combate espera; GUID secreto = nada, sin error) |
| M8 | **El cuadro de la criatura**: dos líneas como mucho: «Suelta: Colmillo 76 %, Carne 18 % · ~45 p por muerte». Carga los datos fuera de combate si hacen falta (hoy solo sale si ya estaban cargados) | Objetos en el cuadro: **1 → hasta 3** | `prueba_170_cuadro_criatura.lua` |
| M9 | **Rutas más precisas**: «dónde conseguirlo», Maneras y Conseguir eligen con todas las criaturas que lo sueltan (hoy, las 15 primeras) | Objetos de misión cuyo mejor lugar cambia: medir y revisar 20 a mano | `prueba_170_rutas_botin.lua` |
| M10 | **Limpieza**: ~1 500 líneas que necesitan el mapa de mazmorra del juego y en Forever nunca corren (H11: `Brujula.lua` 70–430, `SalasManada.lua`) y el comentario viejo de `MapaDentro.lua` 18-19 | Líneas que nunca corren: 1 500 → 0 | Las pruebas de mazmorras siguen en verde |

**Los cinco modelos**
- **Mapa ≠ Territorio:** el plano de la 1.5.7 se probó con `BANCO_FIEL`; Toxic no ha entrado y la posición dentro (H7)
  no se ha visto. Antes de agregar, mirar (T1).
- **Primeros principios:** H: zoom ×4, 26 planos, 253 jefes con botín, 8 objetos al clic. I: «faltan zoom y jefes».
  Lo que de verdad falta: paredes (quizá), enemigos, botín completo, posición dentro.
- **Segundo orden:** ver el % de todo ayuda a farmear, y también llena de gente los mismos lugares (E10 reparte); una
  ficha de criatura aparte duplicaría la Enciclopedia: por eso M7 abre la que ya existe.
- **Inversión:** falla si se lee un GUID o un nombre secreto dentro de la mazmorra, si se cargan datos en combate, si
  el plano dice «estás aquí» sin saberlo, o si el panel tapa la pelea (nunca se abre en combate).
- **Círculo de competencia:** sabemos dibujar el plano y leer las bases; no sabemos qué da el juego dentro de una
  instancia de Forever. Lo que T1 no confirme se dice como aproximado.

---

## Frente G — Grupos: «Nunca cazas solo»

**Problema.** Proceso: hacer una misión difícil o lenta con alguien, y llevar el grupo. Síntoma (**H**): las piezas
existen pero sueltas (Gente, Juntos, Ficha, Tablón, Invitar, panel de grupo); no se puede preguntar «¿quién hace esta
misión ahora?»; el avance de quien no está en tu grupo no viaja; el rastreador no ayuda en grupo. Evidencia: revisión
del código (10/12). Impacto (**I**): armar grupo cuesta más de lo que debería y la red de Alfa no se aprovecha. Solución
actual y límite: `1M` repite tus misiones cada 5 min (con «compartir» prendido), sin avance; el aviso «X también hace Y» sale solo y una vez.
Hipótesis de causa (**I**): la red se pensó para «estar cerca», no para «hacer lo mismo».

| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| G1 | **Botón de manada en cada objetivo del rastreador** (`filaMeta`/`pintarFila`): sale con el número de lobos que tienen esa misión (de `1M`); y siempre en el clic derecho «Buscar quién la hace». **Reemplaza** el aviso «X también hace Y» | Clics de «quiero grupo para esto» a invitar: no existe → **2** | `prueba_170_rastreador_manada.lua` |
| G2 | **Ventana «Cazan contigo»** (la única nueva): nombre con color de clase, nivel, idioma, distancia (solo de quien comparte ubicación; si no, «misma zona» u «otra zona»), su avance («4/10 raptores») y «+2 misiones más contigo»; botones Susurrar (abre el chat), Invitar (tu clic), «Buscar otra vez», «Dejar de buscar» y «Anunciar». Ordenada por cercanía | — | `prueba_170_buscador.lua` |
| G3 | **Pregunta bajo pedido en la red** (letra libre de `docs/RED.md`): «¿quién tiene la misión X?» → respuesta por susurro con avance, nivel, zona e **idioma** (campo nuevo al final; las versiones viejas lo ignoran). Solo al dar clic, una búsqueda cada 30 s, respuestas escalonadas, nunca en instancias, solo tu facción, callados respetados y su línea en «Lo que compartes» | Mensajes extra por hora en la red: medir con `analisis156` → no más que hoy | `prueba_170_buscador.lua` (5 lobos simulados: cerca, otra zona, otro bando, callado, sin permiso) |
| G4 | **Tu grupo en el rastreador**: bajo cada objetivo, «Ana 3/10 · Leo 10/10» (`AlfaGrupo.Progreso`), y «A Leo le faltan 2» | Objetivos con el avance del grupo: 0 → todos en grupo | `prueba_170_grupo_rastreador.lua` |
| G5 | **Herramientas de líder**, con botón seguro (macro, como las marcas `/tm`), porque `DoReadyCheck`, `PromoteToLeader` y `UninviteUnit` son restringidas: «¿Todos listos?», «Pasar el mando», y al terminar la misión del grupo «¿Salir del grupo?» (tu clic) | Acciones bloqueadas en `/alfa errores`: **0 → 0** | `prueba_170_lider.lua` (`ADDON_ACTION_BLOCKED` simulado) |
| G6 | **Anunciar**: a los lobos de tu zona por la red (como el Tablón, con la misión) o dejar el mensaje escrito en tu chat para que **tú** des Enter. Nunca solo a canales públicos (regla 3) | Mensajes escritos solos en canales públicos: **0 → 0** | `prueba_170_buscador.lua` |
| G7 | **Buscador de grupos de Forever** (solo si T4 lo confirma): «Grupos del juego para esta misión» con un botón que abre el del juego | Decisión tras T4 | sonda |

**Los cinco modelos**
- **Mapa ≠ Territorio:** la captura de la idea enseña 4 personas cerca; el buscador solo encuentra a quien usa Alfa y
  comparte. Tienes 45 compañeros anotados, pero no se sabe cuántos hay conectados a la vez (T3).
- **Primeros principios:** H: `1M` lleva números de misión sin avance; no hay pregunta bajo pedido; `C_PartyInfo.
  InviteUnit` no es restringida y `DoReadyCheck` sí. I: «llevar un grupo es difícil»: falta saber qué parte (duda 2).
- **Segundo orden:** más mensajes en el canal oculto frenan a los demás (censo, raros, llamados) → solo bajo pedido,
  nunca un envío periódico nuevo. Más invitaciones pueden molestar → todo con tu clic, callados respetados.
- **Inversión:** falla si filtra tu ubicación sin permiso, si invita solo, si escribe en canales públicos, si mezcla
  facciones o si habla dentro de una mazmorra. Cada caso tiene su paso en la prueba.
- **Círculo de competencia:** la red la conocemos (40+ pruebas desde la 1.2.4); el buscador de grupos de Forever no
  (T4).

---

## Frente R — La ruta más corta y un solo recuadro (pedido el 10/12, tras jugarla)

**Problema.** Proceso: aceptas, haces y entregas misiones siguiendo el recuadro de la derecha. Síntoma (**H**): la ruta
iba a lo más cercano en línea recta, metía lo que estaba listo sin decir cuánto costaba, y el recuadro enseñaba cuatro
cosas a la vez, con botones sueltos encima. Evidencia: tu captura (una entrega a 8 minutos por 725 de experiencia, una
tarjeta encima de la misión y dos tiempos que no cuadraban) y 48 rutas simuladas: 12,2 % más lentas que la mejor
posible. Impacto (**I**): de cada hora de ruta, unos 6 minutos de camino de más, y un recuadro que se deja de leer.
Solución actual y límite: el orden iba por zonas y se retocaba; los avisos del recuadro se fueron sumando, uno por
versión, en el mismo lugar (14 en fila). Hipótesis de causa: los dos nacieron para una lista corta de una sola zona.

| # | Mejora | KPI (antes → meta → quedó) | Prueba |
|---|---|---|---|
| R1 | **El mejor orden** de aceptar, hacer y entregar, mezclados (`Alfa_Rutas/Optimo.lua`); lo usan todas las rutas de Alfa | +12,2 % → ≤ 2 % → **+2,2 %** sobre la mejor posible | `prueba_170_optimo` |
| R2 | **Medir por el camino**: a pie por el mapa de Alfa, y vuelos | 0 → ≥ 95 % → **13 de 13** tramos a pie | `prueba_170_optimo` |
| R3 | **Qué entra y cuánto cuesta**: lo que suma más de 5 min en otra zona se ofrece aparte, con su precio | Rutas que esconden su costo: sí → no → **no** | `prueba_170_ruta_mixta` |
| R4 | **Se acomoda sola** al aceptar, terminar, entregar o saltar; nunca por menos de 45 s | Cambios que ahorran menos de 45 s: 0 → **0** | `prueba_170_ruta_mixta` |
| R5 | **Un solo recuadro**: qué hago, cómo llego, qué sigue; una sugerencia es una línea abajo y, si la aceptas, el recuadro entero es eso | Tarjetas encima de la misión: 1 → 0 → **0** | `prueba_170_recuadro` |
| R6 | **Los botones, dentro** (apuntar al objetivo, objeto que empieza una misión, objeto de misión, raro) | Sueltos: 1 a 4 → 0 → **0** | `prueba_170_acciones` |
| R7 | **Un solo tiempo**, con el viaje | 2 → 1 → **1** | `prueba_170_recuadro` |
| R8 | **Lo entregado desaparece al momento** | Hasta la siguiente entrega → < 1 s → **< 1 s** | `prueba_170_avance` |
| R9 | **«Leer mi avance»**: un clic vuelve a leer tu diario y lo que ya hiciste | 2 clics → 1 → **1** | `prueba_170_avance` |
| R10 | **Nada ya hecho** en ninguna ruta (subir, entregar, recoger, circuito) | Pasos con misiones hechas → 0 → **0** | `prueba_170_avance` |
| R11 | **Nada tapado por un repintado** (la banda blanca de tu captura era un error) | 4 lugares → 0 → **0** | `prueba_170_opacidad` |
| R12 | **Nada bloqueado en una pelea**: un diálogo o el plano abiertos por primera vez peleando | 34 → 0 → **0** | `prueba_170_en_pelea` |
| R13 | **La ruta se piensa en pedacitos** | 2 222 lecturas seguidas → ≤ 300 → **109** | `prueba_170_tareas` |
| R14 | **Qué matar o juntar, con su cuenta**; cada misión, un solo renglón | Misma misión: 2 veces → 1 → **1**; objetivos a la vista: 0 de 2 → **todos** | `prueba_170_recuadro` |
| R15 | **En una guía de oficio, dónde vas lo dice tu habilidad**, no tu nivel («Restablecer» y «Leer mi avance») | 129 de 168 casos mal → 0 → **0** | `prueba_170_avance` |
| R16 | **El recuadro cumple en todas partes** (las dos vistas, cada ancho, cada guía): nada cortado, nada repetido, nada ya hecho | 249 textos cortados → 0 → **0** en 31 772 recuadros | `prueba_170_recuadro`, `prueba_170_azar` |
| R17 | **Tus metas largas (montura, oficio, objeto, oro) en el mismo recuadro**: qué toca, cuánto llevas, cuánto falta y su botón | 102 px de más → ≤ 75 → **61 px**; metas sin decir cuánto llevas → 0 → **0** | `prueba_170_plan`, `prueba_170_azar` |
| R18 | **Lo lejano, zona por zona**: lo que queda cerca de tu camino entra; lo demás se ofrece con su zona y sus minutos de ahora (entra solo si llegas a tenerlo de paso), y lo que dejaste no regresa | Entregas a 5 min o menos que se quedaban fuera: 1 → 0 → **0** | `prueba_170_ruta_mixta`, `prueba_170_azar` |

El análisis completo (sesgos, medidas y lo que decidí por ti): `docs/notas-1.7.0/ruta-y-recuadro.md`.

**Los cinco modelos**
- **Mapa ≠ Territorio:** el tiempo que dice Alfa es un mapa. Se mide por el camino (puertas, rampas, grifos) y no en
  línea recta, y la cifra de arriba es la misma del viaje. Tu ritmo real lo corrige mientras juegas.
- **Primeros principios:** H: una misión tiene tres momentos (tomarla, hacerla, entregarla) y un orden obligado entre
  ellos; lo demás es en qué orden pasas por los lugares. Eso se puede resolver casi exacto: no hace falta adivinar.
- **Segundo orden:** una ruta que se rearma a cada rato marea → solo cambia si ahorra 45 s o más, y lo dice. Si todo
  entra al recuadro, el recuadro crece → entran los botones y sale la tarjeta: hay menos cosas que antes.
- **Inversión:** falla si un botón se mueve en plena pelea (el juego lo bloquea), si una misión hecha regresa, si te
  manda 8 minutos por nada o si el recuadro brinca de tamaño. Cada caso tiene su prueba.
- **Círculo de competencia:** sabemos dónde está cada quien y cuánto se camina. No sabemos cuánto tardas en hacer una
  misión: se estima por lo que pide y se corrige con tu ritmo.

---

## Frente A — Anuncios con cara profesional

**Problema.** Proceso: anunciar cada versión en Discord y CurseForge. Síntoma (**H**): el cartel es el mismo dibujo con
otros textos; no enseña Alfa funcionando. Evidencia: `tools/cartel.py` (degradado, luna, lobo, 4 íconos). Impacto
(**I**): el anuncio no dice qué hace la función nueva ni se ve como un producto cuidado. Solución actual y límite: 4
puntos de 14 letras; no cabe un «busca este botón». Hipótesis de causa: el cartel se pensó como portada de versión, no
como explicación de una función.

| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| A1 | **Plantilla nueva** en `cartel.py`: cuadrada 1080×1080; fondo = captura propia del juego oscurecida; título grande con serifa; subtítulo blanco de una o dos líneas; 1-2 ventanas de Alfa con sombra; aro y globo «Busca este botón»; lobo de Alfa y «ALFA» abajo a la izquierda. **Una tarjeta por frente** (4 en el anuncio de la 1.7.0, Discord acepta varias imágenes en un mensaje) | Tarjetas por versión: 1 → 4 | `cartel.py --revisar`: textos que no se cortan, contraste, archivos que existen |
| A2 | **Letra con serifa libre** (OFL: Cinzel, Cormorant o EB Garamond) solo para carteles, en `marca/letras/` con su licencia; no viaja en el addon | — | `legal.py` revisa que tenga su OFL |
| A3 | **Fondos propios**: 6-10 capturas de Toxic con la interfaz oculta (Alt+Z) o elegidas de sus 127, recortadas y revisadas (sin nombres, reino ni chat), en `marca/fondos/` | Fondos listos: 0 → 6 | Revisión a mano + `legal.py` |
| A4 | **Capturas de las ventanas**: el banco pinta a 2× (`render(scale)`), recorta el borde y dice dónde quedó cada botón (nombre del marco en `BANCO_VOLCAR`) para poner el globo solo; volver a pintar las de la galería viejas | Capturas viejas en la galería: varias (1.4.2) → 0 | `galeria.py --revisar` |
| A5 | **JSON v2** (`titulo`, `subtitulo`, `fondo`, `capturas`, `llamada`), las versiones viejas siguen saliendo; `anunciar.py` arma el texto alternativo; `galeria.py` con el mismo estilo para CurseForge; `CLAUDE.md` paso 7 y `VERSIONES.md` al día | — | `prueba.py` arma el cartel de prueba |
| A6 | **Legal**: sección en `docs/LEGAL.md`: solo capturas propias; nada de arte oficial, logos de Blizzard ni texturas sacadas del juego; aviso de marcas; crédito de la letra; diseño propio (colores de Alfa, el lobo), no una copia del cartel que inspiró la idea | — | `legal.py` |

**Los cinco modelos**
- **Mapa ≠ Territorio:** el cartel es el mapa que ve la gente; tiene que enseñar Alfa de verdad, no prometer más.
- **Primeros principios:** H: cartel 3:2 con letra Inter; 127 capturas reales; el banco no trae arte del juego. I: «se
  ve profesional» = fondo real + interfaz real + un solo mensaje claro.
- **Segundo orden:** una plantilla fija hace que la gente reconozca a Alfa; la tentación de usar arte oficial trae
  riesgo legal (A6).
- **Inversión:** falla si una captura enseña nombres o chat, si un texto se corta (regla de Toxic), si la letra no es
  libre o si parece copia del otro addon.
- **Círculo de competencia:** sabemos armar la imagen; el gusto es de Toxic: se le enseñan 2 propuestas antes de
  adoptarla.

---

## Correcciones que salieron en la revisión
| # | Hallazgo (H) | Dónde se arregla |
|---|---|---|
| C1 | 4 contadores del oro de la sesión | E2 |
| C2 | 4 cuentas distintas del valor de un objeto | E1 |
| C3 | Precios guardados: 646 KB de 905 KB | E4 |
| C4 | Pedazo de fondo de 12,8 ms en `Precios.lua:187` (tope 8 ms) | E4 |
| C5 | Comisión, depósito, espera y desencantar de Forever sin confirmar | E3 |
| C6 | El origen de un objeto en su cuadro solo sale después de abrir la Enciclopedia (`analisis156`, globo) | M8 (carga fuera de combate) |
| C7 | La línea del cuadro de una criatura solo sale si los datos ya estaban cargados | M8 |
| C8 | El panel del jefe no se desplaza (8 objetos) | M3 |
| C9 | ~1 500 líneas de mazmorras que nunca corren en Forever y un comentario viejo | M10 |
| C10 | Capturas de la galería que dicen 1.4.2 | A4 |
| C11 | `docs/RED.md` da `q` como libre y `prueba_140_social` la usa | G3 (al elegir letra) |
| C12 | `Guaridas.lua:532` invita sin clic cuando tú prendiste «guarida abierta»: revisar contra la regla 7 | G5 |

## Baterías de pruebas nuevas
Cada una **falla con el código de hoy** antes del arreglo (`tools/falla_antes.py`), como pide la regla de Toxic.

| Batería | Qué cubre |
|---|---|
| `prueba_170_botin_datos` | D1-D4: tablas completas, lo aprendido (también en mazmorras), que no cargue al entrar ni en combate, su peso |
| `prueba_170_valor`, `_oro_sesion`, `_precios_peso`, `_usados` | E1-E5: una cifra en todas las pantallas, un contador, peso y tiempo de los precios |
| `prueba_170_puerta`, `_vender_momento`, `_publicar`, `_comprar`, `_hacer_oro`, `_vuelta_oro`, `_rastreador_pct` | E6-E12 |
| `prueba_170_plano`, `_plano_forever`, `_ficha_jefe`, `_ficha_criatura`, `_cuadro_criatura`, `_rutas_botin` | M2-M9: cada plano a cada zoom, secretos, combate |
| `prueba_170_rastreador_manada`, `_buscador`, `_grupo_rastreador`, `_lider` | G1-G6: 5 lobos simulados, facción, callados, permisos, instancias, freno, nada sin clic |
| `prueba_170_optimo`, `_ruta_mixta`, `_recuadro`, `_plan`, `_acciones`, `_avance`, `_opacidad`, `_en_pelea`, `_tareas`, `_azar` | R1-R18: el orden contra todas las combinaciones, lo que entra y lo que se ofrece, cada estado del recuadro en cada ancho y escala, lo entregado, la pelea |
| `tools/botin.py --revisar` (nuevo, en `prueba.py`) | D2: los % de botín |
| Guardián del valor (en `prueba.py`) | E1: falla si aparece otra fórmula del valor |
| `cartel.py --revisar`, `galeria.py --revisar` | A1, A4 |
| Las que ya revisan todo lo nuevo solas | `prueba_letras`, `prueba_botones`, `raton`, `globales.py`, `ajustes_vivos.py`, `mensajes.py`, `fabrica.py`, `red.py`, `legal.py`, `restringidas.py` |
| `prueba_170_dia.lua` | Un día de juego con los cuatro frentes juntos (como `prueba_140_dia`) |
| `docs/notas-1.7.0/pruebas-juego.md` | Lo que solo Toxic puede ver, frente por frente |

## Riesgos (Inversión: ¿cómo podría fallar la versión?)
| Riesgo | Señal | Freno |
|---|---|---|
| Repetir la 1.5.x: muchos cambios sin jugar | Errores nuevos en `/alfa errores` tras instalar | Un frente a la vez, punto de juego de Toxic al cerrar cada uno, nada se publica sin los cuatro |
| Más memoria o tirones | `/alfa rendimiento` peor que la base | Meta: pico ≤ 158,7 ms, fondo < 8 ms, memoria ≤ base + 5 MB solo con el botín abierto |
| Consejos de oro equivocados | La cifra no se parece a lo que ganas | E3 antes que E10; frescura a la vista; KPI de ±30 % |
| % de botín distintos en Forever | «Visto por ti» muy lejos de la base | Siempre «aprox.» + lo visto; lo aprendido manda tras 10 aperturas |
| Red saturada o mal usada | Frenos del servidor, quejas | Solo bajo pedido, 30 s entre búsquedas, nunca en instancias, regla 3 |
| Privacidad | Ubicación de alguien sin su permiso | Distancia solo de quien comparte; línea en «Lo que compartes» |
| Más avisos | Toxic: «hay mucho» | G1 reemplaza un aviso; E7 es uno por visita y se apaga |
| Legal en carteles | Captura con datos, arte oficial | A6 + revisión a mano |

## Cómo quedó (10/12/2026)

Los cinco frentes están hechos y probados en el banco. Detalle y medidas: `docs/notas-1.7.0/` (`economia.md`, `oro.md`,
`mazmorras.md`, `grupos.md`, `ruta-y-recuadro.md`, `carteles.md`). Lo que no se hizo como decía el plan:

- **M6 (paredes):** sigue aparcado. Lo decide Toxic después de entrar a una mazmorra.
- **M10 (limpieza):** se quitaron 435 líneas, no 1 500. El resto lo usan `Aprender.lua`, `Vuelta.lua` y siete pruebas.
- **G7 (buscador de grupos del juego):** solo la sonda; se decide con lo que diga el juego (T4).
- **E3, M1, T1 a T4:** esperan el juego (`docs/notas-1.7.0/pruebas-juego.md`).
- **A4:** 12 imágenes de la galería no tienen reemplazo nuevo.

## KPI de la versión (resumen)
| KPI | Base (10/12) | Meta |
|---|---|---|
| Dudas de diseño resueltas en el juego (T) | 0 de 4 | 4 de 4 |
| Criaturas con botín completo | 253 | 4 164 + aprendidas. **Hecho: 4 611** |
| Fórmulas del valor / contadores de oro | 4 / 4 | 1 / 1. **Hecho: 1 / 1** |
| Precios guardados / pedazo de fondo más largo | 646 KB / 12,8 ms | < 300 KB / < 8 ms. **Banco: 184 KB / 3 ms** (los precios); armar una vuelta de oro, 10 ms la primera vez. En el juego, por medir |
| Estimado de «Hacer oro» contra lo medido | sin medir | ±30 %. **Por medir en el juego**: cada vuelta guarda su cálculo y lo que ganaste |
| Vueltas de oro terminadas | no se anota | la mayoría. **Ya se anota** (las últimas 20) |
| Objetos a la vista por jefe | 8 | todos. **Hecho: 3 258 entre los 253** |
| Clics de «quiero grupo» a invitar | no existe | 2. **Hecho: 2** |
| Acciones bloqueadas / mensajes solos en canales públicos | 0 / 0 | 0 / 0. **Banco: 0 / 0**; los botones seguros, por confirmar en el juego |
| Pico de Alfa en la sesión | 158,7 ms | ≤ 158,7 ms |
| Tarjetas de anuncio por versión | 1 | 4. **Hecho: 5** (una más, de la ruta) |
| Tiempo de más de una ruta contra la mejor posible | +12,2 % | ≤ 2 %. **Banco: +2,2 %** |
| Botones sueltos y tarjetas encima de tu misión | 1 a 4 / 1 | 0 / 0. **Hecho: 0 / 0** |
| Lo entregado sigue saliendo | hasta la siguiente entrega | < 1 s. **Hecho** |

## Orden de trabajo
| Fase | Qué | Quién / cuándo |
|---|---|---|
| 0 | Dudas de abajo + T1-T4 | Toxic, una sesión |
| 1 | D1-D4 (datos) | Yo, mientras Toxic hace la fase 0 |
| 2 | E1-E5 (correcciones) → E6-E12 | Yo; punto de juego de Toxic al cerrar |
| 3 | M2-M10 según T1 | Yo; punto de juego (entrar a una mazmorra) |
| 4 | G1-G7 según T3/T4 | Yo; punto de juego (con alguien que use Alfa) |
| 5 | A1-A6 (solo herramientas; puede ir en paralelo) | Yo arma; Toxic elige fondos y estilo |
| 6 | R1-R18 (ruta y recuadro), pedidos tras jugarla | Yo; punto de juego al instalarla |
| 7 | Cierre: `prueba.py` en «todo bien», rendimiento contra la base, textos en 10 idiomas (`textos.py generar`), manual, nota en `Novedades.lua`, CHANGELOG en los dos idiomas, cartel nuevo | Toxic la juega completa → publicar |

## Prueba MAPA
- **Mis hechos:** todo lo marcado **H** sale del código revisado el 10/12 y de `Alfa_Nucleo.lua` de ese día.
- **Admito lo que no sé:** si la posición funciona dentro de las mazmorras de Forever (H7), la comisión real de la
  subasta, cuántos jugadores con Alfa hay conectados a la vez, si el buscador de grupos de Forever lista misiones, y qué
  tanto se parecen los % de las bases a los de Forever.
- **Pido que me cuestione:** las dudas de abajo.
- **Aporto contexto:** la tabla «Lo que hay hoy»: la mitad de lo que se pidió en mazmorras ya existe, y en economía el
  problema principal es que lo que existe está repartido y no cuadra entre pantallas.

## Dudas para Toxic
**Contestadas el 10/12:** 4, título **dorado**; 5, los **7 fondos** de tus capturas. Quedan la letra más gruesa y el marco de
la galería (`docs/notas-1.7.0/pruebas-juego.md`, al final).

1. **Número:** la 1.6.2 (destrabar y vetas en minas) ya está hecha y no se ha publicado. ¿Sale sola primero, después de
   que la juegues, y esto es la 1.7.0? (Recomendado: así la 1.6.2 no espera semanas ni carga con el riesgo de esta.)
2. **Grupos:** ¿qué es lo más difícil hoy al estar en grupo: encontrar gente, invitar, saber cómo va cada quien o
   repartirse las misiones? ¿La distancia en yardas (solo de quien comparte su ubicación) o solo «misma zona / otra
   zona»? ¿El número en el rastreador reemplaza el aviso «X también hace Y»?
3. **Plano:** ¿entras a una mazmorra antes de decidir si se le ponen paredes (lo aparcado)?
4. **Cartel:** ¿bajo una letra con serifa libre (Cinzel o Cormorant, licencia OFL)? ¿Título dorado como en la idea, o
   con el verde de Alfa?
5. **Fondos:** ¿tomas 6-10 capturas con Alt+Z en lugares bonitos, o te propongo de tus 127?
6. **Oficios y oro:** ¿va que «Mis oficios» abra con las tres preguntas (vender, comprar, hacer oro)? Los nombres del menú
   no cambian.

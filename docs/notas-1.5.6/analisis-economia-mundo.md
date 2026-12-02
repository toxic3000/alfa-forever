# 1.5.6: análisis de economía y mundo

Área: Bolsas, Comercio y oficios, Recolección, Pesca, Enciclopedia, el mapa de Alfa y el minimapa, y Comodidades.

**Cómo se midió.** Build propio (`ALFA_DIST=dist156-economia-mundo`), `perfil.lua`, `perfil_paginas.lua` y `medir_entrada.lua` con `BANCO_PERFIL=1 BANCO_FIEL=1`, y 25 escenas nuevas `tools/banco/analisis156_economia-mundo_*.lua` (lista al final). También se leyó el WTF de Toxic, solo para sacar cifras.

**Los tiempos son del banco (Lua 5.1 de lupa):** sirven para comparar, no son los milisegundos del juego. Las escenas que reproducen un bug **fallan a propósito con el código de hoy**.

## 1. Resumen

1. Hay **tres bugs que ya afectan a Toxic**:
   - «Limpiar mapa» apaga los nodos del **minimapa** y los deja guardados en `false`. Hoy su minimapa no enseña ni hierbas ni minas.
   - El mismo clic mete ~25 capas en «Lo más usado».
   - Su personaje sale **dos veces** en Bolsas, y el globo de cada objeto **suma de más**.
2. **Primer comerciante de la sesión: tirón de ~200 ms y 22 MB de basura.** `Me.Basura` pregunta «¿está protegido?» antes de mirar si el objeto es gris, y eso arma el índice entero de misiones. La segunda visita cuesta 1 ms.
3. **Mapa:**
   - Con hierbas y minería, el mapa enseña **0 minerales**: el tope de 320 pines se llena en el orden de la lista, no por cercanía.
   - Cada vez que se abre, la recolección cuesta **9 ms + 4,8 MB** en un solo cuadro; la primera vez, **24 ms + 16 MB**.
4. **Enciclopedia:** «Preparando…» tarda **~6 s** (2,9 s de CPU y **143 MB** de basura) cada sesión. Además, «De dónde sale» **no sale en el globo** hasta que abres la Enciclopedia, aunque viene prendido de fábrica.
5. **Hay mucho hecho dos o tres veces:**
   - 4 bucles de venta y 2 «Reponer»;
   - 2 guías de oficio y 2 de pesca;
   - 3 motores de minimapa y 3 cuentas de XP/h;
   - «Tu grupo», tesoros y barcos dos veces en el mapa;
   - 16 funciones propias para quitar acentos.

   Además, 15 ajustes que se ven en los globos **no tienen página**. Juntar cada pareja en una sola cosa es lo que más se va a notar como «Alfa está más limpia».

## 2. Base medida

| Qué | Primera vez | Otra vez | Fuente |
|---|---|---|---|
| Página Bolsas | 39,7 ms · 5,8 MB | 24,9 ms | `perfil_paginas.lua` |
| Página Mundo | 32,0 ms · 5,6 MB | 13,9 ms | ídem |
| Página Pesca | 31,3 ms · 6,1 MB | 25,3 ms | ídem |
| Página Comodidades | 29,1 ms · 5,1 MB | 7,2 ms | ídem |
| Página Comercio | 27,5 ms · 6,2 MB | 16,0 ms | ídem |
| Página Enciclopedia | 18,1 ms · 1,8 MB | 17,1 ms | ídem |
| Página Recolección | 14,1 ms · 2,9 MB | 9,3 ms | ídem |
| Bolsa con 0 / 60 / 120 objetos | 15 / 27 / 32–42 ms | 1 / 3 / 4 ms | `_bolsas.lua` (`ANALISIS_N`) |
| Mapa de Alfa (la llamada) | 6 ms | — | `_mapa.lua` |
| Mapa: recolección al pintar | 24 ms · 16 MB | 9 ms · 4,8 MB (cada apertura) | `_mapa.lua` |
| Primer comerciante | 173–263 ms · 22 MB | 1 ms | `_comercio.lua`, `_comercio_indice.lua` |
| Enciclopedia «Preparando…» | 2 869 ms de CPU · 143 MB · 368 cuadros | — | `medir_entrada.lua` con `MEDIR_ABRIR=enciclopedia`; `_enciclopedia_tareas.lua` |
| Basura en reposo (mapa cerrado, 60 s) | 4,73 MB/min en total; **~1,73 MB/min de esta área** (37 %) | — | `perfil.lua` «RELOJ» |

### Uso real (WTF de Toxic, solo cifras)

- **«Lo más usado» (`bienvenida.usados`):** 35 claves.
  - 25 son capas con n = 3 y el **mismo segundo**: es el bug del hallazgo A2.
  - Ninguna es de Bolsas ni de Comercio.
- **Pesca:** 14 sesiones y 405 capturas. La última pestaña abierta fue «guía» y las metas están cerradas (`metasCerrada`).
- **Recolección:** 11 sesiones, 144 recolectados y 47 nodos aprendidos en 9 mapas.
- **Bolsas:** 11 sesiones; 2 registros de personaje para un solo personaje (A4).
- **Comercio:**
  - `semana` tiene 129 entradas.
  - `reponerVistos = 3` con `reponer = {}`: la pregunta salió 3 veces y nunca se contestó.
  - `comercio` pesa **646 KB de los 905 KB** de `AlfaNucleoDB`; los precios por reino, 494 KB (tope de 4 000 objetos).
- **Enciclopedia:** 12 recientes. **Marcadores del mapa:** 1.
- **Comodidades:** prendió 15 `qol` que vienen apagados y apagó 4 de las 5 recomendadas.
- **Errores anotados en el juego (`/alfa errores`):** ninguno de esta área. Los 6 que hay son de la 1.3.7–1.3.9.

## 3. Hallazgos, por impacto visible

Formato: **Hoy** (qué nota el jugador) · **Evidencia** · **Propuesta** · **Después** (cómo se notará) · **Esfuerzo / riesgo**.

### A. Se nota en la primera hora

**A1. Tirón al hablar con el primer comerciante de la sesión**
- **Hoy:** el juego se congela un instante al abrir el primer comerciante. También pasa la primera vez que las bolsas bajan a 2 casillas libres (`Comodidades/EspacioBolsas.lua:62`).
- **Evidencia:**
  - En `Comodidades/Mercader.lua:104`, `Ca.Protegido(id)` va **antes** de mirar la calidad (`:106`). Así, cada objeto de las bolsas pasa por el protector «misión»: `Bolsas/ParaMisiones.lua:221` → `Pm.PideMision:207` → `AD.PideObjeto`.
  - `AD.PideObjeto` arma `indices()` de un jalón (`Alfa_Nucleo/DatosPropios.lua:1170`, 4 433 llamadas a `AD.Mision`).
  - Escena `_comercio.lua`: `Mercader.AlAbrir` tarda 196–263 ms y genera 22–23 MB. La segunda visita, 1 ms.
  - Escena `_comercio_indice.lua`: el primer `Protegido`, 173 ms.
- **Propuesta:**
  - (a) Mirar primero si el objeto es gris o tiene la marca de basura, y solo entonces `Protegido`.
  - (b) Que el protector «misión» devuelva nil si los índices no están listos y los pida para después; Mercader ya cuida los objetos de misión y los que pide tu diario.
  - (c) Armar los índices en lotes con `N.AlLibre` tras entrar.
- **Después:** el primer comerciante cuesta lo mismo que el segundo (~1 ms).
- **Esfuerzo / riesgo:** S / bajo.

**A2. «Limpiar mapa» apaga la recolección del minimapa y ensucia «Lo más usado»**
- **Hoy:**
  - Un clic en «Limpiar mapa» (en el mapa de la M o con `/alfa limpio`) y desaparecen todas las minas y hierbas **del minimapa**. En la página Recolección, los tipos salen apagados.
  - Además, la tarjeta «Lo más usado» de Ajustes se llena de capas que el jugador nunca tocó a mano: «Tus entrenadores», «Peligros», «Por descubrir», «Comida, agua y reparación»…
- **Evidencia:**
  - `Capas.PonerLimpio` (`Alfa_Mundo/Capas.lua:228-262`) suprime cada capa.
  - Para la recolección, el `alCambiar` de la capa (`Alfa_Recoleccion/Recoleccion.lua:41-45`) guarda `N.Set(ID, tipo, false)`, y `R.TipoActivo` (`Nodos.lua:686`) es el **mismo filtro para el mapa y el minimapa**.
  - Escena `_recoleccion_limpio.lua`: los grupos visibles pasan de 61 a 0.
  - **El WTF de Toxic está así ahora mismo:** `mundo.limpio = true` y `settings.recoleccion.{mineria,hierbas,pesca,tesoros} = false`.
  - En «Lo más usado», cada `PonerAjuste` de `PonerLimpio` cae dentro de los 0,5 s de `N.PidioJugador`, y `Usados.lua:152-156` cuenta cada uno como pedido del jugador.
  - Escena `_mapa_usados.lua`: 3 × `/alfa limpio` = 18 claves anotadas. En el WTF hay 25 claves con n = 3 y el mismo `t`.
- **Propuesta:**
  - Que el modo limpio esconda solo el mapa (`Capas.Activa(e, "mapa")`), sin tocar el filtro del minimapa ni lo guardado.
  - En Usados, anotar solo `mundo.limpio`: una bandera mientras corre `PonerLimpio` (o `Us.Callar(fn)`).
  - Una migración que:
    - vuelva a prender `recoleccion.*` si están en `false` por una supresión;
    - borre de `usados` los lotes de más de 5 claves con el mismo `t`.
- **Después:** el minimapa vuelve a enseñar lo que recolectas, y «Lo más usado» enseña lo que de verdad tocas.
- **Esfuerzo / riesgo:** S / bajo.

**A3. El mapa no enseña minerales si recolectas hierbas y minas**
- **Hoy:** al abrir el mapa sobre ti (zoom 7) se dibujan 160 hierbas, 117 tesoros, 18 salidas, 13 bancos de peces y **0 minerales**. Había 1 041 puntos de minería publicados.
- **Evidencia:**
  - `Alfa_Mundo/Marcas.lua:52` fija `MAX_PINES = 320`.
  - `dibujarCapa` (`:415-434`) corta en el orden de la lista, no por cercanía.
  - Las capas de los módulos se recorren al revés (`:486-490`).
  - `soloProfesiones` (`Recoleccion/Nodos.lua:707`) solo esconde lo que no recolectas; herboristería + minería, la pareja más común, cae justo aquí.
  - Escena `_mapa.lua`, pasos «pines por capa» y «DIBUJADOS».
- **Propuesta:**
  - Una cuota por capa y, dentro de cada capa, los más cercanos al centro de la vista.
  - Los tesoros (no dependen del oficio) después.
  - Agrupar según el zoom: hoy la rejilla es fija, `CELDAS = 28` (`MapaMundo.lua`).
- **Después:** hierbas y minas repartidas alrededor de ti.
- **Esfuerzo / riesgo:** S-M / bajo.

**A4. Tu personaje sale dos veces y el globo cuenta de más**
- **Hoy:**
  - En «Tus personajes», Toxic aparece dos veces (una con nivel 32).
  - El globo de un objeto dice «Tienes 17 (Lobato: 12 en bolsas, Lobato: 5 en bolsas)», sumando bolsas y banco de hace 8 días.
- **Evidencia:**
  - En el WTF, `bolsas.personajes` tiene dos claves para el mismo personaje: una con reino y otra con reino vacío, de 8,4 días antes. Lo mismo pasa con `comercio.recetas` («Nombre-?», 6,8 KB).
  - Forever da el reino vacío, `N.Reino` lo supone (`seguro = false`) y `Bolsas/Datos.lua:91` devuelve la clave sin juntar.
  - `D.JuntarDuplicados` (`:186-188`) se salta al personaje actual porque solo fija `clave` con un reino seguro.
  - Escena `_bolsas_duplicado.lua`: falla hoy con «2 registros» y «Tienes 17 (… 12 …, … 5 …)».
- **Propuesta:** con un reino supuesto, juntar la clave «Nombre-» si es la única candidata que pasa `esElMismo` (clase, facción). Lo mismo con «-?» de Comercio.
- **Después:** un solo personaje y cuentas correctas en cada globo.
- **Esfuerzo / riesgo:** S / bajo (las guardas ya existen).

**A5. «De dónde sale» no aparece en el globo hasta abrir la Enciclopedia**
- **Hoy:** `lookup.tooltip` viene prendido, pero el globo de un objeto no dice nada en toda la sesión hasta que el jugador abre la Enciclopedia.
- **Evidencia:**
  - `Alfa_Enciclopedia/GloboOrigen.lua:92` exige `M.ObjetosListos()`, y `Alfa_Datos_Objetos` solo lo carga la ventana.
  - Escena `_enciclopedia_globo.lua`: antes de abrirla, 5 objetos dan 0 líneas; después, 2 líneas cada uno.
  - Costo de cargarlo antes (escena `_enciclopedia_objetos.lua`): 8 ms y +1,9 MB vivos; el primer globo, 74 ms (arma el índice); después, 4,3 ms por globo.
- **Propuesta:**
  - Cargar `Alfa_Datos_Objetos` con `N.AlLibre` 20–30 s después de entrar, fuera de combate, con el índice armado en pedazos.
  - Guardar las líneas por id de objeto.
- **Después («ah, mira esto»):** cada objeto dice «Lo suelta X · Zona · 12 %» sin hacer nada.
- **Esfuerzo / riesgo:** S / bajo (~2 MB más de memoria).

**A6. La Enciclopedia tarda ~6 s en «Preparando…» cada sesión**
- **Hoy:** al abrirla, la lista tarda en llegar. Los objetos se pueden buscar desde el cuadro ~60, y la cola termina en el cuadro 368 (~6 s a 60 fps).
- **Evidencia:** `medir_entrada.lua` con `MEDIR_ABRIR=enciclopedia` da 2 869 ms de CPU y 142 643 KB asignados. Escena `_enciclopedia_tareas.lua`:

  | Tarea | Tiempo | Basura | Nota |
  |---|---|---|---|
  | `registros` | 647 ms | 73,5 MB | 192 cuadros; índices al revés de 17 718 objetos, `Catalogo.lua:437-472` |
  | `cat:objeto` | 556 ms | 11 MB | |
  | `cat:pnj` | 214 ms | 14,6 MB | |
  | `misiones` | 157 ms | 30 MB | |
  | `cat:raro` | 162 ms | 10 MB | |

  - Además, los nombres que se piden al juego disparan 1 733 eventos de datos de objeto que despiertan a otros módulos (`Mazmorras/PinJefe.lua:702` ×3 466, `Comodidades/Calidad.lua:237`).
- **Propuesta:**
  - Corto plazo (S-M): armar `registros` solo cuando un filtro de nivel o «Puedo usar», o una ficha, lo pide.
  - Fondo (L, «ideas grandes»): precalcular los índices en `tools/datos.py` y llevarlos dentro de `Alfa_Datos`.
- **Después:** la lista sale en menos de 1 s.
- **Esfuerzo / riesgo:** S-M / bajo; L / medio (formato de datos nuevo, `legal.py --huellas`).

**A7. Abrir el mapa tiene un tirón por la recolección**
- **Hoy:** cada M cuesta un cuadro pesado. La primera vez con recolección, 24 ms (peor cuadro 20–22 ms) y 16 MB de basura. Luego, 9 ms y 4,8 MB en cada apertura.
- **Evidencia:**
  - Al cerrar el mapa se tira lo armado: `porZona[tipo] = nil` (`Alfa_Recoleccion/MapaMundo.lua:158-161`).
  - `ALFA_VENTANA` llama a `MM.Vigilar` y a `Refrescar` en el mismo cuadro (`:167-188`).
  - Se publican ~2 900 puntos para solo 320 lugares.
  - Cada pin nace con 5 texturas y 3 textos (`Alfa_Mundo/Pines.lua:233-263`): 2 850 objetos nuevos.
- **Propuesta:**
  - Conservar `porZona` en la sesión; invalidarlo solo si cambian los nodos o el filtro.
  - Publicar solo las celdas a la vista más un margen.
  - Armar en los cuadros siguientes con `N.Tarea`.
  - Crear insignia, rumbo, nombre y aro solo cuando se usan (de 9 objetos por pin a ~4).
- **Después:** la M abre sin tirón.
- **Esfuerzo / riesgo:** M / bajo-medio.

**A8. Al vender, ruido en el chat y sin «deshacer»**
- **Hoy:** cada visita al comerciante deja dos líneas («Vendí 6 cosas que no te servían por 41c», «Reparé tu equipo por 45p») y a veces un aviso más de reponer. La venta automática no ofrece «Ver lo que vendí / Recomprar»: eso solo lo tiene el camino manual (`Comercio/Grises.lua`, `Gr.Vendido`/`Gr.Recomprar`).
- **Evidencia:** hay cuatro bucles de venta con las mismas constantes (6 ranuras cada 0,2 s) y tres frases finales distintas:
  - `Comodidades/Mercader.lua:38`;
  - `Comercio/Grises.lua:35`;
  - `Bolsas/Lotes.lua:29` (lo usan `Sugerencias.lua:335` y Acomodar);
  - `Bolsas/Sobra.lua:168`.
  - Buscar «vender gris» en Ajustes da 3 resultados en 3 páginas.
- **Propuesta:**
  - Un solo vendedor, `AlfaComodidades.Vender(lista, motivo)`.
  - Una sola línea o tarjeta: «Vendí 6 grises (+41c) · Reparé (−45p) · Repuse 17 de agua (−4p)», con «Ver / Recomprar».
- **Después («ah, mira esto»):** hablar con un comerciante se siente instantáneo y limpio.
- **Esfuerzo / riesgo:** S-M / bajo.

**A9. 15 líneas de los globos que no se pueden apagar desde ninguna página**
- **Hoy:** el jugador ve en los globos líneas de Alfa que no encuentra cómo quitar:
  - el avance de la misión («Matar Kobold 3/10»);
  - «De dónde sale»;
  - «+12 % · Cabeza» y «La mejor elección»;
  - «[12]» antes del título de las misiones;
  - «¿Lo recompras?» y los avisos de misiones con tiempo.
- **Evidencia:**
  - Escena `_comodidades_donde.lua`: «NO SALE EN NINGUNA PÁGINA» para estas claves:
    - `qol.questDB`, `qol.questTooltips`, `qol.questLevels`, `qol.questSellWarning`, `qol.questTimerAlerts`;
    - `lookup.tooltip`, `lookup.mounts`;
    - `gear.enabled`, `gear.tooltip`, `gear.bagArrows`, `gear.pickTooltip`, `gear.rewards`, `gear.useBags`, `gear.minUpgrade`, `gear.hideForPawn`.
  - Las secciones sí están escritas (`Comodidades/Opciones.lua:192-215`), pero `Op.Registrar` (`:237-246`) solo deja pasar las claves de `Ca.PROPIAS` (`Calidad.lua:96-112`).
  - Los `gear.*` se quedaron sin página desde la 1.5.0 (`Alfa_Builds/Puntaje.lua:196`).
- **Propuesta:** aceptar esas claves en `Op.Registrar` y dar a `gear.*` una sección en Misiones > Recompensas y equipo.
- **Esfuerzo / riesgo:** S / bajo.

### B. Confunde o sobra

**B1. Pesca: dos guías, y la de la ventana de Pesca es la vieja**
- **Hoy:**
  - En Pesca > Guía, «Sigue subiendo» da una lista fija de 5 a 12 zonas de **las dos facciones**, sin «Llévame».
  - Rutas ya tiene «Pesca 1-300» (1.5.5): la mejor agua para tu facción y habilidad, con flecha y tiempo.
  - «Qué pica aquí» dice «Aún no pescas aquí…» en cualquier agua nueva (`Pesca/Aqui.lua:149`).
- **Evidencia:**
  - `M.TRAMOS` (`Alfa_Pesca/Datos.lua:202-211`) todavía dice «la habilidad que pide cada agua no está en los datos». Desde la 1.5.0, `AD.Pesca(area)` da `pide`, `seguro` y qué sale con su % (360 áreas, 138 peces).
  - `zonasDe` (`Pesca/Guia.lua:279`) no filtra por facción.
  - Ningún archivo de `Alfa_Pesca` llama a `AD.Pesca` ni a `AlfaRuta.GuiaOficio(356)`.
  - La tabla de cebos está dos veces: `Pesca/Datos.lua M.CEBOS` y `Rutas/OficiosDatos D.CEBOS`.
- **Propuesta:**
  - «Tu siguiente paso» toma el agua de `OficiosPesca`, con «Llévame» y «Abrir la guía Pesca 1-300»; quitar `TRAMOS`.
  - «Qué pica aquí» lee `AD.Pesca`: «Aquí pica: Pargo 60 %, Bagre 39 % · pide Pesca 130; con tu 120 se escapan ~15 de cada 100». Tus capturas mandan en cuanto las haya.
- **Después («ah, mira esto»):** el agua te dice qué pica antes de lanzar.
- **Esfuerzo / riesgo:** S-M / bajo.

**B2. Los datos fijos de Pesca vienen del Codex del motor viejo (1.1.0) y están incompletos**
- **Hoy:** «todo lo que se pesca en Forever» no enseña 66 cosas que los datos de Alfa sí conocen.
- **Evidencia:**
  - La cabecera de `Alfa_Pesca/Datos.lua:1-20` dice que `CATALOGO`, `RECETAS`, `BANCOS` y `MISIONES` salieron «del Codex del motor». El último cambio es `edf6f35` (1.1.0).
  - El `CATALOGO` tiene 106 ids y `AlfaDatos` (pesca) 138: 72 en común, 66 solo en AlfaDatos y 34 solo en el catálogo.
  - Esto también toca la regla de `docs/LEGAL.md` (nada de datos de otros addons), aunque sean solo ids.
- **Propuesta:** rearmar esas listas desde `tools/datos.py` / `AlfaDatos` y actualizar la cabecera.
- **Esfuerzo / riesgo:** S-M / bajo.

**B3. Al prender el modo pesca salen tres ventanas de golpe**
- **Hoy:** la ventana «Antes de pescar», la barra y la ventanita de metas aparecen juntas. Toxic cerró las metas (`metasCerrada = true`).
- **Evidencia:**
  - Escena `_pesca_primera.lua`: con caña, lombrices y Pesca 120 se abren Previa + Barra + Metas.
  - `pesca.metaDia` viene prendida y siempre deja «una meta» (`Pesca/Metas.lua:283-286`).
  - Lo bueno: de ahí a lanzar son 1 clic («A pescar») + 2 toques de Espacio.
- **Propuesta:**
  - La meta del día como una línea dentro de la barra; la ventanita, solo con metas propias.
  - La Previa, una vez por sesión, o si cambiaste de caña o de cebos.
- **Esfuerzo / riesgo:** S / bajo.

**B4. Reponer existe dos veces, y las dos vienen prendidas**
- **Hoy:**
  - Comodidades tiene el botón «Reponer (X)» bajo el comerciante (`qol.restock`, `Calidad.lua:57`, lista en `AlfaCharDB.qol.restock`, `/alfa restock`).
  - Comercio tiene el aviso «¿Reponemos lo de siempre? · Comprar» (`comercio.reponer`, `Comercio/Reponer.lua`, su propia lista, `/alfa comercio reponer`).
  - Con el mismo objeto en las dos listas salen los dos a la vez. Un grep no encuentra ningún cruce entre ellas.
- **Propuesta:** una sola lista (la de Comercio, que aprende sola) y una sola salida (el botón bajo el comerciante; el aviso, solo la primera vez). Una migración pasa las cantidades de `qol.restock`.
- **Esfuerzo / riesgo:** M / medio (migrar listas).

**B5. Dos guías de oficio de 1 a 300 que no dicen lo mismo**
- **Hoy:** Comercio > Oficios (`VentanaOficios`) pinta `Comercio/OficiosDatos.lua` (escrita a mano en la 1.2.9). 17 de sus 91 tramos son texto genérico, como «Prendas de lana que te enseñe tu instructor»: 658 puntos de habilidad sin receta concreta. La guía buena (Rutas `Oficios*`, la receta más barata por punto) sale solo como el botón «Guíame paso a paso» (`VentanaOficios.lua:321-325`).
- **Propuesta:** que la ventana pinte los tramos de la guía de Rutas (una sola fuente) y retirar los genéricos. Hay que armarla en tiempo libre o con espera: la guía de Rutas cuesta 86 ms y 17 MB la primera vez, contra 23 ms de `VentanaOficios` (escena `_comercio_ventanas.lua`).
- **Esfuerzo / riesgo:** M-L / medio.

**B6. El mapa está demasiado cargado y tiene capas repetidas**
- **Hoy:** 52 capas en 13 grupos, 36 prendidas de fábrica (escena `_mapa_capas.lua`). Toxic juega en Modo limpio (19 ajustes en «antes», 8 capas en «suprimidas»).
- **Repetidas:**
  - **«Tu grupo» ×2** (`esencial.grupo` y `manada.grupo`): cada compañero sale como punto y como pin con nombre (escena `_mapa_grupo.lua`).
  - **«Tesoros» ×2:** `raros.tesoros` y `recoleccion.tesoros`.
  - **Barcos ×2:** `viaje.barcos`/`maps.docks` y `rutas.barcos`. En el mapa del juego, 12 de 12 pines están encimados a menos de 60 yd (escena `_mapa_duplicados.lua`).
  - Grupos con nombres casi iguales: «Viajes», «Viaje y servicios», «Entradas y salidas».
  - Las capas se prenden en 4 lugares: panel Capas, leyenda de Buscar, página Mundo y lupa del mapa del juego.
- **Falta en el mapa de Alfa:** la cuenta atrás de los barcos. `Bc.Pintar` solo corre con `WorldMapFrame` abierto (`Rutas/Barcos.lua:211-217`), y ahí arma la lista entera cada segundo: 1 057 KB/min.
- **Propuesta:**
  - Fundir cada pareja; la insignia con la cuenta atrás pasa a `maps.docks`, en los dos mapas.
  - Unos 6 grupos.
  - Una fábrica más limpia (por ejemplo, «Salidas de zona» desde zoom 9).
- **Después:** un mapa que se lee sin tener que usar el Modo limpio.
- **Esfuerzo / riesgo:** S-M / bajo.

**B7. La página Comodidades no se puede recorrer**
- **Hoy:** 12 pestañas, y la vista propia mide **4 888 px** en una ventana de ~700 px (unas 7 pantallas). Son 159 ajustes en total.
- **Evidencia:** escenas `_comodidades_pagina.lua` y `_comodidades_alto.lua`.
  - «Mercaderes» tiene 1 ajuste, que además es copia de Guía > Automático («Recordar al instructor»).
  - Vender y reparar están en otra pestaña, «Comerciantes».
  - Siete pestañas tienen ≤ 3 ajustes.
  - El minimapa está repartido: 7 filas en la vista propia y 2 en su pestaña.
- **Propuesta:** unas 6 pestañas (Comerciantes y bolsas · Misiones · Viajes · Social y chat · Pantalla · Sonidos), partir la vista propia entre ellas y quitar la copia.
- **Después:** cada cosa a 2 clics.
- **Esfuerzo / riesgo:** M / medio (toca `add()` de `motor/Alfa/UI/Options.lua`).

**B8. Buscar «dónde se consigue X» cuesta 4 clics y una espera**
- **Hoy:**
  - Desde las bolsas, Alt+clic = 1 clic (bien).
  - Si el objeto no está en tus bolsas: minimapa → buscar → escribir → «Buscar en la Enciclopedia» → esperar A6 → la fila.
- **Evidencia:**
  - «Buscar en todo Alfa» solo cubre misiones, raros y PNJ, no objetos (`motor/Alfa/UI/Options.lua:2008-2012`).
  - Ningún `Bindings.xml` tiene tecla para la Enciclopedia.
  - El texto de ayuda promete «en español o en inglés» (`Enciclopedia/Ventana.lua:1549`), pero desde la 1.5.0 el catálogo solo guarda el nombre local (`Catalogo.lua:304-308`): «linen cloth» no encuentra nada en esMX.
  - Hay 7 382 PNJ y 4 433 misiones que dependen de que el juego diga su nombre. Se aprenden solo con la ventana abierta (`Nombres.lua:24-29`), a ~8 por segundo. Con un cliente nuevo, «Hogger» puede dar 0 resultados sin explicar por qué.
- **Propuesta:**
  - Una tecla «Enciclopedia».
  - Objetos dentro de «Buscar en todo Alfa» (con los datos de A5): 2 clics.
  - Corregir el texto de ayuda.
  - Con 0 resultados y nombres pendientes, decir «aún aprendo nombres (X de Y)».
- **Esfuerzo / riesgo:** S / bajo; aprender nombres en segundo plano, M / medio (consultas al servidor, ver en el juego).

**B9. Bolsas casi llenas: dos avisos y cinco ajustes**
- **Hoy:** con 4 libres sale el aviso de Bolsas «Lo primero que puedes soltar…»; con 2, además el botón flotante `AlfaBagButton` de Comodidades. Cada uno elige «lo que menos vale» a su manera.
- **Evidencia:**
  - `Bolsas/Sugerencias.lua:446-456` (`bolsas.avisoLibres = 4`).
  - `Comodidades/EspacioBolsas.lua` (`qol.bagSpace`, `bagsLow = 2`); el botón no pasa por `dichosSesion["bolsasLlenas"]`.
  - Son 5 ajustes en 2 páginas: `bolsas.avisoLleno`, `avisoLibres`, `avisoCasiLleno`, `qol.bagSpace`, `bagsLow`.
  - Escena `_bolsas_llenas.lua`.
- **Propuesta:** una sola voz: el botón como acción del aviso, un umbral y el mismo criterio.
- **Esfuerzo / riesgo:** S-M / bajo.

**B10. La página Comercio sin precios de subasta repite el mismo número 3 veces**
- **Hoy:** con `extra == 0` salen «Si sigues los consejos ganas X», la tarjeta «Si sigues los consejos X» y «Si vendes todo al comerciante X» (`Comercio/Pagina.lua:233, 279-292`; `shot-paridad-pagina-comercio.png`). Es el caso de todo el que aún no escanea la subasta.
- **Propuesta:** con `extra == 0`, una sola tarjeta y «Escanea la subasta para ver cuánto más ganarías».
- **Esfuerzo / riesgo:** S / bajo.

**B11. Otros detalles que confunden**
- **La tarjeta «Enciende las comodidades recomendadas» nunca deja de pedir** (`Comodidades/Pagina.lua:280-293`). Toxic apagó 4 de 5 a propósito y la tarjeta sigue diciendo «1 de 5». Propuesta: un apagado tuyo cuenta como decidido, más «No, gracias». S.
- **Tres cuentas distintas de XP/h:** `Comodidades/Experiencia.lua` (15 min), `Inicio/Sesion.lua` (900 s activos) y `Comodidades/Info.lua` (promedio de la sesión). La barra, Hoy y `/alfa xp` dan números distintos. Propuesta: `N.Experiencia` único, como `N.Viaje.Segundos` en la 1.5.5. El oro de la sesión tiene 4 cuentas (Info, Inicio, Bolsas `Sesion`, Comercio `OroHora`). S-M.
- **El minimapa cambia sin preguntar:** vienen prendidos de fábrica `comodidades.minimapa`, `minimapaCuadrado`, `minimapaBotones` y `minimapaMenu`. El asistente solo pregunta el estilo (`Bienvenida/Pasos.lua:126`), y Toxic apagó `minimapa`. Propuesta: una fila en ese paso, sin cambiar el valor de fábrica. S.
- **Gestos que nada enseña:** Alt+clic derecho = candado; Alt+clic en el comerciante = comprar una pila; Mayús al abrir el comerciante = no vender. Bolsas y Comercio tienen 0 `AlfaLya.Ensenar`. La cabecera de la bolsa tiene 11 controles; a 10 columnas, 3 quedan solo con ícono (`Bolsas/Ventana.lua:447, 477-530`). Propuesta: una pista de una sola vez por gesto, más Lya. S.
- **Dos interruptores para «Ponte esto»:** `qol.wearOffer` y `bolsas.ponteEsto`.
- **La tarjeta de Desuello** lleva de botón secundario «Instructor de Minería» (`Recoleccion.lua:267`).
- **7 controles declarados dos veces** en `Pesca/Pagina.lua`: gana la primera fila, sin la jerarquía de padre e hija.

### C. Fluidez de fondo (se siente como micro-tirones)

**C1. Basura constante con el mapa cerrado y quieto: ~1,73 MB/min de esta área**
- **Evidencia:** `perfil.lua`, «RELOJ 60 s»:
  - `mundo.lineaJuego` (882 KB/min): `LineaJuego.lua:451` hace que `Trayecto` **rearme la ruta entera cada 2 s** (`Trayecto.lua:387-389`; `armarRuta` crea una tabla por punto, `:356-377`) aunque no cambió.
  - `mundo.pines.minimapa` (316 KB/min) y `recoleccion.minimapa` (313 KB/min): son **tres motores de minimapa** (`Pines.lua:1197-1232`, `Recoleccion/Minimapa.lua`, `LineaJuego`), cada uno con su vigía de 0,5 s y su propio cálculo de posición.
  - `mundo.vueloCerca`: 160 KB/min aunque estés quieto.
  - `mundo.rastro`: 58 KB/min.
- **Propuesta:**
  - Rearmar la ruta solo si cambia la versión o mientras falta el tramo a pie.
  - Un solo latido de minimapa, con la recolección como capa de `N.Pines`.
  - `VueloCerca` solo al moverte más de 30 yd.
  - Con la configuración de fábrica, Recolección nunca duerme (escena `_recoleccion_sueno.lua`): se arregla en el mismo cambio.
- **Después:** ~37 % menos basura en reposo.
- **Esfuerzo / riesgo:** S cada uno; el motor único de minimapa, M.

**C2. Con el mapa abierto y quieto: ~16 MB/min de basura**
- **Evidencia:** escena `_mapa.lua`:
  - `Tr.Latido` (645 KB por 10 s) rehace la ficha de distancia 10 veces por segundo.
  - `Mc.Latido` (472 KB por 10 s).
  - `Mc.MoverYo` (394 KB por 10 s a 20 fps; ~3 veces más a 60 fps).
  - Más `rutas.barcos` (1 057 KB/min, B6).
- **Propuesta:** la ficha 2 veces por segundo; mover «yo» solo si cambiaste de lugar; barcos solo si cambió el minuto.
- **Esfuerzo / riesgo:** S / bajo.

**C3. Bolsas: la primera apertura y el saqueo con la bolsa abierta**
- **Primera apertura:**
  - Con 120 objetos tarda 32–42 ms, de los que 15–21 ms son dos cuadros de pintado; la segunda vez, 4 ms.
  - Si la primera apertura es en combate, salen las bolsas del juego, porque no se pueden crear botones seguros (`Bolsas/Reemplazo.lua:224-231`).
  - Propuesta: crear la ventana y los 120 botones en tiempo libre tras entrar, fuera de combate (S-M).
- **Saqueo con la bolsa abierta:**
  - Cada `BAG_UPDATE` rehace todo el acomodo (`Bolsas/Ventana.lua:1153-1203`): 2,05 ms y 134 KB por cambio.
  - 100 pares de `BAG_UPDATE` + `DELAYED`: **462–494 ms y 47 MB** con la ventana abierta, contra 18–26 ms con la ventana cerrada.
  - Propuesta: si solo cambió el montón o el candado de una casilla, repintar esa casilla en su lugar (S-M).

**C4. Salidas de zona calculadas en cada entrada**
- **Evidencia:** `Alfa_Mundo/Entradas.lua:178` (13,9 ms ×6) y `:271` (8,1 ms ×6; además carga `Alfa_Viajes` al entrar) arman 193 salidas a partir de datos fijos.
- **Propuesta:** precalcularlas en `tools/viajes.py`.
- **Esfuerzo / riesgo:** S-M / bajo. Poco visible: suma ~22 ms a la entrada del banco.

**C5. Precios guardados**
- **Evidencia:** `comercio` pesa 646 KB de los 905 KB de la cuenta de Toxic. `reinos` pesa 494 KB, con historial de 357 KB y en el tope de 4 000 objetos (`Precios.lua:458`). Cargar todo el SavedVariables tarda ~12 ms en lupa.
- **Valoración:** ya tiene tope y poda.
- **Propuesta opcional:** guardar historial solo de lo que llevas, fabricas o tienes en tu lista (~−300 KB). Impacto visible bajo.

## 4. Duplicados entre módulos (resumen)

| Qué | Dónde | Propuesta |
|---|---|---|
| Vender grises | `Comodidades/Mercader`, `Comercio/Grises`, `Bolsas/Lotes` (Sugerencias, Acomodar), `Bolsas/Sobra` | `AlfaComodidades.Vender` único (A8) |
| Reponer | `Comodidades/Compras` (`qol.restock`), `Comercio/Reponer` | una lista y una salida (B4) |
| Guía de oficio | `Comercio/OficiosDatos` + `VentanaOficios`, `Rutas/Oficios*` | una fuente (B5) |
| Guía de pesca y cebos | `Pesca/Datos TRAMOS`, `M.CEBOS`, `Rutas/OficiosPesca`, `D.CEBOS` | Rutas manda (B1) |
| Bolsas llenas | `Bolsas/Sugerencias`, `Comodidades/EspacioBolsas` | una voz (B9) |
| «Ponte esto» | `qol.wearOffer`, `bolsas.ponteEsto` | un interruptor |
| XP/h y oro de la sesión | 3 y 4 cuentas | `N.Experiencia`, una cuenta de oro (B11) |
| Minimapa | `N.Pines`, `Recoleccion/Minimapa`, `LineaJuego` | un latido (C1) |
| Capas del mapa | «Tu grupo» ×2, tesoros ×2, barcos ×2; capas en 4 lugares | fundir (B6) |
| Buscar | `Mundo/Buscar` (zonas y marcadores), `Mundo/Ir` (PNJ, sin cuadro), «Llévame a…» de Rutas, Enciclopedia; 16 funciones propias para quitar acentos | `N.Plegar` y un cuadro (ideas grandes) |
| Tiempos de vuelo medidos | `Comodidades/VueloReloj` (personaje), `Viaje/Aprende` (cuenta) | uno |

## 5. Lo que está bien (no tocar)

- **Vender grises y reparar:** automático y prendido de fábrica (`Calidad.lua:44`), 0 clics. Respeta candado, guía y misión; Mayús lo salta; relee cada ranura antes de vender.
- **Bolsas:**
  - Segunda apertura en 1–4 ms; buscar cuesta 1–3 ms por tecla con 120 objetos.
  - Pintado por lotes con firma por casilla; segura en combate.
  - «Acomodar» solo sale si hay algo que hacer.
- **Precios:** corrutina a 3 ms por cuadro, poda que no corre al entrar, historial compacto.
- **Mapa:**
  - La primera apertura en sí es rápida: 6 ms, mosaicos 40 por cuadro con fundido.
  - Recordar la vista (1.5.1), zoom nítido, «Seguirme».
  - Pines iguales en las tres superficies (`Pn.Construir/Vestir`); índice por celdas del minimapa; latido de grupo sin basura.
- **Enciclopedia:**
  - Cada búsqueda cuesta 2–5 ms sobre 17 718 filas, con espera de 0,25 s entre teclas, sin acentos ni mayúsculas, con tolerancia a errores de dedo y búsqueda por `#id`.
  - Se pausa cerrada y en combate. Alt+clic abre la ficha; «Guíame» funciona.
- **Recolección:** los puntos a pedido cuestan 3 ms y 840 KB; el índice de una zona, ≤ 1 ms; la página, 14 / 9 ms.
- **Pesca:**
  - La tecla única (1 clic + 2 Espacio a lanzar), la recuperación de CVars y «A pelear».
  - Las pestañas se arman en 2–18 ms la primera vez y en 3 ms después.
- **Comodidades:** `Calidad.lua` escucha cada evento solo mientras su ajuste está prendido (`Ca.MientrasOn`); no aparece en el perfil de la entrada.
- **Pruebas viejas del área: pasan con 0 errores.**
  - `prueba_botones` con bolsas y comercio: 160 + 160 botones, 0 con error.
  - Las de `prueba_142_economia`, `143_comercio`, `143_bolsas`, `146/147_pesca`, `150_comodidades`, `150_recoleccion`, `151_oficios`, `153_desuello` y `155_caza`.
- **Descartado:** las 43 máscaras de `Alfa_Mundo/Media/Territorios` pesan 11 MB, pero solo se usan con estilo «clásico» + detalle, y comprimidas son 482 KB. No vale la pena tocarlas.

## 6. Ideas grandes (aparte, con su costo)

1. **«Al hablar con un comerciante», una sola tarjeta** (A1 + A8 + B4): vender, reparar, reponer y recomprar en una línea, sin tirón. **M.** Es la mejora de economía que más se nota en la primera hora.
2. **Índices de la Enciclopedia precalculados en `Alfa_Datos`** (A6) y `Alfa_Datos_Objetos` en segundo plano (A5): la Enciclopedia lista al instante y cada globo dice de dónde sale. **L**, riesgo medio (formato nuevo, `legal.py --huellas`, peso del paquete).
3. **Un solo motor de minimapa y mapa** (A3 + A7 + C1 + C2): la recolección como capa de `N.Pines`, con cuota por capa, cercanía, conservación entre aperturas y un solo latido. **M-L.** Se nota como «el mapa abre al instante y enseña lo mío».
4. **Una sola búsqueda en todo Alfa** (B8 + duplicados): `N.Plegar` único; objetos, PNJ, lugares y marcadores en «Buscar en todo Alfa», el mismo cuadro en el mapa, y una tecla. **M.**
5. **Comodidades en 6 pestañas** (B7 + A9): cada ajuste visible y a 2 clics. **M**, riesgo medio (`Options.lua`).

## 7. Escenas de este análisis (`tools/banco/`, solo miden; las marcadas fallan hoy a propósito)

- **Bolsas:**
  - `analisis156_economia-mundo_bolsas.lua` (`ANALISIS_N=0|60|120`)
  - `_bolsas_llenas.lua`
  - `_bolsas_duplicado.lua` (falla hoy: A4)
- **Comercio:**
  - `_comercio.lua` (`BANCO_PERFIL=1`)
  - `_comercio_indice.lua`
  - `_comercio_guia.lua`
  - `_comercio_ventanas.lua`
- **Mapa:**
  - `_mapa.lua`
  - `_mapa_usados.lua` (A2)
  - `_mapa_capas.lua`
  - `_mapa_duplicados.lua`
  - `_mapa_grupo.lua`
- **Enciclopedia:**
  - `_enciclopedia.lua`
  - `_enciclopedia_globo.lua` (A5)
  - `_enciclopedia_objetos.lua`
  - `_enciclopedia_tareas.lua` (A6)
- **Recolección:**
  - `_recoleccion_limpio.lua` (falla hoy: A2)
  - `_recoleccion_sueno.lua` (falla hoy: C1)
  - `_recoleccion_carga.lua`
- **Pesca:**
  - `_pesca_primera.lua` (B3)
  - `_pesca_ventana.lua`
- **Comodidades:**
  - `_comodidades_donde.lua` (A9)
  - `_comodidades_pagina.lua`
  - `_comodidades_alto.lua` (B7)
  - `_comodidades_memoria.lua`

Se corren con `ALFA_DIST=dist156-economia-mundo python -I tools/escena.py <escena>`. Añade `BANCO_FIEL=1` y, si mides, `BANCO_PERFIL=1`.

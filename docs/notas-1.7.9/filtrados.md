# 1.7.9 — equipo «filtrados», ronda 1

## 50. La Enciclopedia filtra sin trabarse

**El hecho, confirmado en el código:** `filtrar()` (Ventana.lua) hacía en un solo cuadro `Cat.Buscar` del tipo a la
vista, `Cat.Contar` de los siete catálogos y, sin nada igual en ningún tipo, `Cat.Parecidos`. Lo mismo al terminar
una tarea de fondo (`alCatalogo`, `alFacetas`, `alIndice`, `alNombresOrden`). Medido en el banco con nombres en todo
el catálogo (15 844 objetos) y el reloj estirado a la velocidad del juego (x8): **84,6 ms de un jalón** (el juego
midió 35-74 ms).

**Qué cambió:**
- `Catalogo.lua`: la búsqueda, la cuenta y los parecidos son trabajos que avanzan por partes:
  `Cat.Busqueda(tipo, texto, filtro, salida, propia)`, `Cat.Cuenta(texto, ya)`, `Cat.ParecidosPorPartes(...)`, cada
  uno con `:Seguir(hasta)` (mira `debugprofilestop` cada `Cat.CADA` = 256 filas). `Cat.Buscar`, `Cat.Contar` y
  `Cat.Parecidos` siguen iguales por fuera (de un jalón: los usan Pagina.lua y las pruebas). El orden y las cuentas
  salen idénticos.
- `Ventana.lua`: `filtrar()` busca por partes (`buscarPorPartes`): unos ms por cuadro (`V.TOPE_BUSCAR` = 6, lo que deje
  libre el resto de Alfa por `N.Tarea.Limite`, nunca menos de `V.MINIMO_BUSCAR` = 2), con `N.Tarea.Urgente` para que
  lo de fondo ceda. Primero la lista que ves; luego las cuentas de los demás tipos (la del tipo a la vista, sin
  filtros, es la lista misma: no se cuenta otra vez); luego, si hace falta, lo parecido. Cada búsqueda tiene su
  turno: otra letra deja la vieja. Si el último pedazo ya gastó 3 ms (`V.FIN_APARTE`), pintar la lista va en el
  cuadro siguiente. Lo que cabe en un cuadro sale en él, como antes.
- La lista a la vista y la que se llena son dos tablas (`libres[tipo]`): mientras se busca, la lista sigue
  enseñando lo de antes, entero.
- Una búsqueda pedida otra vez mientras corre (algo de fondo terminó) no pierde la fila que iba a elegir
  (`est.buscando.elegir`). `alNombresOrden` también va por partes; él y los nombres que llegan esperan si hay una
  búsqueda a medias.
- Para el banco: `V.Buscando()`, `V.Contando()`, `V.PorPartes`, `Cat.Reloj`.

**Cómo se probó:** `tools/banco/prueba_179_filtrados.lua` (con un reloj que avanza 1 ms por mirada): escribir no
busca ni cuenta todo en el mismo cuadro y da lo mismo que de un jalón (lista y cuentas); otra letra deja la búsqueda
vieja (la lista se pinta una sola vez); los parecidos también por partes; la fila pedida sigue elegida aunque llegue
otra búsqueda; con el reloj del juego, **de un jalón 84,6 ms → pedazos de 8,4 ms como mucho** (59 pedazos).
`falla_antes`: sí falla con HEAD. Medida suelta: `tools/banco/analisis179_filtrados.lua`.
`prueba_171_botin_zona.lua` esperaba la lista en el mismo cuadro: ahora espera a que no haya búsqueda a medias
(`listo()` y `elegir()`).

**Ojo (mapa ≠ territorio):** en el banco, pintar la lista (`SetDatos` de las filas a la vista) cuesta mucho porque sus
marcos son de Lua; en el juego es del juego y cuesta menos. No se midió aquí; por eso va en su propio cuadro cuando
el pedazo de búsqueda ya gastó.

**Qué mirar en el juego:** con la Enciclopedia abierta y todo cargado, escribe rápido en el buscador («a», «lobo»,
«espada») y cambia filtros: no debe trabarse; la lista sale un instante después de dejar de escribir y los números de
los tipos de arriba aparecen un pelo después de la lista. `/alfa rendimiento` con la Enciclopedia abierta: el tirón más
largo debería quedar en 16 ms o menos y la sonda «Alfa sin tirones» en SÍ.

## 53. Filtro «Zona» en las misiones de la Enciclopedia

**El hecho, confirmado:** Misiones solo tenía «Nivel» y «Para mí»; el índice por zona existía (`I.PorZona`,
Indices.lua) y no lo usaba el filtro.

**Qué cambió:**
- `Catalogo.lua`: `Cat.ZonaMision(ref)` («Donde estoy» = la zona que contiene tu mapa, con `N.Zonas.MapaZona`: en
  una cueva, la zona madre; dentro de una mazmorra, nil) y `Cat.OpcionesZonaMision()` (las zonas de siempre, las
  ciudades y las nuevas de Forever, con niveles, primero las de tu nivel; con el índice listo, solo las que tienen
  misiones; no carga el paquete del botín). El filtro de misiones usa `ctx.misiones` y espera al índice
  (`pendiente = "misiones"`).
- `Ventana.lua`: `filtroZona(tipo, ancho, alCambiar, opcionesDe)` sirve también a Misiones (orden: Mis búsquedas,
  Zona, Nivel, Para mí). Sin resultados con zona, la lista vacía dice que algunas misiones nuevas de Forever aún no
  tienen zona y no salen; sin saber dónde estás, lo dice y pide elegir una zona.
- `Busquedas.lua`: una búsqueda ya hecha, «Misiones que me quedan aquí» (zona = donde estoy + Para mí): dos clics
  desde «Mis búsquedas». Lo que combines se guarda como cualquier otra (con «Donde estoy», no con la zona de ese día).

**Cómo se probó:** `tools/banco/prueba_179_filtrados_zona.lua`: el filtro existe con «Donde estoy» y Durotar (y sin
zonas vacías), Durotar da solo sus misiones por nivel (82 en el banco), «Donde estoy» + «Para mí» da lo que puedes
tomar (40), se guarda en Mis búsquedas, en una cueva usa la zona madre, sin mapa lo dice, y «Mis búsquedas» →
«Misiones que me quedan aquí» son 2 clics. `falla_antes`: sí falla con HEAD.

**Se ve distinto:** en la Enciclopedia, pestaña Misiones, hay un desplegable «Toda zona» antes de «Nivel», y en «Mis
búsquedas» una entrada nueva, «Misiones que me quedan aquí».

**Qué mirar en el juego:** en tu zona, «Mis búsquedas» → «Misiones que me quedan aquí»: ¿salen las que puedes tomar?
En una cueva, ¿sale la zona de afuera? Las misiones nuevas de Forever que los datos no ubican no salen (lo dice la
lista vacía).

## 60. El botín de las mazmorras de Forever suma lo que venciste

**Hecho confirmado en el código:** `AD.EnemigosDeZona("m<mapa>")` (`src/Alfa_Nucleo/DatosBotin.lua`) solo sumaba lo
aprendido en la rama de zonas (`tipo == "zona_pnj"`); en una mazmorra salían solo las criaturas de las bases.
`Ap.AlBotin` ya contaba el botín dentro (desde la 1.7.0), pero no anotaba de qué mazmorra era.

**Qué cambió:**
- `src/Alfa_Nucleo/Aprende.lua`: al abrir un cuerpo dentro de una mazmorra o banda (`IsInInstance` = party/raid), se
  anota su mapa (8.º valor de `GetInstanceInfo`) en `aprende.bi[mapa][npc] = veces`. Si el número llega en secreto, o
  estás afuera, no se anota nada. Topes: 120 mazmorras y 120 criaturas por mazmorra (`Ap.MAX_BI`). Nuevas:
  `Ap.MapaMazmorra()`, `Ap.AnotarEnMazmorra(mapa, npc)`, `Ap.RefsMazmorra(mapa)`, `Ap.MapasMazmorra()`.
- `src/Alfa_Nucleo/DatosBotin.lua`: la lista de una mazmorra suma las criaturas que abriste ahí y no traía
  (`visto = true`, `n` = veces que la abriste). `AD.ZonasConEnemigos()` suma las mazmorras de Forever donde abriste
  algo (las que las bases no traen), así salen en el filtro de zona de la Enciclopedia.
- Lo de la manada (compartir este mapa con la hermandad) no entra: pide tocar la Red; queda apuntado.

**Cómo se probó:** `tools/banco/prueba_179_filtrados_botin_mazmorra.lua` con `FIEL_MAZMORRA`: en las Minas de la
Muerte abre 6 criaturas de su lista, una de las bases de otra zona y una de Forever (dos veces): KPI 8 de 8 (antes 6
de 8); una mazmorra de Forever sin datos (3065) sale con lo abierto y entre las mazmorras con enemigos; con el mapa en
secreto no se anota; afuera tampoco. `falla_antes`: sí falla con HEAD (6 de 8). Siguen bien `prueba_171_botin_zona`,
`prueba_172_forever`, `prueba_172_confirmar`, `prueba_150_datos_mazmorras`, `prueba_147_aprende`,
`prueba_172_botin_manada`, `prueba_170_botin_datos`, `prueba_156_forever`; `trampas.py --secretos` en 0.

**Se ve distinto:** en la Enciclopedia, «Lo que cae donde estoy» dentro de una mazmorra trae también lo que venciste
ahí; y en el filtro de zona pueden salir mazmorras de Forever donde ya abriste algo (si el juego les da nombre).

**Qué mirar en el juego:** dentro de una mazmorra, vence y abre a varios enemigos, luego «Lo que cae donde estoy»:
¿salen todos los que abriste? Si el juego da el número de la mazmorra en secreto, no se anota (no es error).

## 51. Buscar un ajuste no carga los datos de Alfa

**Hecho confirmado:** escribir 3 letras en el buscador de la ventana (aunque fuera «sonido») corría «En todo Alfa»:
`AD.Cada("misiones")` carga AlfaDatos entero, y los grupos PNJ y Objetos también (el catálogo de la Enciclopedia pide
`M.Datos()` → `AD.Cargar`). Al revisar lo inverso salió un cuarto camino: buscar en tus bolsas mira las marcas de cada
objeto (`Separar` → `AlfaComodidades.Protegido` → `ParaDespues`), y la lista «para después» llamaba `AD.Mision`, que
carga los datos. Con una guía abierta al entrar los datos ya se cargan a los pocos segundos (Motor.lua); esto es para
quien entra sin guía.

**Qué cambió:**
- `motor/Alfa/UI/Options.lua`: sin los datos cargados (`AlfaDatos.Listo()` falso), Misiones, PNJ y Objetos no se
  buscan (`datos = true` en `TODO_GRUPOS`); el grupo Misiones trae un renglón «Buscar también en las misiones». Su
  clic (`Pr.cargarDatos`) carga los datos (en pelea, al terminar) y vuelve a buscar (`Pr.rebuscar`).
- `src/Alfa_Comodidades/ParaDespues.lua`: sin los datos, `armar()` no llama `AD.Mision` y la lista no se guarda hasta
  que estén (lo que empieza una misión se cuida en cuanto cargan).

**Cómo se probó:** `prueba_179_filtrados_buscador.lua` (paso 51, entrando sin que la guía cargue los datos): buscar
«sonido» y «frontera» deja `AlfaDatos.Listo()` en falso; el renglón sale y su clic carga. `falla_antes`: sí falla con
HEAD.

**Se ve distinto:** sin los datos cargados, «En todo Alfa» dice «Buscar también en las misiones» en lugar de misiones,
PNJ y objetos. **En el juego:** entra con un personaje sin guía, busca «sonido» en Alfa: no debe haber tirón.

## 52. Tus misiones salen primero en el buscador

**Qué cambió (`motor/Alfa/UI/Options.lua`):** grupo «Tus misiones» arriba de todo (`Pr.buscarTuyas`): las de tu
registro que llevan lo escrito, hasta 5, con «Nv 10 · Bosque de Elwynn» (el nivel del diario y su encabezado; lo
secreto no se lee: queda solo «Nv 10»). Clic: `AlfaRuta.LlevameMision` (te lleva); Mayús+clic: su ficha. Las de tu
registro ya no se repiten en «Misiones», y las de «Misiones» también dicen su nivel y su zona (de `AD.Mision`).
No necesita los datos de Alfa ni la Enciclopedia.

**Cómo se probó:** `prueba_179_filtrados_buscador.lua` (pasos 52): sale primera, con su nivel y zona, clic lleva y
Mayús abre la ficha; con encabezados secretos, sin errores. `falla_antes`: sí falla con HEAD.

**En el juego:** escribe parte del nombre de una misión que llevas: arriba sale «Tus misiones»; clic y la flecha va.

## 54. «Lo que cae aquí» desde tu mazmorra

**Hecho confirmado, y uno más:** no había ningún camino directo. Además, la tarjeta de tu mazmorra en Mis misiones
nunca salía: `mazmorra()` tomaba el «ok» de `N.Intentar` como si fuera la tarjeta (desde la 1.5.9). Arreglado en
`src/Alfa_Rutas/Pagina.lua` (dentro y fuera de la mazmorra).

**Qué cambió:**
- `src/Alfa_Rutas/Pagina.lua`: dentro de una mazmorra, junto a la tarjeta de tu mazmorra, una tarjeta «Lo que cae
  aquí» (`botinAqui`, `M.BotinAqui`): `AlfaEnciclopedia.BotinZona("aqui")`. No sale en pelea.
- `src/Alfa_Mazmorras/Vista.lua`: en el resumen de la ficha de cada mazmorra, el botón «Lo que cae aquí»
  (`V.BotinDe(key)` → `BotinZona("m<mapa>")`); en pelea, al terminar.

**Cómo se probó:** `prueba_179_filtrados_misiones.lua` (paso 54). `falla_antes`: sí falla con HEAD.

**Se ve distinto:** vuelve a salir la tarjeta de tu mazmorra en Mis misiones (dentro, arriba; fuera, en «Más para tus
misiones»), y junto a ella «Lo que cae aquí». En la ficha de una mazmorra, un botón más abajo del resumen.
**En el juego:** dentro de una mazmorra abre Mis misiones y toca «Lo que cae aquí».

## 55. Cada zona de «Por terminar» lleva con un clic

**Qué cambió:** la cabecera de cada grupo trae «Ir» en lugar de «Ver/Ocultar» (`M.IrGrupo` en
`src/Alfa_Rutas/Pagina.lua`): la flecha a la de menos tiempo medido (mejor si no es gris; sin medida, la primera); en
un grupo de mazmorra donde no estás, a su entrada (`AlfaMazmorras.Entrada(key)`, nuevo en
`src/Alfa_Mazmorras/Reemplazos.lua`, solo la flecha). Plegar es un clic en el nombre del grupo (un botón sobre el
título y la cuenta, con su globo). El uso de «Ir» lo cuenta `N.Uso` (botón del Kit).

**Cómo se probó:** `prueba_179_filtrados_misiones.lua` (paso 55) y `prueba_178_misiones_zonas.lua` (ajustada: pliega
con el nombre). `falla_antes`: sí falla con HEAD.

**Se ve distinto:** a la derecha de cada zona dice «Ir»; para ocultar, clic en el nombre. **En el juego:** toca «Ir»
de una zona y mira a cuál te lleva.

## 56. Las misiones grises se ven en su lista

**Qué cambió (`src/Alfa_Rutas/Pagina.lua`):** con `M.Grises.Lista()` (la regla de siempre; sin datos o en pelea no
juzga y nada se marca), las grises van al final de su grupo, con el título apagado (`textoTenue`) y «… · gris: ya no
vale la pena». Nada se abandona solo; la tarjeta «Misiones grises» de «Más para tus misiones» sigue igual. Respeta el
ajuste `rutas.grises`.

**Cómo se probó:** `prueba_179_filtrados_misiones.lua` (paso 56; también sin poder juzgar). `falla_antes`: sí falla.

**Se ve distinto:** las grises, al final de cada zona y más tenues.

## 57. Mis misiones no se rehace con cada botón

**Qué cambió (`src/Alfa_Rutas/Pagina.lua`):** `BAG_UPDATE_DELAYED` solo rehace la página si cambió su firma
(`firmaBolsas`: qué misiones están listas y lo que llevas de los objetos que piden), que se anota al pintar. El avance
de lo demás sigue llegando por el Diario.

**Cómo se probó:** `prueba_179_filtrados_misiones.lua` (paso 57): 10 cambios de bolsas, 0 repintados (antes 10);
juntar los 8 colmillos sí la rehace y la misión pasa a «Listas». `falla_antes`: sí falla con HEAD.

## 58. El buscador también busca en tus bolsas y banco

**Qué cambió:** `src/Alfa_Bolsas/Todos.lua`: `AlfaBolsas.Buscar(texto, n)` (lo de `Bt.Buscar`, solo lee lo guardado;
lo tuyo primero; sin «Buscar en todos tus personajes», solo lo tuyo) y `Bt.TextoCorto` («7 en bolsas y 5 en banco ·
Brisa: 20 en banco»); `AlfaBolsas.VerEnPagina(texto)` abre Bolsas con esa búsqueda (`src/Alfa_Bolsas/Pagina.lua` la
recoge en «Buscar en todos tus personajes»). `motor/Alfa/UI/Options.lua`: grupo «En tus bolsas y banco» (hasta 5), con
el globo «Lo que viste la última vez…» si algo es del banco.

**Cómo se probó:** `prueba_179_filtrados_buscador.lua` (paso 58). `falla_antes`: sí falla con HEAD.

**En el juego:** busca un material que dejaste en el banco: sale con dónde está (lo del banco, como lo viste la última
vez que lo abriste).

## 59. Dentro de una mazmorra, Mis misiones enseña lo de ahí

**Qué cambió:** `src/Alfa_Rutas/MisMisionesZonas.lua` (`Zm.Visita`, `Zm.VerOtras`, `g.fuera`): por zona, dentro de
una mazmorra que se sabe y con misiones de ahí, los grupos de otras zonas no se pintan; `src/Alfa_Rutas/Pagina.lua` los
cuenta en una línea «y N misiones de otras zonas» (clic: verlas hasta salir). Al salir se olvida; sin saber la
mazmorra, nada se esconde.

**Cómo se probó:** `prueba_179_filtrados_misiones.lua` (paso 59: dentro, la línea; clic; misma visita; salir y volver;
mazmorra desconocida). `falla_antes`: sí falla con HEAD. Sigue bien `prueba_178_misiones_zonas.lua`.

**Se ve distinto:** dentro de una mazmorra, Mis misiones enseña solo lo de ahí y una línea con lo demás.

## Revisión (cuatro hallazgos del revisor, los cuatro ciertos)

- **58 (media) Bolsas apagado.** Con «Buscar en todos tus personajes» apagado, el clic en «En tus bolsas y banco» abría Bolsas sin buscador y `Bt.pendiente` se quedaba guardado (salía el día que prendieras el ajuste). Ahora `b:Llenar()` (`src/Alfa_Bolsas/Pagina.lua`) siempre lee la búsqueda pendiente; con el ajuste apagado enseña el bloque solo para lo tuyo (`b.soloTuyo`, filtro de personaje = tú, título «En tus bolsas y banco») hasta que borres lo escrito o prendas el ajuste. **Se ve distinto:** con el ajuste apagado, tras el clic aparece el bloque con ese título y tu nombre en «Personaje».
- **58 (menor) lo tuyo antes del tope.** `Bt.Buscar(texto, { primero = clave })` (`src/Alfa_Bolsas/Todos.lua`) pone lo de ese personaje antes de recortar a 40; `Bt.BuscarCorto` lo pide con tu clave.
- **52 (menor) misiones tuyas perdidas.** `Pr.buscarTuyas` (`motor/Alfa/UI/Options.lua`) solo anota en `Pr.enRegistro` las que enseña; las que pasan del tope de 5 salen en «Misiones».
- **59 (menor) la visita se olvida en cada pantalla de carga.** `PLAYER_ENTERING_WORLD` borra la visita (`src/Alfa_Rutas/MisMisionesZonas.lua`), aunque Mis misiones esté cerrada al salir.

Pruebas: pasos «(revisión)» en `prueba_179_filtrados_buscador.lua` (3) y `prueba_179_filtrados_misiones.lua` (1). Además de `falla_antes.py` (HEAD), se comprobó que cada paso falla con el código de antes de esta revisión (dist aparte con los cuatro arreglos quitados). Siguen bien `prueba_130_bolsas`, `prueba_143_bolsas`, `prueba_147_c`, `prueba_128_interfaz`, `prueba_143_nucleo` y `prueba_178_misiones_zonas`.

Toxic en el juego: apaga «Buscar en todos tus personajes», escribe en la ventana de Alfa algo que lleves y da clic en el objeto: debe abrir Bolsas con tu búsqueda.

# 1.5.5, equipo H2 (tercera ronda): los pendientes de datos y de los módulos sin dueño

Encargo: cerrar lo que quedó en «Lo que no se pudo» y «Para el coordinador» de `datos.md` (equipo E), la lista de
ETAs NAV11 y la nota de «Ruta para juntar (E)» con NAV6 de `seguir.md` (equipo G), y lo que `planes.md` pedía de
`datos.py`. No toqué `src/Alfa_Rutas`, `src/Alfa_Inicio` ni `motor/`. Build propio `ALFA_DIST=dist155-h2`.

## Qué se hizo

**1. `tools/datos.py`: la habilidad que pide el instructor y cuántos da un nodo** (campos al final: ningún ESQUEMA cambia)
- `recetas`, **campo 13**: `reqskillvalue` de `npc_trainer` / `npc_trainer_template` (la más baja si varios la
  enseñan; vacío si no la enseña un instructor). 425 de 1265 recetas lo traen. En el juego:
  **`AlfaDatos.Receta(h).aprende`** (número, o `nil`). Hebilla de hierro (8768): 150; 3116: 65; las de libro: `nil`.
  **Para H3 (`Oficios.lua`, `Of.DesdeReceta`): el campo se llama `aprende`** (en `AD.Receta` y `AD.RecetaBase`;
  la copia «del juego» de `AD.Receta` lo conserva). Con él se puede dejar la regla de colores (2 × amarillo − gris)
  solo para cuando venga `nil`.
- `fuentes`, **campos 10-12**: cuántos deja cada fuente cada vez que sale (`mincount`/`maxcount` de su fila de botín,
  también por referencias: `probabilidades_botin(filas, ref, cuantos)`), solo las que no dan 1:
  - 10, objetos del mundo: `id,mín,máx,aperturas mín,aperturas máx` — una veta se mina de `data4` a `data5` veces
    (2 a 4 en las clásicas: así lo hace el servidor, «multi-mining»; solo si `0 < data4 < data5`), un banco de peces
    de `data2` a `data3` lances;
  - 11, PNJ: `id,mín,máx`; 12, contenedores: `id,mín,máx`.
  - En el juego, `AlfaDatos.FuentesDe(item)` da en cada fuente de `pnj`, `obj` y `dentro`: `min`, `max`, `cuantos`
    (el promedio por vez) y en `obj` además `vecesMin`, `vecesMax`, `veces`. Un paquete viejo: todo 1, como antes.
    `AD.FuentesTodas` ya no pierde estos campos al juntar las dos listas (`juntarPares` llena lo que falta).
- **`AlfaRecoleccion.RitmoDe(item)`** usa lo de los datos: **el loto negro deja 1** (antes los 2 de fábrica: «0,63
  por nodo»); ahora `porNodo` = 0,32 (la parte de su ruta) × 1 → «3 lotos = 10 nodos». La flor de paz, 2 (1-3); la
  mena de cobre, 1 por vez y la veta se mina 3 veces. Nuevos en el registro: `cuantos`, `veces`, `porVeta`
  (= `porNodo × veces`), `vetasPara(n)` (nodos distintos) y `deDatos`. `nodosPara(n)` sigue contando cada vez que
  juntas (así cuenta Alfa tus nodos y tu ritmo, `R.Anotar` por cada saqueo); `segundosPara(n)` usa `vetasPara` cuando
  no hay ritmo tuyo (el minuto de fábrica es por nodo con el camino). Sin datos (sin catálogo), lo de antes.
- Tamaños: `Alfa_Datos_Objetos/Fuentes.lua` 1 097 855 → **1 123 000 B** (+25 KB, +2,3 %). Ningún otro archivo del
  paquete cambió (`Alfa_Datos/*` igual byte a byte salvo lo que ya traía la segunda ronda). `datos.py` y
  `legal.py --huellas` corridos; `integridad.py`: 0 problemas; `tools/datos_resumen.json` sin avisos.

**2. Lo que vende cada comerciante de Forever** (`src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Manada/Aprende.lua`,
`tools/aprende.py`, `tools/datos.py`, `src/Alfa_Nucleo/DatosPropios.lua`)
- `MERCHANT_SHOW` → `Ap.AlComerciante()`: su papel (como antes) y los ids de lo que vende (`GetMerchantItemID`; si
  no, el enlace), sin precios, existencias ni textos, en `p[npc].ve` (tope `Ap.MAX.vende` = 80). Un PNJ de Forever
  (id ≥ 200000): todo; uno de las bases: **solo lo que las bases no dicen**, y solo con el paquete cargado (sin él no
  se sabe qué es nuevo: se anota la próxima visita). Se suma, nunca se quita. `MERCHANT_UPDATE` vuelve a leer una vez
  por ráfaga (lo que no estaba listo al abrir), como `Comercio/Precios.lua`. Nada en combate ni en instancias.
- `Ap.VendeDe(npc)`, `Ap.VendedoresDe(item)` (índice con versión), `Ap.CuantosVende()`. `AD.Vende(npc)` y
  **`AD.VendedoresDe(item)`** lo suman (envueltos en `envolver()`); `AD.FuentesTodas` toma sus comerciantes de
  `AD.VendedoresDe` (así `AD.MejorFuente` y `AD.VendedorCercano` los ven) y la Enciclopedia también.
- La manada (Red `g`, tipo nuevo **`1g|v|<npc>|<objeto>|...`**, hasta 20 por mensaje, con la espera de los lugares,
  300 s): vale con dos lobos que digan la misma lista (`Ap.DeLaManada("v", ...)`, firma de la lista). Un Alfa de
  antes lo cuenta como «malo» y lo tira (como el tipo `c` en la 1.5.3). Misma letra `g`: `docs/RED.md` no cambia.
- `/alfa aprende` dice «Y lo que venden N comerciantes que viste en Forever.» (1 texto nuevo).
- `tools/aprende.py` saca `"vende": { "<npc>": [objeto, ...] }` del campo `ve`; `datos.py` (`sumar_aprendido`) lo
  suma a `vende` (maxcount 0) y a `objetos[...].vende`, y `armar_extra` lo lleva a las fuentes de cada objeto.
  Probado con un SavedVariables de mentira (aprende.py → aprendido.json → sumar_aprendido, sin tocar
  `fuentes/datos/aprendido.json`, que no existe en este equipo).

**3. NAV11 en mis archivos: la cuenta única de N.Viaje** (`V.Segundos` / `V.SegundosEntre`; solo leídas)
- `Alfa_Recoleccion/Llevar.lua` `Ll.Viaje` («unos N min a pie/montado») → `Ll.Segundos` (nuevo: `V.Segundos` con
  `recta = true` y el estado; sin N.Viaje, la de antes). `Ll.RODEO` queda solo como respaldo.
- `Alfa_Recoleccion/Ruta.lua`: fuera `A_PIE/MONTADO`; `Ruta.Resumen` y `Ruta.Estimado` con `V.Segundos(largo,
  { estado })` (la vuelta ya va por sus paradas: sin rodeo). Mismos números que antes (ya usaba tu velocidad).
- `Alfa_Enciclopedia/Datos.lua` (`Lk.Viaje`, `Lk.Nearest`) y `Alfa_Mazmorras/Datos.lua` (`D.Lejania`): la recta ×
  1,25 a tu paso (antes / 7): **los «≈ X min» de la Enciclopedia y de las entradas de mazmorra suben un 25 %** y son
  los mismos que la flecha y el mapa. La Enciclopedia pregunta los segundos por yarda una vez por cuadro
  (`V.Segundos` es lineal) y pasa tu lugar al mundo una vez por fila, no una por lugar.
- `Alfa_Comercio/Reponer.lua`: sin viaje medido, `V.Segundos(yd, { recta = true })` (antes `yd / 7`).
- `Alfa_Nucleo/DatosPropios.lua` (no estaba en la lista, pero es mío): `AD.MasCercano` y `AD.DondePescar` con la
  misma cuenta (`AD.SegundosRecta`); con tu paso de fábrica (7) dan lo mismo que antes.

**4. La Enciclopedia con 192 comerciantes** (`Alfa_Enciclopedia/Datos.lua`, `Fichas.lua`, `Ventana.lua`)
- `Lk.Sources` arma solo los **8 comerciantes más cercanos a ti** (`Lk.VENDEDORES`; los de tu lado primero; en recta
  con `AlfaDatos.Mundo`, sin armar su ficha); con hasta 10 (`+ Lk.HOLGURA`), todos. Los demás quedan en
  `lista.vendedoresOcultos`. La sección «Se vende en» los enseña los 8 con **«y N más»** (botón) y «Ver todas (N)»
  arriba: al clicar, `Lk.VerTodosVendedores(kind, id)` y la ficha se rehace con todos, abierta. El orden sigue siendo
  el de siempre (lo que puedes, luego lo que menos tarda).
- Medido en el banco (Casco Antiguo, agua 159): **46 filas en vez de 230; en frío 12-13 ms en vez de 24-25 ms**
  (los 192, ya con el arreglo de `Lk.Nearest`; la segunda ronda medía 22-33 ms); con todo ya leído, 7 ms.
- `V.Bloques()` en `Ventana.lua` (para el banco).

**5. NAV6: la vuelta para juntar no se suelta cuando la guía avanza** (`Alfa_Recoleccion/Ruta.lua`)
- `apuntar(k)` retiene el destino (`N.Viaje.Retener(ruta.objetivo)`) si la vuelta la pediste tú; la de un paso de
  guía (`deGuia`, `OficiosJuntar.lua`) no, y se sigue yendo con su paso. Detener la vuelta o poner otro destino la
  sigue soltando (`V.Soltar`/otro `V.Destino`).

## La prueba

`tools/banco/prueba_155_datos2.lua` (`BANCO_FIEL=1`, 8 pasos). **Falla con HEAD** (`python -I tools/falla_antes.py
prueba_155_datos2.lua`: «sí falla», pasos 1, 2, 3, 4, 4b y 5). El paso 6 (NAV6) no puede fallar con HEAD (HEAD no
tiene NAV6): lo comprobé con el árbol de ahora **quitando solo la línea de `V.Retener`** del `Ruta.lua` armado:
«la vuelta que pediste no va retenida» y «la guía avanzó estando tú en un nodo y la flecha soltó tu vuelta para
juntar». Con el arreglo: 0 errores.

## Escenas viejas

Con `ALFA_DIST=dist155-h2`, 0 errores: `prueba_155_datos`, `prueba_155_caza`, `prueba_147_recoleccion`,
`prueba_150_recoleccion`, `prueba_147_aprende`, `prueba_146_datos_propios`, `prueba_150_datos_enciclopedia`,
`prueba_142_economia`, `prueba_150_datos_mazmorras`, `prueba_148_d_mazmorras`, `prueba_150_mazmorra_nivel`,
`prueba_146_mapa_botin`, `prueba_143_comercio`, `prueba_149_c`, `prueba_149_g`, `prueba_150_datos_api`,
`prueba_137_mundo`, `prueba_150_enciclopedia_abrir`, `prueba_150_ventana_d`, `prueba_141_materiales`,
`prueba_143_oro`, `prueba_145_oro`, `prueba_154_caza`, `prueba_152_desuello`, `prueba_153_desuello`,
`prueba_155_planes`, `prueba_150_carga_entrada`, `prueba_144_econ`, `prueba_148_c_comercio`,
`prueba_150_paridad146`, `prueba_150_datos_builds`.

**Cambié una escena vieja a propósito:** `prueba_149_d_mazmorras.lua` («70 yardas a pie no son 10 s»): ahora espera
`V.Segundos(70, { recta = true })` = 12,5 s (NAV11: la recta × 1,25, lo mismo que la flecha). Comentado en la escena.

Suite completa (`ALFA_DIST=dist155-h2 python -I tools/prueba.py`, con el árbol de todos a media ronda): «con
problemas», **ninguno mío**:
- `prueba_140_hud` («el tiempo de la flecha no va a la derecha: 17 min», espera «13 min»): es el rastreador
  (`src/Alfa_Rutas/Rastreador.lua`, que otro equipo cambió a las 23:52, en plena corrida, a `M.SegundosRecta`: la
  recta × 1,25). El número esperado de la escena tiene que subir con NAV11 (13 × 1,25 ≈ 17); es de Rutas, no la toqué.
- `prueba_145_opt` (9,0 KB en un minuto, tope 8) falló en la corrida grande y **pasa** vuelta a correr con el árbol de
  ahora (el rastreador a medio editar).
- `prueba_145_ux` («Lo nuevo para ti» sin puntos de la 1.5.5: el CHANGELOG del coordinador) y `docs/MAPA.md`
  atrasado (`python -I tools/mapa.py`, coordinador), igual que en la segunda ronda.
- `.venv/Scripts/python -I tools/revisar.py`: sin errores; `sin_polestar` 0, `parecido` 0, `integridad` 0,
  `legal` 0, `IDIOMAS AL DÍA`, textos 0 faltan; `fabrica.py`: 2 rutas nuevas, de otros equipos (yo no agregué ajustes).

## Lo que no se pudo (y por qué)

- **Quitar a un comerciante que ya no vende algo** («lo del juego gana» al revés): Alfa solo suma lo que viste vender.
  Lo que se agota o es de temporada puede no salir en una visita; quitarlo por no verlo una vez mandaría a la gente
  lejos sin motivo. Con varias visitas sin verlo se podría (falta llevar la cuenta).
- **Cuántas veces se mina una veta en Forever**: viene del servidor clásico (2 a 4, más con más habilidad). Si Forever
  lo cambió, `veces` miente; Alfa podría aprenderlo (saqueos seguidos del mismo nodo) en otra versión.
- **`aprendido.json`**: en esta máquina no existe (nadie corrió `tools/aprende.py` con un WTF de 1.5.5), así que el
  paquete no trae comerciantes de Forever todavía; lo del juego entra por `Aprende.lua` en vivo.
- `Rutas/Conseguir.lua` y `Oficios*.lua` (H1/H3) siguen leyendo `porNodo`/`nodosPara` como antes (no cambian de
  sentido); si quieren decir «nodos distintos», `RitmoDe(item).vetasPara(n)`.

## Para el coordinador

- **H3 (`Oficios.lua`)**: la habilidad del instructor es **`AlfaDatos.Receta(h).aprende`** (también en `RecetaBase`).
- `Rutas` (H1/H3): `AlfaDatos.FuentesDe(item).obj[i].cuantos / .veces` y `AlfaRecoleccion.RitmoDe(item).cuantos,
  .veces, .porVeta, .vetasPara(n)` si quieren decir cuántos nodos distintos son.
- `tools/mapa.py` puede decir «MAPA atrasado» (funciones nuevas: `Ap.AlComerciante`, `Ap.VendeDe`,
  `Ap.VendedoresDe`, `Ap.CuantosVende`, `AD.ConCuantos`, `AD.SegundosRecta`, `Ll.Segundos`, `Lk.VerTodosVendedores`,
  `Lk.TodosVendedores`, `Lk.VendedoresCercanos`, `Lk.AlMundo`, `Lk.SegundosEntre`, `V.Bloques`).
- `src/Alfa_Nucleo/Idiomas/*.lua` los reescribió `textos.py generar` (traen lo de todos los equipos).
- Al cerrar la versión: `python -I tools/aprende.py` con el WTF de Toxic y luego `python -I tools/datos.py` y
  `python -I tools/legal.py --huellas` para que los comerciantes de Forever viajen en el paquete.

## Para revisar en el juego

1. Abre un comerciante (cualquiera) y luego `/alfa aprende`: si vende algo que las bases no traen (o es de Forever),
   dice «Y lo que venden N comerciantes que viste en Forever.». La Enciclopedia de uno de esos objetos lo nombra en
   «Se vende en».
2. Enciclopedia → Agua de manantial refrescante en Casco Antiguo: «Se vende en» enseña 8 comerciantes (el de al lado
   primero) y abajo «y 184 más»; al clicarlo salen todos. La ficha abre sin tirón.
3. Los «≈ X min» de la Enciclopedia y de las entradas de mazmorra son ahora los mismos que dice la flecha (un 25 %
   más que antes en línea recta).
4. «Llévame» a juntar Mena de cobre (vuelta propia), llega a una veta con una guía de misiones abierta y entrega o
   avanza un paso mientras juntas: la flecha sigue en tu vuelta. Con «Detener», vuelve a la guía.
5. «Un plan para conseguir» 3 Lotos negros: ya no dice «unos 5 nodos» sino unos 10 (cada loto da 1).
6. Una guía de oficio (Herrería): la Hebilla de hierro se aprende con Herrería 150 (cuando H3 use `aprende`).

## CHANGELOG

Español:
- La Enciclopedia ya no se atora con los objetos que venden muchos: enseña los comerciantes más cercanos a ti y un
  «y N más» para ver todos (el agua tenía 192).
- Alfa recuerda lo que venden los comerciantes de Forever al abrir su ventana (y tu hermandad también lo aprende):
  «Guíame» y la Enciclopedia ya los cuentan.
- Los tiempos de la Enciclopedia, las mazmorras y la recolección son los mismos que dice la flecha.
- Tu vuelta para juntar ya no se suelta cuando tu guía avanza mientras estás en un nodo.
- Lo que deja cada nodo es el de verdad: un loto negro es un loto, una flor de paz da de 1 a 3, y una veta se mina
  varias veces.
- Las guías de oficio pueden saber con cuánta habilidad te enseña el instructor cada receta.

English:
- The Encyclopedia no longer stalls on items many vendors sell: it shows the vendors nearest to you and an "and N
  more" to see them all (water had 192).
- Alfa remembers what Forever's vendors sell when you open their window (and your guild learns it too): "Guide me"
  and the Encyclopedia now count them.
- Travel times in the Encyclopedia, dungeons and gathering now match what the arrow says.
- Your gathering loop no longer lets go when your guide moves on while you're at a node.
- Each node now yields what it really does: a Black Lotus is one lotus, Peacebloom gives 1 to 3, and a vein can be
  mined several times.
- Profession guides can know the skill each trainer asks for before teaching a recipe.

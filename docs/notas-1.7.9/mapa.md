# 1.7.9 — equipo «mapa», primera ronda

Mejoras 40, 41, 42, 44, 45, 46, 48 y 49 (fichas en `mejoras.json`). Textos nuevos: `en-mapa.json` y
`textos/<loc>/Alfa_1.7.9-mapa.json` (18). Todas las escenas con `ALFA_DIST=dist-179-mapa`.

## 40. Una sola capa para quien te da misiones

**Qué:** «Misiones que puedes aceptar» (`quests.available`, MisionesMapa.lua) y «Misiones por color»
(`mundo.misionesColor`, MisionesColor.lua) pintaban lo mismo y cada una armaba su índice. Ahora:

- El índice es uno: el de `MisionesColor.lua` (ya sabía las misiones que Alfa aprende de Forever).
  `Mc2.Lista(zona, nivel, { ventana, grises })` le da a MisionesMapa lo que pide su capa; cada misión
  lleva `ref` (quien la da). MisionesMapa ya no recorre a todos los que dan misiones por lotes.
- La capa es una: `quests.available`, cada pin del color de la más difícil que da (verde, amarillo,
  naranja, rojo; gris con «Mostrar las grises»). `mundo.misionesColor` sigue vivo: apagado, el pin sale
  del color de siempre. MisionesColor ya no publica `mundo.misionesColor` (la limpia si quedó).
- De fábrica, prendida (`qol.availableQuests = true`, como lo estaba «Misiones por color»).
- Migración 15 (`Capas.Migrar179`): prendida si tenías cualquiera de las dos; apagada si las dos.
- El control de capas ya no trae «Misiones por color»; la ayuda de «Misiones que puedes aceptar» dice los colores.
- MisionesMapa ya no carga los datos de Alfa solo por quien da misiones (como «Misiones por color»:
  nunca al entrar); si ya están (la guía, el mapa), el índice se arma en ratos libres.

**Probado:** `prueba_179_mapa_capas` (control de capas, fábrica, migración 15 en 3 casos),
`prueba_138_mundo` (actualizada: el color sale en `quests.available` y la capa vieja ya no se publica),
`prueba_150_o3b_misionesmapa` (actualizada: fábrica prendida; ventana de nivel y grises con el índice
nuevo), `prueba_171_primera_entrada` (las disponibles llegan en 1,8 s de juego tras cargar los datos),
`prueba_172_forever`, `prueba_156_mapa`, `prueba_150_rendimiento_paginas`, `prueba_172_relojes`: 0 errores.
falla_antes de `prueba_179_mapa_capas`: falla con HEAD.

**Qué mirar en el juego:** quien te da misiones sale en el mapa del juego y en el de Alfa con un solo
signo, de color; en Ajustes del mapa ya no hay «Misiones por color». Se ve distinto: quien antes tenía
apagada «Misiones que puedes aceptar» y prendida «Misiones por color» ahora ve el signo de siempre con
color (y también en el mapa del juego).

## 41. Raros: una sola capa

**Qué:** «Raros en el mapa» (`rares.rare` de RarosPines) y «Raros de tu zona» (`mundo.raros` de
Peligros.lua) pintaban los mismos raros encimados. Queda «Raros de tu zona» con lo de la otra: el
raro que viste hace menos de 2 h brilla y su globo dice «Lo viste hace…», los raros que viste y los
datos no traen (lo de Forever) también salen, clic = su ficha, Mayús+clic = la flecha. RarosPines,
con «Raros de tu zona» prendida, solo pinta el minimapa (`rares.minimapRares`); los tesoros no cambian.
`Pines.lua` CUBRE `rares.rare` → `mundo.raros` por si los dos llegan a salir. Migración 15: si tenías
`rares.worldRares` prendido, «Raros de tu zona» queda prendida.

**Probado:** `prueba_179_mapa_capas` (brillo, globo, raro de Forever, otra zona fuera, clic a la ficha,
RarosPines sin mundo), `prueba_150_o3b_raros` (15 pasos, 0 errores).

**Qué mirar:** en una zona con un raro, un solo pin de raro (no dos encimados); recién visto, brilla.

## 42. El mapa suelta su terreno al cerrarlo

**Qué:** `Lz.Soltar()` (Lienzo.lua) suelta todos los mosaicos y deja la tapa en cero; Ventana.lua lo pide
con `N.Una("mundo.soltarLienzo", 120, …, { fueraDeCombate = true })` al cerrar. Reabrir antes no lo
suelta (y el siguiente cierre vuelve a contar). Al reabrir se piden otra vez con el fundido de siempre.

**Probado:** `prueba_179_mapa_soltar` (reloj fiel: 124 mosaicos abiertos; a 1 min, igual; a los 2 min, 0;
en pelea espera; al reabrir vuelven). falla_antes: falla con HEAD. `prueba_150_terreno` 0 errores.

**Qué mirar:** abrir el mapa de Alfa 2 min después de cerrarlo: el continente aparece y el terreno entra
encima con su fundido (como la primera vez de la sesión). Antes de 2 min, igual que siempre.

## 44. Los jefes que marcas en el plano, en la siguiente versión

**Qué:** `tools/aprende.py --marcas` lee `AlfaNucleoDB.mazmorras.jefesPuestos` (los jefes que moviste con
Mayús + arrastrar) y `entradaMundo`, solo números y solo de las mazmorras de Forever (mapa ≥ 2000), junta
las cuentas (punto medio) y enseña qué cambiaría; `--marcas --aplicar` escribe líneas
`marca(instancia, encuentro, x, y)` entre `-- MARCAS` y `-- FIN MARCAS` de
`src/Alfa_Mazmorras/LugaresForever.lua` (lo demás del archivo no se toca; revisar el git diff).

**Probado:** con dos cuentas de mentira (scratchpad): ignora la mazmorra clásica y la clave no numérica,
promedia el jefe marcado dos veces, escribe, y una segunda corrida dice «Nada que escribir»; el archivo
generado carga y `LUGARES_FOREVER` trae las marcas. Las 4 escenas `prueba_178_*` del plano: 0 errores.
Con tu WTF de hoy: «No hay jefes marcados» (todavía no moviste ninguno).

**Qué mirar:** en una mazmorra de Forever, Mayús + arrastrar cada jefe a su lugar, salir del juego y
correr `--marcas`; si lo que enseña está bien, `--marcas --aplicar`.

## 45. La lupa encuentra PNJ, mazmorras y coordenadas

**Qué:** Buscar.lua: «45 60» (o «45,5 60», «45/60») da un resultado de coordenadas en la zona que miras
(o la tuya); las mazmorras por nombre (`AlfaMazmorras.Entradas()`, nuevo en Capa.lua); los PNJ que Alfa
conoce (`M.Ir.Conocidos`, 3 letras como mínimo, hasta 8). Clic: el mapa va ahí; Mayús+clic: la flecha.
Un PNJ se busca en sus lugares (`Ir.LugarPnj`); en pelea dice que lo intentes al terminar.

**Probado:** `prueba_179_mapa_lupa` (5 pasos). falla_antes: falla con HEAD.

**Qué mirar:** en la lupa del mapa, escribir «45 60», el nombre de una mazmorra y el de un PNJ.

## 46. Los peligros rojos también en el minimapa

**Qué:** Peligros.lua, capa `mundo.peligrosMinimapa` (ajuste del mismo nombre, de fábrica prendido): los
élites rojos (los que te pasan por mucho), los 5 más cercanos, tenues, solo en el minimapa. Se mueve
cada 20 s fuera de pelea; el índice solo se arma si los datos de Alfa ya están (nunca los carga). En el
control de capas: «Peligros rojos en el minimapa».

**Distinto de la ficha:** la ficha pedía «respetando el Modo limpio». La regla del proyecto (1.5.6, B1) es
que «Limpiar mapa» es de los mapas y no toca lo que solo se ve en el minimapa; por eso esta capa
(`minimapa = true`) no se apaga con el Modo limpio. Si Toxic lo quiere al revés, es una línea.

**Probado:** `prueba_179_mapa_capas` (de 1 a 5, tenues, sin el naranja, apagado vacío).

**Qué mirar:** cerca de élites mucho más altos, unas calaveras tenues en el minimapa.

## 48. El globo del pin dice cuánto tardas

**Qué:** DistanciaPines.lua: en otro continente, «~14 min de viaje (en barco)» con `N.Viaje.TiempoHasta`
(nuevo en Velocidad.lua: el tiempo de `V.Ruta` y su primer cruce); lejos (más de 400 yd) en el mismo,
«A 1000 yd, al norte (~2 min)». Solo al pasar el ratón, recordado 10 s por pin, nada en pelea.

**Probado:** `prueba_179_mapa_tiempo`; `prueba_137c_mundo` actualizada (en otro continente ya no salen
yardas, sí el viaje). falla_antes: falla con HEAD.

**Qué mirar:** el globo de un pin del otro continente dice cuánto tardas y en qué.

## 49. La entrada de la mazmorra dice tus misiones de ahí

**Qué:** Capa.lua (`Capa.LineaMisiones`): el globo de la entrada suma «Tienes 2 misiones aquí» (con
Mayús, cuáles, dos como mucho y «y N más»). Con 0, nada; en pelea, nada; nunca carga los datos
(`Vu.MisionesTuyas` en Vuelta.lua).

**Probado:** `prueba_179_mapa_entrada`. falla_antes: falla con HEAD.

**Qué mirar:** con una misión de una mazmorra, el globo de su entrada en el mapa.

# Segunda ronda (mejoras 43 y 47)

Textos nuevos: 7 más en `en-mapa.json` y `textos/<loc>/Alfa_1.7.9-mapa.json` (25 en total).

## 43. Dónde caíste hoy, en el mapa

**Qué:** al caer (`PLAYER_DEAD`) fuera de una instancia, `Rastro.lua` anota tu lugar con el rastro del
día (`r.caidas`: `{ c, x, y, minuto del día, n.º }`; como mucho `Ra.TOPE_CAIDAS = 50`, las más viejas
se van). Sin dato no se anota: posición secreta, en una instancia o en grifo. Qué te tumbó lo da
Combate (`Caida.lua`, al leer la caída unos segundos después) por `AlfaMundo.CaidaQue`, solo a la
última caída de los últimos 2 min; va una sola vez en `r.tumbo` y la caída guarda su número (caer 20
veces ante el mismo pesa como una: 24 caídas ≈ 530 bytes). Se borra con el rastro del día (al entrar
otro día, o tras 4 h quieto con otra fecha). Capa nueva de N.Pines `mundo.caidas`: una calavera tenue
(`map:kill`, color de peligro, 0,5; la última 0,8) con su globo «Caíste aquí a las 21:43. / Te tumbó:
Arañazo, de Garra Vieja.»; en el mapa del juego desde el mapa de una zona (no en el continente) y en
el de Alfa (`Marcas.lua` `CAPAS_MOTOR`, abajo de todo, desde el zoom de zona). Sin avisos.
Interruptor «Dónde caíste hoy» (ajuste `mundo.caidas`, de fábrica prendido) en el control de capas
(grupo Guía, bajo «Tu camino de hoy») y en los controles de Mundo.

**Dónde:** `src/Alfa_Mundo/Rastro.lua` (`Ra.AnotarCaida/CaidaQue/Caidas/Tumbo/PublicarCaidas`),
`src/Alfa_Combate/Caida.lua` (`revisar`), `src/Alfa_Mundo/Capas.lua` (`guia.caidas`),
`src/Alfa_Mundo/Mundo.lua` (fábrica y control), `src/Alfa_Mundo/Marcas.lua` (`CAPAS_MOTOR`).

**Probado:** `prueba_179_mapa_caidas` (7 pasos: capa y fábrica; calavera tenue con hora y qué te
tumbó sin avisos; secreto/instancia no anotan ni pegan lo de la mazmorra afuera; tope 50 y peso < 1 KB;
apagar y prender; se borra al entrar otro día; se pinta en el mapa de Alfa). falla_antes: falla con HEAD.
`prueba_143_combate`, `prueba_142_combate`, `prueba_179_errores_rastro`, `prueba_179_mapa_capas`: 0 errores.
(`prueba_137c_mundo` falla en «un día nuevo no empezó de cero»: es de la mejora 14 de la primera
ronda, que dejó de borrar el rastro a media sesión; ya fallaba antes de esta mejora.)

**Qué mirar en el juego:** cae dos o tres veces en una zona y abre el mapa (el de Alfa y el del juego
en esa zona): calaveras tenues donde caíste; al pasar el ratón, la hora y qué te tumbó (si Combate lo
pudo leer). Dentro de una mazmorra no se anota nada. Se ve algo nuevo en el mapa: las calaveras.

## 47. «Ver en el mapa» una sola misión

**Qué:** en Mis misiones, el **clic derecho** en el renglón de una misión abre el mapa de Alfa
encuadrado en ella y la pinta sola: dónde se hace lo que pide (en tu continente si ahí hay; si no,
donde sea) o, lista o sin lugar para lo que pide, a quién entregarla. Va en su propia capa de un
rato (`quests.una`, solo el mapa de Alfa, siempre a la vista): no toca tus capas de misiones y se va
al cerrar el mapa (o al pedir otra). La ayuda del renglón suma «Clic derecho: dónde se hace, en el
mapa.». Solo sale si se sabe el lugar (`MM.TieneLugar`: datos de Alfa ya cargados; las de Forever sin
lugar aprendido, no). En pelea, se abre al terminar. El clic izquierdo sigue siendo seguirla. Elegí el
clic derecho directo (1 clic) en vez de un menú (2 clics): el renglón no tenía menú y solo hay una cosa
que ofrecer.

**Dónde:** `src/Alfa_Rutas/Pagina.lua` (`verEnMapa`, `M.VerMisionEnMapa`, `renglones`),
`src/Alfa_Mundo/MisionesMapa.lua` (lo de cada misión pasó a `deMision`, que usan el armado de siempre
y `MM.TieneLugar/MM.PinesMision`), `src/Alfa_Mundo/Ventana.lua` (`V.VerMision/MisionVista/SoltarMision`,
`AlfaMundo.VerMision/MisionConLugar`, encuadre `p.caja`), `src/Alfa_Mundo/Marcas.lua` (`quests.una` en
`CAPAS_MOTOR` y `SIEMPRE`), `src/Alfa_Nucleo/Kit/Bloques.lua` (las tarjetas oyen el clic derecho y
solo hacen algo si traen `alClicDerecho`).

**Probado:** `prueba_179_mapa_mision` (con el registro de `prueba_178_misiones_zonas`: el renglón de
«Protege la frontera» trae el clic derecho y la de Forever no; el clic abre el mapa en zoom 17,7 sobre
sus 50 marcas, sin tocar `qol.*` ni la capa de objetivos; al cerrar se va y no vuelve al reabrir; el
clic izquierdo no abre el mapa). falla_antes: falla con HEAD. `prueba_150_o3b_misionesmapa`,
`prueba_178_misiones_zonas`, `prueba_156_mapa`, `prueba_138_mundo`, `prueba_179_mapa_capas/soltar/lupa`,
`prueba_botones` (rutas, mundo): 0 errores.

**Qué mirar en el juego:** Mis misiones, clic derecho en una misión de las clásicas: el mapa de Alfa
se abre sobre ella con sus marcas (y solo las suyas si tus capas de misiones están apagadas); al
cerrarlo y reabrirlo, ya no están. Al pasar el ratón por el renglón, la línea del clic derecho. Una de
Forever que Alfa aún no aprende no lo ofrece.

# Cuarta ronda (mejora 39)

## 39. Saber qué usas: mapa, entradas, buscadores y avisos

**Qué:** `N.Uso` (`src/Alfa_Nucleo/Uso.lua`) solo contaba las páginas de la ventana de Alfa y sus botones.
Ahora cuenta también, solo en tu PC y con una suma (nada del texto que escribes):

- **El mapa** como si fuera una página, `mapa`: cada vez que abres el mapa de Alfa (`V.Abrir`, una vez por
  apertura), sus botones con clave propia (`V.USO_BOTONES` / `V.USO_CLAVES` en `Alfa_Mundo/Ventana.lua`), las
  capas que prendes o apagas tú (`Capas.Poner`/`PonerLimpio` → «capa · id» con `si`/`no`; lo que pide otro módulo
  por `AlfaMundo.ActivarCapa/GuardarCapa/PonerModoLimpio` no cuenta) y lo de Alfa en el mapa del juego
  (`MapaJuego.lua`: «juego · abierto» cada vez que abres el mapa de la M, y sus tres botones).
- **Por dónde abres Alfa**, `entradas`: quien la abre llama `N.Uso.Puerta(nombre)` (desde el motor,
  `AlfaBase.Ventana.Puerta`, que es `O.Puerta` en `Options.lua`) y la primera página que enseña la ventana la
  anota: tecla (`UI/Teclas.lua`), minimapa y lista de addons (`Maps/MinimapButton.lua`, `Mm.AbrirAlfa(puerta)`),
  botón flotante (`UI/Lanzador.lua`), menú Esc (`UI/GameMenu.lua`), recuadro («Mis misiones» de su menú,
  `Rastreador.lua`), `/alfa`, el menú de Alfa (`abrirPagina`) y los ajustes del juego. Sin puerta de hace menos de
  3 s, «otra» (un aviso, Lya, otra ventana). Cerrarla con la tecla borra esa puerta.
- **Las búsquedas terminadas**, `buscadores`: `N.Uso.VigilarBuscador(campo, nombre)` cuenta al dar Enter, salir
  del campo o cerrarlo, con 2 letras o más, una vez por búsqueda y solo si la escribiste tú. Lo hace solo cada
  `K.Buscador` (nombre = `opts.uso`, su página o el marco con nombre donde vive) y el buscador de la ventana
  («ventana»). Con nombre propio: la lupa del mapa («mapa»), la Enciclopedia y las bolsas.
- **Los avisos**, `avisos`: cada `K.Aviso` que sale suma en «firma · id» (o su título sin cifras) y al irse dice
  cómo: `toco` (su botón o su cuerpo), `x`, `esc`, `solo` (se le acabó el tiempo), `otro` (lo quitó Alfa) o `lya`
  (lo dijo ella en su globo). Ganchos chicos en `Kit/Ventanas.lua` (`quitar`, `ponerBoton`, `vencer`, el clic del
  cuerpo).
- Topes: 120 claves en el mapa y 150 avisos (`Us.TOPES`); el total sigue en 800.
- **Lo dicen:** `/alfa uso` y `/alfa rendimiento` (líneas nuevas al final: «Cómo abres Alfa», «Lo que buscas»,
  «Avisos: salieron…» y los que más se van solos; las entradas, búsquedas y avisos ya no salen como páginas), y
  `tools/leer_juego.py` (sección 7: el mapa, las puertas, los buscadores sin usar y los avisos).

**Probado:** `prueba_179_mapa_uso` (4 pasos, 0 errores; `falla_antes`: sí falla con HEAD, los 4 pasos),
`tools/prueba_leer_juego.py` (88 casos, 0 fallas, con el caso nuevo «aparte»), y sin cambios en
`prueba_172_uso`, `prueba_179_interfaz_uso`, `prueba_178_avisos`, `prueba_178_tope_avisos`, `prueba_178_sin_freno`,
`prueba_179_mapa_capas`, `prueba_179_mapa_lupa`, `prueba_132_menu`, `prueba_179_seguimiento_recuadro`,
`prueba_170_usados`, `prueba_179_mapa_mision`, `prueba_137b_enciclopedia`; `revisar.py` sin errores.
(El banco no corre el OnHide de los hijos al esconder un marco: la prueba lo corre en el campo, como el juego.)

**Qué mirar en el juego:** nada cambia en pantalla. Tras unos días, `/alfa uso` dice por dónde abres Alfa, qué
buscas y qué avisos se van solos; y `python -I -X utf8 tools/leer_juego.py` lo mismo desde el archivo. Los 7 días
de la ficha cuentan desde que se instala la 1.7.9.

## Revisión (después del revisor)

- **#1 Índice del buscador atrasado (cierto).** `.venv/Scripts/python -I tools/indice_ajustes.py --revisar` dice que sobran «Misiones por color» y «Raros en el mapa» y que «Misiones que puedes aceptar» y «Raros de tu zona» traen la descripción vieja. `motor/Alfa/UI/IndiceFilas.lua` lo arma la integración: hay que volver a correr `python -I tools/indice_ajustes.py` (queda en para_integrar). La prueba que lo atrapa es el mismo `--revisar` dentro de `prueba.py`.
- **#2 `prueba_137c_mundo` en rojo (cierto).** El paso del rastro esperaba que cambiar la fecha a media sesión borrara el camino; desde la mejora 14 (equipo de errores) eso ya no pasa. El paso ahora revisa que a media sesión el camino siga y que `Ra.AlEntrar(true)` (entrar al juego otro día) lo empiece de cero. Con HEAD falla («a media sesión, cambiar la fecha borró el camino»).
- **#3 Peligros del minimapa sin índice (cierto).** Con solo «Peligros rojos en el minimapa» prendida, al cargarse los datos de Alfa nadie armaba el índice. Ahora `ADDON_LOADED` de `Alfa_Datos` también mira `activaMini()`, y el reloj de 20 s, si no hay índice, lo pide en un rato libre (`indexarParaMinimapa`, que nunca carga los datos). Prueba: `prueba_179_mapa_revision.lua` paso #3 (con lo de antes, «el reloj del minimapa no lo pidió»).
- **#4 Raros normales en el minimapa (cierto).** `Pe.Peligro` da «alto» a un raro no élite que te pasa por 3; el minimapa tomaba todo grupo con prioridad 3. Ahora `pinesMinimapa` recorre los grupos y solo toma los que traen un élite rojo (`Pe.EliteRojo`); el pin se arma con el mismo `pinGrupo` que el mapa. En el mapa nada cambia (el raro sigue en rojo en «Peligros»). Prueba: `prueba_179_mapa_revision.lua` paso #4.
- **#5 La prueba del globo no usaba el buscador real (cierto).** `V.TiempoHasta` ahora devuelve también el motivo de `V.Ruta`; `DistanciaPines` no recuerda un «ocupado» (ni «combate» ni «sinDatos»): al volver a pasar el ratón pregunta otra vez. `prueba_179_mapa_tiempo.lua` carga `Alfa_Viajes` y pide de Menethil a Auberdine con el buscador de verdad (sale «~44 min de viaje (en zepelín)», el jugador del banco es de la Horda), y un paso nuevo revisa que tras un «ocupado» el globo hable a la siguiente.
- **#6 Valor de fábrica de `qol.availableQuests` (cierto, a propósito).** Pasó de false a true por la mejora 40 (lo cubre la migración 15). Falta `python -I tools/fabrica.py --aceptar` en la integración (escribe `tools/banco/referencia/fabrica.json`).

En el juego: con «Peligros» y «Raros de tu zona» apagadas, los élites rojos aparecen en el minimapa a los pocos segundos de que algo cargue los datos (abrir la guía), sin abrir el mapa; un raro normal ya no sale ahí.

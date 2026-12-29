# Alfa - Mazmorras

La mazmorra para tu nivel con un clic para prepararte, y de cada mazmorra sus jefes,
botín, misiones y consejos. Desde la 1.0 es **la única vista de las mazmorras**: el
diario del motor (`SHOW_DUNGEON`) y su tarjeta de mazmorra abierta (`DUNGEON_TOAST`)
se reemplazan con esta página y con avisos del Kit (`Reemplazos.lua`).

## Qué hace

- **Inicio** (`/alfa mazmorras`): arriba, **Para tu nivel ahora** en grande: una
  mazmorra recomendada (la de tu nivel con más misiones que ya puedes recoger; la que
  pisas si estás dentro; la siguiente si aún no llegas a ninguna) con el arte de su
  zona y su botón **Prepárame**. Debajo, **todas las mazmorras** por rango (10–20 …
  50–60, Bandas) en tarjetas con su arte, rango, zona e insignias (tu nivel, hecha,
  jefes vencidos, de Forever, entrada enemiga). Al final, tu progreso en corto, solo
  si ya tienes.
- **Prepárame** (`Plan.lua`): recoge **solo las misiones que ya puedes tomar** y te
  lleva a la entrada (la guía de recogida del motor con la regla de la tarjeta:
  `Dungeons.PickUp(key, true)`), y dice qué les falta a las demás: tu nivel o una
  misión antes. Una misión cuya cadena pasa por una previa de un nivel que aún no
  tienes espera. Sin nada que recoger, solo la flecha a la entrada.
- **Página de cada mazmorra**: cabecera con su arte, rango, mejor nivel, zona y tus
  jefes vencidos (huellas), y pestañas (solo las que tienen algo):
  - **Resumen**: qué hacer ahora (prepárate, entrega tus misiones, estás dentro y
    quién sigue, o todavía es pronto y por qué), lo que valen sus misiones, sus
    requisitos y llaves con «Guíame», y atajos (ver en el mapa, ya la hice antes,
    olvidar mi progreso aquí).
  - **Jefes**: cada uno con su número o su marca de vencido, su nivel, si es el
    final, opcional o raro, sus consejos (por papel), su botín en íconos y sus
    misiones. En **modo historia** los jefes sin vencer quedan por descubrir; sus
    consejos se pueden ver a propósito.
  - **Botín**: por jefe, con «Todo» o «Lo que me sirve», la probabilidad, si ya lo
    tienes y la flecha de mejora del motor; lo poco probable aparte.
  - **Misiones**: para recoger ahora, en tu registro (lista para entregar, en curso),
    todavía no (con lo que le falta), no son para ti y hechas. «Llévame» pone la
    flecha en quien la da o la recibe.
  - **Consejos**: antes de entrar (solo en las mazmorras que los tienen) y los avisos
    de jefes del juego, con un enlace a sus ajustes.
- **Tu progreso** (`/alfa mazmorras progreso`): mazmorras hechas, jefes vencidos y botín
  obtenido, por personaje.
- **Avisos del Kit**: al entrar a una mazmorra (con un clic a sus jefes), al descubrir
  un jefe (a su botín), al completarla (a entregar tus misiones) y cuando una mazmorra
  se abre para ti (con «Prepárame»).
- **Entradas en el minimapa** (capa `mazmorras.entradas`, con Alfa_Mundo en su control
  de capas): el motor ya las pinta en el mapa del mundo; en verde las que ya hiciste.

## Ajustes (Ajustes > Descubrir > Mazmorras)

**Tu diario de mazmorras**: `historia` (sí), `avisoDescubrir` (sí), `avisoEntrar` (sí),
`meSirve` (no), entradas en el minimapa (`capaEntradas`, sí) y borrar todo tu progreso.
**Avisos de jefes**: las opciones de la línea de tiempo y de los mensajes de Blizzard
(CVars, `Avisos.lua`), explicadas, con «Dejarlo como recomienda Alfa» y «Probar la línea
de tiempo». `/alfa mazmorras ajustes` abre esa pestaña.

Progreso por personaje en `AlfaNucleoCharDB.mazmorras` (`hechas`, `jefes`, `botin`);
las entradas para el minimapa en `AlfaNucleoDB.mazmorras.entradas`.

## Para otras áreas

```lua
AlfaMazmorras.Abrir(key | nil[, pestana])   -- "resumen" | "jefes" | "botin" | "misiones" | "consejos"
AlfaMazmorras.Recomendada()  -- { key, nombre, zona, min, max, modo, recoger, esperan, hecha } | nil
AlfaMazmorras.Preparar(key)  -- recoge lo que puedes tomar y te lleva a la entrada
AlfaMazmorras.Frase(key)     -- qué hará Prepárame, en palabras
-- 1.3.7
AlfaMazmorras.Tarjeta()      -- la tarjeta de Hoy: { key, nombre, modo, titulo, texto, recoger, listas, accion, abrir } | nil (dentro: nil)
AlfaMazmorras.Dentro()       -- dentro de una mazmorra: { key, nombre, jefe = { nombre, n, vencidos, total }, misiones, faltan, seg, record, abrir } | nil
AlfaMazmorras.Crono()        -- { hora, limite, libreEn, dentro }: el límite de instancias por hora
AlfaMazmorras.Historial(n)   -- el botín de tu grupo: { { t, k, id, link, quien, tirada, tipo }, ... }
```

1.3.7: la recomendada resta la distancia a la entrada (otro continente pesa como
dos niveles y medio); la siguiente que se abre pronto ofrece «Recoger sus misiones
ya»; el plan ya no se rehace con cada QUEST_LOG_UPDATE (firma del registro,
`P.Revisar`); el mapa de los jefes (`Pz.MapaJefes`, el camino numerado, sin
coordenadas: los datos no las traen); `Cronometro.lua` (récord por mazmorra y el
límite de 5 instancias por hora), `Consumibles.lua` (ajuste `consumibles`) y
`BotinGrupo.lua` (ajuste `historial`, en Tu progreso).

## Archivos

`Datos.lua` (el diario propio desde los datos de Alfa: lista, entradas, jefes,
misiones, requisitos; botín de `AlfaDatos.Botin`; progreso, eventos y lo que se aprende
al jugar: entradas y jefes de las mazmorras de Forever, el botín que viste, los pisos),
`Avisos.lua` (CVars de los avisos de jefes), `Plan.lua` (qué misiones puedes tomar y qué
les falta; «Prepárame» y «Entregar» como planes de Alfa), `Piezas.lua` (bloques propios
hechos con el Kit), `Ajustes.lua`, `Vista.lua` (la página), `Reemplazos.lua`, `Capa.lua`
(minimapa). 1.5.0: sin nada del motor (`Alfa.Dungeons`, `Codex`, `Pins`, `UI`).

## Consejos (`src/Alfa_Mazmorras_Consejos/Consejos/<Mazmorra>.lua`)

1.5.0 (O57): van en su propio paquete a pedido, `Alfa_Mazmorras_Consejos`: se cargan
la primera vez que se piden los jefes de una mazmorra (nunca al entrar ni en combate) y
`Entregar.lua` se los da a esta página (`AlfaMazmorras.RecibirConsejos`).

```lua
M.Consejos["deadmines"] = {
	general = { { "español", "English" } },
	[644] = { { "español", "English", rol = "tanque" } },  -- id del PNJ del jefe
	e548 = { ... },                                        -- grupo sin PNJ: "e" .. encuentro
}
```
`rol`: `tanque`, `cura`, `dano` o nada (todos). Hay consejos para Sima Ígnea, Cuevas de los
Lamentos, Minas de la Muerte, Castillo de Colmillo Oscuro, Mazmorras de Ventormenta,
Cavernas de Brazanegra, Gnomeregan, Horado Rajacieno, Monasterio Escarlata, Zahúrda
Rajacieno, Uldaman y, desde la 1.9.6, Zul'Farrak, Maraudon y el Templo Sumergido. Los de la
1.9.6 llevan `hz = { números }`: las habilidades en que se apoya cada consejo, sacadas de VMaNGOS
y CMaNGOS; `tools/consejos_fuente.py` comprueba que sean de ese jefe.

## Para verificar en el juego

1. `/alfa mazmorras`: «Para tu nivel ahora» recomienda una que te queda bien; el arte de
   las tarjetas se ve; los rangos tienen sus mazmorras.
2. **Prepárame** en una mazmorra con misiones: se abre la guía en una pestaña nueva, la
   ventana de guía se muestra y **ningún paso manda a una misión que todavía no puedes
   tomar**. Un aviso dice cuántas recoges y cuáles esperan.
3. Pestaña **Misiones**: cada una dice lo que le falta (nivel, la misión antes, otra
   clase, se toma dentro). «Llévame» pone la flecha en quien la da.
4. Al subir de nivel y abrirse una mazmorra: sale el aviso del Kit (no la tarjeta del
   motor); al cerrarlo, la siguiente tarjeta del motor puede salir.
5. `/alfa dungeons`, el acceso «Diario de mazmorras» de Tu guía y el botón del centro
   abren esta página, nunca el diario del motor.
6. Dentro de una mazmorra: aviso de entrada; al vencer un jefe, aviso de descubierto;
   al vencer el último, aviso de completada. Confirmar que `ENCOUNTER_END` llega con el
   id de encuentro de las páginas del motor y `success = 1`.
7. Ajustes > Descubrir > Mazmorras: las dos secciones nuevas; cada interruptor de avisos
   cambia su CVar; «Probar la línea de tiempo» muestra tres marcas que se borran.
8. Las insignias y sobretítulos con acentos («ESTÁS AQUÍ», «DESPUÉS DE OTRA») salen
   bien en mayúsculas.

## 1.4.3

- **El resumen de la vuelta** (`Resumen.lua`): `v.muertes` (PLAYER_DEAD dentro), `v.wipes` y `v.jefes` (al intento en que cayó cada uno, envolviendo `Iv.Fin`), y quién hizo qué (`Rs.QuienHizo`: lo primero de daño, curación y cortes del medidor «todo»). `Rs.Lineas(v)`.
- **Tu historial por mazmorra** (`Rs.Guardar/Historial/LineaHistorial`): `N.DatosPersonaje("mazmorras").vueltas[key]` (objetos, botín, últimas 5 vueltas) más el cronómetro; tarjeta «Tu botín aquí» en el resumen de la mazmorra y `/alfa mazmorras historial`.
- **Antes del jefe** (`AntesDelJefe.lua`): Lya dice el consejo de TU papel (`mazmorras.lyaJefes`) y, si tanqueas o diriges, «Calavera» y «Cruz» con botones seguros `/tm 8` y `/tm 7` (`mazmorras.marcasJefe`). Fuera de combate, una vez por jefe y entrada.
- **Lo que conviene llevar** (`Consumibles.lua`, `Co.Recomendados(key)`): pociones, vendas, venenos de pícaro y antídotos o remedios si sus consejos hablan de veneno o enfermedad; fila «consumibles» en la lista de cotejo y `Ct.Avisar(key)` (`/alfa mazmorras listo`).
- Prueba: `tools/banco/prueba_143_combate.lua`.

## 1.4.5 (el mapa y la brújula, más Zelda; plan 1.4.4: 3, 4, 6-10)

- **Consejo por jefe** (`AntesDelJefe.lua`): `Aj.ConsejoJefe(key, jefe, papel)` / `AlfaMazmorras.ConsejoJefe` -> texto, papel (nil = para todos). `jefe` = tabla de `D.Jefes`, id, encuentro, PNJ o nombre. Lo usan el globo de cada pin del mapa (`Md.InfoPin`) y la ayuda de la brújula (`Bj.Ayuda`).
- **Entrada** (`Brujula.lua`): `Bj.Entrada(mapa)` -> x, y, "datos" (la del plano de Alfa, `Md.PlanoPropio`). El camino punteado empieza en ella.
- **Aro propio** (`Media/brujula-aro.tga`, `tools/brujula.py`): N/O/S/E son texto del Kit (claves `N [rumbo]`...); con tu rumbo real la rosa gira (`Bj.GirarRosa`).
- **Pisos**: `Bj.HaciaPiso(s, destino)` («sube»/«baja» por `relativeHeightIndex`), botón «Ver ese piso» -> `Md.VerPiso(mapa)` / `Md.Abrir(mapa)`.
- **Diagnósticos** (`/alfa errores`): `Bj.RevisarTecla()` (la M tomada fuera: se devuelve sola). Puntos de `/alfa confirmar`: `mazmorras.jefesPlano/teclaM/entrada/pisos`.
- 1.7.0 (M10): `SalasManada.lua`, la entrada y los pasos por el mapa del juego se quitaron (en Forever nunca corren). La sala de cada jefe se aprende en el plano de Alfa al empezar su pelea.
- Prueba: `tools/banco/prueba_145_mapa.lua`.

## 1.5.6 (Forever dentro de Alfa; notas en `docs/notas-1.5.6/forever.md`)

- **Las mazmorras de Forever se aprenden al jugarlas** (`Aprender.lua`, F4): del diario del juego si responde (`GetEncountersOnMap` por piso, `EJ_GetEncounterInfoByIndex` para el orden y el último), al empezar cada pelea (encuentro, nombre, PNJ de `boss1..5`, lugar en el plano, niveles) y del botín (el GUID del cuerpo de un jefe dice su PNJ). Se guarda en `AlfaNucleoDB.mazmorras.aprendidas[key]` (`D.AprenderJefe`, `D.AprenderFinal`): `total` y `final` salen del diario o de tu vuelta con más jefes (al salir vivo). Sin saber el último, la primera vuelta no dice «¡Completaste!» a medias; al salir, un aviso: «Alfa aprendió N jefes de X».
- **Lo que se enseña la siguiente vez**: `D.Jefes` (nombre, `lugar`, niveles, `aprendido`), el rango de niveles de la lista, `D.BotinVisto(npc)` (lo que viste soltar, con %; y lo de la manada en `vistosManada`, sin %) en la pestaña Botín y en el pin del jefe (`Pj.Botin` -> fuente "visto"), los pines de la brújula y el mapa de adentro (`Bj.Pines`: lugar aprendido por encuentro).
- **La manada** (Red `g`, `Alfa_Manada/Aprende.lua`): `1g|j|<mapa>|<enc>|<npc>|<orden>|<plano>|<x‰>|<y‰>|<total>|<final>` y `1g|k|<npc>|<objeto>|...`; entra con dos lobos (`N.Aprende.AlMazmorra(Fa.Puente)`). `tools/aprende.py` lo exporta («mazmorras», «encuentros» y el botín en «botin»).
- **Vencer a un jefe sin datos, sin tirón** (R3, `Datos.lua`): `alVencer` busca en la mazmorra donde estás (y sus alas), luego en el índice de números (`D.IndiceEncuentros`, de `AD.Mazmorra`, listo al entrar); los datos se cargan en su propio cuadro; el aviso sale un momento después (`N.Una`, fuera de combate).
- **Entrar, una sola tarjeta** (N7, `Vista.lua`): «Entraste a X» con sus jefes, lo que hay para ti (`Pm.ParaLaEntrada`, ya no sale aparte) y «Te falta: …» en corto (`V.FaltasCorto`), con «Ver sus jefes» y «Ver el mapa». «Descubriste a X» con el nombre del encuentro si el del jefe no llegó (sin nombre, nada).
- **Antes de entrar, antes** (N7, `Cotejo.lua`): al llegar a la entrada de una mazmorra de tu nivel (90 yd), una vez por sesión y solo si falta algo (`Ct.RevisarCerca`, `Ct.VigilarCerca`: un reloj solo en una zona con una entrada para ti).
- **El final, una vez** (N7): el podio va en la tarjeta del resumen (`Rs.ConPodio`, botón «Ver el podio»); sin tarjeta, su aviso. `AlfaMazmorras.UltimoFin()` para Lya.
- **El consejo de cada jefe** (B6, `AntesDelJefe.lua`): a Lya con `enMazmorra`, «dicho» solo si habló, sin repetir lo que ella acaba de decir (`AlfaLya.Historial`); `Aj.BuscarJefe` acepta el número del jefe (lo que pide `Lya/Jefes.lua`).
- **Reiniciar** (B10, `Reiniciar.lua`): no se ofrece muerto o fantasma ni con alguien del grupo en la instancia (`Re.GrupoDentro`, por `UnitPosition`).
- Prueba: `tools/banco/prueba_156_forever.lua` (y `prueba_146_podio.lua` al día con el podio en la tarjeta).

## 1.9.6: las que son varias (`Partes.lua`)

El Monasterio Escarlata (189) son cuatro mazmorras y La Masacre (429), tres. Cada parte tiene su clave (`scarlet-monastery-library`…) y sus
niveles, jefes, final, botín, misiones, llave, puerta, plano y vuelta. La clave de siempre (la «madre») es la mazmorra entera: se usa adentro
mientras no se sabe la parte, y guarda los tiempos y vueltas de antes. `D.Lista()` da solo las partes; `D.Elegir(madre)`, la que toca.
En cuál estás lo dice la puerta que cruzaste (tu lugar antes de la pantalla de carga), tu lugar adentro si el juego lo da, y el jefe, que manda.
Los datos de una clave se piden con `D.MazmorraDe(AD, key)`, nunca con `AD.Mazmorra(mapa)`. Maraudon es una: sus dos puertas se juntan adentro.

## 1.9.6: la que conviene, de qué vas y qué llevar

- **¿Mazmorra o misiones?** (`Conviene.lua`, `AlfaMazmorras.Conviene()`): un renglón en Mis misiones con la recomendada y por qué; sin vueltas medidas no da experiencia y dice que falta medir.
- **La cadena completa** (`Plan.lua`): `e.recoger` son solo las de hoy; las que piden otras antes van en `e.cadena`, con sus pasos (`AlfaRuta.PasosAntes`) y su plan (`P.Cadena`). `P.PorGris` dice las que se quedan grises en uno o dos niveles.
- **Seguras y por suerte** (`ParaMi.lua`, `Pm.Contar`): la recompensa de misión que te mejora cuenta como segura, junto al botín de jefes.
- **Voy de tanque o de daño** (`Papel.lua`): elección por personaje en «Antes de entrar»; cambia el texto para pedir grupo y dice lo que te falta.
- **Comida y filo** (1.9.7, `PorPoner.lua`, `AlfaMazmorras.PorPoner(filtro)`): lo que ya llevas y no traes puesto (piedra, contrapeso, aceite, veneno, comida que da un beneficio), de una cosa a la vez y fuera de pelea. El botón seguro es `AlfaReadyButton`, en la fila del recuadro (`Alfa_Comodidades/Botones.lua`, `qol.readyButton`).
- **Llévame a comprar** (`Consumibles.lua`, `Co.Comprar`): la poción de tu nivel (o la anterior, si esa no la vende nadie), al vendedor más cercano de los datos de Alfa que esté ahí cualquier día, no solo en una feria; lo que nadie vende (vendas, venenos, remedios) abre «Cómo conseguirlo».

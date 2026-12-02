# 1.5.6 — Equipo 6 («forever»): Forever dentro de Alfa

Puntos del plan: **F1, F4, R3, N7, B6, B10**. Evidencia: `analisis-combate-social.md` (C3, C5, C6, C7, C8),
`analisis-guias.md` (H7) y `analisis-rendimiento.md` (H6). Build y escenas en `dist156-forever`.

## Qué hice

### F4 — las mazmorras de Forever se aprenden al jugarlas
- **Nuevo `src/Alfa_Mazmorras/Aprender.lua`** (en el `.toc`, al final). Aprende de lo que da el juego, sin webs:
  - **el diario del juego, si Forever lo trae**: al entrar, fuera de combate y en un rato libre (`N.AlLibre`),
    `C_EncounterJournal.GetEncountersOnMap` en cada piso (encuentro, nombre, lugar en el plano) y, si existe,
    `EJ_GetEncounterInfoByIndex` + `GetInstanceForGameMap`/`EJ_GetInstanceForMap` (orden, cuántos son y el último:
    lo del diario ya no lo cambian tus vueltas ni la manada, `a.fd`). Todo con guardas: si no responde, no pasa nada;
  - **al empezar cada pelea** (`ENCOUNTER_START`, en combate solo se anota): encuentro, nombre (del juego, en tu idioma),
    PNJ de `boss1..5` (el que se llama como el encuentro, o el único; si no, el de `PinJefe`), su lugar en el plano
    (`MapaDentro.Posicion`, si el juego da tu posición) y sus niveles (`UnitLevel`). Así hasta una caída enseña al jefe;
  - **al abrir su botín**: el GUID del cuerpo de un jefe que viste pelear dice su PNJ si aún no se sabía, y lo que soltó
    se cuenta como antes (`vistos`, ahora con `D.Jefes(key)` y no solo con la lista que ya estaba armada);
  - **al salir vivo** de una vuelta con más jefes vencidos que nunca: cuántos tiene (`a.total`) y cuál cierra la vuelta
    (`a.final`). Un solo aviso: «Alfa aprendió N jefes de X» con «Ver sus jefes».
- **`Datos.lua`**: `D.AprenderJefe(key, enc, info, f)` y `D.AprenderFinal(key, total, final, f, diario)` (lo tuyo manda;
  lo de la manada solo llena huecos); `D.Jefes` trae de cada jefe aprendido su nombre, `lugar`, niveles y `aprendido`,
  con id estable `e<encuentro>`. **El jefe final**: con datos, el último de los datos (antes un encuentro aprendido de
  más quedaba de final); sin datos, `a.final`, o el último cuando ya conoces a todos (`a.total`, o el `e.jefes` que la
  cuenta guardaba de antes); si no se sabe, ninguno: **antes cada jefe nuevo de la primera vuelta era «el último»** y la
  mazmorra quedaba «hecha» con el primero. El rango de niveles de la lista sale de sus jefes (de 2 abajo a 3 arriba).
  `D.BotinVisto(npc)`: lo que viste soltar (con %) y lo que vio la manada (`vistosManada`, sin %), en la pestaña Botín.
  `D.Cuenta` cuenta los que tiene aunque no los conozcas a todos; la cuenta aprendida ya no se guarda en `e.jefes`.
- **Se enseña la siguiente vez**: `PinJefe.lua` (lo que suelta: lo visto, con su nota), `Brujula.lua` (pines con el
  lugar aprendido por encuentro, aunque el nombre llegue secreto), `EnVivo.lua` (se reindexa al aprender un jefe),
  la página (jefes, rango, cuántos), el podio y el resumen (que ya saben qué jefe es el final).
- **La manada** (`src/Alfa_Manada/Aprende.lua` + `src/Alfa_Nucleo/Aprende.lua`): Red `g`, tipos nuevos
  `1g|j|<mapa>|<enc>|<npc>|<orden>|<plano>|<x‰>|<y‰>|<total>|<final>` (espera de una criatura, 120 s) y
  `1g|k|<npc>|<objeto>|...` (en pedazos como lo que vende un comerciante). Entra con **dos lobos** (`Ap.AlMazmorra`,
  partes «jefe», «lugar», «final» y «botin», cada una con su firma). Un Alfa de antes los tira como «malos», sin más.
  `/alfa aprende` dice además «Y N jefes de M mazmorras de Forever» (`AlfaMazmorras.AprendidoTexto`).

### F1 — las misiones de Forever del registro
- `src/Alfa_Nucleo/Aprende.lua`, sección «1.5.6 (F1)»: al entrar (12 s), al cambiar de zona y con cada misión que entra
  o sale (`N.UnaSiNo`, fuera de combate e instancias, `Ap.POR_PASO` = 3 misiones por cuadro), por cada misión del
  registro que **las bases no traen** (`Ap.MisionEnLasBases`): su nivel (`C_QuestLog.GetInfo`), sus objetivos (tipo y
  cuántos) y la zona donde el mapa del juego pone sus objetivos (`C_QuestLog.GetQuestsOnMap` del mapa donde estás,
  mientras no está lista: `zo[0]`). Una misión que ya llevabas al instalar (o que tomaste sin Alfa) ahora deja todo eso.
- **Ids de los objetivos**: al avanzar un objetivo (`QUEST_LOG_UPDATE`/`QUEST_WATCH_UPDATE`, una mirada por ráfaga), lo
  que cayó desde la última mirada (`PARTY_KILL`, tu grupo) o lo que recibiste (`CHAT_MSG_LOOT` propio). Si un solo PNJ (u
  objeto) alcanza el avance, es un voto; con `Ap.VOTOS` = 2 votos iguales (1 si el objetivo pide uno) queda su id. Y su
  lugar (donde cayó, o donde estabas): `zo[k]`. Solo se anota mientras hay algo que aprender (`nSeguidas > 0`).
- La cadena sigue saliendo de `QUEST_DETAIL` (el mismo PNJ te ofrece la siguiente) y viaja como «antes».
- `AD.Mision` de una misión aprendida trae `lugaresObjetivo = { [k] = { { c, wx, wy, r = 60 } } }`
  (`Ap.LugaresObjetivo`). La manada: `1g|q|<qid>|<tipo>|<id>|<cuántos>|...` (los ids, enseguida) y
  `1g|z|<qid>|<k>|<c>|<wx>|<wy>` (un lugar, con la espera de los lugares); dos lobos. Solo números: ni títulos ni textos.

### R3 — vencer a un jefe sin datos, sin tirón
- `alVencer` (`Datos.lua`) **en partes**: si los datos no estaban cargados, se cargan en su propio cuadro y lo demás va en
  el siguiente; el jefe se busca en la mazmorra donde estás y sus alas (`hermanas`), luego en el **índice de números**
  `D.IndiceEncuentros()` (encuentro → mazmorra y PNJ → mazmorra, de la línea `AD.Mazmorra` de cada una, ya en su caché;
  se arma al entrar, `N.Despues(1.5)` fuera de combate) — **nunca `D.Jefes` de todas** (antes: las misiones y el botín de
  cada jefe de 30 mazmorras). Aprender un jefe ya no borra la lista ni el índice (se actualiza su fila). El aviso sale un
  momento después (`N.Una`, fuera de combate).

### N7 — entrar a una mazmorra
- **Una sola tarjeta** (`Vista.lua`, `M.Anunciar("entrada")`): «Entraste a X» con sus jefes («N jefes, M vencidos» o
  «Alfa aprende sus jefes al pelear con ellos»), lo que hay para ti (`ParaMi.ParaLaEntrada`: ese aviso ya no sale aparte)
  y «Te falta: comida y agua.» en corto (`V.FaltasCorto`, de `AlfaInicio.Faltas`), con «Ver sus jefes» y «Ver el mapa».
- **«Antes de entrar a X» llega antes de entrar** (`Cotejo.lua`, `Ct.RevisarCerca`/`Ct.VigilarCerca`): al llegar a 90 yd
  de la entrada de una mazmorra de tu nivel, aunque no la pidieras con «Prepárame», una vez por mazmorra y sesión y solo
  si falta algo. El reloj (`mazmorras.cerca`, cada 4 s) solo corre en una zona con una entrada para ti (las entradas de la
  cuenta: no se carga nada). Lo de adentro (`Inicio/Listo.lua`) es del equipo 3: ver «Para el coordinador».
- **«Descubriste a X» con nombre**: el del jefe o el del encuentro que da el juego en `ENCOUNTER_END`; sin ninguno, no sale.
- **El final, una vez**: el podio va en la tarjeta del resumen de la vuelta («Ver el podio», `Rs.ConPodio`); sin tarjeta
  a la vista (ajuste apagado, o lo oculto que se calcula al salir), su aviso de siempre. `AlfaMazmorras.UltimoFin()` dice
  si la tarjeta ya contó el final (para Lya, equipo 3).

### B6 — el consejo de cada jefe
- `AntesDelJefe.lua`: a Lya con **`enMazmorra = true`** y **«dicho» solo si habló** (antes quedaba dicho aunque Lya lo
  descartara: nunca salía ni se reintentaba); no repite lo que Lya acaba de decir (`AlfaLya.Historial`, 10 min).
- `Aj.BuscarJefe` acepta **el número del jefe**: `Lya/Jefes.lua` pide `AlfaMazmorras.ConsejoJefe(key, n, papel)` con
  el número («el 2 de 7») y antes no lo encontraba → salía el consejo de plantilla. Ahora es el consejo de ese jefe: un
  solo sistema.
- **Falta una línea del equipo 3** en `Lya/Cerebro.lua` (ver «Para el coordinador»): `API.Decir` no pasa `enMazmorra`.

### B10 — reiniciar
- `Reiniciar.lua`: `Re.Puede` dice «muerto» (muerto o fantasma) y «grupoDentro» (alguien del grupo en el mapa de la
  instancia que dejaste, por `UnitPosition`; si el juego no lo da, no frena). Así ya no sale «¿Reiniciar la mazmorra?» al
  liberar el espíritu con tu grupo adentro. Textos nuevos para `/alfa mazmorras reiniciar`.

### tools/aprende.py
- Lee también `AlfaNucleoDB.mazmorras` (`aprendidas`, `vistos`, `jefesNpc`; nunca `n`/`loc`: sin nombres) y exporta
  `zonas` de cada misión, los ids de objetivos que una cuenta sabe y otra no (`llenar_ids`), `mazmorras`, `encuentros`
  y el botín de los jefes aprendidos en `botin`. Probado con una cuenta de mentira (dos cuentas sumadas, sin nombres).

## Formato nuevo de `fuentes/datos/aprendido.json` (para `guias.py`, equipo 5, y `datos.py`, equipo 1)

```json
"misiones": { "88756": { "nivel": 24, "objetivos": [1, 260001, 6, 2, 0, 3],
              "zonas": { "0": [[0, 14770, 600]], "1": [[0, 14680, 550], [0, 14760, 551]] } } },
"mazmorras": { "3065": { "clave": "the-hall-of-thanes", "total": 4, "final": 3004,
               "jefes": [ { "encuentro": 3001, "npc": 250001, "orden": 1, "lugar": [9301, 0.2, 0.3], "nivel": [15, 15] } ] } },
"encuentros": { "3001": 250001 },
"botin": { "250001": { "veces": 2, "objetos": { "880101": 2 } } }
```
- `objetivos`: `[tipo, id, cuántos, ...]` (1 matar, 2 juntar, 3 usar); **id 0 = no se sabe** (Forever no lo dice).
- `zonas[k]`: dónde se cumple el objetivo k (1, 2, … en el orden de `objetivos`; **"0" = la zona donde el mapa del juego
  pone los objetivos**), puntos `[c, x, y]` al mundo como los de los PNJ (`c` = el mapa del servidor:
  0 Reinos del Este, 1 Kalimdor, 2991 la Isla Zephras…; x, y enteros). Radio sugerido: 60 yd.
- **Para `guias.py`**: hoy un objetivo `t == 1` sin puntos da «objetivo sin lugar» (`guias.py:470-475`). Propuesta: si
  `ref == 0` (o sin puntos) y la misión trae `zonas[k]` (o `zonas["0"]`), usar esos puntos como sus lugares (y sumar su
  `c` a `CONTINENTES` si es 2991). El nivel del PNJ no se sabe: usar el de la misión.
- **Para `datos.py`**: `mazmorras[mapa].jefes` (`orden:encuentro:npc`) puede entrar en la línea de `mazmorras` de las de
  Forever (2959, 2998, 2999, 3065), que hoy no tienen ninguna; `encuentros` en `AD.JefeDeEncuentro`; el botín ya entra
  por `botin` (como el de cualquier PNJ). `zonas` podría ir como un campo nuevo de `Misiones` (opcional).

## Antes y después (medido)

| Qué | Antes (1.5.5) | Después |
|---|---|---|
| Vencer a un jefe que los datos no traen (`analisis156_combate-social_mazmorra.lua`, «jefe nuevo», BANCO_PERFIL) | 21,0 ms en ENCOUNTER_END + 1 s; `alVencer` 19,45 ms y 2,8 MB en un cuadro | 2,0 ms en todo el segundo; lo más caro 0,38 ms y 15 KB |
| Jefes armados de otras mazmorras al vencer a uno nuevo (`prueba_156_forever`) | 29 | 0 |
| Una mazmorra de Forever tras una vuelta (`prueba_156_forever`) | 3 jefes sin nombre, sin lugar, sin niveles; cada uno «el último»; botín: «sinBotin» | 3 jefes con PNJ, nombre, lugar en el plano y niveles; el último solo cuando se sabe; botín con %; aviso «Alfa aprendió 3 jefes» al salir |
| Entrar a las Minas (escena de análisis): avisos de Mazmorras | 1 «Entraste a» + «Para ti en» aparte cuando hay mejoras (2 en `prueba_156`) | 1 tarjeta con todo y «Ver el mapa» |
| Entrar (toda la escena) | 2 avisos, 2 sonidos (uno es `Inicio/Listo.lua`) | igual mientras el equipo 3 no quite el suyo de adentro; con ese cambio, 1 aviso y 1 sonido |
| «Descubriste a ?» (escena de análisis, 5 jefes) | 4 con «?» | 0 («Descubriste a Jefe», el nombre del encuentro) |
| El final de la vuelta | resumen + aviso del podio + Lya al salir | la tarjeta con «Ver el podio»; Lya: pendiente del equipo 3 |
| Misión de Forever que ya llevabas | nada (en el WTF de Toxic: 1 misión aprendida, 4 de 14 sin datos) | nivel, objetivos, zona del mapa del juego; ids y lugares tras 2 avances |
| Consejo del jefe dentro | 0 (Lya sin `enMazmorra`; «dicho» igual) y el de Lya/Jefes de plantilla | el de ese jefe, con su nombre; se reintenta si Lya no pudo |
| Reiniciar muerto / con el grupo adentro | se ofrecía | no |

En el juego real de Toxic no se puede medir todavía (hay que jugar una de Forever con la 1.5.6): `aprende.py --ver` hoy
da 1 misión, 4 PNJ y 0 mazmorras.

## Pruebas

- **`tools/banco/prueba_156_forever.lua`** (12 pasos): primera vuelta en el Salón (aprende 3 jefes con PNJ, nombre,
  lugar y niveles; sin «¡Completaste!» ni «hecha» a medias), salida (total, último y un aviso), la siguiente vez (página,
  botín, pines del mapa, pin del jefe, «hecha» en el último), R3 (ningún `D.Jefes` de otra mazmorra), la manada (sale
  `1g|j|3065|3001|250001…`; dos lobos para jefe, lugar, final y botín), F1 (nivel, objetivos, zona, ids y lugares tras
  dos avances, `AD.Mision.lugaresObjetivo`, lugares de dos lobos), B6 (por número, `enMazmorra`, reintento, sin repetir),
  N7 (una tarjeta, «Descubriste a Rhahk'Zor», «Antes de entrar» en la entrada) y B10.
  **`python -I tools/falla_antes.py prueba_156_forever.lua` → «sí falla con HEAD»** (39 fallos con la 1.5.5).
- **Escenas viejas** (todas bien con `dist156-forever`): prueba_145_mapa, prueba_146_podio (**actualizada**: «Ver el
  podio» puede ir en la tarjeta del resumen; revisa que no salga además el aviso), prueba_146_mapa_botin,
  prueba_147_aprende, prueba_147_mazmorras_combate, prueba_148/149_d_mazmorras, prueba_150_datos_mazmorras,
  prueba_150_mazmorra_nivel, prueba_152/153_desuello, prueba_155_datos2, prueba_letras, prueba_144_ruco,
  prueba_137_anuncios, prueba_137_hoy, prueba_138_avisos, prueba_139_modulos, prueba_139_revision, prueba_140_anuncios,
  prueba_140_dia, prueba_140_mundo, prueba_142_combate, prueba_143_combate/lya/mapa/uxb/nucleo, prueba_150_social,
  prueba_128_manada, prueba_129_lya, prueba_129_inicio, prueba_130_manada, prueba_116, prueba_149_d_bolsas,
  prueba_150_o3c_rutas, prueba_151_bugs_visual. `revisar.py` sin errores, `red.py --revisar`, `sin_polestar.py` (0),
  `parecido.py --revisar` (0), `fabrica.py` (0 nuevas: no hay ajustes nuevos), `claves.py`, `trampas.py` (0 nuevas),
  `restringidas.py` (0), `textos.py estado` (lo mío completo en los 7 idiomas) y `generar` + `aldia`.
- **Ojo al correrlas**: a media tarde el equipo 1 tenía `src/Alfa_Datos` y `DatosPropios.lua` a medias y las escenas de
  Mazmorras daban «0 jefes» en las Minas (sin `AD.Mazmorra`). Las corrí también con esos dos como en HEAD dentro de
  mi build (solo en `dist156-forever`) y todo pasa. Al juntar, correr de nuevo prueba_156_forever con lo del equipo 1.

## Lo que no se pudo (y por qué)
- **Consejos propios** para las de Forever y las clásicas de 52+ (propuesta 3 de C3): no estaba en mis puntos y es
  escribir contenido; lo aprendido ya deja el lugar listo (los jefes con su encuentro y PNJ).
- **B6 de punta a punta** necesita la línea del equipo 3 (abajo): hoy la llamada ya va con `enMazmorra` y se reintenta,
  pero `API.Decir` lo pierde y Lya sigue diciendo «esperar» dentro de la instancia.
- **N7 adentro**: el «Antes de X te falta» de `Inicio/Listo.lua`, la página «Tu historia» al entrar y el resumen de Lya al
  salir son del equipo 3.
- **El diario del juego en Forever**: el código lo intenta (con guardas), pero no sé si Forever trae los encuentros de
  sus mazmorras: revisarlo en el juego (abajo). Sin él, todo sale de las peleas.
- **Si el juego da secreto el GUID del jefe** (dentro de las mazmorras puede pasar), su PNJ no se aprende y su botín
  tampoco (se cuenta por PNJ, como en la 1.5.0); el jefe sí queda (encuentro, nombre si se lee, orden, lugar, final).
- **B10, «alguien del grupo sigue adentro»** usa `UnitPosition("partyN")` (su mapa); si Forever no lo da para quien está
  en otra instancia, ese freno no actúa (el de «estás muerto» sí). Revisarlo en el juego.
- `BANCO_PAGINAS=mazmorras python -I tools/botones.py` marcó «NUEVO sin efecto: Alfa_Lya/Guia.lua | ¿Qué mazmorra me
  toca?» (abre la página que ya estaba abierta en esa corrida parcial); no toqué Lya/Guia.lua ni el registro de la página.
  Verlo en la corrida completa de `prueba.py`.
- El texto del ajuste `mazmorras.revisarEntrada` dice «la mazmorra a la que te llevé»; ahora también vale para las que
  encuentras caminando. No lo cambié (cambiar la clave pasa por `tools/renombrar_texto.py` y sus 7 traducciones).

## Para el coordinador
1. **Equipo 3 — `src/Alfa_Lya/Cerebro.lua`, `API.Decir` (~1472-1486)**: en la tabla que va a `Ce.Decir`, agregar
   `enMazmorra = opts.enMazmorra and true or nil,` (junto a `salto = opts.salto, cara = opts.cara, aullar = opts.aullar`).
   Sin esto el consejo de cada jefe (B6) sigue sin salir dentro de la mazmorra.
2. **Equipo 3 — `src/Alfa_Inicio/Listo.lua`, `alEntrar()` (~279-292)**: no revisar adentro. Cambiar
   `N.Despues(3, function() Li.Revisar("entrar", nombreZona()) end)` por nada (dejando `dentro = true`). Mazmorras ya
   avisa antes de entrar (`Cotejo.lua`, al llegar a la entrada) y la tarjeta de entrada trae «Te falta: …» en corto.
   Con eso, entrar = 1 aviso y 1 sonido.
3. **Equipo 3 — `src/Alfa_Lya/TuHistoria.lua`** (la página «¡Nueva página en tu historia: Tu primera mazmorra…!» al
   entrar): llevarla a la salida. **`src/Alfa_Lya/FinMazmorra.lua`, `Fm.Salir` (~212)**: si
   `AlfaMazmorras.UltimoFin()` trae `hace < 900` (la tarjeta de la vuelta ya contó el final), una línea corta o nada.
4. **Equipo 3 (opcional) — `src/Alfa_Nucleo/Zonas.lua`**: el anuncio grande al cruzar el portal de una instancia de
   grupo se suma a la tarjeta de Mazmorras; podría no salir dentro de instancias `party`.
5. **Equipo 5 — `tools/guias.py`** y **equipo 1 — `tools/datos.py`**: el formato nuevo de `aprendido.json` (arriba).
6. `python -I tools/mapa.py` al juntar: `docs/MAPA.md` queda atrasado por `Alfa_Mazmorras/Aprender.lua` y
   `prueba_156_forever.lua` (no lo escribí: es de todos).
7. No agregué ajustes ni migraciones.

## Para revisar en el juego
1. **El Salón de los Señores Feudales** (o el Sitio de Excavación), primera vez con la 1.5.6: al entrar una tarjeta
   «Entraste a…»; en la vuelta, «Descubriste a <nombre>» en cada jefe y **ningún «¡Completaste!»** hasta saber el
   último; al salir vivo, «Alfa aprendió N jefes de…». La segunda vez: la página Mazmorras con sus jefes en orden, el
   mapa de adentro (M) con las calaveras donde peleaste, clic en una = lo que soltó con su %, y «¡Completaste!» con
   «Ver el podio» al caer el último.
2. Dentro de una de Forever: `/dump C_EncounterJournal.GetEncountersOnMap(C_Map.GetBestMapForUnit("player"))` y
   `/dump EJ_GetEncounterInfoByIndex ~= nil`: si traen algo, Alfa sabe todos sus jefes desde que entras.
3. Llega a la entrada de las Minas o de las Cuevas de los Lamentos sin comida: «Antes de entrar a…» **antes** de cruzar.
4. Apunta a un jefe de las Minas (tanque): Lya dice «<jefe>: <consejo>» (con la línea del equipo 3).
5. Cae con tu grupo, libera el espíritu: afuera **no** sale «¿Reiniciar la mazmorra?»; cuando todos salen, sí.
6. Con una misión de Forever en el registro (88756, 79363…): mata dos de lo que pide y `/alfa aprende`; en el WTF,
   `AlfaNucleoDB.aprende.m[<qid>]` con `ob` (el id del PNJ) y `zo` (dónde).

## CHANGELOG

**Español**
- Las mazmorras de Forever (el Salón de los Señores Feudales, el Sitio de Excavación, las Ruinas de Lordaeron y Dalaran) ya no salen vacías: mientras las juegas, Alfa aprende sus jefes, su orden, dónde están en el mapa de adentro y lo que sueltan, y te lo enseña la siguiente vez. Tu hermandad lo comparte.
- Alfa también aprende las misiones de Forever que ya llevas en tu registro: su nivel, qué piden y dónde se hacen.
- Vencer a un jefe nuevo ya no da un saltito.
- Entrar a una mazmorra es una sola tarjeta con sus jefes, lo que hay para ti, lo que te falta y «Ver el mapa». «Antes de entrar» te avisa al llegar a la entrada, cuando todavía puedes comprar. «Descubriste a…» dice el nombre del jefe, y el final se cuenta una vez: el podio va en la tarjeta de la vuelta.
- El consejo de cada jefe vuelve a salir, con su nombre, cuando le apuntas.
- «¿Reiniciar la mazmorra?» ya no sale si caíste y tu grupo sigue adentro.

**English**
- Forever's own dungeons (the Hall of Thanes, the Excavation Site, the Ruins of Lordaeron and Dalaran) are no longer empty: as you play them, Alfa learns their bosses, their order, where they are on the inside map and what they drop, and shows it to you next time. Your guild shares it.
- Alfa also learns the Forever quests already in your log: their level, what they ask for and where to do them.
- Beating a new boss no longer causes a hitch.
- Entering a dungeon is now a single card with its bosses, what's in it for you, what you're missing and "See the map". "Before you go in" warns you at the entrance, while you can still shop. "You discovered…" names the boss, and the end of a run is told once: the podium is on the run card.
- Each boss's tip shows up again, with its name, when you target it.
- "Reset the dungeon?" no longer shows up if you died and your group is still inside.

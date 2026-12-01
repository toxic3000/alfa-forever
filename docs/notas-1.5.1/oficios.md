# 1.5.1 — Equipo C: recursos, profesiones y la Enciclopedia

Prueba nueva: `tools/banco/prueba_151_oficios.lua` (13 pasos). Con `tools/falla_antes.py` **falla con HEAD en los 12
pasos de arreglos** (20 errores) y pasa con el código de ahora (0 errores).

## Arreglado

| # | Qué | Dónde | Paso de la prueba |
|---|---|---|---|
| 1 | «Subir Minería/Herboristería»: lo verde iba como «anfitrión» de un raro, así que valía 0 donde lo fuerte tenía puntos (el cobre verde no sumaba en zonas con estaño) y el motivo decía «Filón de estaño sale a veces en lugar de Filón de cobre». Ahora va en `op.verdes` (peso 0,5 en todas partes, también sobre lo esperado vivo), y «sale en lugar de…» solo se dice con un reemplazo de verdad (`Ll.EN_LUGAR`) y nombra los nodos que de veras hay en la zona (`z.porClave`). | `Alfa_Recoleccion/Llevar.lua` (`Ll.Zonas`, `Ll.Motivo`), `Subir.lua` | 1 |
| 2 | `Ll.Puntos` guardaba lo contado sin AlfaDatos: las zonas que completan los datos no salían hasta /reload. Lo contado sin datos se marca (`sinDatos`) y se vuelve a contar cuando los datos pasan a listos, los cargue quien los cargue. | `Llevar.lua` | 2 |
| 3 | «Guíame» de la Enciclopedia ordenaba solo por distancia. Ahora `Lk.Puntaje(r)` = camino + espera (`100 / %` × `Lk.POR_INTENTO` = 20 s por enemigo o cofre; lo comprado o de misión no espera). «Guíame» abre un menú (hasta 5, con zona, % y «unos N min para tenerlo», `F.OpcionesGuiar`) solo cuando hay que elegir de verdad (`F.ValeMenu`): dos o más botines/cofres con su % y la mejor sin ganar con holgura (la segunda tarda menos del doble, `F.HOLGURA`). Comerciantes, misiones o una fuente clara van directo como antes (la escena vieja `prueba_137e_planes`, «la caña y otros objetos», pasa sin cambiarla). Elegir una opción pasa por `F.Guiar(kind, id, fila)`: flecha y cierre de la Enciclopedia y la ventana de Alfa, igual que antes. | `Alfa_Enciclopedia/Datos.lua` (`ordenar`, `Lk.Espera/Puntaje/Ordenar`), `Fichas.lua` (`F.Guiar`) | 3 |
| 4 | Guías de oficio: `armadas[id] = true` antes de `Of.Instalar` dejaba «Preparando tu guía…» si fallaba. Ahora `armando[id]` frena el bucle y solo un éxito la marca; falla → reintenta hasta 3 veces (5 s) y al volver a abrirla. Además la guía activa se rehace fuera de combate al cruzar un «hasta N» o cada +10 puntos (`SKILL_LINES_CHANGED` con `N.UnaSiNo`, `Of.RevisarHabilidad`, `Of.CADA`); el paso no se pierde (cada paso se salta por habilidad y el motor conserva lo hecho al registrarla otra vez). | `Alfa_Rutas/Oficios.lua` | 4a, 4b |
| 7 | Minimapa: quieto, lo recolectado hace poco seguía tenue para siempre (el dibujo salía antes si nada se movía). Ahora se revisa cada 30 s (`u.tramo`) y `P.Reciente` recibe `ahora` una vez por dibujo (antes `time()` y `N.Get` por pin). | `Alfa_Recoleccion/Minimapa.lua` | 7 |
| a | `F.AbrirGuia` decía «Guía abierta» aunque el motor devolviera `nil, "pestanas"`. Ahora usa `G.Abrir` (activa y carga datos; sin él `AbrirPestana(gid, true)`) y avisa según el motivo (sin lugar, combate, error). | `Fichas.lua` | a |
| b | `F.GuiaDeZona` pedía todas las guías y leía `min/max`: abría la de la otra facción. Ahora `G.Lista({ categoria = "nivel", paraMi = true })` y `desde/hasta`. | `Fichas.lua` | b |
| c | `Lk.Sources("quest")` no contaba las misiones que empieza un objeto del mundo. | `Datos.lua` | c |
| d | Con la Enciclopedia cerrada el reloj de nombres se rearmaba cada 5 s sin trabajo (9 veces en la prueba). Solo si queda trabajo. | `Alfa_Enciclopedia/Nombres.lua` | d |
| e | Una tarea que devolvía `"espera"` frenaba toda la cola. Ahora solo esa se salta en ese cuadro. | `Alfa_Enciclopedia/Base.lua` | e |

## Mejora

- **5. «Siguiente de mi guía»** (`src/Alfa_Comercio/SiguienteGuia.lua`, nuevo, en el `.toc`): con tu guía de oficio activa y la ventana de ese oficio abierta (`ProfessionsFrame` o `TradeSkillFrame`), una placa bajo la ventana (con `M.BajoPestanas`, nunca sobre sus pestañas) dice «Tu guía: Haz X hasta N» y su botón marca la receta en la lista del juego: `C_TradeSkillUI.OpenRecipe`, y solo da éxito si el juego responde `OPEN_RECIPE_RESPONSE` (síncrono) con esa receta; si no, la ventana clásica (`TradeSkillFrame_SetSelection`, revisada con `GetTradeSkillSelectionIndex`). Sin `ProfessionsUtil` (su `SetTab` desde un addon arriesga taint en la ventana del juego). Si no se pudo, lo dice («búscala por su nombre»). Nunca fabrica; en combate no hace nada. La receta sale de `Of.RecetaViva` / `AlfaRuta.RecetaOficioViva(linea)` (el objetivo `fabricar` del paso vivo). Paso 5 de la prueba.

## No hecho (documentado)

- **6. «Subir Desuello»**: AlfaDatos no trae el tipo de criatura (bestia) ni si se puede desollar (botín de desuello): `pnj_info` = rango, niveles, banderas, entrenador, reaparición y lado. Para hacerlo, `tools/datos.py` tendría que sumar a `pnj_info` el tipo y el `skinloot` de VMaNGOS/CMaNGOS (y luego `legal.py --huellas`); con eso `Ll.Zonas` sirve tal cual con «claves» = las bestias de tu rango por zona. Es un cambio de datos: para otra versión.
- **7. Revisión del mapa:** `Mapa.lua` (pines por cuadro con tope, celdas), `MapaMundo.lua` (caché por zona y firma) y `Pines.lua` (`P.Aplicar` sale sin tocar nada si no cambió) están bien; solo se arregló lo del minimapa.

## Para el coordinador

- `python -I tools/mapa.py --revisar` dice «MAPA atrasado» (archivo nuevo `SiguienteGuia.lua` y los de otros equipos): correr `python -I tools/mapa.py` al juntar.
- `tools/sin_polestar.py` reescribe `docs/SIN-POLESTAR-INVENTARIO.md` (por `TitulosGuia.lua` borrado de otro equipo); lo dejé como estaba.
- `Fichas.lua` y la mayoría de `Alfa_Comercio/*` van con CRLF: al editarlos, conservar los finales de línea.

## Escenas viejas corridas (todas 0 errores con dist151-c)

prueba_141_materiales, prueba_150_enciclopedia_abrir, prueba_139_oficios/calidad/modulos/revision, prueba_150_recoleccion,
prueba_147_recoleccion, prueba_150_o3c_oficios, prueba_140_oficios, prueba_138_oficios, prueba_137_oficios, prueba_142_economia,
prueba_138_enciclopedia, prueba_137b_enciclopedia, prueba_150_datos_enciclopedia, prueba_129_comercio, prueba_140_depuracion,
prueba_150_ventana_d, prueba_143_oro, prueba_145_oro, prueba_144_econ, prueba_149_c. Además: `textos.py estado` (todo listo),
`fabrica.py` (0 cambiadas), `revisar.py` (sin errores), `sin_polestar.py` (0), `globales.py` (0).

## Para revisar en el juego

1. Con Minería ~70: Recolección > «Subir Minería». El aviso dice «Lo verde (Filón de cobre) a veces» y **no** «sale en lugar de»; la zona elegida tiene estaño y cobre.
2. Enciclopedia: un objeto que sueltan varios enemigos (p. ej. un paño o una pieza verde) > «Guíame»: sale el menú con zona, % y «unos N min»; el primero no es el 0,3 % de al lado.
3. Abre la guía de Herrería o Alquimia, abre la ventana del oficio: bajo la ventana sale «Tu guía: …»; «Siguiente de mi guía» marca esa receta en la lista (sin fabricar) y la placa no tapa ninguna pestaña.
4. Sube 10 puntos con la guía abierta: las notas («más o menos N veces», materiales) cambian solas y sigues en el mismo paso.
5. Recolecta un nodo y quédate quieto ~8 min junto a él: en el minimapa deja de verse tenue sin moverte.
6. Enciclopedia > una zona > «Guía de la zona»: abre la de tu facción y, con seis guías abiertas, dice que no hay lugar (no «Guía abierta»).

## CHANGELOG

- ES: «Subir Minería y Herboristería» cuenta lo verde a la mitad en todas las zonas y ya no dice que un mineral sale «en lugar de» otro cuando no es así. / EN: "Level Mining and Herbalism" counts green nodes at half everywhere and no longer claims one ore spawns "instead of" another when it doesn't.
- ES: «Llévame» a un material ofrece las zonas nuevas en cuanto cargan los datos de Alfa, sin /reload. / EN: "Take me" to a material offers the new zones as soon as Alfa's data loads, no /reload needed.
- ES: «Guíame» en la Enciclopedia elige lo que menos tarda en conseguirse (camino más probabilidad) y, con varias fuentes, te deja elegir viendo el % de cada una. / EN: Encyclopedia "Guide me" picks what's fastest to get (travel plus drop chance) and, with several sources, lets you choose seeing each one's %.
- ES: Las guías de oficio se ponen al día solas al subir tu habilidad, y ya no se quedan en «Preparando tu guía…». / EN: Profession guides update themselves as your skill rises and no longer get stuck on "Preparing your guide…".
- ES: Nuevo: «Siguiente de mi guía» en la ventana de oficios marca la receta que te toca (Alfa nunca fabrica por ti). / EN: New: "Next in my guide" in the profession window marks the recipe you're on (Alfa never crafts for you).
- ES: En el minimapa, lo que recolectaste hace poco vuelve a verse normal a su hora aunque no te muevas. / EN: On the minimap, nodes you gathered recently go back to normal on time even if you stand still.
- ES: La Enciclopedia abre la guía de zona de tu facción, avisa bien si no hay lugar para otra guía, ubica las misiones que empieza un objeto y trabaja menos con la ventana cerrada. / EN: The Encyclopedia opens your faction's zone guide, tells you properly when there's no room for another guide, locates quests started by an object and does less work while closed.

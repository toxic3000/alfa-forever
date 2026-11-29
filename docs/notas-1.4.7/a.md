# 1.4.7 — paquete A (Rutas)

## Migrado a la base propia
- `src/Alfa_Rutas/*`: 416 cambios `A.X → N.Y` en 58 archivos. `tools/migrar.py` no sigue los alias en asignación múltiple (`local A, L, N = M.A, M.L, M.N`, la forma de Rutas): solo vio 15. Lo corrí con un envoltorio que sí los sigue y quita `A` de esa lista cuando ya no se usa. Los archivos que no tenían `N` local (salía `AlfaNucleo.X`) ahora lo tienen (`..., N = ..., M.N`); en Cadena.lua y Siguiente.lua lo agregué a mano (revisar.py lo pedía). **Sugerencia para `migrar.py`:** seguir los alias múltiples.
- Quedan del núcleo, a propósito: `A.CharState` (Guias.lua:125-126, Restablecer.lua:40-41, motor de guías → 1.5.0). Ningún `A.Get/Set/Fire/On/Print/RegisterEvent/...` queda en Rutas.
- Datos que ya responde AlfaDatos (el motor queda de respaldo para lo propio de Forever):
  - `M.Datos()` y `M.MisionPropia(qid)` nuevos en Base.lua (carga el paquete la primera vez, nunca en combate).
  - `M.NombreObjeto`: primero `AlfaDatos.Nombre("objeto")` (el juego), luego el Codex (se fue el `Compat.GetItemName`).
  - Ligero: el nombre de un PNJ u objeto, primero `AlfaDatos.Nombre` (lo aprendido) y luego el motor.
  - RutaGrupo `teSirve`: el nivel mínimo de `AD.Mision(q).min` antes que `QuestDB.QuestRecord`.
  - Escolta `segundos`: el límite de `AD.Mision(q).limite` antes que `QuestDB.TimeLimit`.
  - EnBanco `Eb.Pide`: los objetivos de tipo 2 de `AD.Mision(q).objetivos` antes que `QuestDB.GetQuest`.
  - Lo demás (Codex `Quest` con pasos, cadenas del motor, `Lookup.Guide/BuildGuide/QuestBlock/AcceptPre`) sigue igual: no tiene respuesta aún en AlfaDatos o es del motor de guías (1.5.0).
- `sin_polestar.py --contar`, Alfa_Rutas: **1901 → 1477** (Compat 376 → 373, Codex 127 igual, Engine 233 → 234 por el conteo del alias, Nav 205 igual; el núcleo casi entero se fue). No acepté el json (`--aceptar` es del coordinador al final).

## Mejoras hechas
- **R12 / C1** — `AD.Lugares` (Alfa_Nucleo/DatosPropios.lua, el único cambio ahí) guarda `c, wx, wy` en cada lugar; `entregaPropia` (Ligero.lua) mide con el punto de cada lugar. Antes, con un punto del PNJ fuera de todo mapa, Lugares[i] se emparejaba con Mundo[i] corrido y la entrega «más cercana» salía en la otra punta.
- **C24** — `Ligero.Enemigos` trae también los objetos del mundo: los de tipo 3 (usar) y los que sueltan lo que se junta (`Fuentes(item).obj`), con `obj = id` (sin `npc`). Nivel.lua los salta (no dan XP); IrMision.lua los usa como lugar.
- **C25** — `Hora.MisionEnZona(qid, zona, nombres)` (Rutas/Hora.lua) y `AlfaRuta.MisionEnZona(qid, zona)`: por el área de la misión (`AD.Mision(q).area` con `C_Map.GetAreaInfo`), si no por el mapa de lo que pide (o de quien la recibe); nil = no se sabe y vale el encabezado. Lo usan `Hora.PendientesEnZona` y **`T.EnZona` de Alfa_Inicio/Tiempo.lua** (carpeta del paquete C: el cambio es solo ese bucle; avísale al paquete C).
- **C26** — Conseguir: `Cs.Comision()` (la de Comercio, `comercio.comision`), `Cs.DEPOSITO = 0.15` (estimado, parte del precio del comerciante) y `Cs.NetoSubasta(id)`. «Junta y vende» y «Haz y vende» cuentan lo que te queda; si el comerciante paga más, sale el comerciante.
- **C27** — `Cs.CostoMaterial(id, vende)`: lo más barato entre subasta y comerciante visto; si solo se sabe que lo vende un comerciante, 4 × lo que él paga (precio clásico). Lo usan «Haz y vende» y el costo de los materiales del plan (antes un material de comerciante salía gratis en los dos).
- **U44** — globo de ayuda en «Agregar a mi plan» y «Seguir este plan».
- **U46** — fila de ejemplos bajo el buscador (solo con el buscador vacío): «40 Barra de cobre», «20 Tela de seda» (nombres del juego, así lo escrito se entiende al buscar; si el juego aún no trae el nombre, ese ejemplo espera) y «100 de oro» (arma el plan directo: «de oro» se dice distinto en cada idioma). `VC.EJEMPLOS`, `VC.UsarEjemplo`, `VC.Botones()` (para el banco).
- Textos nuevos (4): inglés en Rutas/Textos.lua, los 7 idiomas en `textos/<loc>/Alfa_1.4.7-a.json`.

## Pruebas
- Nueva: `tools/banco/prueba_147_rutas.lua` (R12, C24, EnBanco con AlfaDatos, C25, C26, C27, U44/U46). `falla_antes.py`: **sí falla con HEAD** en los 6 pasos de las mejoras.
- `prueba_143_rutas.lua` paso 34: sus misiones 101/102 existen en el paquete de Alfa con otros objetivos; ahora el paso las trata como propias de Forever (AlfaDatos.Mision da nil para ellas) para seguir probando la base del motor.
- Verdes con `ALFA_DIST=dist-a` (con la Alfa_Manada de HEAD en dist-a: la del paquete E tenía un error de sintaxis en Red.lua:333 mientras probaba): build, revisar (solo el error de Manada), humo (0 errores; 2 avisos de Momentos.lua:285/1460 que no son de Rutas), globales, legal, fabrica (925, 0 cambios), textos estado, y 31 escenas de Rutas/Inicio/oro/datos (127–146 de rutas, misiones, materiales, viaje, objetos, oro, datos, 140_dia, 138_*, 147_base/fabrica, botones).
- `prueba_141_raton.lua` falla «al soltar Mayús la guardia no revisó» también con la Rutas de HEAD: no es de este paquete (Kit/Raton.lua).
- Falta: `prueba.py` completo (prueba_ajustes en 3 fases) cuando los seis paquetes estén juntos.

## Revisar en el juego
- Entregar una misión con su PNJ en dos lugares (la flecha va al más cercano).
- «Sube al nivel N» y «Llévame a la misión» con una misión de cofres o de usar un objeto.
- Hoy: «Cierra misiones de esta zona» con misiones de clase u oficio en tu zona (antes no contaban) y con misiones de otra zona bajo el encabezado de la tuya.
- `/alfa conseguir 100 de oro`: «Junta y vende» y «Haz y vende» con números algo más bajos (5 % y depósito). El depósito es estimado (15 % de lo que paga el comerciante): si en Forever es otro, cambiar `Cs.DEPOSITO`.
- `/alfa conseguir` sin nada: los tres ejemplos bajo el buscador, que no se corten en otros idiomas.

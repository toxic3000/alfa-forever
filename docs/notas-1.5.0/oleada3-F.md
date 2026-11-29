# 1.5.0, oleada 3, F: el orden de talentos es de Alfa

Antes: `src/Alfa_Builds/Builds/<Clase>.lua` (todas menos `Warrior.lua`) decía que su
orden de talentos salía de los planes de nivelación de Polestar (`talents/forever`).
Ahora lo escribe `tools/talentos.py`.

## El generador (`tools/talentos.py`)

- `ARBOLES`: la forma de cada árbol (fila, nombre en inglés, rangos, flecha), escrita a mano.
  Cada talento se busca en VMaNGOS (`skill_line_ability` del parche 1.12.1, la línea de
  habilidad de su rama, + `spell_template`): tiene que existir en esa rama y con esos
  rangos. Lo que la base no cuenta bien va en `EXCEPCIONES`, con su razón (Feline
  Swiftness y Master Demonologist sin «Rank N», Emberstorm con 2 de 5 rangos, Improved
  Prayer of Healing con los 3 de un parche viejo); si la base cambia, la revisión avisa.
- `BUILDS`: los 24 builds «Subir solo / Equilibrado» (3 por clase, mismos ids). Un punto
  por nivel desde el 10, 51 al 60; fila f pide 5·(f−1) puntos en la rama; flechas con
  el previo completo; la rama del build es la que más lleva y llega a la fila 7.
- Solo cambia la cabecera, la lista `talentos` de cada build (por id) y quita
  `fuente = "motor"` (no lo leía nadie). Títulos, resúmenes, consejos y estadísticas se
  quedan. CRLF. `tools/talentos.json` guarda los hechizos resueltos para revisar sin
  `fuentes/`.
- `--revisar` (en `tools/prueba.py`, línea TALENTOS) y `--informe` (nivel por nivel).

## Lo que hay que mirar en el juego

- El árbol de Forever 1.60.1 no es el del 1.12 en todo: tiene talentos propios (por
  ejemplo los del guerrero en `Warrior.lua`, ids 13xxxxx, y otros con ids 400xxx). Los
  builds nuevos solo usan talentos clásicos; si Forever movió uno de fila, lo cambió de
  nombre o lo quitó, `Arbol.lua` lo resuelve por nombre o lo marca en `faltan`, y el
  plan se salta ese punto. Abrir Talentos con cada clase y ver «Te faltan» / puntos
  sin resolver.
- Ningún build usa los talentos propios de Forever (no están en VMaNGOS ni hay árbol
  guardado en la cuenta). Con un árbol leído en el juego (`N.Datos("builds").arboles`)
  se podrían sumar a `ARBOLES`.

## Segunda parte: el build en el árbol de Forever (pedido del coordinador)

- **Encontrar cada talento** (`Arbol.lua`, `T.Resolver`): hechizo → lectura guardada →
  nombre del juego (`T.Nombre` = `C_Spell.GetSpellName`/`GetSpellInfo`, en tu idioma) →
  nombre en inglés → **su lugar** (`T.PorPosicion`): el bloque `posiciones` de
  `Builds/<Clase>.lua` (lo escribe `talentos.py`: rama, fila, columna aproximada, rangos).
  Solo un hueco de esa rama y fila con los mismos rangos, que no sea otro talento
  conocido (por hechizo o nombre); con dos, el de la misma columna; si no queda claro,
  ninguno. Va después de lo demás para no quitarle el hueco a uno que sí salió por nombre.
- **Aprender el árbol:** `M.AprenderArbol` / `M.EngancharVentanasTalentos` (`Builds.lua`):
  sin lectura guardada, se lee al abrir `PlayerSpellsFrame`/`ClassTalentFrame`/
  `PlayerTalentFrame` (`K.Enganchar` en `OnShow`, se reengancha en `ADDON_LOADED`); en
  combate, con `N.FueraDeCombate("builds.aprenderArbol")`.
- **Aplicar** (`T.PlanCompra`): un talento que no está (o un rango que tu árbol no tiene)
  se salta y su punto se queda libre (`plan.reservados`); lo que ya gastaste fuera del
  plan cuenta como tu elección para esos puntos, así nunca se atora. Un talento que el
  árbol todavía no deja (fila: `T.PUNTOS_FILA` = 5 por fila en la rama; flecha: el previo
  completo) espera y entra en cuanto se pueda; si el juego ya dice que se puede
  (`isAvailable` y `meetsEdgeRequirements`), se cree al juego. El aviso final y la
  confirmación dicen «Este talento no existe en Forever; lo dejé para que lo elijas tú: X»
  (`M.LineaReservados`); lo que espera fila, aparte. Textos: `Textos.lua` y
  `textos/<loc>/Alfa_1.5.0-o3f.json`.
- **Hechizos:** con dos hechizos para un rango (el talento y su efecto), `talentos.py`
  elige el pasivo (así Vindication pasó de 67, el efecto, a 9452, el talento).

### ¿Las listas viejas usaban ids de Forever para talentos clásicos?

Revisado contra las listas de HEAD (solo los ids, no el orden): casi todos los talentos
clásicos llevaban su id clásico (p. ej. 28 de 41 en el druida, 32 de 41 en el mago; el
resto eran talentos propios de Forever, unos 70 en las 8 clases). Tres talentos clásicos
que usan mis builds venían con un id de Forever:

| Talento | Lista vieja (Forever) | Alfa (clásico) | ¿Se encuentra? |
|---|---|---|---|
| Trueshot Aura (puntería) | 1299346 | 19506 | no por hechizo; sí por nombre si el cliente aún conoce 19506 y Forever no lo renombró; si no, por lugar (fila 7, 1 rango) |
| Holy Shock (paladín sagrado) | 1311606 | 20473 | igual |
| Conflagrate (destrucción) | 1293817 | 17962 | igual |

Las otras diferencias (Blood Frenzy, Shield Specialization, Blackout, Pyroclasm) eran el
id de otro rango del mismo talento: el juego da el del nodo, y el nombre lo resuelve.
**En el juego:** con un cazador, un paladín y un brujo, abrir Talentos y ver que
Aura de disparo certero, Choque sagrado y Conflagrar salen en el plan (no en «se saltan»).

Prueba: `tools/banco/prueba_150_talentos_forever.lua` (árbol vivo falso del mago con uno
renombrado, uno con otro hechizo y el mismo nombre, uno movido de fila y uno que no
existe; falla con HEAD). Y `tools/banco/prueba_150_talentos_propios.lua` (falla con HEAD: cabeceras con
Polestar y `fuente = "motor"`).

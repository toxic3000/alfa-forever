# Diseño mínimo 1.7.9: banda por rol (A) y botín por jefe (B)

Solo leí código, `referencia/`, los datos y la captura; no corrí nada. Marco **[C]** lo comprobado en el código y **[S]** lo supuesto, que solo confirma el juego.

## Resumen
- **A:** Alfa ya dibuja los cuadros. Falta un acomodo de un clic, arreglar dos fallos y enseñar el rol de quien no lo puso.
- **B:** la Enciclopedia ya filtra por banda. Falta el filtro «Jefe», un registro que aprenda por número de encuentro y que los objetos de Forever entren a la lista.
- **Para decirle al autor:**
  - Las 7 bandas clásicas salen con jefes y botín desde el primer día. Monte Hyjal empieza vacío y se llena jugando.
  - Los nombres de sus jefes salen «Jefe 1, Jefe 2…» hasta que el juego los diga.
- No hace falta rehacer ningún paquete de datos.

## Reparto (nadie toca el archivo del otro)

| | A: banda | B: botín por jefe |
|---|---|---|
| Código | `src/Alfa_Curacion/` (`Marcos`, `Tamanos`, `Pagina`, `Textos`, `LEEME`), `motor/Alfa/UI/Options.lua`, `motor/Alfa/UI/BuscarAjustes.lua`, `IndiceFilas.lua` (generado) | `src/Alfa_Mazmorras/` (`Datos`, `Reemplazos`, `Textos`, `.toc`, nuevo `BotinJefe.lua`), `src/Alfa_Enciclopedia/`, `motor/Alfa/Base/Ganchos.lua` (una línea), `src/Alfa_Nucleo/DatosPropios.lua` (dos claves), `docs/LEGAL.md` |
| Textos | `textos/<loc>/Alfa_1.7.9-banda.json` | `textos/<loc>/Alfa_1.7.9-jefes.json` |
| Pruebas | `prueba_179_banda_*.lua` | `prueba_179_jefes_*.lua` |

- Los hace quien integra: CHANGELOG, `Novedades.lua`, manual, `docs/MAPA.md`, `docs/notas-1.7.9/pruebas-juego.md`, `tools/textos.py generar` y la prueba completa.
- **Ojo:** `Options.lua` y `DatosPropios.lua` ya tienen cambios sin commit de otro trabajo. Hay que editar encima, nunca restaurar.

---

# PAQUETE A. Cuadros de banda por rol

## Qué ve el jugador
- Filas de 4: tanques, sanadores, daño y, al final, quien no tiene rol. Dentro de cada rol van por nombre.
- Cada cuadro mide 72×26, con color de clase, barra de maná e ícono de rol que ya no pisa el nombre. Con 40 ocupan unos 297×287 px.
- Sirve a todas las clases. Quien no sana usa izquierdo para seleccionar y derecho para el menú (ya es así).

## Cómo llega
- **Dos clics hasta la página:** Mi personaje > «Grupo y curación». Ahí, la fila «Acomodo en banda». Renombrar es una línea (`nombres = { curacion = ... }` en la sección `personaje`, `Options.lua:2772`); la clave de página no cambia.
- **Un clic:** escribir «banda», «raid» o «cuadros» en el buscador enseña una acción que lo pone.
- **Comando:** `/alfa banda` abre la página; `/alfa banda rol | grupos | compacta | prueba`. Ese nombre está libre [C].

## Qué tocar (en este orden)

1. **Cuadros encimados al cambiar de acomodo.** Va primero.
   - [C] `configureChildren` de Blizzard (`SecureGroupHeaders.lua:202-211`) hace `SetPoint` sin limpiar los botones visibles. Al pasar de «abajo» a «derecha» queda el ancla TOP vieja junto a la LEFT nueva.
   - Arreglo en `Marcos.lua`, `configurarGrupo` (1290) y `configurarCabecera` (1317): una función `soltarAnclas(h)` que recorre `h:GetAttribute("child"..i)` y hace `ClearAllPoints()`, antes de quitar `_ignore`. Las dos corren solo fuera de combate.
   - [S] Que se vea mal en el juego.

2. **El ícono de rol pisa el nombre.**
   - [C] El ícono va de x 3 a 14 y el nombre empieza cerca de x 4 (`Marcos.lua:394-396` y rama baja de `ajustarCuerpo`).
   - `ajustarCuerpo` y `M.LineaBaja`: si `c.conRol`, el nombre empieza 12 px más a la derecha y mide 12 menos.
   - `rol(b)` y `pintarFalso` ponen `c.conRol` y vuelven a acomodar solo si cambió.
   - Rol secreto: `c.conRol = true` siempre (se reserva el lugar, no se pregunta).
   - En cuadros altos (30 px o más), el nombre centrado se encoge 24 px solo si hay ícono.

3. **Guardar el orden por situación.**
   - `Tamanos.lua:26-27`: agregar `orden` a `CLAVES` y `ES_CLAVE`.
   - Medidas ya guardadas sin `orden`: en la primera pasada de `Tm.Cambiar`, rellenar **todas** las situaciones con el orden de ahora. Así nadie nota un cambio. Es mejor que suponer «grupo».
   - `Tm.Restablecer` ya recorre `CLAVES`.

4. **El acomodo de un clic.**
   - `Tamanos.lua`: `Tm.ACOMODOS = { grupos, compacta, rol }`.
     - `rol` = 72×26, 4 por fila, `crecer = "derecha"`, `orden = "rol"`.
     - `compacta` = la de hoy, con `orden = "grupo"`.
     - `grupos` = 84×32, 5, «abajo», «grupo».
   - `Tm.PonerAcomodo(clave)` escribe solo la situación «banda». Si ya estás en banda, lo pone al momento; en combate, al salir (`N.FueraDeCombate`). Si «Medidas según tu grupo» está apagado, lo prende.
   - `Tm.Acomodo()` dice cuál está puesto, o «a tu medida».
   - `Pagina.lua`: la fila «Banda compacta» (botón) **se reemplaza** por el desplegable. No hay una fila más. Repetirla en `CONTROLES` y correr `tools/indice_ajustes.py`.
   - `Tm.BandaCompacta()` se queda como alias, porque `prueba_140_mundo.lua` la usa [C].

5. **Quien no tiene rol.** En `rol(b)`, con «NONE» legible:
   - `GetPartyAssignment("MAINTANK")` → tanque.
   - Mago, pícaro, brujo y cazador → daño, con el ícono más tenue (deducido, no dicho por el juego).
   - Guerrero, paladín, druida, chamán y sacerdote → sin ícono. No se inventa.
   - El ícono deducido **no** cambia el orden: ordena el juego con su propio rol.

6. **Reordenar cuando solo cambia un rol.**
   - [C] La cabecera solo escucha `GROUP_ROSTER_UPDATE` y `UNIT_NAME_UPDATE`.
   - En `PLAYER_ROLES_ASSIGNED` (`Marcos.lua:1881`), si el orden es «rol», subir `alfa-revision` con `N.FueraDeCombate` y `N.UnaSiNo`.

7. **Vista previa de 40.** `M.Prueba(40)`: 40 ejemplos hechos de los 20 de hoy, ordenados por rol si toca. Los marcos se crean solo hasta `n` (hoy crea los 20 aunque pidas 5).

## Ajustes y fábrica
- Ningún ajuste nuevo. De fábrica todo queda igual: una columna por grupo.
- Cambiarle la banda a todos sin avisar no es «menos es más». Las notas de la versión traen «Ver» y lo enseñan.

## Combate, secretos y memoria
- Anclas, tamaño y orden: solo fuera de combate. El ícono es dibujo y sí se puede en combate.
- Si entra gente en plena pelea, la cabecera del juego la acomoda sola.
- Nunca se mide ni compara un texto o rol secreto (`M.Secreto` primero).
- Cero trabajo nuevo al entrar. Los 40 ejemplos nacen al pedir la prueba.

## Textos

| Español | Inglés |
|---|---|
| Grupo y curación | Group & healing |
| Acomodo en banda | Raid layout |
| Cómo se ordena tu banda. Solo cambia la banda: solo y en grupo siguen igual. | How your raid is arranged. Only the raid changes: solo and party stay the same. |
| Una columna por grupo | One column per group |
| Compacto | Compact |
| Por rol: tanques, sanadores y daño | By role: tanks, healers, damage |
| A tu medida | Custom |
| Ver con 40 | Preview with 40 |
| Tu banda quedó por rol. | Your raid is now sorted by role. |
| Tu banda se acomoda al salir de la pelea. | Your raid will be rearranged when the fight ends. |
| Daño (por su clase) | Damage (from class) |

## Pruebas (cada una debe fallar antes con el código viejo)
- **`prueba_179_banda_anclas`**: cabecera simulada propia (no copiar la de Blizzard) que hace `SetPoint` sin limpiar. Pasar de 5 abajo a 4 a la derecha y volver. Falla hoy: botones con dos anclas o rectángulos encimados.
- **`prueba_179_banda_nombre`**: con 72×26 y 84×32, el nombre no toca el ícono; también con rol secreto. Falla hoy.
- **`prueba_179_banda_acomodo`**: poner «rol», salir de la banda y entrar a un grupo de 5: el grupo sigue por grupo. Falla hoy. Incluye cuenta vieja sin `orden`, en combate, y «Restablecer».
- **`prueba_179_banda_roles`**: NONE en las 9 clases, tanque principal, cambio de rol en combate. Falla hoy.
- Repetir `prueba_130`, `137b`, `138`, `140_mundo`, `140_revision`, `150_final`, `177_cuadritos` y `prueba_botones`.

## Casos límite
- Nadie puso rol: queda por nombre, con íconos solo en las cuatro clases seguras.
- Banda de 10 o 20: 3 o 5 filas.
- Marcos de Alfa apagados: la fila sale atenuada.
- Medidas hechas a mano: se respetan hasta que elijas un acomodo.

---

# PAQUETE B. Botín por jefe

## Qué ve el jugador
- En la Enciclopedia, con una banda o mazmorra en «Zona», aparece el filtro **«Jefe»** en el orden de la vuelta. Debajo, sus objetos con ícono, calidad, ranura y qué tan seguido caen. El buscador filtra dentro de eso.
- En el globo: «Lo suelta Ragnaros · Núcleo de Magma · 3 %».
- En tu banda, lo que cae entra solo a la lista, aunque la tengas abierta.
- Sin datos: «Alfa todavía no ha visto qué suelta. Se llena solo cuando caiga en tu banda».

## Cómo llega
- Página Enciclopedia: primera tarjeta de «Búsquedas a un clic», **«Botín por jefe»**. Abre la banda donde estás; afuera, la última que viste; la primera vez, Núcleo de Magma.
- Alfa recuerda la última página, así que es 1 clic si ya estabas ahí y 3 desde cero (Misiones, Enciclopedia, tarjeta).
- **Para cumplir 2 o menos siempre:** `/alfa botin jefes`, o la tecla de la Enciclopedia y «Mis búsquedas».
- Dentro de la ventana: un desplegable para la banda y otro para el jefe.

## Piezas

### 1. Aprender por encuentro: `src/Alfa_Mazmorras/BotinJefe.lua` (nuevo)
**Guarda** en `N.Datos("mazmorras").porEncuentro`: `[enc] = { m = mapa, k = veces vencido, u = marca de la última vez, [objeto] = { n, u, q } }`.
- La marca `u` se pone al vencer al jefe (`ENCOUNTER_END` con éxito o `BOSS_KILL`) y se guarda. Un objeto suma como mucho una vez por victoria: varias fuentes, un `/reload` o releer el historial no cuentan doble.
- Solo números: ni jugadores, ni tiradas, ni textos.
- Topes: 80 encuentros y 60 objetos por encuentro.

**De dónde aprende**, todo por una sola puerta `Bj.Cayo(enc, objeto, calidad)`:

| Fuente | Da | Nota |
|---|---|---|
| `LOOT_HISTORY_UPDATE_DROP` + `C_LootHistory.GetSortedDropsForEncounter` | encuentro y enlace | [C] documentada, sin marca de secreto en los resultados. No pide abrir el cuerpo |
| `C_LootHistory.GetAllEncounterInfos` | `encounterName` | [C] puede dar el **nombre** del jefe: pasarlo por `D.AprenderJefe` |
| `ENCOUNTER_LOOT_RECEIVED` | encuentro y objeto | [C] documentado |
| Cuerpo abierto (`LOOT_OPENED`) | PNJ → encuentro | solo si el GUID es legible; reutiliza `contarBotin` |
| `CHAT_MSG_LOOT` dentro de una banda, raro o mejor | objeto sin jefe | va al grupo «Sin saber de qué jefe» (la captura tiene uno igual). Sale de ahí si luego se sabe el jefe |

- [S] Que el historial se llene en bandas de Forever, sobre todo con maestro despojador. Por eso van varias fuentes y una sonda en `/alfa confirmar` (`N.PorProbar{ sonda = true, solo = true }`) que anota cuál contestó.
- En combate los eventos solo apuntan el número de encuentro. Se lee fuera de combate, un segundo después (`N.Una` con `fueraDeCombate`).
- El número se toma de `N.LeerNumero` y el objeto de `N.IdDeEnlace`. Nunca se pasa un secreto como argumento ni como llave.
- Al guardar algo nuevo: `N.Emitir("ALFA_BOTIN_JEFE", mapa, enc, objeto)`.

**Público** (`AlfaMazmorras`): `Jefes(mapa)`, `BotinJefeVisto(mapa, enc)`, `QuienLoSolto(objeto)`, `Bandas()`.

### 2. Las dos bandas de Forever: `Alfa_Mazmorras/Datos.lua`
- `CLAVES` y `FOREVER` (157-168): 2981 y 3052. Las mismas dos en `CLAVE_MAZMORRA` (`DatosPropios.lua:2442`).
- `fila()` (329): que sean `kind = "raid"` y nivel 60 [S]. Sin eso saldrían como mazmorra.
- Para 2981, la lista de números de encuentro **3337 a 3349** en orden, como respaldo en `D.JefesDeDatos` cuando `AD.JefesMazmorra` no la trae. Solo números: cabe en `docs/LEGAL.md`, y hay que anotar ahí de dónde salen (correcciones del juego instalado).
- Para 3052, **ninguna lista**: está incompleta. Con 5 jefes, Alfa diría «¡Completaste!» antes de tiempo. Se aprende jugando.
- No deben salir como «mazmorra recomendada» mientras no se sepa su entrada.
- `D.BotinDe` (1198): sin botín en los datos, usar lo visto por encuentro. Así también se llena la pestaña Botín de Mazmorras.

### 3. El filtro «Jefe»: `src/Alfa_Enciclopedia/BotinJefe.lua` (nuevo, dentro de `.toc` después de `BotinZona.lua`)
- `Jb.Opciones(ref)`: «Todos los jefes», cada jefe en orden y, si hay, «Sin saber de qué jefe». Usa `D.Jefes(key, true)`, sin cargar los consejos.
- `Jb.Objetos(ref, jefe)`: junta, sin repetir objeto:
  1. `AD.SueltaConLoVisto(npc)`;
  2. su cofre, con `AD.LoQueDa`: encuentro 671 → 179703 y 692 → 181366. [C] Ya están en `Alfa_Datos_Objetos/Indices.lua` (11 y 10 objetos); **no hay que rehacer `tools/botin.py`**;
  3. lo visto por encuentro.
- Si una fuente trae %, manda el %. Lo visto por encuentro dice «visto en 2 de 3 veces», nunca un % inventado.
- `Ventana.lua`, `armarBarra` (rama `objeto`): un desplegable que sale solo si la zona es `"m…"`. Cambiar de zona borra el jefe.
- `Catalogo.lua`, `contexto` (~1282): si hay `f.jefe`, `ctx.botin = Jb.Objetos(...)`. `FILTROS.objeto` no cambia.
- `BotinZona.lua`:
  - `Z.Opciones`: bandas antes que mazmorras, y las de Forever aunque estén vacías.
  - `armar`: en una instancia, sumar también cofres y lo visto por encuentro, para que «Todos los jefes» esté completo.

### 4. Objetos de Forever en la lista
- [C] El catálogo solo trae los clásicos, y `B.Item` da nil para los demás (`Enciclopedia/Datos.lua:184`). Sin esto, Hyjal siempre se vería vacío aunque Alfa aprenda.
- `Catalogo.lua`: al terminar el catálogo, una etapa corta que agrega los objetos vistos que no estén. Cuidado: `FILTROS.objeto` hace cuentas con `c.f[i]`, así que cada fila nueva necesita `c.f` y `c.req`.
- `Cat.Sumar(id)` para lo que cae con el catálogo abierto: agrega una fila y la marca en `c.cambiadas`. `reordenPorPartes` ya la mete en su lugar sin ordenar todo.
- `B.Item(id)`: sin línea en los datos, un registro corto con `C_Item.GetItemInfoInstant`. Si el juego aún no lo conoce, se pide y **no** se guarda en caché.
- Fuente nueva `jefe` en `filasObjeto` y en `filaFuente` (`Fichas.lua`): cae en «En mazmorras y bandas».

### 5. El globo: `GloboOrigen.lua`
- `derecha(r)` (83): con `r.instance`, el nombre de la banda y no la zona de su entrada.
- `instanciaDe` (`Enciclopedia/Datos.lua:105`): si el PNJ no tiene lugar, buscarlo en los jefes de las instancias (índice armado una vez). Arregla a Ragnaros, Nefarian y los demás sin lugar.
- Un dueño aparte, `enciclopedia.jefe`, **antes** de `comercio` en `ORDEN_GLOBO` (`Ganchos.lua:104`) y solo para botín de instancia. `enciclopedia.origen` calla si ese ya habló. Se respeta el tope de 2 líneas.
- Lo visto en tu banda sale aunque los paquetes no estén cargados. Nunca en combate, como hoy.

### 6. En vivo
- Con `ALFA_BOTIN_JEFE`: olvidar esa zona en `BotinZona`, `Cat.Sumar` y, si esa banda está a la vista, `filtrarDeFondo()`. Conserva la fila elegida y el scroll.
- Una sola vez por segundo (`N.Una`). **Sin avisos ni mensajes en el chat.**

## Ajustes y fábrica
Ninguno nuevo. Aprender es local y no molesta. El cuadro usa `lookup.tooltip`, que ya existe.

## Memoria
- Al entrar: solo eventos. El registro pesa decenas de KB lleno del todo [S: medir con `tools/memoria.py`].
- `Alfa_Datos_Botin` y el catálogo se cargan al abrir, como hoy, y se sueltan a los 300 s. El filtro por jefe lee pocas líneas.

## Textos

| Español | Inglés |
|---|---|
| Botín por jefe | Loot by boss |
| Elige la banda o mazmorra y el jefe: todo lo que suelta. | Pick the raid or dungeon and the boss: everything it drops. |
| Todos los jefes | All bosses |
| Jefe %d | Boss %d |
| Sin saber de qué jefe | Boss not confirmed |
| visto en %d de %d veces | seen %d of %d times |
| Alfa todavía no ha visto qué suelta. Se llena solo cuando caiga en tu banda. | Alfa hasn't seen its loot yet. It fills in as it drops in your raid. |
| Lo que cayó en tus bandas, por jefe | What dropped in your raids, by boss |
| Vence a un jefe en banda y reparte su botín: se marca solo. | Defeat a raid boss and hand out its loot: this checks itself. |

Reusar «Lo suelta %s», «Donde estoy» y «Quitar los filtros».

## Pruebas (cada una falla antes)
- **`prueba_179_jefes_filtro`**: Núcleo de Magma → Ragnaros da solo lo suyo; con texto, combina; Mayordomo y Cuatro Jinetes traen su cofre. Falla hoy: no hay filtro ni cofre.
- **`prueba_179_jefes_vivo`**: objeto con id ≥ 200000 por el historial, con la ventana abierta: sale sin cerrar y sin perder la selección. Falla hoy.
- **`prueba_179_jefes_una_vez`**: el mismo objeto por tres fuentes y un `/reload` (`BANCO_RECARGA=2`) cuenta uno; la segunda victoria cuenta dos.
- **`prueba_179_jefes_secretos`**: encuentro, GUID, enlace y nombre secretos con `BANCO_MAZMORRA_SECRETA=1` y `BANCO_COMPARA_SECRETOS=1`: ni error ni basura guardada. También sin `C_LootHistory`, en combate, y que no se guarde ningún nombre de jugador.
- **`prueba_179_jefes_globo`**: «Ragnaros · Núcleo de Magma» con precio y equipo en el mismo cuadro. Falla hoy.
- **`prueba_179_jefes_forever`**: 2981 es banda, con 13 jefes en orden; 3052 nunca dice «¡Completaste!»; los textos vacíos explican y traen salida.
- Repetir `prueba_171_botin_zona`, `179_filtrados_*`, `146_mapa_botin`, `157_datos` (compara claves), `170_botin_datos`, `prueba_botones`, `prueba_letras`, y `tools/legal.py`, `memoria.py`, `trampas.py --secretos`.

## Casos límite
- Banda nueva que Alfa no conoce: se guarda por su mapa y sale en la lista.
- Jefe sin PNJ (Jinetes) o con varios (Consejo): manda el encuentro, no el PNJ.
- El mismo jefe con otro número en el juego: pasar por `AD.EncuentroJuego` y los números `juego` de `AD.JefesMazmorra` antes de guardar.
- Entraste a media banda: lo que el historial ya tenía se anota, sin contar victorias que no viste.
- Tope lleno: no se guarda más; lo ya guardado no se pierde.

---

# Lo que NO se hará, y por qué
- **Traer la lista de Hyjal del otro addon o de una web:** prohibido por `docs/LEGAL.md`. Tampoco adivinar el jefe por nivel o número del objeto.
- **Incluir los 13 nombres de jefes:** la regla es que no viaja ningún texto del juego. Es una decisión del autor; con su sí, es una tabla chica.
- **Descifrar los encuentros cifrados** o listar bandas que no se sabe si están abiertas.
- **Compartir por la hermandad el botín por encuentro:** pide un mensaje nuevo de la Red. Con el historial del juego, quien esté en la banda con Alfa debería verlo solo [S]. Queda para después de confirmar las fuentes.
- **Módulo de banda aparte, asignar roles desde Alfa** (`UnitSetRole` es restringida) **o inspeccionar a 40.**
- **Poner «por rol» de fábrica** o subir los colores: cambiaría lo de todos y rompe lo hecho en la 1.7.7 para daltonismo.
- **Lista de deseos, «lo mejor para tu clase» o fases:** no las pidió.
- **Subir el tope de 40 objetos por criatura:** obliga a rehacer el paquete por objetos de ~1 %.

# Qué probar en el juego
1. En banda, cambiar de acomodo y ver que nada se encime, con rol y sin rol, también en pelea.
2. Vencer a un jefe y abrir «Botín por jefe»: ¿salió lo que cayó? Luego `/alfa confirmar`, que dice qué fuente contestó.
3. Pasar el ratón por un objeto de banda: jefe y banda.

**Orden sugerido:** A1 y A2 (fallos) → resto de A. En paralelo, B1 y B2 → B4 → B3, B5 y B6.


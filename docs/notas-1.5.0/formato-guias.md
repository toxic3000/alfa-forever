# Formato de las guías de Alfa (1.5.0, esquema 1)

Lo lee el motor propio (`src/Alfa_Rutas/Motor*.lua`, global `AlfaGuia`) y lo escribe `tools/guias.py` (las guías
generadas 1–60 de cada raza), `src/Alfa_Rutas` («Mis rutas», «Cerrar mis misiones», oficios) y el banco
(`tools/banco/guias_prueba.lua`). **Solo números y claves:** ningún texto de Blizzard ni de otro addon; los nombres
(misiones, PNJ, objetos, zonas, vuelos) los da el juego al mostrarse (`N.Cliente`, `AlfaDatos.Nombre`, `C_Map`,
`N.Viaje.Nodo`). Lo único escrito a mano son los títulos de las guías de Alfa, como clave de texto (`L["..."]`).

## 1. Paquetes y tramos (LoadOnDemand)

Un paquete es un addon a pedido, **pequeño** (meta: ≤ 60 KB por archivo, ≤ 200 KB por paquete):

| Paquete | Qué trae |
|---|---|
| `Alfa_Guias` (siempre cargado, < 8 KB) | el **catálogo**: una fila por guía, para listar y sugerir sin cargar pasos |
| `Alfa_Guias_<Facción>_<tramo>` | los pasos. Facción `Alianza` / `Horda` (`Comun` para las de las dos); tramo `1` = 1–20, `2` = 20–40, `3` = 40–60 |

`.toc` de un paquete de pasos: `## LoadOnDemand: 1`, `## Dependencies: Alfa_Rutas`, `## X-Alfa-Guias: 1` (esquema).
El motor lo carga con `C_AddOns.LoadAddOn` **solo fuera de combate** (en combate espera a `PLAYER_REGEN_ENABLED`)
la primera vez que se abre o se mira una guía suya.

### El catálogo

```lua
local G = AlfaGuia if not (G and G.Catalogo) then return end
G.Catalogo(1, {   -- esquema
  -- id, paquete, facción, razas, clases, nivel desde, nivel hasta, zona (uiMapID), categoría, siguiente(s)
  { "a/humano/01", "Alfa_Guias_Alianza_1", "A", "Human", nil, 1, 6, 1429, "nivel", "a/humano/02" },
  { "a/humano/02", "Alfa_Guias_Alianza_1", "A", "Human", nil, 6, 10, 1429, "nivel", "a/alianza/10|a/alianza/10b" },
})
```

- **facción:** `"A"`, `"H"` o `nil` (las dos). **razas:** `clientFileString` del juego (`UnitRace` 2.º valor:
  `Human`, `Dwarf`, `Gnome`, `NightElf`, `Orc`, `Troll`, `Tauren`, `Scourge`, y la de Forever tal como la dé el
  juego), varias separadas por `,`; `nil` = todas. **clases:** `classFile` (`WARRIOR`, `MAGE`...), igual.
- **categoría:** `nivel` | `oficio` | `mazmorra` | `plan` (Mis rutas) | `prueba` (solo el banco).
- **siguiente:** el id de la que sigue; varias con `|` = el jugador elige («¿Por dónde sigues?»).
- El título lo arma el motor: la zona (`C_Map`) y los niveles («Bosque de Elwynn · 1-6»), o `titulo` si la guía lo
  trae (clave de texto de Alfa).

### Un paquete de pasos

```lua
local G = AlfaGuia if not (G and G.Registrar) then return end
G.Registrar({ id = "a/humano/01", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 6 }, zona = 1429,
  categoria = "nivel", siguiente = "a/humano/02",
  pasos = [[
Z1429
A783@823
E783@197 A7@197 A5261@823
...
]] })
```

`pasos` puede ser **texto** (lo de arriba: lo que genera `guias.py`, se lee al abrir la guía, una línea por paso) o
una **tabla ya armada** (§3; la usan «Mis rutas» y el banco). Una guía registrada otra vez con el mismo id la
reemplaza (las pestañas abiertas la toman; lo hecho se conserva por misión, no por número de paso).

## 2. Los pasos en texto

Una línea = un paso; dentro, sus **objetivos** separados por un espacio. Líneas vacías y las que empiezan con `--`
no cuentan. Una línea `Z<uiMapID>[ <nivel>]` abre una **sección** (la zona por la que va la guía; la usa la lista de
pasos y «Lo que sigue»): no es un paso.

Cada objetivo: **una letra de tipo**, su número (si lo lleva) y sus modificadores, sin espacios:

| Letra | tipo | Número | Hecho cuando |
|---|---|---|---|
| `A` | `aceptar` | id de misión | está en tu registro o ya la entregaste |
| `H` | `hacer` | id de misión | lista para entregar (o los objetivos `.n` pedidos, terminados), o entregada |
| `E` | `entregar` | id de misión | entregada (`C_QuestLog.IsQuestFlaggedCompleted`) |
| `I` | `ir` | — (lleva `=`) | llegas a `r` yardas (de fábrica 15); queda anotado |
| `V` | `volar` | nodo de vuelo (`N.Viaje.Nodo`) | aterrizas a 150 yd del nodo (o pasas por ahí) |
| `B` | `barco` | transporte (`N.Viaje`, tipo 1-3) | llegas al lugar `=` (el muelle de destino) |
| `P` | `piedra` | `0` usarla / `1` hacerla tu hogar | usarla: lanzas 8690; hogar: tu posada cambia a la de `@` |
| `T` | `entrenar` | `0` tu clase / línea de oficio (`skillLine`) | cierras la ventana del entrenador tras abrirla; oficio: tienes el rango `:n` |
| `C` | `comprar` | id de objeto | tienes `x` (de fábrica 1) en tus bolsas |
| `S` | `subir` | nivel | tu nivel llega a ese |

Modificadores (en cualquier orden, después del número):

| Mod | Qué | Ejemplo |
|---|---|---|
| `@<ref>` | quién: PNJ (`>0`) u objeto del mundo (`<0`); para `aceptar`/`entregar` reemplaza al de la base | `A783@823`, `A1@-31` |
| `=c,wx,wy[,r]` | lugar del mundo en **yardas** (como `AlfaDatos.Mundo` y `N.Viaje`: continente, x, y; `r` radio en yd) | `I=0,-8913,-136,20` |
| `.n[,n]` | (`hacer`) solo esos objetivos de la misión (1 = el primero del juego) | `H33.1` |
| `xN` | cantidad (`comprar`, `hacer` con objetos) | `C159x10@1213` |
| `:N` | rango de oficio (`entrenar` de oficio) | `T186:75` |
| `rM` / `kM` | solo para esas razas / clases: máscara de bits como `AlfaDatos.Mision` (raza n = bit n-1; clase n = bit n-1) | `A3101@459k128` |
| `fS[:N]` | solo si tienes ese oficio (y ese rango) | `A2178@1258f185` |
| `qQ` | solo si ya entregaste la misión Q | `A60@253q47` |
| `nQ` | solo si **no** la entregaste (excluyentes, caminos) | |
| `?` | opcional: no detiene el paso | `C4540x10@295?` |
| `gN` | la opción de charla (gossip) que el paso pide elegir con ese PNJ (1 = la primera) | `A2158@6774g1` |

**Dónde:** si un objetivo no trae `=` ni `@`, el motor saca el lugar de `AlfaDatos` (o de lo aprendido en Forever):
`aceptar` = quien la da (`Mision.inicio`), `entregar` = quien la recibe (`fin`), `hacer` = sus objetivos
(`Mision.objetivos`: matar → dónde sale ese PNJ; juntar → la mejor fuente, `AD.MejorFuente`), `comprar` = el
vendedor más cercano (`AD.Fuentes(item).vende`), `entrenar` = el entrenador de tu clase más cercano (`AD.Info`
`entrenador.clase`), `volar` = el nodo. De todos los puntos, el más cercano a ti (`AD.MasCerca`). Así el generador
solo pone `=` cuando quiere un punto preciso (el centro de un grupo de objetivos, una cueva).

## 3. La tabla armada (lo que devuelve el motor y lo que pueden registrar Rutas y el banco)

```lua
paso = {
  seccion = 1429,                  -- la zona de la sección (o nil)
  dialogo = 1,                     -- (opcional) la opción de charla a elegir; también `dialogo` en un objetivo
  hastaOficio = { 186, 125 },      -- (Rutas, oficios) el paso queda hecho al llegar a ese rango de esa línea
  objetivos = {
    { tipo = "aceptar", mision = 783, pnj = 823 },
    { tipo = "hacer", mision = 33, partes = { 1 }, cuantos = 8 },
    { tipo = "ir", lugar = { c = 0, wx = -8913, wy = -136, r = 20 } },
    { tipo = "volar", nodo = 2 },
    { tipo = "barco", transporte = 176310, lugar = { c = 1, wx = 6420, wy = 820 } },
    { tipo = "piedra", fijar = true, pnj = 6774 },
    { tipo = "entrenar", oficio = 186, rango = 75 },      -- sin oficio: tu clase
    { tipo = "comprar", objeto = 159, cuantos = 10, pnj = 1213 },
    { tipo = "subir", nivel = 6 },
    -- condiciones (cualquier objetivo): razas, clases (máscaras), conOficio = { linea, rango },
    -- tras = qid, sinHacer = qid, opcional = true
  },
}
```

Además, para «Mis rutas», «Cerrar mis misiones» y los oficios (lo que arma Alfa en el juego, nunca el generador):

| tipo | Campos | Hecho cuando |
|---|---|---|
| `juntar` | `objeto`, `cuantos` | tienes esa cantidad en tus bolsas |
| `fabricar` | `hechizo`, `objeto`, `cuantos`, `oficio`, `hastaRango` | tienes esa cantidad del objeto; con `hastaRango`, tu oficio llega a ese rango (sin objeto: lo marcas tú) |
| `oficio` | `oficio` (skillLine), `rango` | tu oficio llega a ese rango |
| `nota` | `texto` (texto de Alfa, ya traducido) | lo marcas tú (no detiene el paso si es el único objetivo abierto con otros hechos) |

Y cualquier objetivo de `hacer` puede traer el detalle que armó Rutas: `parte` (índice del objetivo), `pnj`
(matar/hablar), `objeto` (juntar), `objetoMundo` (usar), `cuantos`.

### Lo que el motor agrega en cada objetivo al mostrarlo (`AlfaGuia.Vista(i)`, `AlfaGuia.PasoVivo()`)

`hecho` (bool), `estado` (`hecha` | `abierta` | `pendiente` | `omitida` | `na`), `texto` (la línea para el
jugador, con los nombres del juego), `avance = { cur, max }`, `mapa, x, y` (0-100, el punto que se usa), `motivo`
(por qué está `na` u `omitida`), `nivel` (`subir`; en `aceptar`, el mínimo de la misión), `plegada` (no se muestra
como fila propia), `pnjs` (en `hacer`: los PNJ que pide matar, de AlfaDatos) y `pnj`/`nombre` (el primero y su nombre si
el juego lo enseñó), `objetoMundo` (el objeto del mundo que hay que usar, si el lugar salió de ahí), `grupo`
(`{ kind = "elite", rank }` si lo que hay que matar es de élite), `lineas` (los objetivos de la misión, del juego).

### La forma final de un paso (lo que leen los demás paquetes)

`AlfaGuia.Vista(i)` y el 2.º valor de `AlfaGuia.PasoVivo()` dan **la misma tabla** (de solo lectura, se rehace al
cambiar algo):

```lua
{
  indice = i, texto = "Habla con …", tipo = "aceptar",   -- tipo del objetivo de ahora (o del primero)
  estado = "vivo" | "hecho" | "pendiente" | "omitido" | "na",
  objetivos = { objetivo, ... },   -- §3 con lo de arriba (ids: mision, pnj, objeto, nodo, nivel, hecho)
  metas = <la misma lista que objetivos>,  -- para mostrar: tipo, texto, estado, plegada
  actual = n,                      -- el índice del objetivo de ahora en metas/objetivos (nil si no hay)
  seccion = uiMapID, por = "…" (U50), mapa, x, y (el lugar del objetivo de ahora),
  dialogo = n | nil,               -- la opción de charla que pide el paso (`gN`, o `dialogo` en la tabla)
  -- espejo del motor viejo (puente 1.5.0, se quita en la 1.5.2): index, title, status, goals, current, skipped
}
```

## 4. Condiciones y lo que no se puede

Un paso **no aplica** (`na`) si ninguno de sus objetivos aplica. Un objetivo no aplica si su raza, clase, oficio o
`tras`/`sinHacer` no se cumplen, o si su misión no es para ti (`AlfaDatos.Elegible`: otra facción, raza o clase; una
excluyente ya hecha). Por nivel **no** se esconde: el paso espera («Llega a nivel N»), y `prueba_150_jugador` falla si
la guía te deja bajo el mínimo. Una misión que dejaste fuera («Omitir esta misión», `AlfaGuia.OmitirMision`) deja
fuera todos sus objetivos en todas las guías.

## 5. Lo que Alfa aprende de Forever

Las misiones, PNJ y lugares que no están en las bases (ids de Forever, misiones de Skyborne, el puerto de Ventormenta)
entran por `AlfaDatos` desde lo aprendido (`src/Alfa_Nucleo/Aprende.lua`, `fuente = "aprendido"`):
- `guias.py` lee lo aprendido de `tools/aprende.py` y puede escribir esos pasos como cualquier otro (mismo formato);
- en el juego, un objetivo cuya misión aún no tiene datos ni lugar sale **sin flecha** con su texto («Acepta …»), y se
  completa igual por el registro de misiones (no depende de los datos). No se esconde ni detiene la guía: se puede
  omitir.
- Un paquete nunca trae nombres: lo aprendido tampoco (los nombres los da el juego al verlos).

## 6. Estado del jugador (`AlfaCharDB.guia`, por personaje)

```lua
AlfaCharDB.guia = {
  v = 1,
  pestanas = { "a/humano/01", ... }, activa = 1,      -- hasta 5
  cerradas = { "id", ... },                           -- las últimas 5 cerradas (Reabrir)
  guias = { [id] = { vista = n?, omitidos = { [clave] = true }, marcas = { [clave] = true }, fin = true? } },
  omitidas = { [qid] = true },   -- misiones dejadas fuera (todas las guías)
  fijadas = { [qid] = true },    -- misiones fijadas («para hacer en el camino»)
  heredado = 1,                  -- migración 6: ya se copió lo del motor (skippedQuests, pinnedQuests)
}
```

`clave` de un paso: lo que hace, no su número (`"A783.E7"`: tipo y misión/número de cada objetivo; un paso sin misión,
su tipo y su lugar), así que regenerar una guía no pierde lo omitido ni lo marcado.

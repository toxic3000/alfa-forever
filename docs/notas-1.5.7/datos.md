# 1.5.7 — Equipo 1 (datos)

Dueño de `tools/datos.py`, `tools/casc.py` (solo agregar tablas), `src/Alfa_Datos*` (generados),
`src/Alfa_Nucleo/DatosPropios.lua` (`AlfaDatos`, aquí `AD`) y `tools/integridad.py`.

## Contrato

Lo que da `AlfaDatos` desde la 1.5.7. **Todo sale del paquete `Alfa_Datos`** (se carga a pedido con
`AD.Cargar()`, nunca en combate: en combate cada función devuelve `nil` o `{}`), salvo lo marcado
**[objetos]**, que está en `Alfa_Datos_Objetos` (`AD.CargarObjetos()`). Nada nuevo se arma al entrar: cada
índice de lo nuevo (planos, listas de jefes, bestias, armas, fiestas…) se arma la primera vez que alguien lo
pide (y se guarda hasta `AD.Olvidar`). Lo que devuelven es para leer: no lo cambien (se comparte).
**Ojo:** como todo `AlfaDatos`, la primera llamada carga `Alfa_Datos` (~2,6 MB) si no estaba: al abrir Hoy o
una ventana, miren `AD.Listo()` antes y, si no, pídanlo después (`N.Una`/`N.AlLibre`) y vuelvan a pintar.
Solo números: los nombres (jefes, hechizos, fiestas, facciones, objetos) los da el juego en tu idioma.
Si el paquete no está o es de antes, cada función devuelve `nil` (o `{}`): dejen su respaldo.

Las mazmorras se piden por **mapa de la instancia** (número) **o por su clave** de
`src/Alfa_Mazmorras/Datos.lua` (`"deadmines"`, `"the-hall-of-thanes"`…): las dos sirven en todas.

### Claves

- `AD.ClaveMazmorra(mapa) -> key | nil` · `AD.MapaMazmorra(key) -> mapa | nil` (las mismas 30 claves de
  `Alfa_Mazmorras/Datos.lua`, `CLAVES`).

### Jefes en orden y números de encuentro del juego (H4, H6)

- `AD.JefesMazmorra(m) -> jefes, total | nil`
  ```lua
  jefes = {                       -- en el orden en que se juegan (el de las bases; en Forever, el del juego)
    { n = 1,                      -- su lugar en la lista (1..#jefes); es la clave para el plano
      orden = 0,                  -- el orden de las bases (EncounterIndex) o, en Forever, 0..n-1
      npc = 644 | nil,            -- el PNJ que cierra el encuentro (nil: nadie lo cierra solo, o Forever sin aprender)
      encuentro = 161 | nil,      -- el número de las bases (CMaNGOS). En Forever, el del juego
      juego = { 2741 },           -- TODOS los números que el juego instalado usa para este jefe (puede haber
                                  --   varios: el juego trae más de un juego de dificultades); {} si ninguno
      principal = 2741 | nil,     -- el primero de `juego` de la dificultad normal (0/1): el que más se verá
      como = "id"|"par"|"orden"|"juego"|nil,  -- cómo se emparejó el número del juego con el jefe:
                                  --   "id"    el mismo número en el juego y en las bases (seguro)
                                  --   "par"   otro número del juego del mismo jefe (seguro)
                                  --   "orden" por su orden, cuando las dos listas tienen los mismos jefes (casi seguro:
                                  --           confírmenlo con el PNJ de boss1 si lo hay)
                                  --   "juego" la mazmorra no está en las bases (las 4 de Forever)
      soloJuego = true | nil,     -- el juego trae este encuentro y las bases no (p. ej. 3676 en las Minas):
                                  --   va después de los de las bases, con como = "solo", y NO cuenta en `total`
      aprendido = true | nil,     -- lo aprendido en Forever que ni las bases ni el juego traen (al final; sí cuenta)
    }, ...
  }
  total = número de jefes sin `soloJuego`
  ```
  Las 4 de Forever (2959 Dalaran, 2998 Sitio de Excavación, 2999 Ruinas de Lordaeron, 3065 Salón de los
  Señores Feudales) salen del juego instalado (`DungeonEncounter`, `tools/casc.py`): 9, 4, 7 y 4 jefes, en
  su orden (el Salón: 3493, 3495, 3494, 3496), con `npc = nil` hasta que Alfa los aprende (el PNJ sale de su
  línea de `mazmorras` aprendida: `tools/aprende.py` → `aprendido.json`).
  **Ojo (cambio del 02/12):** `AD.Mazmorra(m)` de las de Forever **sigue como en la 1.5.6** (solo lo
  aprendido, o nil): meter ahí la lista del juego mezclaba los jefes de prueba de `prueba_150_datos_mazmorras`
  y `prueba_156_forever` (encuentros 3001-3003 de mentira) con los de verdad. La lista del juego se pide con
  `AD.JefesMazmorra`; quien la use en lugar de `AD.Mazmorra` (equipo 3, `D.Jefes`) debe juntar lo aprendido
  por número de encuentro (ya lo hace `AD.JefesMazmorra`) y pasar sus pruebas a los números reales.
- `AD.EncuentroJuego(id) -> e | nil` para **cualquier** número de encuentro (el del juego o el de las bases):
  ```lua
  { id = 2741, mapa = 36, key = "deadmines", n = 1, npc = 644 | nil, encuentro = 161 | nil,
    como = "orden", dificultad = 1, soloJuego = nil }
  ```
- `AD.JefeDeEncuentro(id) -> npc | nil` y `AD.MazmorraDeEncuentro(id) -> mapa, orden` ahora también
  responden con los números del juego (`AD.JefeDeEncuentro(2744) == 646`; `AD.MazmorraDeEncuentro(3495)`
  da 3065, 1). Un número del juego que no se pudo emparejar (n = 0: Zahúrda, Profundidades, La Masacre,
  Stratholme, Uldaman, Núcleo de Magma, y los de otras temporadas) da su mazmorra pero no su jefe: ahí
  manda lo que el juego dice al pelear (el PNJ de `boss1`).
- `AD.CLAVES_MAZMORRA` = `{ [mapa] = key }` (las 30).

### El plano esquemático (H2)

- `AD.PlanoMazmorra(m) -> plano | nil` (nil: ningún jefe ni entrada con lugar; hoy las 4 de Forever)
  ```lua
  plano = {
    mapa = 36, key = "deadmines", total = 7, conLugar = 6,
    alas = {                      -- partes separadas de la mazmorra (Monasterio Escarlata 4, La Masacre 3, Templo de
      { n = 1,                    --   AQ 2, Naxxramas 2 —la guarida de Sapphiron—; las demás, 1). Se juntan por dónde
                                  --   hay criaturas (a menos de 90 yd); una sin entrada se une a la más cercana (< 400 yd)
        caja = { norte, sur, oeste, este, ancho, alto },  -- yardas, con margen; ancho = oeste-este, alto = norte-sur
        niveles = { { z, zmin, zmax }, ... },  -- 1 = el de más arriba. Uno nuevo solo donde la altura salta más de
                                  --   15 yd Y algo queda encima de otra cosa (a < 40 yd): las Minas 2 (el barco
                                  --   sobre la caleta), Gnomeregan 1 (solo baja). En todas: 40 niveles
        entrada = { wx, wy, z, px, py, nivel } | nil, -- dónde apareces al entrar (la del ala; si hay varias, la 1.ª)
        jefes = { n, ... },       -- los `n` de los jefes de esta ala
      }, ...
    },
    jefes = {                     -- MISMOS `n` que AD.JefesMazmorra (todos; los que no tienen lugar, sin wx/px)
      [n] = { n, orden, npc, encuentro, juego, como, ala = 1 | nil, wx, wy, z, px, py, nivel },
    },
    entradas = { { ala, wx, wy, z, px, py, nivel }, ... },   -- todas las de dentro
  }
  ```
  **Coordenadas.** `wx, wy, z` son yardas del mundo **del mapa de la instancia**, como las da
  `UnitPosition("player")` dentro de ella: `local wx, wy, z, inst = UnitPosition("player")` (`wx` crece al
  norte, `wy` al oeste; `inst == plano.mapa`). Se comparan directo, sin pasar por `C_Map` (el juego de Forever
  no trae mapas de instancia). Si Forever da `UnitPosition` dentro (la sonda de H7 lo dirá), «estás aquí» es
  `AD.PuntoEnPlano(ala.caja, wx, wy)` y el piso `AD.NivelEnPlano(ala, z)`.
  **Plano (0-1).** `px` = 0 en el borde oeste de la caja, 1 en el este; `py` = 0 en el norte, 1 en el sur
  (norte arriba, como el mapa del juego). Respeten la proporción con `caja.ancho/caja.alto`.
  El lugar de cada jefe es el de las bases (VMaNGOS, si no CMaNGOS); un jefe con varios puntos, el más
  central. La entrada por dentro es el destino de `areatrigger_teleport` desde el continente o desde otra
  instancia (Alanegra, desde la Cumbre).
  **Ojo:** es el orden y el lugar, no el camino (sin paredes: una recta puede cruzar un muro).
- `AD.PuntoEnPlano(caja, wx, wy) -> px, py` (sin recortar a 0-1) · `AD.NivelEnPlano(ala, z) -> nivel`
  (el más cercano por altura) · `AD.AlaDe(plano, wx, wy, z) -> n` (el ala cuya caja te contiene o la más cercana).

### Contenido nuevo

| Para | Función | Devuelve |
|---|---|---|
| C1 domar (equipo 8) | `AD.Bestia(npc)` | `{ npc, familia, habilidades = { hechizo, ... } } \| nil` — solo bestias domables (`CreatureTypeFlags & 1`); `familia` = número de familia del juego (1 lobo, 2 felino…). Nivel y lugar: `AD.Info(npc)`, `AD.Lugares(npc)` |
| | `AD.BestiasQueEnsenan(hechizo)` | `{ npc, ... }` — las domables que saben ESE rango (ordenadas por nivel) |
| | `AD.HabilidadMascota(hechizo)` | `{ hechizo, grupo, rango } \| nil` — `grupo` = el hechizo del rango 1 (junta los rangos de una habilidad) |
| | `AD.HabilidadesMascota()` | `{ hechizo, ... }` — todo lo que se aprende domando (en orden de grupo y rango) |
| | `AD.Domables(familia?)` | `{ npc, ... }` — todas las domables con lugar (o las de una familia) |
| C2 armas (equipo 6) | `AD.MaestrosDeArmas()` | `{ { npc, armas = { { linea, hechizo, ensena, costo, nivel, clases }, ... } }, ... }` — `linea` = línea de habilidad del arma (44 hachas, 173 dagas…, la de `C_SkillInfo`), `hechizo` = el del arma (196…), `ensena` = el que da el maestro, `costo` en cobre, `nivel` que pide, `clases` = máscara de clases que la pueden aprender (1 guerrero, 2 paladín, 4 cazador, 8 pícaro, 16 sacerdote, 64 chamán, 128 mago, 256 brujo, 1024 druida) |
| | `AD.QuienEnsenaArma(linea)` | `{ { npc, costo, nivel, ensena, hechizo }, ... }` (acepta también el `hechizo` del arma) |
| C3 bolsas (equipo 6) | `AD.Bolsas()` | `{ item, ... }` — las bolsas comunes (clase 1/0), de menos a más casillas |
| | `AD.Bolsa(item)` | `{ id, casillas, calidad, nivel, vende = { npc }, recetas = { hechizo }, misiones = { qid }, elegir = { qid } } \| nil` |
| | **[objetos]** `AD.Objeto(id).casillas` | casillas de cualquier contenedor (también aljabas, bolsas de hierbas…) |
| C4 especializaciones (equipo 8) | `AD.Especializaciones(oficio?)` | `{ hechizo, ... }` — los hechizos de especialización (Herrería 164: 9787, 9788, 17039-17041; Peletería 165: 10656, 10658, 10660; Ingeniería 202: 20219, 20222) |
| | `AD.Especializacion(hechizo)` | `{ hechizo, oficio, rango, misiones = { qid }, recetas = { hechizo }, objetos = { item } } \| nil` — `rango` = la habilidad que piden sus misiones; `misiones` = las que la enseñan (su cadena: `AD.Mision(q).antes`); `recetas` = las que solo aprende quien la tiene; `objetos` = los planos y objetos que la piden |
| | **[objetos]** `AD.Receta(h).pide` | el hechizo de especialización que pide aprenderla (nil: ninguno) |
| | **[objetos]** `AD.Objeto(id).pide` | el hechizo que pide usar o aprender el objeto (nil: ninguno) |
| C5 reputación (equipo 8) | `AD.RepDe(npc)` | `{ { faccion, valor, tope, bando }, ... } \| nil` — lo que da matarlo: `valor` por muerte, `tope` = hasta qué rango sube (0 odiado … 7 exaltado), `bando` = "A" \| "H" \| nil (solo a ese bando) |
| | `AD.RepPorMuerte(faccion)` | `{ { npc, valor, tope, bando }, ... }` — quién la da, de más a menos `valor` (solo los que tienen lugar) |
| | `AD.Mision(qid).repetible` | `true` si se puede entregar otra vez (las entregas repetibles) |
| C8 fiesta (equipo 7) | `AD.MisionesDeFiesta(fiesta)` | `{ qid, ... }` — `fiesta` = número de fiesta del calendario del juego (el de `AD.Fiesta`: 141 Festival de Invierno, 324 Halloween…) |
| | `AD.FiestaDeMision(qid)` | `{ fiesta, ... } \| nil` |
| | `AD.DeFiesta(fiesta)` | `{ misiones = { qid }, pnj = { npc }, obj = { id } }` — todo lo que solo sale en esa fiesta |

Las historias de Forever (C7, equipo 7) ya existen: `AD.LineasHistoria()`, `AD.LineaDeMision(qid)`, `AD.POI(qid)`.

### Formato en el paquete (para quien escriba datos de banco)

Una línea por registro, `id<TAB>campos;...` (listas con `,`), en `D.Agregar(tipo, texto)`:

| Tipo (archivo) | Línea |
|---|---|
| `planos` (Mazmorras.lua) | `mapa<TAB>alas;jefes;entradas` · ala = `norte,sur,oeste,este,z:zmin:zmax/z:zmin:zmax...` (varias con `\|`) · jefe = `n,ala,wx,wy,z` (`\|`) · entrada = `ala,wx,wy,z` (`\|`) |
| `encuentros_juego` (Mazmorras.lua) | `id<TAB>mapa;n;npc;encuentro;como;dificultad;soloJuego` (como: 1 id, 2 par, 3 orden, 4 juego, 5 solo; n = 0 sin emparejar) |
| `mazmorras` (igual que antes) | sin cambios (las de Forever, solo si hay algo aprendido) |
| `encuentros` (Botin.lua) | suma los números del juego emparejados: `id<TAB>npc` |
| `bestias` (Contenido.lua) | `npc<TAB>familia;hechizo,hechizo...` |
| `habilidades_mascota` | `hechizo<TAB>grupo;rango` |
| `armas` | `npc<TAB>linea,hechizo,ensena,costo,nivel,clases\|...` |
| `bolsas` | `item<TAB>casillas;calidad;nivel;vende;recetas;misiones;elegir` |
| `especialidades` | `hechizo<TAB>oficio;rango;misiones;recetas;objetos` |
| `rep_muerte` | `npc<TAB>faccion,valor,tope,bando\|...` (bando 0 los dos, 1 Alianza, 2 Horda) |
| `mision_fiesta` | `qid<TAB>fiesta,...` |
| `misiones`, campo 23 | `1` si es repetible |
| [objetos] `catalogo`, campos 25-26 | casillas; hechizo que pide |
| [objetos] `recetas`, campo 14 | hechizo de especialización que pide |

Ningún `ESQUEMA` cambia (los campos nuevos van al final; los tipos nuevos se exigen en `AD.TIPOS`).

## Qué hice

| Código | Qué | Dónde |
|---|---|---|
| H6 | Las 4 mazmorras de Forever con su lista y orden de jefes, leídos del juego instalado (`DungeonEncounter`, FileDataID 1347279, con `tools/casc.py`; sin el juego, `fuentes/datos/encuentros_juego.json`). Solo números: id, mapa, dificultad, orden, bit y «marca» (el número que el juego repite en el mismo jefe en cada dificultad). | `tools/casc.py` (`TABLAS["DungeonEncounter"]`), `tools/datos.py` (`encuentros_del_juego`, `emparejar_encuentros`), `DatosPropios.lua` (`AD.JefesMazmorra`, `jefesForever`) |
| H4 (b) | Cada número de encuentro del juego con su jefe de las bases: mismo número (143), misma «marca» en otra dificultad (7) o por orden cuando quedan tantos libres como jefes (86); los que el juego agregó al final van aparte (3: 3676 Minas, 3018 Núcleo, 3582 Templo). `AD.JefeDeEncuentro` y `AD.MazmorraDeEncuentro` entienden los números del juego. Naxxramas coincide con los números de encuentro conocidos (1107 Anub'Rekhan … 1121 los Cuatro Jinetes, 1114 Kel'Thuzad). | `datos.py` (`emparejar_encuentros`; los pares con PNJ entran a `encuentros`), `DatosPropios.lua` (`AD.EncuentroJuego`, índice de `MazmorraDeEncuentro`) |
| H2 | El plano esquemático de las 26 clásicas: partes (por dónde hay criaturas, a menos de 90 yd; una parte sin entrada se une a la más cercana a menos de 400 yd), niveles de altura (saltos de más de 15 yd, solo si algo queda encima de otra cosa a menos de 40 yd), jefes en el lugar de su PNJ y la entrada por dentro (destino de `areatrigger_teleport`, también desde otra instancia: Alanegra). En yardas de la instancia, como `UnitPosition`. | `datos.py` (`planos`, `_partes`, `_niveles`, `texto_plano`), `DatosPropios.lua` (`AD.PlanoMazmorra`, `AD.PuntoEnPlano`, `AD.NivelEnPlano`, `AD.AlaDe`) |
| H5 | La entrada aprendida de una mazmorra de Forever (`aprendido.json`, formato del equipo 3: `[uiMapID, x, y]`) pasa al mundo con `tools/mapas.json` y entra en su línea. | `datos.py` (`sumar_entradas_aprendidas`) |
| C1 | 543 bestias domables con lugar (CMaNGOS `CreatureTypeFlags & 1`) y lo que se aprende domándolas (VMaNGOS `pet_spell_data`); 57 habilidades con su grupo y rango (cadena de `skill_line_ability`). | `datos.py` (`contenido`), `Contenido.lua`, `AD.Bestia…Domables` |
| C2 | Los 8 maestros de armas, 40 enseñanzas con línea de habilidad, hechizo, costo, nivel y clases. | `AD.MaestrosDeArmas`, `AD.QuienEnsenaArma` |
| C3 | 83 bolsas comunes con casillas, calidad, nivel y de dónde salen (comerciantes, recetas, misiones); casillas de cualquier contenedor en el catálogo. | `AD.Bolsas`, `AD.Bolsa`, `AD.Objeto(id).casillas` |
| C4 | Las 10 especializaciones (sus misiones, rango, recetas y planos); cada receta y objeto dice la que pide (`item_template.required_spell`). | `AD.Especializaciones`, `AD.Especializacion`, `AD.Receta(h).pide`, `AD.Objeto(id).pide` |
| C5 | Reputación por muerte de 567 PNJ con lugar (`creature_onkill_reputation`) y las misiones repetibles (`SpecialFlags & 1`, 577). | `AD.RepDe`, `AD.RepPorMuerte`, `AD.Mision(q).repetible` |
| C8 | 66 misiones de fiesta (VMaNGOS y, para el Festival de Invierno y el Solsticio, CMaNGOS) y lo de cada fiesta. | `AD.MisionesDeFiesta`, `AD.FiestaDeMision`, `AD.DeFiesta` |
| — | `tools/integridad.py`: misiones hasta 23 campos, mínimos de los tipos nuevos y que los planos y encuentros digan cosas posibles (cada jefe en su lista, cada lugar en la caja de su parte, las 4 de Forever con lista). | `tools/integridad.py` (`revisar_mazmorras`) |

## Antes y después (medido)

| Medida | Antes (1.5.6) | Después |
|---|---|---|
| Mazmorras con datos para dibujar un plano | 0 de 30 | **26** (todas las clásicas); 200 de 226 jefes con lugar; las 26 con entrada por dentro (Alanegra, nueva); 4 con varias partes (Monasterio 4, La Masacre 3, Templo de AQ 2, Naxxramas 2); 40 niveles |
| Encuentros normales del juego con su jefe (las clásicas) | 143 de 243 (los que comparten número) | **221 de 243** + 3 que solo trae el juego; 19 sin emparejar (Zahúrda 6, Stratholme 6, Profundidades 3, La Masacre 3, Uldaman 1) |
| Mazmorras sin ningún número del juego con su jefe | 10 (y Onyxia) | 1: la Zahúrda Rajacieno (el juego trae 6 encuentros y las bases 4) |
| `AD.JefeDeEncuentro(2744)` (Mr. Smite en el juego de Forever) | nil | 646 |
| Jefes conocidos de las 4 de Forever al entrar la primera vez | 0 | 9, 4, 7 y 4, en su orden |
| `Alfa_Datos` (lo que se carga al pedirlo) | 2 647 835 bytes | 2 687 126 (+39 KB, +1,5 %: `Contenido.lua` 22 KB, `Mazmorras.lua` +13 KB) |
| `Alfa_Datos_Objetos` | 2 841 320 bytes | 2 843 425 (+2 KB) |
| Memoria al entrar (`prueba_150_carga_entrada`, la guía carga `Alfa_Datos`; mismo banco) | 39 954 KB | 40 023 KB (+69 KB). El tiempo sale fuera del tope con los dos paquetes (1 051 y 1 076 ms): el banco estaba cargado por los otros equipos |
| Los 30 planos y listas de jefes en frío (banco, `BANCO_FIEL`) | — | 7-14 ms y 1,1 MB (todos juntos; un plano solo, menos de 1 ms) |
| Los índices del contenido nuevo en frío | — | 17-34 ms y 1,4 MB (todos juntos; cada uno se arma solo cuando alguien lo pide) |
| `tools/datos.py` | 48 s | 59 s |

## Pruebas

- **Prueba nueva:** `tools/banco/prueba_157_datos.lua` (6 pasos: costo en frío, H6, H4, H2, contenido, [objetos]).
  `python -I tools/falla_antes.py prueba_157_datos.lua`: **sí falla con HEAD** (los 6 pasos); pasa con lo mío.
- **Escenas viejas** (en `dist157-datos`): `prueba_156_datos`, `prueba_146_datos_juego`, `prueba_147_nucleo`,
  `prueba_146_mapa_botin`, `prueba_146_datos_propios`, `prueba_150_datos_mazmorras`: sin errores.
  `prueba_156_forever` falla en un paso («al salir no dijo… lo que aprendió: ¿Reiniciar la mazmorra?») **igual con
  los datos de HEAD** (lo armé con `Alfa_Datos` y `DatosPropios.lua` de HEAD y el resto igual): no es de datos.
  `prueba_149_d_mazmorras` falla en «¿Por qué aproximado?» y la leyenda del mapa por dentro: es `MapaDentro.lua`
  (equipo 2, en obra). `prueba_150_carga_entrada` falla en el tiempo con los dos paquetes (banco cargado).
- `tools/integridad.py` (0 problemas), `tools/legal.py --huellas` (83 archivos) y `tools/legal.py` (0 avisos),
  `tools/revisar.py` (sin errores), `tools/trampas.py` (0 nuevas), `tools/sin_polestar.py` (0).
- **`python -I tools/prueba.py` con `ALFA_DIST=dist157-datos`** (02/12, con los demás equipos en obra): `DATOS: 0
  problemas`, `DATOS.PY: 0 fallas en 73 casos`, `LEGAL: 0`, `POLESTAR: 0`, `IDIOMAS AL DÍA`; RESULTADO «con
  problemas» por cosas que no son de datos:
  - `Alfa_Nucleo/Experiencia.lua:185` hace cuentas con un valor secreto (equipo 6, nuevo): tumba
    `prueba_140_depuracion`, los 7 días de `prueba_140_dia` (3 corridas) y el escenario 5 de la serie 1.5.0
    (secretos en una mazmorra).
  - `prueba_128_lya` (Fin de mazmorra: visita corta y nombre secreto) y `prueba_146_podio` (equipo 3).
  - `prueba_156_ruido` y `prueba_145_ux`: la 1.5.7 aún no tiene notas en `Novedades.lua` (coordinador).
  - `fabrica.py`: `bolsas.avisoCasiLleno`, `bolsas.ponteEsto`, `qol.bagsLow` sin valor de fábrica (equipo 6, P1/P3:
    van a `fabrica_quitadas.json`).
  - `prueba_157_navegacion` (franjas de Senderos, equipo 4), `prueba_157_jauria` (C6: «un jefe dentro de una
    mazmorra no lleva a su entrada»; su escena simula `AlfaDatos.Mundo/EntradaMazmorra`: es de `Rutas/Legado.lua`,
    equipo 7), `prueba_150_ventana_e` (2 textos en inglés de Rutas), botones: «Mi configuración» mudo.
  - `prueba_150_rendimiento_paginas`: abrir Hoy por primera vez carga `Alfa_Datos` en ese mismo cuadro (y 10,6 MB
    de basura, tope 9). Las funciones de `AlfaDatos` cargan el paquete al pedirlas, como siempre: algún módulo
    nuevo de Hoy las pide sin mirar `AlfaDatos.Listo()` (Armas, Fiesta e Historias sí lo miran).
  - Tiempos con el banco cargado: `prueba_150_carga_entrada` (1 260 ms; con los datos de HEAD también se pasa),
    `prueba_156_datos` R2 (75 cuadros; sola pasa con 25-53) y el primer `prueba_157_datos` (los 30 planos en 64 ms
    con 8 escenas a la vez: ya solo la memoria es tope duro; solo tarda 7-14 ms).

## Lo que no se pudo y por qué

- **19 encuentros del juego sin su jefe** (Zahúrda 2780-2785, Stratholme 2795-2800, Profundidades 2789-2791,
  La Masacre 2792-2794, Uldaman 1887): el juego trae más que las bases y ningún número coincide; emparejarlos por
  orden sería adivinar. Dan su mazmorra (`AD.MazmorraDeEncuentro`) y Alfa aprende el jefe al pelear (el PNJ de
  `boss1`).
- **Plano de las 4 de Forever:** las bases no tienen sus lugares. Llega con la silueta del terreno (H8, 1.5.8) o
  si la sonda de H7 dice que `UnitPosition` funciona adentro (entonces Alfa puede aprender dónde cae cada jefe).
- **Niveles de las de Forever** (mínimo y máximo): `DungeonEncounter` no los trae.
- **26 jefes clásicos sin lugar** (los que aparecen por un suceso o al invocarlos: Sneed, Mutanus el Devorador,
  el Avatar de Hakkar, Kirtonos el Heraldo…): sin punto fijo en las bases. Salen en `plano.jefes` sin `wx/px`.
- **Bestias de Forever** que no están en las bases: no salen en `bestias` (las aprende `Aprende.lua`).
- La reputación por muerte va tal cual la dan las bases (algunos PNJ bajan una facción: `valor` negativo).

## Para el coordinador

- **`docs/LEGAL.md`** (no es mío): agregar, junto a lo de `Historia.lua`, que `encuentros_juego` (en
  `Alfa_Datos/Mazmorras.lua`) sale del juego instalado: de `DungeonEncounter` solo id, mapa, dificultad, orden y bit
  de cada encuentro (ningún nombre). El `LEEME.md` del paquete ya lo dice.
- **Equipo 3 (vuelta):** `AD.Mazmorra(m)` de las de Forever sigue como en la 1.5.6; la lista del juego viene en
  `AD.JefesMazmorra(m)` (con el PNJ aprendido juntado por número de encuentro). Si `D.Jefes` pasa a usarla,
  `prueba_150_datos_mazmorras` y `prueba_156_forever` usan encuentros de mentira (3001-3003) para el Salón: hay que
  pasarlas a los de verdad (3493, 3495, 3494, 3496). `AD.JefeDeEncuentro(id)` ya da el PNJ de los números del juego
  emparejados (adiós a los jefes fantasma en Minas, Colmillo, etc.).
- **Equipo 2 (plano):** `Md.HayPlano(key)` puede ser `AlfaDatos.PlanoMazmorra(key) ~= nil`. `px/py` ya vienen en
  0-1 con el norte arriba; el ala que toca enseñar es la del siguiente jefe (`plano.jefes[n].ala`).
- `python -I tools/datos.py` reescribe además `tools/datos_resumen.json` (avisa «encuentros CRECIÓ 38 %»: son los
  números del juego, a propósito) y `docs/notas-1.4.6/datos.md` (la línea del tamaño del paquete).
- `fuentes/datos/encuentros_juego.json` (fuera de git) guarda lo leído del juego para volver a armar sin él.

## Para revisar en el juego

1. En las Minas de la Muerte, al vencer a Mr. Smite: `/dump AlfaDatos.EncuentroJuego(<el número que dio
   ENCOUNTER_END>)` debe decir `n = 4`, `npc = 646`.
2. En el Salón de los Señores Feudales: los encuentros llegan en el orden 3493, 3495, 3494, 3496.
3. Recién entrado a una mazmorra clásica: `/dump UnitPosition("player")` contra
   `AlfaDatos.PlanoMazmorra(<mapa>).alas[1].entrada` (wx, wy): si el juego da la posición, deben quedar a pocas
   yardas (confirma las coordenadas del plano).
4. Con una bestia domable en el blanco: `/dump AlfaDatos.Bestia(<su PNJ>)` contra lo que aprende tu mascota al
   domarla.
5. Con el maestro de armas de Ventormenta (Woo Ping, 11867) o de Orgrimmar: las armas y el costo de
   `AlfaDatos.MaestrosDeArmas()` son los de su ventana.
6. En una fiesta (Halloween, Festival de Invierno): el número del calendario del juego es el de
   `AlfaDatos.MisionesDeFiesta(324)` / `(141)`.

## CHANGELOG

- **Español:**
  - Alfa ya conoce a los jefes de las cuatro mazmorras de Forever desde la primera vez que entras, y en su orden.
  - Al vencer a un jefe, Alfa reconoce el número que usa el juego: se acabaron los jefes de más en el camino de
    jefes (las Minas de la Muerte, Colmillo Oscuro y otras ocho mazmorras).
  - Alfa sabe dónde está cada jefe de las 26 mazmorras clásicas y por dónde entras, para dibujar su plano.
  - Datos nuevos para lo que viene: qué bestia enseña cada habilidad a tu mascota, quién enseña cada arma, las
    bolsas y de dónde salen, las especializaciones de oficio, quién te da reputación al caer y las misiones de cada
    fiesta.
- **English:**
  - Alfa now knows the bosses of the four Forever dungeons, in order, from your very first visit.
  - When you defeat a boss, Alfa understands the number the game uses: no more extra bosses on the boss trail
    (The Deadmines, Shadowfang Keep and eight more dungeons).
  - Alfa knows where every boss of the 26 classic dungeons stands and where you come in, to draw their map.
  - New data for what's coming: which beast teaches each ability to your pet, who trains each weapon, bags and
    where to get them, profession specializations, who gives reputation when defeated and each holiday's quests.

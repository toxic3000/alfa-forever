# 1.5.7 — Equipo 8: oficios, clase y botones

Trabajo del análisis de contenido (`docs/notas-1.5.7/analisis-contenido.md`): P5 (botones mudos), P8 (cebos), y el
contenido nuevo C4 (especializaciones), C1 (domar para enseñar), C5 (metas de reputación) y C9 (¿qué oficio elijo?).
Armado y probado en `dist157-oficios`. Sin migración (la 15 queda libre) y sin ajustes nuevos (`fabrica.py` igual).

## Lo que hice

### P5 — los botones mudos que de verdad deben responder
| Botón | Qué pasaba | Ahora | Archivo |
|---|---|---|---|
| «‹ Otra cosa» (Un plan para conseguir…) | con un plan de oro volvía a leer «100 de oro» y armaba el mismo plan; en las ideas estaba a la vista sin a dónde volver | `VC.OtraCosa()`: de un plan que salió de buscar algo vuelve a esa lista; de todo lo demás (oro, ejemplos, una lista) vacía el buscador y vuelve a las ideas. Solo se enseña si hay a dónde volver (`VC.HayAtras()`) | `Rutas/VistaConseguir.lua` |
| «Reactivar todos» (Centro de avisos) | sin avisos callados, clicable y mudo (la página lo volvía a prender) | apagado con su porqué («No hay avisos callados en esta sesión») y, si aun así llega el clic, lo dice: «Ya estaba todo activo…» / «Listo: N avisos vuelven a sonar» | `Nucleo/Momentos.lua` |
| «Volver a Combate» (globo de Lya) | con el globo ya callándose (su fundido de 0,35 s), el clic no hacía nada | el botón corre su acción aunque el globo ya soltó su mensaje | `Lya/Lya.lua` (`clicBoton`) |
| Tarjetas de la Enciclopedia (lo último que consultaste, «Mi primera montura», «Puntos del legado») | abrían la ficha que ya estaba abierta | alternan: la de lo que la ventana ya enseña la cierra (`M.YaAbiertaEnciclopedia`, con `V.est.actual`) | `Enciclopedia/Pagina.lua` |
| Tarjeta de un plan y su «Editar» | las dos llamaban a lo mismo; con el plan abierto, nada | la tarjeta alterna (`VP.Alternar`/`VP.Mostrando`) y «Editar» pasa a ser «Duplicar» (`Pl.Duplicar`) | `Rutas/VistaPlanes.lua` |
| «Centrar en mí» del mapa (ícono de raros) | ya centrado, nada; y con el ícono de los raros | ícono de tu personaje (`ic-personaje`); ya centrado dice «Aquí estás: el mapa ya está centrado en ti» (`V.YaCentrado`). El mensaje del mapa entra con un fundido cada vez (el mismo mensaje dos veces también se nota) | `Mundo/Ventana.lua` |
| «+» / «–» del mapa en su tope | clicables y mudos | apagados en el tope con su porqué («Ya está lo más lejos: ves todo el mundo», «…lo más cerca que se ve nítido»): `pintarZoom` al abrir, al clicar y cada 0,5 s | `Mundo/Ventana.lua` |
| «Servicios en el minimapa» (panel de capas) | con «Servicios» apagado, clicable y mudo | toda fila de capa que depende de otra apagada va apagada; su globo sigue diciendo por qué y cómo prenderla | `Mundo/PanelCapas.lua` |

### P8 (lo mío) — los cebos en dos tablas
`Rutas/OficiosDatos.lua` repetía los cebos de `Pesca/Datos.lua` con todos a 10 minutos: el Atrayente de peces
acuadinámico dura 5 y la guía de Pesca pedía la mitad de los que hacían falta. Ahora `D.Cebos()` lee la tabla de Pesca
si Pesca la presta (`AlfaPesca.Cebos()`, ver «Para el coordinador») y si no, `D.CEBOS_RESPALDO` (la misma, con bono,
desde qué Pesca y minutos). `D.MinutosCebo(item)` y `D.BonoCebo(item)`; `OficiosPesca.lua` usa los minutos de ESE cebo.

### C4 — especializaciones de oficio
- Datos: `AlfaDatos.Especializaciones(oficio)` / `Especializacion(h)` (equipo 1) cuando ya están cargados; si no, el
  respaldo `D.ESPECIALIZACIONES` (ids y cuentas de CMaNGOS: misiones por facción, recetas propias, ranuras). La elección
  son las de menor rango (Herrería: Armero o Forjador de armas a 200; Peletería: escamas de dragón, elemental o tribal a
  225; Ingeniería: gnómico o goblin a 200); el nivel, el de sus misiones (40, 40, 30). La misión de tu lado: por la
  máscara de razas y, si no la trae, por el lado de quien la da (`Of.MisionDeMiLado`).
- `Of.Especialidad(linea)`, `Of.TextoEspecialidad(op)` («22 recetas propias: cabeza, pecho, manos y piernas», con las
  ranuras que salen de sus recetas en el catálogo), `Of.NombresEspecialidad`, `Of.IrEspecialidad(linea, clave)` (la
  flecha a quien da la misión: `Recoger.Desbloquear` arma la cadena; si ya la tomaste, `AlfaRuta.LlevameMision`).
  `AlfaRuta.Especialidad/IrEspecialidad/TextoEspecialidad/NombresEspecialidad` para Comercio.
- **La guía de 1 a 300** (`OficiosCrear.lua` → `Of.PasoEspecialidad`): «Es hora de elegir: Armero o Forjador de armas»
  en su tramo, justo antes del primer paso que sube más allá del rango. Sus metas son una «aprender» por especialización,
  todas opcionales: el paso no frena la guía y queda hecho en cuanto sabes una. Con una ya elegida, no sale.
- **La ventana de oficios** (`Comercio/VentanaOficios.lua`): a 25 puntos del rango, «A los 200 puntos eliges: …»; en el
  rango, «Es hora de elegir: …» con una tarjeta por especialización (lo que abre y «Guíame») y «Una decisión para
  siempre». Con una elegida, «Tu especialización». **La página de Comercio** dice «Es hora de elegir» en la tarjeta del
  oficio.
- Un punto en `/alfa confirmar` (rutas.especialidad).

### C1 — «Lo que tu mascota puede aprender» (cazador)
- Nuevo `src/Alfa_Builds/Domar.lua`: con `AlfaDatos.HabilidadesMascota/HabilidadMascota/BestiasQueEnsenan` (equipo 1),
  por cada habilidad el rango más alto que todavía no sabes y que ya puedes domar (bestias de tu nivel o menos), la más
  cercana (`AD.MasCercano` sin medir caminos), su zona y su nivel, con «Llévame» (`N.Viaje.Destino`).
- Lo que sabes: lo que tu mascota conoce (`C_SpellBook.IsSpellKnown(h, Pet)`, con `IsSpellKnown(h, true)` de respaldo)
  se anota por personaje (`N.DatosPersonaje("builds").domar`) al llamarla o cambiarla, fuera de combate. El juego de
  Forever no trae la ventana de adiestrar bestias en su documentación (ni `GetCraftInfo`): por eso, lo anotado.
- Dónde sale: un bloque en Talentos («Lo que tu mascota puede aprender», hasta 4, carga los datos al abrir la página,
  fuera de combate) y una cuarta mini tarjeta del cazador en Hoy (`Inicio/Clase.lua`, `T.domar`: solo con los datos ya
  cargados y algo que aprender; si no, no sale). Caché de 60 s.
- `AlfaBuilds.DomarSugerencias/DomarIr/DomarTexto/LoQueEnsena(npc)` (lo último, para la ficha de la bestia).
- Un punto en `/alfa confirmar` (builds.domar).

### C5 — metas de reputación en Mis planes
- Tipo nuevo `rep` en `Rutas/Planes.lua` (`faccion`, `rango` 5-8, `nombre`, `desde`): «Bastión Fauces de Madera hasta
  Amistoso»; se cumple con tu reputación del juego (`C_Reputation.GetFactionDataByID`, respaldo `GetFactionInfoByID`);
  su avance «Eres Neutral: te faltan 2,000 para Amistoso» con barra.
- `Pl.PasosRep(faccion, rango)`: las misiones que dan esa reputación y que puedes tomar (las de más primero, de tu nivel
  +5 como mucho, hasta 6, una vez cada una) y una repetible si hace falta; si con ellas no alcanza, «Caza ≈ N <enemigo>»
  al grupo más cercano que la da (`AlfaDatos.RepPorMuerte`, equipo 1; da mientras tu rango esté por debajo de su tope).
- `Pl.ArmarRep(faccion, rango)` arma un plan nuevo con los pasos y la meta; `AlfaPlanes.ArmarRep` lo abre.
- Editor (`VistaPlanes.lua`): «Una reputación» entre los tipos, con la facción (las que conoces), «Hasta» (Amistoso…
  Exaltado) y «Armar sus pasos» (de fábrica, sí; solo al agregarla).
- Hoy: `Inicio/Reputacion.lua` sabe la facción que sigues (`faccion`) y da `Rep.ArmarPlan()` y `Rep.Accion(r)`
  («Armar un plan»). La tarjeta compacta de Hoy vive en `Inicio.lua`: ver «Para el coordinador».

### C9 — «¿Qué oficio elijo?»
- Nuevo `src/Alfa_Comercio/Elegir.lua`: con nivel 5 o más y menos de dos oficios principales, una tarjeta en Hoy («Para
  ti ahora», una entrada de toque fino en `Inicio/ParaTi.lua`) y en Comercio > Oficios. «Ver las opciones» abre la
  ventana con las parejas que se ayudan (Minería + Herrería, Desuello + Peletería, Sastrería + Encantamiento,
  Herboristería + Alquimia, Minería + Ingeniería, Minería + Herboristería), las de tu clase primero:
  - lo que juntas al empezar, con el precio de TU reino si escaneaste (si no, «Escanea la subasta…»: nada inventado);
  - cuántas piezas de sus recetas puedes usar tú (tu armadura principal, capas, escudos y tus armas; con la máscara de
    clases del objeto), contadas con los datos de Alfa al abrir la ventana;
  - «Aprender <oficio>» a cada uno que te falta (el instructor más cercano).
- Su «×» (o «Ahora no») la guarda con `K.Descartar("hoy.elegirOficio")` (la misma en Hoy y en Comercio).

## Antes y después (medido en el banco)
| Qué | Antes (1.5.6) | Después |
|---|---|---|
| Botones mudos («sin efecto») en `tools/botones.json` | 23 | 12 (`prueba_botones` completa, 1232 probados, 0 con error): 11 arreglados aquí, «Reiniciar» por el equipo 6; quedan 5 del banco o a propósito con su razón reescrita (las 3 tarjetas de plantilla, «–» y la vista del mapa), 6 de antes que no son míos y 1 nuevo que no es mío («Mi configuración») |
| «‹ Otra cosa» con «100 de oro» | vuelve al mismo plan de oro | vuelve a las ideas |
| Cebos para una parte de Pesca con el Atrayente | `ceil(min/10)` | `ceil(min/5)` (el doble, lo que de verdad dura) |
| Guía de Herrería 1-300 a 205 de habilidad | 39 pasos, ninguno de especialización | 40: «Es hora de elegir: Armero o Forjador de armas» en el paso 18, antes de «hasta 209» |
| Plan de reputación (Fauces de Madera, Neutral 100 → Amistoso) | no existía | 6 misiones + 1 repetible + caza; 115 ms la primera vez (lee todas las misiones), ~10 ms después |
| «Lo que tu mascota puede aprender» (cazador 30) | no existía | 6 sugerencias en 9 ms |
| Ventana «¿Qué oficio elijo?» | no existía | 86-108 ms al abrirla (cuenta las piezas con el catálogo); la tarjeta de Hoy, de caché (30 s) |

## Pruebas
- **`tools/banco/prueba_157_oficios.lua`** (14 pasos): P5a-g, P8, C4 (guía y ventana), C9, C5 y C1.
  `python -I tools/falla_antes.py prueba_157_oficios.lua`: **sí falla con HEAD** (con P5 y P8: 12 errores; lo nuevo,
  por no existir).
- Escenas viejas corridas en `dist157-oficios` (todas en 0 errores salvo una que no es mía):
  `prueba_137_oficios`, `138_oficios`, `139_oficios`, `140_oficios`, `150_o3c_oficios`, `151_oficios`, `155_pesca`,
  `155_planes`, `150_planes`, `137e_planes`, `143_oro`, `128_comercio`, `129_comercio`, `143_comercio`,
  `148_c_comercio`, `137_momentos`, `139_avisos`, `143_lya`, `151_mapa`, `151_mapa_servicios`, `142_mapa`,
  `143_mapa`, `150_mundo`, `137b_enciclopedia`, `138_enciclopedia`, `150_enciclopedia_abrir`, `150_datos_builds`,
  `150_talentos_propios`, `129_inicio`, `137_nivel`, `147_rutas`, `148_rutas`, `149_rutas`, `156_guias`,
  `143_uxb`, **`prueba_letras`** (28 combinaciones, 0 descentrados) y **`prueba_botones` completa**.
  - `prueba_145_ux` falla en «Lo nuevo para ti de la 1.5.7 no trae los puntos de esta versión (0)»: son las notas de la
    versión (`Novedades.lua`/`LoNuevo.lua`, del coordinador), no de oficios.
- `revisar.py` (730 archivos, sin errores), `trampas.py` (0 nuevas), `claves.py` (0 nuevas).
- Para armar con el árbol a medias de hoy (un `.toc` de otro equipo nombra `Alfa_Bolsas/Siguiente.lua`, que aún no
  existe) quité esa línea SOLO en mi `dist157-oficios` después de armar; `src/` no lo toqué.

## Lo que no se pudo y por qué
- **La ficha de la bestia en la Enciclopedia** (C1): la ficha de un PNJ la arma `Enciclopedia/Fichas.lua`, que no es mío
  y no tiene gancho. Dejé `AlfaBuilds.LoQueEnsena(npc)` listo: ver «Para el coordinador».
- **«Armar un plan» desde la tarjeta de reputación de Hoy**: la tarjeta vive en `Inicio/Inicio.lua` (no es mío). Dejé
  `Rep.Accion/Rep.ArmarPlan`; falta una línea (abajo).
- **Las sub especializaciones de Forjador** (Maestro espadero, de martillos, de hachas a 250): los datos ya las traen
  (`AD.Especializaciones(164)`), pero dependen de ser Forjador y eso no viene en los datos; para la 1.5.8.
- **Saber qué sabe el cazador** (no solo su mascota de ahora): Forever no documenta la ventana de adiestrar bestias; se
  anota lo que conocen las mascotas que llamas. Un rango aprendido con una mascota que ya soltaste puede volver a
  ofrecerse hasta que llames a una que lo sepa. Punto en `/alfa confirmar`.
- **Ingeniería**: el texto dice que no se cambia sin olvidar el oficio (como Herrería y Peletería); en el Clásico así es,
  pero hay que confirmarlo en Forever (punto en `/alfa confirmar`).

## Para el coordinador
1. **`src/Alfa_Inicio/Inicio.lua` ~1919-1923** (la tarjeta compacta de tu reputación en Hoy): agregar el clic que arma
   el plan. Cambiar
   ```lua
   lista[#lista + 1] = { variante = "compacta", icono = "ic-manada", titulo = rep.nombre, texto = Rp.Texto(rep),
   	valor = rep.rangoNombre or "", colorValor = "acento",
   	ayuda = rep.desbloquea and format(L["%s te da %s."], rep.siguiente, rep.desbloquea) or nil }
   ```
   por
   ```lua
   local accionRep = Rp.Accion and Rp.Accion(rep) -- 1.5.7 (oficios, C5)
   lista[#lista + 1] = { variante = "compacta", icono = "ic-manada", titulo = rep.nombre, texto = Rp.Texto(rep),
   	valor = rep.rangoNombre or "", colorValor = "acento",
   	alClic = accionRep and accionRep.alClic or nil,
   	ayuda = (rep.desbloquea and format(L["%s te da %s."], rep.siguiente, rep.desbloquea) or "")
   		.. (accionRep and ("\n" .. L["Clic: armar un plan hasta el rango que sigue."]) or "") }
   ```
   (texto nuevo con su inglés: «Clic: armar un plan hasta el rango que sigue.» = "Click: build a plan up to the next rank.")
2. **`src/Alfa_Enciclopedia/Fichas.lua` ~583** (ficha de un PNJ, tras sus insignias de rol): con un cazador y
   `AlfaBuilds.LoQueEnsena(id)` no vacío, una sección «Al domarla, tu mascota aprende» con una fila por habilidad
   (`nombre` y `rango`).
3. **`src/Alfa_Pesca/Pesca.lua` ~904** (equipo 6): `AlfaPesca.Cebos = function() return M.CEBOS end` para que la guía de
   Pesca de Rutas lea la misma tabla (hoy usa su respaldo, que dice lo mismo).
4. **`tools/botones.json`** (corrí `botones.py --aceptar` con la recorrida completa y escribí la razón de cada uno):
   «Alfa_Bienvenida/Pagina.lua | Mi configuración» salió mudo con el árbol de hoy (no es mío ni lo toqué;
   `Asistente.lua` está en cambios del equipo 7): quedó aceptado como «revisar (coordinador)». Revisarlo antes del
   `--aceptar` final de la integración (que también recoge lo que arreglen o agreguen los demás equipos).
5. `src/Alfa_Inicio/ParaTi.lua`: mi única entrada está al final de `Pt.Tarjetas()` (5 líneas, bloque «1.5.7 (oficios, C9)»).
6. Los textos: inglés en los `Textos.lua` de Núcleo, Mundo, Rutas, Comercio, Inicio y Builds (bloque «1.5.7 (oficios)»),
   y `textos/<loc>/Alfa_1.5.7-oficios.json` (89 por idioma). Corrí `textos.py generar`: los 56 que faltan son de otros
   equipos (Bolsas, Comodidades, las armas de Inicio, Bienvenida).
7. Un accidente que ya arreglé: un script viejo de otra sesión que estaba en el scratchpad común (`textos.py`) se coló
   en un `import` y reescribió `textos/*/Alfa_1.5.6-combate.json` y agregó un bloque a `src/Alfa_Combate/Textos.lua`.
   Lo devolví línea por línea a como estaba (`git diff` de esos 8 archivos: vacío). Para los demás equipos: no metan el
   scratchpad al `sys.path`.

## Para revisar en el juego
1. Herrería en 200 y nivel 40: la guía dice «Es hora de elegir: Armero o Forjador de armas», «Guíame» lleva a quien da la
   misión de tu facción y, al elegir, el paso queda hecho solo (`/alfa confirmar`, rutas.especialidad).
2. Cazador: en Talentos, «Lo que tu mascota puede aprender» no ofrece lo que tu mascota ya sabe y «Llévame» va a la bestia
   (`/alfa confirmar`, builds.domar).
3. Mis planes > Nuevo plan > «Una reputación»: elige Bastión Fauces de Madera hasta Amistoso; salen sus misiones y la caza;
   al llegar a Amistoso, la meta se cumple sola.
4. Un personaje nuevo de nivel 5 sin oficios: «¿Qué oficio elijo?» en Hoy; «Aprender Minería» pone la flecha al instructor.
5. El mapa de Alfa: «–» se apaga al alejarte del todo; «Centrar en mí» dos veces dice «Aquí estás».
6. Un plan de oro («100 de oro») y «‹ Otra cosa»: vuelve a las ideas.

## CHANGELOG
**Español**
- Tu oficio te avisa cuándo elegir especialización: en Herrería 200, Peletería 225 e Ingeniería 200, la guía y la ventana
  de oficios te dicen «Es hora de elegir», qué abre cada una y te llevan a quien da su misión.
- Cazadores: «Lo que tu mascota puede aprender» (en Talentos y en Hoy) te dice qué bestia de tu nivel domar para que tu
  mascota aprenda cada habilidad, y te lleva hasta ella.
- Mis planes tiene metas de reputación: «Bastión Fauces de Madera hasta Amistoso» arma solo sus misiones y a quién cazar.
- ¿Empiezas? «¿Qué oficio elijo?» te enseña las parejas de oficios que se ayudan, con lo que ganarías en tu reino y lo que
  te sirve a tu clase.
- Botones que no respondían ahora responden: «‹ Otra cosa», «Reactivar todos», «Volver a Combate», las tarjetas de la
  Enciclopedia y de tus planes (alternan), «Centrar en mí», el zoom del mapa en su tope y las capas que dependen de otra.
- La guía de Pesca cuenta bien los cebos que duran 5 minutos.

**English**
- Your profession tells you when to pick a specialization: at Blacksmithing 200, Leatherworking 225 and Engineering 200,
  the guide and the professions window say “Time to choose”, what each one unlocks, and take you to whoever gives its quest.
- Hunters: “What your pet can learn” (in Talents and Today) tells you which beast of your level to tame so your pet learns
  each ability, and takes you there.
- My plans now has reputation goals: “Timbermaw Hold to Friendly” builds its quests and what to hunt on its own.
- Just starting? “Which profession should I pick?” shows the profession pairs that help each other, with what you'd earn
  on your realm and what suits your class.
- Buttons that didn't respond now do: “‹ Something else”, “Turn all back on”, “Back to Combat”, the Encyclopedia and plan
  cards (they toggle), “Center on me”, the map zoom at its limit and layers that depend on another one.
- The Fishing guide counts lures that last 5 minutes correctly.

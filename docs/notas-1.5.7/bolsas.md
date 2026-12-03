# 1.5.7 — Equipo 6: bolsas y comodidades

Trabajo de `docs/notas-1.5.7/analisis-contenido.md` (P1, P2, P3, P6, P7, P8, C2, C3). Armado y probado en
`dist157-bolsas`. Prueba nueva: `tools/banco/prueba_157_bolsas.lua` (11 pasos).

## Lo que hice

### P1. Bolsas casi llenas con una sola voz (+ migración 12)
- **Un criterio** (`src/Alfa_Bolsas/Sugerencias.lua`): el análisis separa ahora `est.tirar` (lo gris, o la basura
  marcada común o menos, que el comerciante **no compra**: va primero) y deja `est.vender` igual (chatarra primero,
  luego por valor ÷ casillas). `est.primero` = lo primero de todo. `S.LoPrimero()` / `AlfaBolsas.LoPrimero()` ->
  `g, "tirar" | "vender" | "llevar"`. «No lo compra» y «aún no sé el precio» ya no son lo mismo (`precioConocido`).
- **Un umbral y un aviso**: `bolsas.avisoLibres` (4). El aviso sale al cruzarlo, una vez más al llegar a 0, y si empeora
  como mucho uno cada 10 min; nunca en combate (sale al terminar) ni al entrar. Su acción es la mano para hacer lugar:
  «Vender (N)» con el comerciante abierto; si no, «Hacer lugar» (los dos toques del botón de Comodidades de un jalón
  sobre el MISMO objeto que nombra) y «Llévame al comerciante». El texto (`S.TextoAviso`) es el mismo en el aviso, en la
  franja de la página y en el globo del botón.
- **El botón** (`src/Alfa_Comodidades/EspacioBolsas.lua`, mismo nombre `AlfaBagButton`): usa el umbral y el interruptor
  del aviso de Bolsas y tira lo que nombra el aviso (la pila más chica de ese objeto); sin Bolsas, la regla de antes.
  Nuevo `AlfaComodidades.HacerLugar(id)` y `AlfaComodidades.LoQueMenosVale()`.
- **Hoy** (`src/Alfa_Inicio/Recordatorios.lua`): `R.LoQueMenosVale` nombra lo de Bolsas; sin Bolsas, lo del botón; sin
  los dos, la regla de antes. `R.AvisoBolsas` ya no mira `avisoCasiLleno`.
- **De 5 ajustes a 3**: `bolsas.avisoLleno` («Avisarme cuando se llenen»), `bolsas.avisoLibres` y `qol.bagSpace`
  («Con el botón para hacer lugar», fila hija en Bolsas; en Comodidades > Comerciantes y bolsas sigue su fila).
  Se fueron `bolsas.avisoCasiLleno` y `qol.bagsLow` (en `tools/banco/referencia/fabrica_quitadas.json`, con razón).
- **Migración 12** (`src/Alfa_Bienvenida/Pasos.lua`, `M.Migracion12(db)`): quien cambió `qol.bagsLow` y dejó
  `avisoLibres` de fábrica conserva su umbral (`avisoLibres = bagsLow`, entre 1 y 10); quien apagó `bolsas.ponteEsto`
  queda con `qol.wearOffer = false`; quien apagó `avisoCasiLleno` no cambia; lo guardado de los tres que se van se
  borra. Probada en `prueba_157_bolsas` con cuentas de banco (copias en memoria, ninguna de `tools/banco/cuentas/`) y en
  `prueba_149_cuentas` (entra con las 6 cuentas viejas).

### P2. Una sola XP por hora: `N.Experiencia` (nuevo `src/Alfa_Nucleo/Experiencia.lua`)
- Cuenta lo ganado (con las subidas de nivel y el descanso aparte) y el **tiempo de juego activo** (sin ausente, subasta
  ni vuelo; en mazmorra sí). `Ritmo()` = los últimos 15 min activos cerca de tu nivel (mínimo 2 min medidos); sin
  medida, el promedio activo de la sesión. También `Sesion()`, `Reiniciar()` (emite `ALFA_XP_REINICIO`), `Tic()`,
  `Olvidar()`, `Pausado()`.
- La leen: la barra de información (`Comodidades/Info.lua`, `I.XPHora`), `/alfa xp` (`Comodidades/Experiencia.lua`:
  «N XP/h ahora» y «En la sesión: … de juego»), Hoy (`Inicio/Sesion.lua`, `S.Estado`/`S.Medir`) y Rutas
  (`Rutas/Nivel.lua`, `Nv.XPPorHora`). Hoy guarda su diario igual (lo ganado entre recargas).
- «Empezar la sesión de cero» reinicia la cuenta única para todos y lo dice: «Listo: tu sesión de experiencia empieza
  de cero.» (`Comodidades/Opciones.lua`).

### P3. «Ponte esto» con un solo interruptor
- `Bolsas/Mejora.lua`: `encendido()` = `qol.wearOffer`; el respaldo propio (`mirarBolsas`) solo cuando el **módulo**
  Comodidades no está, y ahora respeta «Esta no», lo de la guía y la basura marcada. Bolsas muestra el mismo interruptor
  (`qol.wearOffer`) en su página y en el buscador. `bolsas.ponteEsto` se fue (migración 12).

### P6. Las pistas de los gestos: `N.Pista` (nuevo `src/Alfa_Nucleo/Pista.lua`)
- `N.Pista(clave, max, ocasion)`, `N.PistaAprendida(clave)`; cuenta en `AlfaNucleoDB.pistas` (toda la cuenta).
- «Alt+clic: una pila» en el globo de lo que vende el comerciante (solo lo que va en pila), las primeras 5 visitas
  (`Comercio/Pila.lua`, `Pi.Pista`).
- «(Mayús al hablar: esta vez no vende)» al final de la línea «Vendí…» de la venta sola, las primeras 3
  (`Comodidades/Mercader.lua`); la ayuda de «Vender lo gris» ya lo dice.
- «Alt+clic derecho: candado» en el globo de un objeto de tus bolsas (sin candado), las primeras 5 veces que abres tus
  bolsas (`Bolsas/Candado.lua`, `Cd.Pista`).
- Al usar el gesto, su pista no sale más. Lya aprende `comercio.pila` y `comodidades.venta`.

### P7. Pesca sin controles dobles (`src/Alfa_Pesca/Pagina.lua`)
- Fuera los 7 duplicados sin ayuda ni madre; sus palabras de búsqueda pasaron a los buenos.

### P8. El minimapa de Alfa se pregunta (`src/Alfa_Bienvenida/Pasos.lua`)
- Fila «El minimapa de Alfa» (`comodidades.minimapa`) en «Tu pantalla y tu compañera» y su tarjeta en «Tus extras».
  La fábrica no cambia.

### C3. «Tu siguiente bolsa» (nuevo `src/Alfa_Bolsas/Siguiente.lua`)
- «Tus bolsas: 16, 6, 6, 8 y 10. La más chica es de 6. Bolsa X (8 casillas): la vende <PNJ>, en <zona>, por 25 de
  plata.» (o la que haces con tu oficio, o la de la subasta con tu precio). Con «Llévame» / «Agregar a mi lista».
- En la página de Bolsas, una tarjeta (si los datos de Alfa no están cargados, un botón «Buscar mi siguiente bolsa» los
  pide: nada pesado solo por abrir la página). En el aviso de bolsas llenas, cuando se llenan **dos veces en la semana**
  (`N.DatosPersonaje("bolsas").llenas`), «Se llenan seguido: una bolsa de N casillas te da M más» y el botón «Tu
  siguiente bolsa» (sin cargar datos desde el aviso).
- Datos: `AD.Bolsas`, `AD.Bolsa`, `AD.Objeto(id).compra`, `AD.Receta`, `AD.MasCercano`, `AD.Nombre` (contrato del
  equipo 1) y `AlfaComercio.Precio`. Sin `AD.Bolsas` no sale nada.

### C2. «Tus armas» (nuevo `src/Alfa_Inicio/Armas.lua`, `AlfaArmas`)
- Tu habilidad con cada arma (C_SkillInfo), en una sección «Tus armas» de tu ficha (`Inicio/Ficha.lua`, dos columnas como
  los oficios).
- El arma de tu mano a menos de la mitad de su tope: «Mazas 45/150: fallas más hasta subirla (pega a enemigos de tu
  nivel).» en «Lo que sigue» de la ficha y en un aviso tranquilo al cambiar a esa arma (uno por arma al día, nunca en
  combate ni con Alfa sencillo).
- La que tu clase puede aprender y aún no sabes, con su maestro de armas más cercano de tu lado, precio y «Llévame»
  (`AD.MaestrosDeArmas`, `AD.QuienEnsenaArma`; máscara de clases del contrato).
- En el globo de un arma que no sabes usar («te falta entrenar esa arma»), una línea más con quién te la enseña
  (`Comodidades/Mejoras.lua`; solo si los datos ya están: un globo nunca carga datos).

## Antes y después (medido)

| Qué | Antes (1.5.6) | Después |
|---|---|---|
| Bolsas con 2 libres: lo que nombra el aviso / lo que tira el botón (`analisis157_contenido_bolsas_criterio`) | Hueso viejo / Colmillo astillado | Colmillo astillado / Colmillo astillado |
| Avisos de bolsas al bajar de 8 a 2 libres | 1 aviso a las 4, otro a las 2 y el botón a las 2 | 1 aviso (y el botón con el mismo umbral) |
| Ajustes que deciden / umbrales | 5 / 3 (4, 2 y 2) | 3 / 1 (4) |
| XP/h tras 20 min cazando + 10 en grifo (`analisis157_contenido_xph`) | barra 11 495 · /alfa xp 6 000 · Hoy 17 008 | barra 18 000 · /alfa xp 18 000 · Hoy 18 000 · Rutas 18 000 |
| 3 min después de «Empezar la sesión de cero» | 12 029 · 17 419 · 17 008, sin mensaje | 17 419 · 17 419 · 17 419, «Listo: tu sesión…» |
| «Ponte esto» con «Ofrecerme piezas mejores» apagado (`analisis157_contenido_ponte`) | sale 1 vez | 0 |
| Controles dobles en Pesca | 7 | 0 |

## Pruebas

- **Falla primero:** `python -I tools/falla_antes.py prueba_157_bolsas.lua` → «sí falla con HEAD» (P1, P1 ajustes,
  migración 12, P2, P3, P6… cortado a 6 líneas); con lo de ahora, 11 pasos y 0 errores.
- Escenas viejas corridas en `dist157-bolsas` (114 de bolsas, comodidades, pesca, Hoy, sesión, comercio, rutas, ficha,
  avisos): todas bien salvo las de otros equipos de abajo. Cambié 5 pruebas viejas que probaban justo lo que se quitó o
  cambió a propósito:
  - `prueba_128_comercio`: el aviso único («Tus bolsas se están llenando», «Hacer lugar», «Vender (N)» al cruzar con el
    comerciante; el ajuste que lo apaga es `avisoLleno`).
  - `prueba_129_comercio`: `qol.wearOffer` en lugar de `bolsas.ponteEsto`; «sin el vigía» es sin el módulo (antes
    era apagar el ajuste: justo el error P3).
  - `prueba_150_o3b_comodidades`: sin `qol.bagsLow` en la lista de fábrica.
  - `prueba_137_comodidades`: la XP/h de la barra se gana por el evento del juego (antes escribía `I.Sesion.ganada`).
  - `prueba_148_sesion`: el tiempo pasa también para el reloj del juego (`NOW`) y «ausente» es `UnitIsAFK` de verdad.
- `prueba_letras` (0 descentrados), `prueba_botones` con `BANCO_PAGINAS=bolsas,comodidades,pesca,inicio` (0 errores;
  «Empezar la sesión de cero» ya responde), `revisar.py`, `claves.py`, `trampas.py`, `globales.py`, `sin_polestar.py` (0),
  `legal.py`, `fabrica.py` (0 cambiadas o perdidas; la ruta nueva `mazmorras.brujulaVuelta` no es mía).
- `prueba.py` completo con `ALFA_DIST=dist157-bolsas`: lo mío quedó en verde (`prueba_ajustes` en sus 3 fases,
  `prueba_149_cuentas` con las 6 cuentas viejas, IDIOMAS, CLAVES, GLOBALES, FÁBRICA). Esa corrida destapó un error mío,
  ya arreglado: `Experiencia.lua` leía el nivel con `N.LeerNumero(v) or tonumber(v)` y con un secreto `tonumber`
  devuelve el secreto (tumbaba `prueba_140_dia`, `prueba_140_depuracion` y el escenario 5 de `serie150.py`). Ahora solo
  `N.LeerNumero`; `prueba_157_bolsas` tiene un paso con el nivel y la XP en secreto. Vueltos a correr: `prueba_140_dia`,
  `prueba_140_depuracion`, `serie150.py --solo 5` y 14 pruebas viejas de bolsas, comodidades, Hoy, ficha y cuentas: bien.
  `fabrica.py`: 905 rutas, 0 cambiadas o perdidas (las 3 de Bolsas que se fueron están en `fabrica_quitadas.json`).
- Con los datos reales de Alfa (escena suelta, sin guardar): «Tu siguiente bolsa» propone las bolsas 4496 (6), 4498 (8),
  4497 (10) y 4499 (12) de comerciante, con su precio; «Tus armas» saca las armas de guerrero de `AD.MaestrosDeArmas`.
  El comerciante más cercano se busca solo para las 3 primeras (antes, para cada bolsa: 82 ms en el banco).

## Lo que no se pudo
- **C2/C3**: se escribieron con el contrato de `datos.md` y datos de banco; al final del trabajo el equipo 1 ya había
  puesto `AD.MaestrosDeArmas`, `AD.QuienEnsenaArma`, `AD.Bolsas` y `AD.Bolsa`, y una escena suelta con los datos reales
  salió bien. Sin esas funciones (un paquete viejo), «Tus armas» enseña solo tu habilidad y la tarjeta no sale. Los
  nombres de PNJ y zonas los da el juego: en el banco salen «un comerciante» / «un maestro de armas».
- La línea de Hoy para el arma baja (análisis C2) va como aviso tranquilo al cambiar de arma y en tu ficha: `Inicio.lua`
  no es mío (solo 115-118).
- El oro de la sesión con sus 4 cuentas (P2, «si sobra tiempo»): no entró.

## Para el coordinador
- `tools/botones.json` (equipo 8): «Alfa_Nucleo/Kit/Piezas.lua | Reiniciar» ya responde (el equipo 8 ya la quitó).
  En mi barrido salió **nuevo** «Alfa_Rutas/Rastreador.lua | Ver el siguiente» (inicio > Ver pasos): no es de mis
  archivos.
- Pruebas que fallan en mi carpeta y no son mías (archivos de otros equipos que se están cambiando):
  `prueba_128_lya` (Fin de mazmorra), `prueba_137_mundo` (récord de la vuelta), `prueba_148_d_mazmorras` (la vuelta y el
  mapa vacío), `prueba_145_ux`, `prueba_156_ruido` y `notas_version.py` (faltan las notas de la 1.5.7 en
  `Novedades.lua` / `LoNuevo.lua`), `prueba_150_carga_entrada` (entrar 1083 ms contra un tope de 734: la escena dice
  «SENDEROS … 646 ms buscando» al entrar, del equipo 4), `prueba_156_datos` (la Enciclopedia, 65 cuadros) y, con 8 a la
  vez, `prueba_149_viaje` (sola pasa). La ruta de fábrica nueva `mazmorras.brujulaVuelta` no es mía.
- Al equipo 1 (y a quien corrió `fabrica.py` con el árbol junto): los «tres ajustes de Bolsas sin valor de fábrica» son
  `bolsas.avisoCasiLleno`, `bolsas.ponteEsto` y `qol.bagsLow`, que se fueron a propósito; ya están en
  `tools/banco/referencia/fabrica_quitadas.json` con su razón y `fabrica.py` da 0 cambiadas o perdidas.
- Novedades / Lya «Lo nuevo»: puntos sugeridos: «Un solo aviso de bolsas llenas que nombra lo mismo que el botón para
  hacer lugar», «Tu siguiente bolsa», «Una sola XP por hora», «Tus armas en tu ficha», «Pistas de Alt+clic, Mayús y el
  candado».
- Migración 12 es de este equipo (Pasos.lua); `fabrica.py --aceptar` no hace falta por lo mío (las 3 que se fueron están
  en `fabrica_quitadas.json`).
- `docs/MAPA.md` (`tools/mapa.py`): nuevos `Nucleo/Experiencia.lua`, `Nucleo/Pista.lua`, `Bolsas/Siguiente.lua`,
  `Inicio/Armas.lua`.

## Para revisar en el juego
1. Con las bolsas a 4 libres: un solo aviso que nombra lo mismo que el botón; «Hacer lugar» lo deja en tu cursor y el
   cuadro del juego pide confirmar al soltarlo fuera.
2. `/alfa xp`, la barra de información y Hoy: el mismo número; vuela en grifo 5 minutos y el número no baja. «Empezar
   la sesión de cero» lo dice en el chat.
3. Apaga «Ofrecerme piezas mejores» (Ajustes > Misiones o Bolsas): ya no sale «Ponte esto».
4. Pasa el ratón por lo que vende un comerciante (agua, flechas): «Alt+clic: una pila»; habla con un comerciante sin
   Mayús y mira la línea «Vendí…».
5. Tu ficha (`/alfa ficha`): «Tus armas» con tus habilidades; ponte un arma que casi no usas y mira el aviso.
6. En Bolsas, «Tu siguiente bolsa» (o «Buscar mi siguiente bolsa»): que diga tus bolsas como son y un comerciante de
   tu lado.

## CHANGELOG

**Español**
- Las bolsas casi llenas hablan con una sola voz: un aviso que nombra lo primero que puedes soltar (primero lo que el
  comerciante no compra) y el botón para hacer lugar tira eso mismo. Un solo umbral y 3 ajustes en vez de 5; lo que ya
  habías cambiado se respeta.
- Nuevo: «Tu siguiente bolsa». Alfa mira tus bolsas y te dice cuál te da más lugar por menos y dónde conseguirla. Si se
  te llenan seguido, el aviso te lo recuerda.
- Una sola experiencia por hora en todo Alfa: la barra, /alfa xp, Hoy y Rutas dicen lo mismo, y volar no te baja el
  ritmo. «Empezar la sesión de cero» ahora sí se nota.
- «Ponte esto» tiene un solo interruptor: apagarlo lo apaga. Y una pieza a la que dijiste «Esta no» no vuelve.
- Nuevo: «Tus armas» en tu ficha. Tu habilidad con cada arma, un aviso si la de tu mano va baja y quién te enseña la que
  te falta, con «Llévame».
- Pistas de los gestos, pocas veces y sin estorbar: Alt+clic compra una pila, Mayús al hablar con el comerciante no
  vende, Alt+clic derecho pone el candado.
- El minimapa de Alfa ahora se pregunta en la configuración. Pesca ya no repite sus controles en el buscador.

**English**
- Nearly full bags now speak with one voice: one notice names the first thing you can let go of (starting with what
  vendors won't buy), and the make-room button destroys that same item. One threshold and 3 settings instead of 5; what
  you had already changed is kept.
- New: "Your next bag". Alfa looks at your bags and tells you which one gives you more room for less and where to get
  it. If they keep filling up, the notice reminds you.
- One experience-per-hour across Alfa: the info bar, /alfa xp, Today and Routes say the same, and flying no longer drags
  your pace down. "Start the session from zero" now shows it did something.
- "Wear this" has a single switch: turning it off turns it off. And a piece you said "Not this one" to doesn't come back.
- New: "Your weapons" on your character sheet. Your skill with each weapon, a heads-up if the one in your hand is low,
  and who teaches the one you're missing, with "Take me there".
- Gesture hints, just a few times and out of the way: Alt+click buys a full stack, Shift while talking to a vendor
  skips selling, Alt+right-click locks an item.
- Alfa's minimap is now asked about during setup. Fishing no longer repeats its controls in the settings search.

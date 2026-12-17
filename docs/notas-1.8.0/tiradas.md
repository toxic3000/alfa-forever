# 1.8.0 · Frente 1: las tiradas del botín (puntos 1, 2 y 3)

Lo pedido: «quién le dio a los dados, quién le dio a la moneda, quién lo pasó [...] y que se vea el número».
Decidido contigo: tarjeta pegada a la ventana de tirada mientras se tira + lista en Mazmorras > Tiradas.

## Lo que se encontró antes de empezar (Mapa ≠ Territorio)

- **En Forever, Alfa nunca leyó una línea de tirada.** El cliente de Forever en español (GlobalStrings leído
  del juego instalado con `tools/casc.py`) pone delante de casi todos los `LOOT_ROLL_*` el prefijo
  `|HlootHistory:%d|h[Botín]|h: `. Ese `%d` de más corría los huecos de `BotinGrupo.lua`: el número salía como
  nombre y el enlace como número, así que ni «X ha seleccionado...», ni «Tiro por necesidad - 87...», ni
  «X ha ganado» se leían. Solo «X recibe botín» (`LOOT_ITEM`, sin prefijo). Por eso la lista vieja solo
  tenía al que se llevó el objeto, sin número.
- Excepciones sin prefijo: `LOOT_ROLL_DISENCHANT`, `LOOT_ROLL_ROLLED_DE`, `LOOT_ROLL_PASSED_AUTO(_FEMALE)` y
  `LOOT_ROLL_ROLLED_NEED_ROLE_BONUS`. `LOOT_ROLL_WON_NO_SPAM_*` usa huecos con posición (`%2$s ... %4$s (Codicia - %3$d)`).
  El lector arma cada patrón con `D.PatronOrden` y, si el texto tiene un hueco más que los campos, el primero es
  el número del historial (`hist`), que solo se usa para no mezclar dos tiradas del mismo objeto.
- La ventana del juego (`GroupLootFrame1..4`, 277×67) vive en `GroupLootContainer` (un lugar de 100 de alto por
  ventana) y **se cierra en cuanto TÚ eliges**, aunque la tirada siga para los demás. `AlfaLootNeeds` cuelga
  debajo del contenedor.
- `C_LootHistory.*` pide `SecretArguments = "AllowedWhenUntainted"`: Alfa nunca le pasa un secreto (todo número
  pasa antes por `N.LeerNumero`).

## Punto 1. Una sola cuenta por objeto, con todos

**Qué cambió**
- `src/Alfa_Mazmorras/Tiradas.lua` (nuevo, `M.Tiradas`): una entrada por objeto (enlace + momento) con cada
  jugador: elección (`n` necesidad, `s` necesidad secundaria, `t` transfiguración, `c` codicia, `d` desencantar,
  `p` pasó; sin elección = aún nada), número, clase, ganador, empate (`emp`) y «todos pasaron» (`tp`).
  Tres fuentes que se juntan en la misma entrada: el historial (`C_LootHistory`, va primero), la ventana de
  tirada (`START_LOOT_ROLL`: objeto y quiénes están en el grupo) y el chat de botín (respaldo).
  Buscar la entrada: por (encuentro, lootListKey), por rollID o por enlace dentro de 300 s.
- Sin duplicados: `/reload` a media tirada vuelve a la misma entrada (`Ti.Repasar` al entrar: tiradas activas
  del juego y el historial); dos fuentes del mismo objeto, una entrada.
- Solo en grupo o banda; fuera de grupo nada. Los nombres de otros solo en lo guardado del personaje
  (`AlfaNucleoCharDB` → `mazmorras.tiradas`); nada sale al chat ni a la red (la prueba lo revisa).
- `src/Alfa_Mazmorras/BotinGrupo.lua`: ahora solo el lector del chat (`Hb.Leer`) con los textos de Forever, y la
  API vieja (`Hb.Lista`, `Hb.Linea`, `Hb.Borrar`) sobre las tiradas. `LOOT_ROLL_ALL_PASSED` va antes que
  `LOOT_ROLL_PASSED` (en inglés «Everyone passed on: %s» también encaja en «%s passed on: %s»).
- Sonda en `/alfa confirmar`: `mazmorras.tiradas` («Quién tiró qué en el botín»), dice de qué fuente aprendió
  (`Ti.Fuentes`). **No es `solo`: cuenta para el tope de cinco**; si sobra, ponerle `solo = true`.

**Medido** (escena `prueba_180_tiradas`)
- Jugadores con su elección y número por objeto: **antes 1** (solo quien se lo llevó, sin número) → **ahora 5 de 5**
  en grupo y 40 de 40 en banda.

## Punto 2. La tarjeta junto a la ventana de tirada

**Qué cambió**
- `src/Alfa_Mazmorras/TarjetaTirada.lua` (nuevo): tarjeta de 216 de ancho a la derecha de cada ventana
  `GroupLootFrame<i>` (a la izquierda si no cabe), dentro de su franja de 100: nunca encima de los botones ni de
  `AlfaLootNeeds`. Filas compactas: ícono del juego (dado, moneda, ✕, desencantar; dado o moneda en gris para
  necesidad secundaria y transfiguración: el cliente no trae ícono de transfiguración), número y nombre con el
  color de su clase; quien gana arriba con palomita; abajo «Todavía no elige: ...», «Pasaron: ...», «Empate: el
  juego volvió a tirar», «Todos pasaron», «y N más» (se acortan solos hasta caber).
- Cuando eliges, el juego quita su ventana: la tarjeta se queda donde estaba hasta que la tirada termina.
  Al terminar se queda 20 s y se va (con «Menos movimiento», sin desvanecerse). Sin ratón (`K.SinRaton`),
  nada seguro, hecha con el Kit. Un reloj de 1 s solo mientras hay tarjetas (`mazmorras.tarjetaTiradas`).
- Ajuste nuevo en la página Mazmorras: «Ver las tiradas mientras se tira» (`mazmorras.tarjetaTiradas`, prendido
  de fábrica).

**Medido**
- Saber quién ganó y con qué: **antes** buscarlo en el chat (y en Forever no salía) → **ahora** a la vista, **0 clics**.
- 4 objetos a la vez: 4 tarjetas, ninguna se cruza con una ventana del juego, otra tarjeta ni `AlfaLootNeeds`;
  ningún texto se sale (la escena lo revisa texto por texto).
- Fotos del banco (íconos del juego salen como rombos en el banco):
  `C:\Users\FER15\AppData\Local\Temp\claude\s\512729886786\scratchpad\fotos\shot-180-tirada-en-curso.png` y
  `shot-180-tirada-terminada.png` en la misma carpeta.

## Punto 3. «Tiradas» en Mazmorras

**Qué cambió**
- `src/Alfa_Mazmorras/VistaTiradas.lua` (nuevo): la lista (las más nuevas primero, «Ver más» de 20 en 20,
  «Borrar» con confirmación) y el detalle de un objeto («Quién tiró»: cada jugador con su elección, número y
  si ganó; «Lo supe por: ...»). `/alfa tiradas` abre la lista.
- `src/Alfa_Mazmorras/Vista.lua`: «Botín de tu grupo» de Tu progreso ahora es «Tiradas» (las 6 últimas, «Ver todas»).
- `src/Alfa_Mazmorras/Ajustes.lua`: el ajuste de siempre (`mazmorras.historial`) ahora dice «Anotar las tiradas de mi grupo».
- Lo guardado: tope de 100 tiradas. Lo de la 1.3.7-1.7.9 (`historial`, solo el ganador) se pasa a la forma nueva
  la primera vez que se usa, por personaje, y se borra lo viejo. No usé `N.Migracion` (es por cuenta y los
  datos son por personaje); la próxima migración libre sigue siendo la 16.

**Medido**
- Jugadores guardados por objeto: **1 → todos**.
- Pasos desde fuera de Alfa: **3** (abrir Alfa, Mazmorras, Tu progreso) → **1** (`/alfa tiradas`).
- Lo guardado: un grupo de 5 ocupa ~55 letras por tirada; el peor caso (100 tiradas de banda de 40) son
  **58 600 letras (~57 KB)**, 586 por tirada. Con el tope no crece más.

## Cómo se probó

- `tools/banco/prueba_180_tiradas.lua` (dos vueltas, `BANCO_RECARGA=2`): lo viejo pasa a lo nuevo; grupo de 5 con
  necesidad, codicia y pasar por las tres fuentes en una sola entrada; tu clase en tu fila; la tarjeta (quien gana
  arriba con su número y palomita, «todavía no elige», se va a los 20 s); banda con 4 objetos a la vez sin
  encimarse; empate; todos pasaron; «ganó ... (Codicia - 41)»; «Menos movimiento»; mazmorra con el chat y nombres
  en secreto (nada truena ni se guarda un secreto); `/alfa tiradas` y su detalle; el tope de 100; los textos en
  inglés; nada al chat ni a la red; ratón libre; `/reload` a media tirada (la misma entrada, termina bien).
  **13 + 2 pasos, 0 errores. Con HEAD falla** (`falla_antes.py`: desde el primer paso, 26 líneas de falla).
- Escenas viejas que tocan esto, todas en 0 errores: `prueba_137_revision` (paso 12 puesto al día: el lector
  dice `gana` + `yo` en vez de `gane`/`gano`), `prueba_137_mundo`, `prueba_150_o3b_grupo`,
  `prueba_157_mazmorras`, `prueba_177_equipo_medir`, `prueba_177_como_tu`, `prueba_179_jefes_*` (3),
  `prueba_178_rafaga_botin`, `prueba_178_dia_mazmorra`, `prueba_148_d_mazmorras`, `prueba_letras`,
  `prueba_botones` con `BANCO_PAGINAS=mazmorras` (72 botones, 0 con error; los 2 «sin efecto» son el + / – del mapa, de antes).
- `revisar.py` y `humo.py` sin errores; `trampas.py` y `--secretos` en 0; `latidos.py`, `globales.py`,
  `ajustes_vivos.py`, `mensajes.py`, `avisos.py`, `legal.py` y `sin_polestar.py` bien.
- **Banco:** `GRUPO_DESCONOCIDOS` (`tools/banco/comun.lua`) devolvía `UnitClass("player")` con un solo valor
  (`return UC and UC(u)` corta en el primero); ahora da los tres, como el juego. Solo la usaban `prueba_177_como_tu`
  (sigue en 0) y esta.

## Lo que hay que regenerar al juntar

- `textos.py generar` (48 textos nuevos; las traducciones en `textos/<loc>/Alfa_1.8.0-tiradas.json`).
- `fabrica.py --aceptar` (valor de fábrica nuevo `mazmorras.tarjetaTiradas = true`).
- `indice_ajustes.py` (ajuste nuevo y nombre nuevo de `mazmorras.historial`).
- `mapa.py` (tres archivos nuevos en `Alfa_Mazmorras`).
- Al cerrar: `regresion.py --aceptar` (Tu progreso cambió de nombre la sección) y `llegadas.py`.

## Qué mirar en el juego

1. En grupo, cuando algo se tire: la tarjeta a la derecha de la ventana de tirada, sin tapar sus botones; al
   elegir tú, la ventana se va y la tarjeta se queda; salen los números; quien gana arriba con palomita; se va
   sola 20 s después.
2. `/alfa confirmar` → «Quién tiró qué en el botín»: tras una tirada dice de dónde lo supo. Si dice solo «el
   chat de botín», Forever no trae `C_LootHistory` y todo sale del chat; si no sale nada, el chat no trae las
   líneas de tirada como las lee el cliente (avisar con una captura del chat).
3. En banda con varios objetos: las tarjetas no se enciman ni tapan «Para ti» (`AlfaLootNeeds`).
4. Mazmorras > Tu progreso > Tiradas, `/alfa tiradas` y el clic en una para ver a todos.
5. Lo de antes (solo con el ganador) sigue ahí, ya como tiradas.

## Lo que no se pudo

- Nada de esto corrió en el juego real: dónde pone Forever sus ventanas, si existe `C_LootHistory` y si el chat
  sale en secreto dentro de las mazmorras se sabrá con la sonda. Si un nombre llega en secreto, esa persona no
  se nombra (se cuenta).
- Transfiguración no tiene ícono propio en el cliente: va la moneda en gris.

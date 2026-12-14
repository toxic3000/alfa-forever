# 1.7.7 · Área 8: lo prometido y lo apuntado que toca esta versión

13/12/2026. Solo lectura: no se tocó nada del repositorio ni del juego. Lo guardado por el juego se leyó con
`tools/leer_juego.py --detalle` y, para los ajustes, abriendo (sin escribir) el `Alfa.lua` de la cuenta, el
`AddOns.txt` y el `Alfa_Nucleo.lua` del personaje. Aquí no se copian nombres.

## 0. En corto

Lo que Toxic pide hoy **no estaba prometido ni apuntado en ningún plan**:
- pestañas de chat a tu manera;
- cuadritos del grupo que se distingan;
- el ícono ligado al recuadro;
- 20 mejoras de seguimiento, comunicación y lo social.

Aun así, cada pedido choca con algo que ya se decidió o se apoya en algo pendiente:

1. **El ícono que se queda es el diseño de la 1.7.0, no un error.**
   - Lo dice la ayuda del ajuste: «Apagado (o con el recuadro cerrado), sueltos en la pantalla» (`src/Alfa_Comodidades/Opciones.lua:64`).
   - Lo hace el código: `src/Alfa_Rutas/Rastreador.lua:1981-1988` y su `OnHide` en `:2511-2514`.
   - Su juego guarda `ui.shown = false`: hoy tiene el recuadro cerrado.
2. **Los cuadritos del grupo son los marcos de Alfa (Curación), no los del juego.**
   - `Alfa_Curacion` está prendido en su `AddOns.txt`.
   - `curacion.activo` no está guardado, así que vale lo de fábrica, `true` (`src/Alfa_Curacion/Marcos.lua:45`), y Alfa esconde los marcos del juego (`ocultarBlizzard`).
   - No guardó ningún color: valen los de fábrica, clase a media intensidad (`src/Alfa_Curacion/Color.lua:22-35`). Viene de su pedido del 24/11 («por default por clases»).
   - Con 20 personas, los de la misma clase salen del mismo color. Y apagados, las clases se acercan entre sí.
3. **Pestañas: no existe una sola línea que cree pestañas.** `Chat.lua` solo pinta las que abre el juego.
4. **Hay una promesa vencida.** Se quedó en quitar la sonda del buscador de grupos del juego si el juego decía que no (`docs/notas-1.7.0/grupos.md:47`). Dijo que no el 12/12, con 15 misiones, y la sonda sigue ahí (177 líneas).
5. **Lo de grupo de la 1.7.0 nunca se vio en el juego** (G1, G2, G4, G5, G6 y C12) y no tiene un punto en `/alfa confirmar`.
6. **El punto 22 de la 1.7.2 espera su sí desde el 12/12.** Dice: «En grupo, Tu ruta pone primero lo que les sirve a los dos». Es justo el tema de esta versión.

**Lo social de Alfa es grande y casi no se usa.**
- `Alfa_Manada` tiene 51 archivos y 20 954 líneas.
- En 3 días, de Mi manada solo usó «Seguir» (2 veces) y dejó 12 botones sin tocar.
- Nunca abrió Curación.
- Interpretación: lo que falta está en lo que ve cada minuto (chat, marcos, recuadro), no en más funciones de Mi manada.

## 1. Cómo lo busqué

- **Planes:** `docs/PLAN.md` (dice en la línea 7 que ya no tiene pendientes abiertos) y `docs/PLAN-1.7.0.md` a `PLAN-1.7.3.md`.
- **Notas:** `docs/notas-1.5.6`, `notas-1.5.9`, `notas-1.6.*` y de `notas-1.7.0` a `notas-1.7.6`. También `docs/REGLAS-BLIZZARD.md`.
- **Conversaciones:** `conversaciones/*.md`, que solo cubren del 16 al 18/11.
- **Mensajes de Toxic:** los 456 que escribió, sacados de las transcripciones de las sesiones con un script de solo lectura (`extraer_usuario.py`, en esta misma carpeta).
- **Código:** cada pendiente se buscó en `src/` y `motor/`, para saber si sigue abierto.
- **Juego:** `tools/leer_juego.py --detalle` (guardado el 13/12 a las 04:23; la 1.7.6 aún no se ha jugado), más sus ajustes guardados.
- **API del juego:** `referencia/wow-ui-source` (1.60.1.70938, rama forever), leída con `git show` y `git grep`.

## 2. Pendientes que tocan la 1.7.7

En «Estado» va lo comprobado en el código de hoy (main, `4ae0cb64`).

### A. Seguir misiones (recuadro y botones)

| # | Qué es | Dónde está apuntado | Origen | Estado | En la 1.7.7 |
|---|---|---|---|---|---|
| A1 | Los botones (objeto, «empieza una misión», apuntar, piedra, raro) dentro del recuadro; con el recuadro cerrado, sueltos | `docs/notas-1.7.0/ruta-y-recuadro.md:16` y `:136` («Lo que decidí por ti» #2) | Pedido de Toxic del 10/12: «Integrar los iconos en el mismo recuadro, que no esté flotando todo». El cierre lo decidí yo, sin preguntarle | **Hecho dentro.** Al cerrar el recuadro quedan sueltos a propósito: `Rastreador.lua:1981-1988` (`desacoplar`), `:2511-2514` (`OnHide`), `Botones.lua:392-403` (`Bt.Acoplar(nil)` = sueltos) y la ayuda en `Opciones.lua:64` | **C1** (pedido de hoy) |
| A2 | Punto 22: en grupo, «Tu ruta» pone primero lo que les sirve a los dos | `docs/PLAN-1.7.2.md:53` y `:129` («Lo de 22 y 41 no se toca sin el sí de Toxic»); `docs/PLAN-1.7.3.md:57` («sigue esperando su sí») | Del análisis (H5, `PLAN-1.7.2.md:19`) | **No hecho.** `Optimo.lua`, `Ajustar.lua` y `Hacer.lua` no miran al compañero (en ellos «grupo» solo quiere decir grupos de paradas; `Hacer.lua:129` saca las misiones de grupo). Lo que sí hay: la sugerencia «Armar la ruta juntos» con 2 o más misiones en común, solo con compañeros que usan Alfa (`RutaGrupo.lua:404-480`, 1.3.9). `Grupo.lua:193` y `MapaGrupo.lua:94` ya saben qué misiones llevan los compañeros sin Alfa (`C_QuestLog.IsUnitOnQuest`) | **C4**, con su sí |
| A3 | «Saltar las misiones grises» ya casi no hace nada en las guías de nivel | `docs/notas-1.5.9/hecho2-seguimiento.md` (Pendiente) | Del análisis | Sin revisar a fondo; no es de este tema | Fuera |

### B. Chat y comunicación

| # | Qué es | Dónde | Origen | Estado | En la 1.7.7 |
|---|---|---|---|---|---|
| B1 | Pestañas de chat a tu manera y una «Grupo» sola | En ningún plan | Pedido de hoy | **No existe.** Ninguna llamada a `FCF_OpenNewWindow`, `AddMessageGroup` ni `FCF_SetWindowName` en `src/` o `motor/`. `Chat.lua` (320 líneas) solo pinta las ventanas que abre el juego: se cuelga de `FCF_OpenNewWindow`, `FCF_OpenTemporaryWindow` y `FCF_DockUpdate` en `:275` | **C6** |
| B2 | Cuántas líneas escribe Alfa en tu chat | `docs/notas-1.7.2/tanda-4-herramientas.md:83-94`: «si los renglones del chat cuentan como mensajes, son 8 y la meta no se cumple» | Del análisis (punto 50) | **A medias.** La 1.7.3 bajó el tope a 2 en los primeros 10 minutos (`docs/notas-1.7.3/hecho.md:42-45`). Alfa escribe en el chat por `N.Imprimir` (`motor/Alfa/Base/Varios.lua:24`) y además directo a `DEFAULT_CHAT_FRAME` en `Perfiles.lua`, `Manada.lua`, `Nucleo/Comandos.lua`, `Medidas.lua`, `Seguro.lua`, `Base/Comandos.lua` y `PartyChat.lua:204` | **C7** |
| B3 | Regla 3: nada se escribe solo en el chat de otros | `docs/REGLAS-BLIZZARD.md:9` y `:26` | Regla del proyecto (19/11) | **Viva.** Su juego guarda `party.chat = true`, `chatEcho = true` y `chatOnlyNeeded = true`: él prendió que sus líneas de misiones vayan al chat del grupo (`motor/Alfa/Quests/PartyChat.lua:13-21`) | Las pestañas solo acomodan TU chat y no mandan nada |
| B4 | Por dónde llega «%s no pudo compartir la misión… Primero debes completar todas las misiones requeridas» | `docs/notas-1.7.1/jugada-1.md:36-38`: «Sin verificar: por dónde lo manda» | Del análisis | Alfa lo oye por los dos caminos (chat del sistema y línea de errores). No se sabe cuál usa el juego | Una sonda `solo = true` en **C3** |

### C. Grupo y marcos

| # | Qué es | Dónde | Origen | Estado | En la 1.7.7 |
|---|---|---|---|---|---|
| C-1 | Color de los marcos de grupo | `src/Alfa_Curacion/Color.lua:3-10` | Pedido de Toxic (24/11): «ese color rojo se ve horrible… por default por clases y la opción de personalizarlo» | **Hecho en la 1.3.8:** clase, un solo color o según la vida; intensidad apagada, normal o viva. **Límite:** dos personas de la misma clase siempre tienen el mismo color, y en «normal» el color es `color × 0,5 + 0,04` con 62 % de opacidad (`Color.lua:31-35`) | **C5** |
| C-2 | G1–G6 y C12 de la 1.7.0, sin ver en el juego | `docs/notas-1.7.0/grupos.md:3-5` («Nada se ha visto todavía en el juego»), `:96-110` (pasos con otra persona) y `:103` («Es lo que más me importa: el banco no tiene los botones seguros de verdad») | Frente G de la 1.7.0 | **Sin ningún punto en `/alfa confirmar`.** Los 13 ids registrados con `N.PorProbar` son de comercio, enciclopedia, mazmorras, ligera, rutas, ruido y dos de manada (lobos y gruposJuego); ninguno de G1–G6 ni C12 | **C3** |
| C-3 | G7: quitar la sonda del buscador de grupos del juego si el juego decía que no | `docs/notas-1.7.0/grupos.md:47`: «Si T4 dice que no, se quita»; `docs/PLAN-1.7.2.md:122` | Promesa del análisis | **No cumplida.** `src/Alfa_Manada/GruposJuego.lua` (177 líneas) sigue ahí. El juego dijo que no: «El juego no deja armar grupo para ninguna de 15 misiones tuyas» (12/12) | **C2** |
| C-4 | Duda 2 de la 1.7.0: qué es lo más difícil en grupo; yardas o «misma zona»; si el número del rastreador reemplaza «X también hace Y» | `docs/PLAN-1.7.0.md:401-403`; solo se contestaron la 4 y la 5 (`:396-397`) | Pregunta a Toxic | **Sin contestar** | Pregunta (dudas) |

### D. Hermandad y Mi manada

| # | Qué es | Dónde | Origen | Estado | En la 1.7.7 |
|---|---|---|---|---|---|
| D1 | «Cuántos de tu hermandad usan Alfa» (T3, `manada.lobos`) | `docs/notas-1.7.1/confirmar.md` (P2), `src/Alfa_Manada/Censo.lua:577` | Duda de la 1.7.0 | **Sin ver** (leer_juego §5) | En **C3**, como `solo = true` (se mide solo) |
| D2 | Ficha del clan: la lista de oficiales está vacía, así que «Quiero unirme» siempre lleva al Discord | `docs/notas-1.5.6/combate.md:136-138` | Del análisis; espera su permiso | **Sin cambio:** `src/Alfa_Manada/Clan.lua:40` (`oficiales = {}`), sin tocarse desde la 1.1.0 | Fuera: necesita nombres de Toxic |
| D3 | Esconder ajustes y botones poco usados (puntos 41 y 47) | `docs/PLAN-1.7.2.md:82,88,129`; `docs/PLAN-1.7.3.md:55` | Del análisis; espera su sí y 7 días de uso | **3 de 7 días** medidos (leer_juego §7) | **No se toca:** nada de Mi manada se quita en esta versión |

### E. Parecen pendientes, pero ya están hechos (no repetir)

| Lo que parece pendiente | Dónde se apuntó | Prueba de que está hecho |
|---|---|---|
| Que `revisar.py` busque caracteres de control en todo el proyecto | `docs/notas-1.7.0/grupos.md:43` | `tools/revisar.py:255-262` y `:308` (`caracteres_raros`) |
| Los puntos del mapa en el orden real de la guía | `docs/notas-1.5.9/hecho2-seguimiento.md` (Pendiente) | `src/Alfa_Mundo/Siguientes.lua:46-47` usa `G.Proximos` |
| «La última vez» decía 0 misiones listas al salir | `docs/notas-1.7.1/confirmar.md` (P3) | `src/Alfa_Nucleo/UltimaVez.lua:87-88` usa lo leído jugando |
| Una sola pregunta para compartir con la hermandad | `docs/notas-1.5.6/combate.md:141-146` | `src/Alfa_Manada/Hermandad.lua` (1.5.7) |
| El censo que llenaba la hermandad de mensajes | `docs/notas-1.5.6/analisis-combate-social.md` (C12) | `docs/notas-1.5.6/combate.md:74-79` (respuesta por susurro) |
| Misiones en común como sugerencia | 1.3.9 (#29) | `src/Alfa_Rutas/RutaGrupo.lua:404-480` |
| La ✕ en las sugerencias de grupo (pedido del 23/11) | Mensaje de Toxic | `RutaGrupo.lua:462` («se apaga sola… y se cierra con la X», 1.3.8) |
| Color por clase y personalizable (pedido del 24/11) | Mensaje de Toxic | `src/Alfa_Curacion/Color.lua` (1.3.8) |
| Las 10 mejoras sociales 61–70 de la 1.4.3 | `docs/PLAN-1.4.3.md:78-88` | `docs/notas-1.4.3/manada.md` (todas hechas) |
| Invitar al clan (pedido del 19/11) | Mensaje de Toxic | `src/Alfa_Manada/Invitar.lua` (1.2.2) |
| «Lista para entregar» una sola vez antes del nivel 5 | `docs/notas-1.7.2/tanda-4-herramientas.md:120` | `docs/notas-1.7.3/hecho.md:42-45` |

## 3. Pedidos vivos de Toxic y cómo moldean la 1.7.7

| Regla viva | De dónde | Qué obliga en esta versión |
|---|---|---|
| Versión estable, menos es más; el menú sigue en siete nombres | memoria `version-estable-menos-es-mas`; `docs/PLAN-1.7.2.md:126` | Ni pestañas ni marcos agregan páginas al menú: van en Ajustes y en el clic derecho de la pestaña. Nada sale solo |
| Un solo recuadro, nada flotando | memoria `recuadro-simple-rutas-optimas`; `ruta-y-recuadro.md:16` | C1 completa esa idea: lo que vive dentro del recuadro se va con él |
| Regla 3: nada se manda solo al chat de otros | `docs/REGLAS-BLIZZARD.md:9` | Las pestañas solo acomodan lo que llega a tu chat. La de grupo no habla |
| En combate no se toca nada protegido | 1.7.0 R6 (`Rastreador.lua:1981-1987`); `SetPropagate*` bloqueado en pelea (CLAUDE.md, 1.7.0) | C1 espera a que termine la pelea (`N.FueraDeCombate`). Ninguna pestaña se crea ni se cierra en combate |
| Color por clase de fábrica, con opción de cambiarlo | `Color.lua:3-5` (24/11) | C5 conserva la clase y distingue por otro lado. Si quiere otra cosa, que lo diga (dudas) |
| Cada arreglo, con una prueba que falla primero | memoria `pruebas-que-fallan-primero` | Cada candidato trae su `prueba_177_*` que falla con HEAD |
| `/alfa confirmar` con 5 puntos como mucho | `docs/PLAN-1.7.1.md` (P1); `PLAN-1.7.2.md:130` | C3 arma esa lista con lo de hoy primero |
| La juega antes de publicar; una versión solo si llega al juego | memorias `version-solo-si-llega-al-juego` y `no-instalar-hasta-arreglar` | Las pestañas y los botones seguros se prueban en el juego antes de darlos por buenos |
| Ideas sí; código, arte y datos de otros, no | memoria `blindaje-legal`; `docs/LEGAL.md` | Las pestañas por preajuste son una idea común en addons de chat: se hacen desde cero |
| 7 días de uso antes de quitar algo | `PLAN-1.7.2.md:88` | Van 3: no se quita nada de Mi manada |
| Óptimo en cualquier PC | memoria `calidad-hacia-2-0` | Nada por cuadro: pestañas por eventos y botones por eventos, sin relojes nuevos |

## 4. Lo que dice su juego (solo leído)

- **Versión:** está instalada la 1.7.6, pero aún no la juega; lo último guardado es de la 1.7.5. Un personaje con Alfa (guerrero 37). Con la 1.7.5, 0 errores y 0 bloqueos.
- **Uso** (3 días, 7 entradas, Alfa abierta 42 veces):
  - Lo que abre: Mis misiones 39, Planes 19, Mis oficios 7, Mi manada 7, Inicio 5, Talentos 5, Enciclopedia 4.
  - Nunca abrió: Mazmorras, Juntar, Pescar, Vender y subastar, Combate, **Curación**, Bolsas, Cómo voy y Lya.
  - En Mi manada solo tocó «Seguir» (2 veces); 12 botones sin tocar. En Mis misiones, «Misiones de tu grupo» sin tocar.
- **Ajustes guardados que importan aquí:**
  - Recuadro: `ui.shown = false` (está cerrado). `qol.buttonDock` no está guardado, así que vale lo de fábrica, `true` (`Calidad.lua:56`).
  - Grupo: `party.chat`, `chatEcho`, `chatOnlyNeeded` y `chatHideOthers` en `true`; `party.panel = false`; `rutas.mapaGrupo = false`.
  - Mi manada: `manada.compartir = true`; `capaGrupo` y `capaJauria` en `false`.
  - Curación: de `curacion` solo hay tamaños (84×32, 5 por columna); ningún color, o sea clase a intensidad normal.
  - `Alfa_Curacion: enabled` en su `AddOns.txt`.
- **Experiencia por hora:**
  - Jugando solo: 9 632 (09/12) y 10 453 (10/12).
  - 4 131 el 11/12 (8 h 25 min, 33 misiones, 20 muertes). Según `PLAN-1.7.2.md:19` (H5), ese día jugó con alguien de nivel 29 y hubo ratos quieto.
- **`/alfa confirmar`:**
  - 3 que sí: comisión, tranvía y enemigos de la zona.
  - 2 que no: el buscador de grupos del juego, y «sin tirones» (16,0 ms).
  - 6 sin ver, entre ellos «Cuántos de tu hermandad usan Alfa».

## 5. Problemas

### P-A. El ícono de la misión se queda con el recuadro cerrado

- **Proceso:**
  1. Con la ✕, `Rs.OcultarConAviso` llama a `Rs.Ocultar` (`Rastreador.lua:548-560`), que pone `ui.shown = false`.
  2. El `OnHide` del recuadro llama a `desacoplar()` (`:2511-2514`).
  3. `desacoplar()` llama a `Bt.Acoplar(nil)` (`Botones.lua:392-403`) y los botones pasan a su lugar suelto.
- **Síntoma:** «si cierro el recuadro, el ítem ese de las misiones se sigue quedando ahí».
- **Evidencia (H):**
  - El código citado arriba.
  - La ayuda del ajuste (`Opciones.lua:64`).
  - Su guardado: `ui.shown = false`.
  - `Empieza.lua:3-7`: el objeto que empieza una misión sale en `AlfaQuestItemButton`, brillando, hasta que lo toca o la misión entra a su registro.
- **Impacto:** un botón brillando, sin recuadro que diga por qué. Rompe «nada flotando».
- **Solución actual y su límite:**
  - Apagar `qol.questLoot` o `qol.itemButton`: pierde la función.
  - Volver a abrir el recuadro: deja de estar cerrado, que era lo que quería.
- **Hipótesis (I):** la 1.7.0 pensó en dos casos, «dentro» y «suelto», y no en el tercero: «cerrado por ti». Con el recuadro escondido por la pelea, los botones se quedan donde están (`Rastreador.lua:1981-1986`); al entrar a una instancia, donde el recuadro se esconde solo (`ui.instance`, `:4238-4247`), saltan a su lugar suelto.

### P-B. Los cuadritos del grupo se parecen

- **Proceso:** entras a un grupo, Curación arma sus marcos (también para un guerrero, porque vienen prendidos de fábrica) y los pinta con el color de clase a media intensidad.
- **Síntoma:** «se siguen viendo muy parecidos todos… un grupo de 20… quiero que se vea diferente cada uno».
- **Evidencia (H):**
  - `Color.lua:31-35`: normal es `k = 0,5`, `base = 0,04`, opacidad 0,62.
  - `Marcos.lua:44-48`: `activo` y `ocultarBlizzard`.
  - Sus ajustes guardados no tienen color, y `Alfa_Curacion` está prendido.
  - Con la clase secreta, el color «se apaga con la opacidad sobre el hueco oscuro» (`Color.lua:29-30`).
- **Impacto:** en una banda no se sabe quién es quién de un vistazo, y se puede seleccionar o curar a otro.
- **Solución actual y su límite:**
  - «Vivo» (`k = 0,72`) separa más las clases, pero dos de la misma clase siguen iguales.
  - «Un solo color» y «Según la vida» pintan a todos igual.
  - Nunca abrió la página de Curación, así que no sabe que hay opciones.
- **Hipótesis (I):** el pedido del 24/11 resolvió «el rojo horrible», no «distinguir a 20». La identidad de cada quien no puede salir solo del color de clase.

### P-C. El chat revuelto

- **Proceso:** todo entra a General. Alfa agrega sus líneas (`N.Imprimir` y escrituras directas a `DEFAULT_CHAT_FRAME`) y, con `party.chat`, las de las misiones del grupo.
- **Síntoma:** «2 pestañas… general, ahí van todos los chats como rebujados».
- **Evidencia (H):** no hay código que cree pestañas; `Chat.lua:275` solo pinta; `PartyChat.lua:13-21`; su guardado.
- **Impacto:** lo de la hermandad y el grupo se pierde entre el sistema, comercio y Alfa.
- **Solución actual y su límite:** la configuración del chat del juego deja crear ventanas y elegir canales a mano. Son varios pasos (no medidos) y no crea ni quita una ventana de grupo según estés en grupo.
- **Hipótesis (I):** nadie lo hace por los pasos. Preajustes de un clic y una «Grupo» que aparece sola lo resuelven sin enseñar la configuración del juego.

### P-D. Lo social está hecho, pero no se usa ni se ha probado

- **Evidencia (H):**
  - `Alfa_Manada` tiene 51 archivos y 20 954 líneas (`Pagina.lua`, 2 316).
  - De su uso: «Seguir» 2 veces y 12 botones sin tocar.
  - G1–G6 y C12 sin un solo punto de prueba en el juego.
  - El 11/12 jugó 8 h 25 min con alguien y en Mi manada solo usó «Seguir».
- **Hipótesis (I):** las 20 mejoras deben pulir lo que ya mira cada minuto (chat, marcos, recuadro, avisos del grupo), no sumar páginas sociales.

### P-E. Una promesa vencida (G7)

- **Evidencia (H):** la sonda sigue en el código (`GruposJuego.lua`, 177 líneas, con oyente de `LFG_LIST_SEARCH_RESULTS_RECEIVED`). Ya tiene su «no» del juego.
- **Impacto:** código y datos guardados sin uso. En `/alfa confirmar` queda un «NO» del que nadie hace nada.
- **Hipótesis (I):** se quedó porque nadie cerró la duda en la 1.7.3 a 1.7.6, que eran de rutas.

### P-F. Ir en grupo rinde la mitad (una sola muestra)

- **Evidencia (H):** 4 131 de experiencia por hora el 11/12, contra 9 632 y 10 453 jugando solo.
- **Interpretación (I, de `PLAN-1.7.2.md:19`):** puede ser el compañero de nivel 29 y los ratos quietos, no la ruta. El punto 22 apunta a esto, pero con una sola muestra no se promete una cifra.

## 6. Candidatos (solo lo que no está hecho)

### C1. Los botones del paso viven con el recuadro

- **Para el jugador:** cierras el recuadro y se van con él el objeto, lo que empieza una misión, apuntar, la piedra y el raro. Lo abres y vuelven a su línea. Si lo cierras en plena pelea, se van al terminar.
- **H:** `Rastreador.lua:1981-1988` y `2511-2514`, `Botones.lua:392-403` y la ayuda de `Opciones.lua:64`. Su juego guarda `ui.shown = false`.
- **I:** la 1.7.0 no previó el cierre.
- **KPI:** botones de Alfa a la vista con el recuadro cerrado por ti, fuera de combate.
  - **Base:** los que tengan algo (hasta 5: `AlfaQuestItemButton`, `AlfaHearthButton`, `AlfaTargetButton`, `AlfaRareButton`, `AlfaStepButton`), sueltos.
  - **Meta:**
    - 0 a la vista;
    - 0 acciones bloqueadas si lo cierras en combate (se esconden al terminar);
    - al volver a abrirlo, dentro en el siguiente pintado;
    - la tecla del objeto sigue sirviendo (se confirma en el juego).
- **Archivos:**
  - `src/Alfa_Rutas/Rastreador.lua` (`desacoplar`, `OnHide`, `Rs.Ocultar`, `Rs.Mostrar`);
  - `src/Alfa_Comodidades/Botones.lua` (`Bt.Acoplar`, `acomodar`, `Bt.Pronto`, cerca de `:905-935`);
  - la ayuda en `src/Alfa_Comodidades/Opciones.lua:63-64`, su texto en inglés y los 7 idiomas;
  - la prueba nueva `tools/banco/prueba_177_botones_recuadro.lua`.
- **Esfuerzo:** S. **Riesgo:** medio (son botones seguros).
- **Opciones:**
  - **a) Recomendada.** Con `qol.buttonDock` prendido, los botones siguen al recuadro en todo, sin ajuste nuevo. Quien los quiera sueltos siempre apaga `buttonDock`.
  - **b)** Un ajuste nuevo, «con el recuadro cerrado: esconder o dejarlos sueltos». Suma uno a 252 ajustes.
  - **c)** Esconder solo el de «empieza una misión». No cumple «cualquier acción le afecte».
- **Mapa ≠ territorio:** el texto y el código dicen «cerrado = sueltos» y lo cumplen. En el juego, Toxic lo vive como un ícono huérfano. El mapa era correcto, pero no era lo que él quería.
- **Primeros principios:** «dentro del recuadro» quiere decir que el botón vive lo que vive el recuadro: se ve, se mueve, se atenúa y se cierra con él.
- **Segundo orden:**
  - Quien usa la tecla del objeto con el recuadro cerrado no debe perderla (supuesto: un botón seguro escondido responde a su tecla).
  - En mazmorras el recuadro se esconde solo y ahí también se usan objetos de misión: lo de las instancias se decide aparte (dudas).
- **Inversión:**
  - Esconder un botón seguro en combate daría «Alfa se ha bloqueado».
  - Dejarlo invisible pero clicable atraparía clics (la lección de la 1.4.1).
  - Por eso en combate no se toca y se aplica al terminar (`N.FueraDeCombate`).
- **Círculo de competencia:**
  - Lo que sabemos: esconder y mostrar fuera de combate, que `Bt.Pronto` ya hace.
  - Lo que no sabemos: si la tecla de un botón escondido funciona en Forever. Va a `/alfa confirmar`.

### C2. Quitar la sonda del buscador de grupos del juego (G7), como se prometió

- **Para el jugador:** nada visible. Alfa deja de preguntarle al juego algo que ya contestó que no, y `/alfa confirmar` deja de mostrar un «NO» sin salida.
- **H:**
  - `GruposJuego.lua` tiene 177 líneas.
  - La promesa: `grupos.md:47`.
  - El «no» del juego: leer_juego §5, 12/12.
  - Lo usan `prueba_170_grupos_juego.lua`, `prueba_171_confirmar.lua:98-106` y `prueba_172_confirmar.lua:34,125,131,185-197`.
- **I:** quedó olvidada entre versiones de rutas.
- **KPI:** sondas de dudas ya contestadas que siguen corriendo.
  - **Base:** 1 (177 líneas, 1 oyente de eventos, hasta 40 respuestas guardadas).
  - **Meta:** 0; el «no» se queda en la historia de `/alfa confirmar` (`AlfaNucleoDB.confirmar.pv` no se borra).
- **Archivos:**
  - `src/Alfa_Manada/GruposJuego.lua` y su línea en `Alfa_Manada.toc`;
  - las tres pruebas citadas;
  - `N.Datos("manada").gruposJuego`, a limpiar en una migración solo si pesa (hoy Mi manada guarda 24 KB);
  - `docs/RED.md` no cambia (la sonda no usa la Red).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ territorio:** el plan suponía que Forever lista grupos por misión. El juego, que es el territorio, dijo que no en 15 de 15.
- **Primeros principios:** una sonda sirve hasta que contesta. Después es peso.
- **Segundo orden:** si un parche de Forever abre el buscador por misión, ya no lo sabremos solos. Se apunta en las notas para volver a preguntarlo si el parche lo menciona.
- **Inversión:** si se queda, cada versión carga una duda cerrada y una prueba que la cuida.
- **Círculo de competencia:** el «no» se midió con las misiones de un guerrero de nivel 37. Para cerrar la duda basta: la parte visible (G7) nunca se hizo.

### C3. La lista de prueba de la 1.7.7, con lo de grupo que nunca se vio

- **Para el jugador:** `/alfa confirmar` le dice cinco cosas concretas que probar de esta versión, una línea cada una. Lo de grupo se marca solo mientras juega acompañado.
- **H:** ningún `N.PorProbar` para G1, G2, G4, G5, G6 ni C12. `grupos.md:3-5` y `:103`. «Cuántos de tu hermandad usan Alfa», sin ver.
- **I:** lo social se dio por bueno solo con el banco, que no tiene los botones seguros de verdad.
- **KPI:** funciones de grupo con su manera de confirmarse en el juego.
  - **Base:** 0 de 6.
  - **Meta:**
    - 6 de 6 registradas;
    - las 5 visibles para lo nuevo de la 1.7.7: pestañas, la «Grupo» sola, cuadritos, botones con el recuadro y «¿Todos listos?»;
    - lo demás `solo = true`: G2 «Cazan contigo», G4 avance bajo cada objetivo, C12 guarida, la sonda del mensaje de compartir (B4) y `manada.lobos`;
    - 3 o más vistas antes de publicar.
- **Archivos:** `src/Alfa_Manada/*` (cada uno registra el suyo), `src/Alfa_Nucleo/Confirmar.lua` (solo lo usa), `src/Alfa_Rutas/Confirmar.lua`, textos y `tools/banco/prueba_177_confirmar.lua`.
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ territorio:** el banco simula el grupo, pero no los botones seguros ni a otra persona real.
- **Primeros principios:** algo no está hecho hasta que se vio en el juego.
- **Segundo orden:** cinco cosas como mucho; si son más, Toxic no las prueba. Lo que se mide solo no le cuesta nada.
- **Inversión:** sin esta lista, la 1.7.7 saldría con otra capa social sin ver, sobre la de la 1.7.0, que tampoco se vio.
- **Círculo de competencia:** lo que necesita a otra persona (líder, guarida) se marca solo cuando pasa. No se le pide armar grupo a propósito.

### C4. En grupo, «Tu ruta» pone primero lo que les sirve a los dos (punto 22, con su sí)

- **Para el jugador:** con un compañero, la ruta empieza por las misiones que llevan los dos y deja las tuyas para después. Si eso suma mucho tiempo, te lo ofrece con su precio en lugar de cambiarla sola.
- **H:**
  - `PLAN-1.7.2.md:53` y `:129`; `PLAN-1.7.3.md:57`.
  - `Optimo.lua` no lee el grupo.
  - `RutaGrupo.lua:404-480` solo sugiere, y solo con compañeros que usan Alfa.
  - `Grupo.lua:193` ya lee `C_QuestLog.IsUnitOnQuest`.
  - 4 131 de experiencia por hora en grupo contra 9 632 y 10 453 solo.
- **I:** ir juntos por rutas distintas les cuesta a los dos (H5, una muestra).
- **KPI:**
  - **Escena:** 2 jugadores, 3 misiones en común y 4 propias en la misma zona; se cuentan las misiones en común entre las primeras 3 paradas de «Tu ruta».
  - **Base:** el orden no mira al compañero.
  - **Meta:**
    - las 3 en común primero, siempre que no sumen más de 5 minutos (el mismo umbral con el que `Ajustar.lua` ofrece en vez de cambiar);
    - si suman más, una oferta con su precio;
    - en el juego, medir la experiencia por hora de la siguiente sesión en grupo. No se promete una cifra.
- **Archivos:** `src/Alfa_Rutas/Optimo.lua` (peso por parada), `Ajustar.lua` (`H.Oferta`), `RutaGrupo.lua` (`RG.EnComun`, también con compañeros sin Alfa vía `Grupo.lua`) y `tools/banco/prueba_177_ruta_grupo.lua`.
- **Esfuerzo:** M. **Riesgo:** alto (cambia la ruta de todo el que va en grupo); por eso «solo si lo quieres».
- **Mapa ≠ territorio:** el optimizador cree que vas solo. En el juego vas con alguien que se detiene, espera o va a otro lado.
- **Primeros principios:** en grupo, el tiempo que cuenta es el de los dos juntos, no el tuyo.
- **Segundo orden:** si el compañero no usa Alfa, su ruta no cambia. Ponerle lo común primero solo ayuda si él también va por ahí, así que la oferta debe decirlo.
- **Inversión:** reordenar solo y sin avisar confundiría a quien va solo un rato con alguien. Por eso es una oferta y se apaga al salir del grupo.
- **Círculo de competencia:** sabemos qué misiones llevan los dos (API del juego y mensajes de Alfa). No sabemos cuánto rinde jugar juntos: una sola muestra.

### C5. Cuadritos del grupo que distinguen a cada quien, sin perder el color de clase

- **Para el jugador:** en un grupo de 5 o una banda de 20, cada marco se ve distinto. La clase sigue en el color, y cada lugar del grupo tiene además su propia seña: un acento de color y el número de su grupo en banda. Así dos guerreros no se confunden.
- **H:** `Color.lua:31-35` y `:29-30`, `Marcos.lua:44-48`; sus ajustes sin color; Curación nunca abierta; el pedido del 24/11.
- **I:** el color de clase, solo, no puede separar a dos personas de la misma clase.
- **KPI:**
  - **Escena:** una banda simulada de 20 con 5 de la misma clase; se cuentan los pares de marcos que se ven idénticos (mismo color de barra y misma seña).
  - **Base:** todos los pares de la misma clase (con 5 guerreros, 10 pares solo entre ellos).
  - **Meta:**
    - 0 pares idénticos;
    - entre clases distintas, al menos la separación de «Vivo»;
    - el nombre legible sobre la barra (contraste suficiente; medida exacta a fijar por el equipo de marcos).
- **Archivos:** `src/Alfa_Curacion/Color.lua`, `Marcos.lua` (pintado por botón), `Pagina.lua` (la opción), textos, y la prueba `tools/banco/prueba_177_marcos_distintos.lua`.
- **Esfuerzo:** M. **Riesgo:** medio (la vida y la clase llegan secretas en combate).
- **Mapa ≠ territorio:** en el banco se ve un grupo de 5 de clases distintas. El juego de Toxic puede tener 20 con clases repetidas.
- **Primeros principios:** reconocer a alguien pide algo propio de esa persona. La clase es de muchos y el lugar en el grupo es de uno.
- **Segundo orden:**
  - Más color también es más ruido.
  - La seña debe ser discreta y no tapar los perjuicios (punto de buff, tipo de perjuicio, que ya usan colores) ni el modo daltónico (`nucleo.daltonico`, Okabe-Ito).
- **Inversión:**
  - Si la seña sale del nombre o de la clase, en combate llegan secretos y no se pueden comparar.
  - El lugar en el grupo (`raid1..raid40`, `party1..4`) no es secreto: de ahí debe salir.
- **Círculo de competencia:** sabemos pintar barras con valores secretos (curvas, `SetAlphaFromBoolean`). No sabemos cómo se ve una banda de 20 en Forever: confirmar en el juego.

### C6. Pestañas de chat a tu manera, y una «Grupo» que aparece sola

- **Para el jugador:**
  - **Preajustes de un clic:** «Hermandad», «Grupo», «Susurros», «Comercio» y «Alfa».
  - **Al entrar a un grupo:** sale una pestaña «Grupo» con solo lo del grupo, y se va al salir.
  - **Nada se manda a nadie:** solo se acomoda lo que ya te llega.
- **H:**
  - No existe código que cree pestañas.
  - El juego 1.60.1 trae `FCF_OpenNewWindow(name, noDefaultChannels)` (`referencia/…/Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:706`) y `ChatFrameMixin:AddMessageGroup` (`Shared/ChatFrame.lua:69-76`).
  - El tope es de 10 ventanas (`ChatConstantsDocumentation.lua:214`), menos las reservadas (`Shared/FloatingChatFrame.lua:26-31`).
  - Las funciones de fondo (`AddChatWindowMessages` y compañía) no están en la documentación generada: no se sabe si tienen restricciones.
  - El banco no simula ventanas de chat (0 apariciones en `tools/banco`).
- **I:** la configuración del juego tiene demasiados pasos para hacerlo a mano.
- **KPI:**
  - **Base:** 0 maneras de hacerlo desde Alfa.
  - **Meta:**
    - una pestaña de hermandad en 1 clic;
    - «Grupo» aparece en 2 s o menos al entrar a un grupo, fuera de combate, y se cierra al salir;
    - 0 errores, 0 bloqueos y 0 mensajes enviados;
    - las pestañas se conservan tras `/reload`;
    - escribir `/target` en la caja del chat después de crearlas no da bloqueo (se prueba en el juego).
- **Archivos:**
  - nuevo `src/Alfa_Comodidades/Pestanas.lua` (cargado en su `.toc`);
  - `Chat.lua` (ya pinta las ventanas nuevas);
  - la página de Comodidades, en la sección del chat;
  - el banco: simular `FCF_OpenNewWindow`, `FCF_Close`, `AddMessageGroup` y `RemoveAllMessageGroups`;
  - la prueba `tools/banco/prueba_177_pestanas.lua`.
- **Esfuerzo:** M a L. **Riesgo:** medio.
- **Opciones:**
  - **a) Recomendada.** Ventanas del juego hechas por Alfa con su preajuste: son pestañas de verdad y el juego las guarda. Primero se prueba crear una y escribir comandos.
  - **b)** Una ventana propia de Alfa con pestañas. Duplica el chat y flota.
  - **c)** Solo explicar cómo hacerlo en el juego. No cumple «que me cree».
- **Mapa ≠ territorio:** que la función exista en `referencia/` no prueba que un addon pueda usarla sin contaminar la caja del chat en Forever. Primero se prueba en el juego.
- **Primeros principios:** una pestaña es solo un filtro de lo que ya llega. No hace falta ninguna Red ni ningún mensaje.
- **Segundo orden:**
  - Las ventanas temporales de susurros también ocupan lugar.
  - Con 10 como tope, si ya tienes muchas, Alfa debe decir que no caben en vez de fallar.
  - Sus líneas de misiones (`party.chat`) aparecerán en «Grupo», que es donde deben estar.
- **Inversión:**
  - Crear o cerrar ventanas en combate o al entrar podría trabar o bloquear.
  - Por eso solo fuera de combate, por eventos (`GROUP_JOINED` y `GROUP_LEFT`), nunca en un reloj, y una sola vez por cambio.
- **Círculo de competencia:**
  - Sabemos pintar ventanas del chat (`Chat.lua`).
  - No sabemos crear ni cerrar ventanas en Forever.
  - Antes de terminar, una sonda en el juego: crear una ventana y mirar errores y bloqueos.

### C7. Lo que Alfa escribe en el chat sale por un solo lado y va a la pestaña que elijas

- **Para el jugador:**
  - Las líneas de Alfa pueden ir a su propia pestaña «Alfa». De fábrica, en General como hoy.
  - Lo que contesta un comando (`/alfa …`) sale donde lo escribiste.
- **H:** salida central `N.Imprimir` (`motor/Alfa/Base/Varios.lua:24`), más escrituras directas a `DEFAULT_CHAT_FRAME` en otros 7 archivos (lista en B2). En el punto 50 de la 1.7.2 la meta de mensajes no se cumplía si se contaban las del chat.
- **I:** con las pestañas de C6, lo de Alfa podría ir aparte sin quitar nada.
- **KPI:**
  - **Base:** el 100 % de las líneas de Alfa en General, y 8 lugares que escriben directo.
  - **Meta:**
    - 1 salida para las líneas de Alfa (las respuestas a comandos van a `SELECTED_CHAT_FRAME`);
    - con «Alfa» elegida, 0 líneas de Alfa en General;
    - un guardián que falle si alguien vuelve a escribir directo.
- **Archivos:** `motor/Alfa/Base/Varios.lua`, los 7 archivos con escritura directa, `motor/Alfa/Quests/PartyChat.lua` (su eco local) y `tools/trampas.py` o un guardián nuevo.
- **Esfuerzo:** S a M. **Riesgo:** bajo.
- **Mapa ≠ territorio:** «pocos mensajes» se midió en pantalla y dejó el chat aparte. Para Toxic, el chat revuelto es el problema.
- **Primeros principios:** un solo lugar por donde Alfa habla es un solo lugar para decidir a dónde va.
- **Segundo orden:** la respuesta a un comando no debe irse a otra pestaña, porque parecería que no contestó.
- **Inversión:** si cada módulo sigue escribiendo donde quiere, la pestaña «Alfa» quedaría a medias.
- **Círculo de competencia:** cambiar el marco donde se escribe es fácil y está en nuestro código. No toca nada del juego.

## 7. Pruebas propuestas

| Qué | Dónde | Cómo |
|---|---|---|
| Botones con el recuadro (C1) | banco | `prueba_177_botones_recuadro`. Casos: cerrar con ✕ fuera de combate (0 a la vista); cerrarlo en combate (igual hasta terminar, luego 0, con 0 `ADDON_ACTION_BLOCKED`); volver a abrir (dentro); plegado (siguen dentro); con `buttonDock` apagado (sueltos como hoy). Falla con HEAD |
| La tecla del objeto con el recuadro cerrado (C1) | juego | En `/alfa confirmar`: con un objeto de misión y el recuadro cerrado, pulsa su tecla y mira si se usa |
| La sonda fuera (C2) | banco | `prueba_172_confirmar` y `prueba_171_confirmar` sin G7, más `tools/ajustes_vivos.py`, `tools/mensajes.py` y `tools/botones.py` sin quejas nuevas |
| La lista de la 1.7.7 (C3) | ambos | `prueba_177_confirmar`: 5 visibles como mucho, los de grupo con `solo = true` y la sonda del mensaje de compartir (B4) con `sonda = true` |
| La ruta en grupo (C4) | banco | `prueba_177_ruta_grupo`: 2 jugadores, 3 misiones en común y 4 propias. Las comunes primero si suman 5 min o menos; si suman más, la oferta |
| Cuadritos distintos (C5) | ambos | `prueba_177_marcos_distintos`: banda de 20 con clases repetidas, 0 pares idénticos y con la vida y la clase secretas. En el juego, un grupo o una banda real |
| Pestañas (C6) | ambos | Banco: simular las funciones de ventana; crear un preajuste, entrar y salir de un grupo, `/reload`, tope de 10. Juego: crear una ventana y escribir `/target` en la caja del chat (sin bloqueo); «Grupo» aparece y se va |
| Salida única (C7) | banco | Guardián: 0 escrituras directas a `DEFAULT_CHAT_FRAME` fuera de la salida central; con «Alfa» elegida, 0 líneas en General |

## 8. Supuestos (sin verificar)

- **La tecla de un botón escondido.** Un botón seguro escondido sigue respondiendo a su tecla (`SetBindingClick`). No está comprobado en Forever.
- **La caja del chat.** Una ventana creada por un addon con `FCF_OpenNewWindow` podría contaminar la caja del chat, y entonces bloquearse un comando protegido escrito ahí después (como `/target`). No está comprobado.
- **Los cuadritos.** Lo más probable es que sean los marcos de Curación, por sus ajustes y addons prendidos. No hay captura.
- **El 11/12 en grupo.** Que ese día jugó acompañado lo dice `PLAN-1.7.2.md:19`, no el guardado.
- **El «no» del buscador.** Se midió con 15 misiones de un guerrero de nivel 37. Un parche de Forever podría cambiarlo.
- **Los pasos en el juego.** Cuántos pasos lleva hacer una pestaña a mano en el chat del juego no está medido.

## 9. Dudas para Toxic

1. **Cuadritos:** ¿quieres a cada persona distinta aunque sea de la misma clase (una seña propia por lugar), o que las clases se distingan más? ¿El color de clase se queda de fábrica?
2. **Botones:** al cerrar el recuadro, ¿se esconden todos los de dentro (objeto, apuntar, piedra, raro) o solo el del objeto que empieza una misión? ¿Y en mazmorras, donde el recuadro se esconde solo?
3. **Pestañas:** ¿cuáles quieres de un clic (Hermandad, Grupo, Susurros, Comercio, Alfa)? ¿«Grupo» se cierra sola al salir del grupo, y en banda va una «Banda» aparte?
4. **Punto 22:** ¿quieres que en grupo «Tu ruta» ponga primero lo que les sirve a los dos?
5. **Lo de Alfa en el chat:** ¿a su propia pestaña «Alfa» o se queda en General?
6. **Duda pendiente de la 1.7.0:** ¿qué es lo más difícil hoy al estar en grupo: encontrar gente, invitar, saber cómo va cada quien o repartirse las misiones?

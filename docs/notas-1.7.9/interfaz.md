# 1.7.9, equipo «interfaz» (ronda 1)

Mejoras 62, 63, 64, 66, 67 y 69. Textos nuevos: inglés en `docs/notas-1.7.9/en-interfaz.json`, los 7 idiomas en
`textos/<loc>/Alfa_1.7.9-interfaz.json` (8 textos).

## 62. Tu montura a la vista en Inicio cuando ya casi toca

**Qué cambió**

- `src/Alfa_Inicio/Montura.lua`: `Mo.Renglon()` (y `Mo.PORTADA = { desde = 36, hasta = 39 }`). Del nivel 36 al 39, sin
  equitación y con el ajuste `inicio.montura` prendido, da un renglón: «Tu montura» + lo que falta (el mismo texto de
  la tarjeta de Cómo voy: «Te faltan 3 niveles y 34 de oro.»), su ayuda con el precio aproximado («Cuesta unos… con
  buena reputación sale un poco más barata») y «Ver», que abre la guía «Mi primera montura» de la Enciclopedia. Los
  paladines y brujos, con su texto de montura de clase. Se va solo al tenerla o al pasar del 39.
- `src/Alfa_Inicio/Portada.lua`: `Po.Urgentes()` lo agrega **solo si sobra un renglón** (después de lo urgente y de
  «Mientras entrabas»; tope de dos, como siempre). La franja del lobo no se toca.
- Sin textos nuevos (reusa «Tu montura», «Ver» y los de la tarjeta).

**Cómo se probó:** `tools/banco/prueba_179_interfaz_portada.lua` (pasos 62): sale a nivel 37 con niveles y oro, su
«Ver» abre `guia/montura`, la portada sigue cabiendo sin bajar; no sale a nivel 35 ni 40, con montura, con el ajuste
apagado ni con dos cosas urgentes.

**Qué mirar en el juego (se ve distinto):** con tu guerrero 37 y la portada sin nada urgente, abajo un renglón «Tu
montura · Te faltan 3 niveles y … de oro» con «Ver». Pasa el ratón: dice que el precio es aproximado.

## 63. «Mientras entrabas: Ver» sin mandarte a otra página

**Qué cambió**

- `src/Alfa_Inicio/Portada.lua`: el «Ver» del renglón ya no abre Cómo voy: `Po.MenuEntrabas(boton)` abre ahí mismo un
  menú (`K.Menu`) con lo guardado al entrar, lo más nuevo primero, **cinco como mucho** (`Po.MAX_MENU`), y al final
  «Ver todo en Lo que me perdí». `Po.ElegirEntrabas(valor)`: una cosa con acción la hace; sin acción, la dice en un
  aviso junto a la ventana; las dos se dan por vistas (como su «Listo»). «Ver todo» abre tus avisos en la pestaña «Al
  entrar». Los toques se cuentan en `/alfa uso` (Inicio: «Mientras entrabas · Ver todo» / «· una cosa»; el «Ver»
  mismo lo cuenta el Kit).
- `src/Alfa_Nucleo/Entrada.lua`: `N.AlEntrarAAvisos()` pasa lo guardado a tus avisos con origen `entrada` (hasta hoy
  esa pestaña nunca recibía nada: la entrada en silencio no lo anotaba ahí). Lo repetido no se duplica.
- `tools/banco/prueba_159_menu_portada.lua`: ajustada (esperaba que «Ver» llevara a la página `dia`).

**Cómo se probó:** `prueba_179_interfaz_portada.lua` (paso 63): siete cosas guardadas, el clic en «Ver» deja la página
en Inicio con el menú abierto, 5 cosas + «Ver todo», la más nueva primero; elegir una con acción la hace y la quita;
una sin acción sale en un aviso; «Ver todo» abre la pestaña «Al entrar» con las 5 que quedaban, y dos veces no las
duplica. También pasan `prueba_159_menu_portada` y `prueba_133_hoy`.

**Qué mirar en el juego (se ve distinto):** al entrar, en Inicio, «Mientras entrabas: N cosas» → «Ver»: un menú pegado
al botón (no cambia de página).

## 64. «Mi manada» compacta cuando nadie más usa Alfa

**Qué cambió**

- `src/Alfa_Manada/Pagina.lua`: `P.HayRespuesta()` = llegó en esta sesión un mensaje de la Red de otro Alfa
  (`R.diag.recibidoEn`, de cualquier zona) o alguien te oye ahora (`R.HayQuienCerca`). Mientras no, y si tu guarida no
  está abierta ni pediste entrar a otra, el bloque de las guaridas se junta en **un renglón**: «Nadie más con Alfa te ha
  respondido en esta sesión. Tu guarida, el llamado y el cambio de plano se abren solos cuando alguien conteste.» con
  «Ver» (lo abre a mano en la sesión, `P.guaridasVer`). Sin compartir tu lugar, el renglón dice eso («deja que te vean
  en el mapa»). Se decide con la sesión: una vez que alguien respondió, se queda abierto aunque pasen los 10 min de
  `HayQuienCerca`. La firma de la página ya incluía `recibidoEn`: al llegar el primer mensaje se rehace sola.
- Lo de la 1.7.7 sigue: los botones y sus notas («Nadie con Alfa te oye ahora») se llenan igual, solo que escondidos.

**Medido (banco):** el bloque mide 97 de alto junto y 295 abierto; botones apagados a la vista en él: 3 → 0.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_manada.lua`: junto sin nadie, «Ver» lo abre, se vuelve a juntar sin
el «Ver»; un lobo de otra zona lo abre solo y a los 10 min sigue abierto. También pasan `prueba_177_social_red_vacia`,
`prueba_129_manada`, `prueba_130_manada`, `prueba_131_manada`, `prueba_133_manada`, `prueba_156_combate`,
`prueba_124`, `prueba_125`.

**Qué mirar en el juego (se ve distinto):** en Mi manada, sin otros Alfa, «Guaridas» es un renglón con «Ver». Si otro
jugador con Alfa aparece, al rato se abre sola.

## 66. «Mi primera montura» se abre sin tirón

**Qué cambió**

- `src/Alfa_Enciclopedia/Coleccion.lua`: `Col.MonturasVendedor(vendedor)`. La ficha sale con lo que ya se sabe (tu
  nivel, equitación, lo que cobra el instructor, tu oro, a quién ir) y, la primera vez, sin leer lo que vende el
  vendedor: el paquete de objetos (si falta, nunca en pelea) se abre en el cuadro siguiente y la lista en el otro;
  entonces la ficha se rehace (`M.V.RehacerFicha`). Lo de cada vendedor queda recordado en la sesión. Mientras llega,
  su lugar está apartado: «La montura …», «Total …» y un renglón «Buscando las monturas de tu vendedor…» (la ficha no
  salta). Si no se pudo (en pelea), sale como antes sin monturas y la siguiente vez lo intenta otra vez.

**Medido (banco):** el cuadro del clic, 10,1 ms → 0,3 ms (0 lecturas del vendedor y de objetos); el cuadro del paquete
de objetos, 14 ms (es la carga del paquete, una vez por sesión y solo si la Enciclopedia no lo había abierto); el de la
lista, 0,9 ms; la segunda vez, 0,2 ms. En el juego eran 47 ms en el clic: lo que queda es la carga del paquete, ya en
su propio cuadro.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_montura.lua`. También pasan `prueba_157_oficios` (la tarjeta
«Mi primera montura») y `prueba_170_plan`.

**Qué mirar en el juego:** `/alfa rendimiento` después de abrir «Mi primera montura» (Planes o la Enciclopedia): el
tirón del clic ya no debe salir; un instante dice «Buscando las monturas de tu vendedor…».

## 67. «Estilo y sonido» más corta: copias y errores plegados

**Qué cambió**

- `src/Alfa_Bienvenida/Pagina.lua`: un renglón nuevo «Copias, perfiles y errores» con la cuenta de errores («Tus
  perfiles, los respaldos de cada semana y 2 errores atrapados.» / «…(ninguno: todo en orden).») y «Más»/«Menos».
  Tus perfiles, Respaldos y Errores atrapados quedan plegados (en la sesión, `M.masCopias`, como `M.masRuido`).
  «Reportar» sigue a la vista en «Configuración y ayuda».
- Para el buscador: cada grupo plegado (estos tres y los de «Cosa por cosa»: sonido, anuncios, centro de avisos) lleva
  `g.alfaDesplegar()`. Las filas siguen en el índice y en la búsqueda, y `O.IrAlAjuste` (motor/Alfa/UI/Options.lua)
  lo llama: si la fila hallada no se ve, sube por su grupo y sus padres hasta uno con `alfaDesplegar`, lo despliega y
  luego la resalta (ver «Revisión» abajo).

**Medido (banco, modo sencillo):** la página mide 4220 → 3330 (‑21 %). La ficha pedía ‑40 %, pero la página es más
larga de lo calculado: «Para leer mejor» (987) y «Pantalla limpia» (658) pesan más que lo plegado (890). Para llegar al
40 % habría que plegar también una de esas: no lo hice sin el visto bueno de Toxic.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_estilo.lua`: plegada de entrada, «Reportar» a la vista, cuenta de
errores, «Más» despliega y «Menos» pliega, el buscador sigue encontrando «Respaldar» y `alfaDesplegar` enseña la fila.
También pasan `prueba_132_ajustes`, `prueba_139_interfaz`, `prueba_147_base`, `prueba_148_bienvenida`,
`prueba_159_calma_mensajes`, `prueba_140_interfaz`.

**Qué mirar en el juego (se ve distinto):** Ajustes > Estilo y sonido: abajo, un solo renglón «Copias, perfiles y
errores» con «Más».

**Revisión (#67): el buscador no desplegaba nada.** El revisor vio que nadie llamaba a `g.alfaDesplegar()`: escribir
«respaldar» y dar Enter o «Ver» abría Estilo y sonido con el grupo plegado y el resaltado caía en una fila escondida
(y la prueba solo lo imprimía). Arreglo en `O.IrAlAjuste` (motor/Alfa/UI/Options.lua): antes de buscarle lugar a la
fila, si no se ve, busca en ella, su `alfaGrupo` o sus padres una función `alfaDesplegar` y la llama; el repintado es
al momento, así que el desplazamiento y el resaltado ya caen en la fila visible. Vale para las copias/perfiles/errores
y para lo de «Cosa por cosa» (sonido, anuncios, centro), que tampoco se desplegaba antes. Prueba: el paso nuevo
«“Ver” del buscador despliega el grupo plegado y resalta la fila» de `prueba_179_interfaz_estilo.lua` llega con
`O.IrAlAjuste` a «Respaldo de tus ajustes» y a «Modo ligero», y con Enter (`O.IrAlMejor`); con el arreglo quitado
falla con 5 errores. También pasan `prueba_140_interfaz`, `prueba_149_g`, `prueba_150_o3a`, `prueba_159_menu_ventana`
y `prueba_173_buscar`. **En el juego:** en la ventana de Alfa busca «respaldo» y da Enter: Estilo y sonido debe abrir
con «Copias, perfiles y errores» desplegado y la fila resaltada un momento.

## 69. Botones con nombre propio en el informe de uso

**Qué cambió**

- `src/Alfa_Nucleo/Uso.lua`: `Us.Claves(vista)` da la clave de cada botón a la vista; un texto que se repite en la
  página lleva delante su bloque: «Tu montura · Ver», «Mientras entrabas: # cosas · Ver» (el primero de sus padres con
  `alfaUsoBloque`, con título —tarjeta, fila de ajuste, bloque con encabezado— o con sección). Lo que no se repite
  queda como antes (sus cuentas siguen valiendo). `Us.Clave(b)` lo usa (los clics suman al botón que se tocó, no a su
  gemelo) y la siembra de cada página también. `Us.CLAVES = 2`: en los datos se anota `claves`, `clavesDesde` y
  `clavesV` (la versión): las cuentas viejas de un texto repetido («Ver» a secas) no se comparan con las nuevas.
- Guardián: `tools/banco/prueba_botones.lua` anota `NOMBRE REPETIDO` / `BOTON_REPETIDO\tpágina | clave` (dos botones a
  la vista de una página con la misma clave) y `tools/botones.py` lo compara con `tools/botones.json` como los mudos
  (tipo «nombre repetido», con su razón): uno nuevo hace fallar `prueba.py`.

**Medido (banco, las 19 páginas de prueba_botones):** nombres repetidos por página: 13 con el código de antes → 0.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_uso.lua` (las 19 páginas sin repetidos; dos «Ver» en dos tarjetas
llevan su bloque y el clic suma al suyo). `prueba_botones.lua` con `BANCO_PAGINAS=inicio,manada,bienvenida`: 190
probados, 0 con error, 0 nombres repetidos, 0 mudos nuevos. También pasan `prueba_170_usados`, `prueba_172_uso`,
`prueba_161_planes_uso`, `prueba_171_contadores`, `prueba_177_recuadro_mejoras`, `prueba_177_equipo_medir`,
`prueba_170_puerta`.

**Qué mirar en el juego:** `/alfa uso` dice los botones repetidos con su bloque delante.

## Mejora 70: panel de capas, cuántos hay aquí y lo vacío en tenue (ronda 2)

**Hecho comprobado:** el panel «Capas de Alfa» (`src/Alfa_Mundo/PanelCapas.lua`) pintaba cada fila
solo con su nombre (`pintarFila`); no había forma de saber si una capa tenía algo en la zona.

**Qué cambió:**
- `N.Pines.Cuenta(nombre, mapa) -> n | nil` (`src/Alfa_Mundo/Pines.lua`): cuántos pines de una capa
  caen en ese mapa (0-100). Solo lee; se guarda por versión de la capa (`c.cuentas`, se vacía en
  `Pn.Capa`), reusa lo del mapa del juego si ya está en ese mapa y respeta `tipoMinimo`. Una capa de
  más de `Pn.CUENTA_TOPE` (1500) pines que no está a la vista se calla (nil) para no pesar.
- `PanelCapas.lua`: cada capa que pinta pines lleva su número a la derecha, antes del interruptor
  (`r.Cuenta`, letra «pequeno», tenue). Las del motor se enlazan a su capa de pines en
  `Panel.CUENTA_DE`; las de otros módulos usan su `pines` o su id. Las del minimapa no llevan número.
  Una capa cuya lista aún no existe (apagada, o se arma al abrir el mapa de Alfa) tampoco: no se
  inventa un 0.
- Con 0: nombre en tenue, ícono más suave y en el globo «Nada de esto en <zona>, que sepa Alfa.»
- Un grupo donde todo lo que se cuenta da 0 se pliega: queda el título con «Nada aquí · ver» a la
  derecha; un clic lo abre («Plegar» lo cierra). Lo abierto se recuerda en la sesión. No se apaga
  ninguna capa.
- La zona a la vista: la del mapa del juego si el panel se abrió desde ahí (se lee al pintar), la del
  centro del mapa de Alfa de cerca (`V.ZonaEnVista`) o, si no, la tuya (`N.Cliente.ZonaUnidad`).
  Con el panel abierto, si una capa de pines cambia, las cuentas se ponen al día (una vez cada 0,5 s).
- Para el banco: `Panel._Filas()`, `Panel.Cuantos(e, mapa)`, `Panel.MapaALaVista()`.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_capas.lua` (3 pasos, 0 errores): Pn.Cuenta en
Elwynn (3 de 4 peligros, 0 posadas de Durotar, nil para una capa que no existe), la fila «Peligros»
dice 3, «Posadas» dice 0 en tenue, «Raros y tesoros» sin nada aquí se pliega y abre/pliega con un
clic, y se abre sola cuando llega un raro. `falla_antes`: sí falla con HEAD. También pasan
`prueba_157_oficios`, `prueba_148_c_mundo`, `prueba_132_rutas`, `prueba_149_b_mundo`,
`prueba_179_mapa_capas`, `prueba_letras` y `prueba_botones` (BANCO_PAGINAS=mundo: 0 mudos nuevos,
0 sin nombre), `revisar.py` y `trampas.py`.

**Se ve distinto:** sí. En el panel de capas sale un número chico a la derecha de cada capa con
pines; las de 0, apagaditas; y los grupos sin nada en la zona salen plegados con «Nada aquí · ver».

**Qué mirar en el juego:** abrir el panel desde el mapa del juego en tu zona y en otra: los números
cambian con el mapa que miras (al reabrir el panel). Que ningún número se corte ni tape el
interruptor, y que un grupo plegado se abra con un clic.

## 61. Nivel, color y «De grupo» en cada misión de Mis misiones (ronda 4)

**Qué cambió**

- `src/Alfa_Rutas/Hacer.lua`: `H.Misiones()` da también `nivel` (el que muestra el registro del juego,
  `N.Cliente.NivelMision`; nil si una de Forever no lo trae) y `grupo` (de élite o de grupo según la etiqueta del
  juego, la misma regla que el rastreador: `H.DeGrupo(qid)` → `Rs.DeGrupo`). `grupo` solo va en las que no están
  listas y sin «porqué» de «Para después»: ese porqué ya dice «De élite: mejor en grupo», «Pide grupo» o «Dentro de…»,
  y así nunca sale dos veces.
- `src/Alfa_Rutas/Pagina.lua`: cada renglón (Listas y Por terminar) empieza su segunda línea con «[38]» en el color de
  dificultad del juego (verde fácil, amarillo buena, naranja difícil, rojo peligrosa, gris si ya no da). Con
  «Daltonismo» (`nucleo.daltonico`) la paleta Okabe-Ito: azul, amarillo, naranja y bermellón. El nivel va aparte del
  título para no cortarlo. «De grupo» va después del nivel, en el color de aviso del Kit. Sin nivel conocido, nada
  (no se inventa). `M.DificultadMision(nivel, tuNivel)` y `M.NivelColorMision` quedan para el banco.
- Texto nuevo: «De grupo» (inglés y 7 idiomas en los archivos de interfaz).

**Cómo se probó:** `tools/banco/prueba_179_interfaz_misiones.lua` (pasos 61): un 35 con misiones de nivel 40, 38, 36,
30 y 24 sale en rojo, naranja, amarillo, verde y gris (MEDIDA: 5 de 5 con nivel conocido); la de Forever sin nivel,
sin número; la de grupo lo dice una vez (con o sin el porqué de la ruta); con «Daltonismo», azul y bermellón.
`falla_antes`: falla con HEAD.

**Qué mirar en el juego (se ve distinto):** en Misiones, cada renglón dice abajo «[37] Colmillos: 3/8» con el número
en color; una de élite dice «De grupo» (o su porqué). Prende «Daltonismo» en Ajustes y mira que los colores cambien.

## 68. Mis misiones: tu lista primero, sin tarjeta grande vacía (ronda 4)

**Qué cambió**

- `src/Alfa_Rutas/Pagina.lua`: sin ninguna misión lista, la tarjeta de 60 px «Ninguna misión lista para entregar» se
  cambia por una línea delgada de 24 px (`lineaDelgada`, `M.PaginaUI.linea`): el mismo texto en tenue a la izquierda
  y «Misiones cerca» (botón de texto, con su ayuda «Te llevo por las de tu nivel que hay cerca.») a la derecha. Con
  misiones listas, la tarjeta de «Entregar lo listo» de siempre. `M.AccionPagina()` sigue igual (lleva `delgada = true`
  cuando no hay nada listo).
- La misión que sigues (`M.Seguida.Actual()`) va primero en su lista o en su grupo (antes iba donde le tocara por
  distancia, aunque marcada).
- Sin textos nuevos.

**Cómo se probó:** `prueba_179_interfaz_misiones.lua` (pasos 68): sin nada listo, la tarjeta se esconde y la línea mide
24 px (MEDIDA: 24 px, antes 60) y su botón arma «Misiones cerca»; con una lista vuelve la tarjeta y la línea se va; la
que sigues pasa a ser la primera de su grupo y va marcada. También pasan `prueba_178_misiones_zonas`,
`prueba_179_filtrados_misiones`, `prueba_159_menu_portada`, `prueba_171_previas`, `prueba_179_mapa_mision`,
`prueba_179_interfaz_uso`, `prueba_botones` (rutas), `prueba_letras` y `prueba_172_paginas`. `falla_antes`: falla con HEAD.

**Qué mirar en el juego (se ve distinto):** abre Misiones sin nada listo: arriba ya no hay tarjeta grande, solo una
línea con «Misiones cerca» a la derecha, y tus misiones empiezan más arriba. La que sigues sale primera.

## 65. Esconder del menú las páginas que nunca abres (ronda 5)

**El hecho, revisado en el código:** cierto. El menú tiene 17 páginas (Inicio 1, Misiones 3, Planes 1, Oficios y oro 4, Mi personaje 5, Mapa 1, Manada 2) y lo único que las quitaba de la barra era `N.AVANZADAS` de Sencillo, una lista fija de páginas de Ajustes. `N.Uso` ya cuenta las visitas de cada página desde la 1.7.1 (`AlfaNucleoDB.nucleo.uso.p[página].n`, con `desde` y `aperturas`).

**Qué cambió:**
- `motor/Alfa/UI/Options.lua`: `O.PaginasDelMenu()` (también `N.Ventana.PaginasDelMenu`): las páginas del menú que se pueden esconder, en su orden, con su nombre, su sección y su ícono. Sin Inicio (con ella abre la ventana) ni la sección que abre otra cosa (Mapa). La barra no cambió: `listed` ya preguntaba `N.PaginaVisible`, y la página abierta siempre sale.
- `src/Alfa_Nucleo/Modo.lua`: `N.PaginaVisible` dice que no a las que escondiste (con Sencillo o Completo). `N.MenuSinAbrir()` da las páginas con 0 visitas tras **7 días medidos** (`N.MENU_DIAS`) y con Alfa abierta al menos 10 veces (`N.MENU_APERTURAS`; con pocas aperturas, 0 visitas no dice nada). `N.EsconderPaginas`, `N.DevolverPaginas`, `N.MenuAhoraNo`, `N.PaginasEscondidas`, `N.PaginaEscondida`. Guardado por cuenta en `AlfaNucleoDB.nucleo.menu = { escondidas, ofertaNo }` (no es un ajuste: «Restablecer» no lo toca).
- `N.TarjetaMenu(padre, alCambiar)`: la tarjeta «Tu menú, a tu medida», arriba de **Ajustes > Estilo y sonido** (una línea en `src/Alfa_Bienvenida/Pagina.lua`, después de «Lo más usado»). No es un aviso. Casillas **sin marcar**; con una o más marcadas sale «Quitar del menú». Después de decidir (o con «Ahora no») no vuelve a ofrecer en 30 días. Lo escondido queda en un renglón «Fuera de tu menú: Pescar, Lya. Siguen en el buscador de la ventana.» con «Devolverlas» (un clic).
- Escondidas siguen en el buscador (`O.SearchPages` no mira la barra), con `N.Abrir`, sus comandos y los enlaces; abierta, su pastilla sale mientras estás en ella.

**Cómo se probó:** `tools/banco/prueba_179_interfaz_menu.lua` (8 pasos, 0 errores): qué páginas se pueden esconder, nada con 4 días, con 8 días ofrece justo las 3 sin abrir y sin marcar, marcar dos y quitarlas (salen de la barra, el buscador las encuentra, `N.Abrir` las abre), «Devolverlas», «Ahora no», Inicio y Mapa nunca. `falla_antes.py`: sí falla con HEAD (6 pasos). También corrí `prueba_179_interfaz_estilo`, `prueba_179_interfaz_uso`, `prueba_132_menu`, `prueba_140_ventana` (0 errores). `prueba_129_nucleo` da 3 fallas («falta la sección Respaldos/Errores atrapados») que vienen del plegado de la mejora 67, no de esta.

**Qué mirar en el juego:** en el banco la tarjeta no sale porque no hay 7 días medidos. En tu cuenta, `/alfa uso` dice desde cuándo se cuenta; si ya pasaron 7 días y Alfa se abrió 10 veces, en Ajustes > Estilo y sonido, hasta arriba, sale «Tu menú, a tu medida» con las páginas sin abrir. Marca una, «Quitar del menú», y revisa que su pestaña ya no esté, que el buscador la encuentre y que «Devolverlas» la regrese.

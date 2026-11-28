# Alfa 1.4.3: notas del área «manada»

Build propio `dist-manada`, prueba `tools/banco/prueba_143_manada.lua` (15 pasos, 0 errores), textos en
`textos/<loc>/Alfa_1.4.3-manada.json` (144 por idioma) y el inglés en `src/Alfa_Manada/Textos.lua`.

## (a) Cada mejora

### 2. «Quién se conecta» con el texto del juego roto o ausente
- **Qué:** el molde de «se ha conectado» lo da el Núcleo: `N.MoldeSistema("ERR_FRIEND_ONLINE_SS", archivo, abierto)`. Si el texto no existe en Forever, o cambió y ya no trae ningún hueco (%s / %1$s), o el patrón no se puede leer, no hay molde: la línea del juego sale tal cual y se anota **una vez** en `/alfa errores` (`N.AnotarError`, con la ruta del archivo que lo pidió). Antes caía al molde en inglés (no servía en español) y no avisaba. Los `match` van en `pcall`.
- **Archivos:** `src/Alfa_Nucleo/Sistema.lua` (nuevo), `src/Alfa_Comodidades/Conexiones.lua`, `src/Alfa_Manada/Vigilar.lua`.
- **CHANGELOG:** «Si el juego cambia el aviso de “se ha conectado”, tu chat sigue igual de limpio y Alfa lo anota para arreglarlo.» / «If the game changes its “has come online” message, your chat stays clean and Alfa notes it so it can be fixed.»

### 16. Nada social en una banda ni en un combate grande
- **Qué:** `N.SocialEnPausa()` (Núcleo, Sistema.lua) = en una banda, o en combate estando en grupo o dentro de una instancia (pelear solo en el mundo no cuenta). `U.SocialEnPausa()` en Util.lua. En pausa: «Quién se conecta» deja la línea del juego (no recorre la hermandad), «Avisarme cuando se conecte» guarda a quien entra y lo dice con calma («Se conectó mientras peleabas», `Vi.DecirEsperando`, cada 10 s), la vuelta de La Jauría (`M.Cada`, todas las tareas) no corre y cada una corre en la primera vuelta con calma, `R.Tick` no manda tu posición y la cola de la Red espera (sale después; solo la despedida `X` sale igual).
- **Archivos:** `src/Alfa_Nucleo/Sistema.lua`, `src/Alfa_Manada/Util.lua`, `Red.lua`, `Vigilar.lua`, `src/Alfa_Comodidades/Conexiones.lua`.
- **CHANGELOG:** «En una banda o en plena pelea con tu grupo, La Jauría se queda quieta: nada de avisos sociales ni mensajes de la manada hasta que haya calma (y lo que llegó, te lo cuento después).» / «In a raid or mid-fight with your group, La Jauría stays still: no social notices or pack messages until things calm down (and I'll tell you what arrived afterwards).»

### 17. Un solo escuchador de CHAT_MSG_SYSTEM
- **Qué:** `N.AlSistema(clave, fn)` / `N.QuitarSistema(clave)` / `N.SistemaOyentes()` en `src/Alfa_Nucleo/Sistema.lua` (agregado al final de `Alfa_Nucleo.toc`). Un solo marco escucha el evento y reparte la línea a cada oyente en su `pcall` (un error de uno no corta a los demás); una línea secreta no se reparte. Migrados (con respaldo al `A.RegisterEvent` viejo si no hubiera Núcleo): `manada.vigilar` (Vigilar.lua), `manada.red` (Red.lua, se apunta con el primer susurro oculto, como antes), `manada.bienvenida` (Bienvenida.lua).
- **Pendiente para el coordinador (otros módulos), cambiar `A.RegisterEvent("CHAT_MSG_SYSTEM", function(_, x) … end)` por `N.AlSistema("<modulo>.<algo>", function(x) … end)`:**
  - `src/Alfa_Mazmorras/Cronometro.lua:232`
  - `src/Alfa_Mundo/Descubrir.lua:338`
  - `src/Alfa_Nucleo/Zonas.lua:713`
  - (No son escuchadores sino filtros del chat, se quedan: `src/Alfa_Comodidades/Conexiones.lua:189` y `src/Alfa_Manada/Red.lua:198/200`; `src/Alfa_Comodidades/Charla.lua:489-490` es una lista de eventos de filtros.)
- **CHANGELOG:** «Alfa escucha los mensajes del sistema una sola vez para todos sus módulos: menos trabajo para tu juego.» / «Alfa now listens to system messages once for all its modules: less work for your game.»

### 61. Calendario de La Jauría
- **Qué:** ya existían el calendario de 7 días y el recordatorio 15 min antes; se completó: una cita tuya puede ser **«Cada semana»** (desplegable «Una vez / Cada semana» en la página, `/alfa cita semanal mañana 21:30 Minas`): al pasar vuelve sola a la semana siguiente a la misma hora, con las respuestas en blanco, y se le avisa a la manada (mismo `1C`, otra fecha: un Alfa viejo la entiende). En la cita de otro lobo, **«Recuérdamela»** (te la recuerdo sin decirle que vas). El recordatorio espera al fin de la pelea si te toca peleando (hasta 10 min después de la hora).
- **Archivos:** `src/Alfa_Manada/Cita.lua` (`Ci.Proponer(qué, cuándo, semanal)`, `Ci.Recordarme`, `Ci.Semanal`), `Pagina.lua`.
- **CHANGELOG:** «Citas de cada semana: la noche de mazmorras de los jueves se propone una vez y vuelve sola. Y en la cita de otro lobo, “Recuérdamela” para que te avise 15 minutos antes aunque no hayas dicho que vas.» / «Weekly meetups: Thursday dungeon night is proposed once and comes back on its own. And on another wolf's meetup, “Remind me” so I tell you 15 minutes before, even if you haven't said you're going.»

### 62. Buscar grupo con papel y nivel
- **Qué:** un anuncio de mazmorra del tablón dice a quién busca (desplegable: cualquiera, tanque, sanador, daño, tanque y sanador) y para qué niveles (el tuyo ±4). La tarjeta «busca grupo» solo te sale si tu nivel cabe y puedes hacer lo que busca (según tu clase, o lo que elijas en Ajustes > La Jauría > «Lo que haces en un grupo», `manada.papel`). «Me apunto» lleva tu papel y tu nivel; quien puso el anuncio ve «Ana se apunta (sanador, nivel 24)». En la página, «Me apunto» en los anuncios que son para ti. Red: `1b|<tipo>|<nivel>|<edad>|<texto>|<busca>|<min-max>` y `1b|s|<papel>|<nivel>` (campos al final: un Alfa viejo los ignora). `AlfaManada.BuscoGrupo(texto, tipo, { busca = "s" })`.
- **Archivos:** `src/Alfa_Manada/Tablon.lua`, `Pagina.lua`, `Manada.lua`. Actualicé dos pruebas viejas que comparaban el mensaje exacto: `tools/banco/prueba_130_manada.lua` (el anuncio lleva `|<busca>|<min-max>`) y `tools/banco/prueba_138_mundo.lua` («me apunto» lleva papel y nivel detrás).
- **CHANGELOG:** «Buscar grupo en La Jauría con papel y nivel: tu anuncio de mazmorra dice si buscas tanque, sanador o daño y para qué niveles, y a los demás solo les sale la tarjeta si es para ellos. Quien se apunta llega con su papel y su nivel.» / «Looking for group in La Jauría with role and level: your dungeon post says whether you need a tank, healer or damage and for which levels, and others only get the card if it's for them. Whoever signs up arrives with their role and level.»

### 63. Tablón de encargos: «¿quién me hace esto?»
- **Qué:** bloque «Encargos de oficio» en La Jauría y `/alfa encargo <qué>`: escribes (o pegas el enlace de un objeto) y preguntas a tu hermandad. Contesta, por susurro oculto, el Alfa de quien tiene la receta (las que guardó Comercio al abrir la ventana de oficio, de ese personaje o de otro suyo del mismo reino; solo lo que coincide, hasta 3). Ves «Beto sabe hacerlo» con «Susurrar». A quien sabe hacerlo le sale una tarjeta con tu encargo y «Te lo hago» (abre la caja del chat con «¡Hola! Yo te hago X.»; lo envía él). Los encargos de la manada se ven media hora en la página. Ajuste `manada.encargos` (prendido). Red nueva `1e|?|<consulta>|<texto o i:<id>:<nombre>>` (hermandad) y `1e|s|<consulta>|<id>|<receta>|<personaje>` (susurro). `AlfaManada.QuienMeLoHace(itemID o enlace)` para Comercio o la Enciclopedia.
- **Archivos:** `src/Alfa_Manada/Encargos.lua` (nuevo), `Pagina.lua`, `Alfa_Manada.toc`.
- **CHANGELOG:** «Encargos de oficio: escribe qué necesitas (“capa de lino”) y los lobos de tu hermandad que tienen la receta te contestan solos; a quien sabe hacerlo le llega tu encargo con “Te lo hago”.» / «Crafting requests: type what you need (“linen cloak”) and the wolves in your guild who have the recipe answer on their own; whoever can make it gets your request with “I'll make it”.»

### 64. Hazañas de la manada (no son insignias de personas)
- **Qué:** cinco hazañas que se ganan jugando con la manada: Primer jefe juntos (un jefe con alguien de tu hermandad en el grupo, `ENCOUNTER_END`/`BOSS_KILL`), Cien misiones en manada (entregadas en grupo), Diez mazmorras en manada, Diez compañeros de caza, Le echaste la mano (mentor o aprendiz). Un festejo una vez y quedan en «La manada esta semana» con su avance (3/10). Por personaje, solo tuyas, nada se envía. **No tocan `I.LISTA`** (las insignias de personas, con permiso de cada una): el archivo y el LEEME lo dicen y la prueba revisa que no den insignia. Ajuste `manada.hazanas` (prendido). `AlfaManada.Hazanas()`.
- **Archivos:** `src/Alfa_Manada/Hazanas.lua` (nuevo), `Semana.lua`, `Pagina.lua`.
- **CHANGELOG:** «Hazañas de la manada: tu primer jefe con tu hermandad, cien misiones en grupo, diez compañeros de caza… Lya las festeja una vez y quedan contigo.» / «Pack feats: your first boss with your guild, a hundred quests in a group, ten hunting companions… Lya celebrates each one once and they stay with you.»

### 65. Mentor: emparejar a quien empieza con quien quiere ayudar
- **Qué:** quien empieza pulsa «Busco mentor» (bloque Mentor o `/alfa mentor`): le llega a su hermandad (`1a|q|<nivel>`, el único 1a por la hermandad; `R.Libres.a`). Quien prendió «Quiero ser mentor» (`manada.mentorAyudo`, apagado de fábrica; botón en el bloque y fila en Ajustes) y le lleva 10 niveles ve «Ana (nivel 12) busca mentor» con «Adoptar» (la propuesta de siempre `1a|p`), sale primero en sus candidatos («Nivel 12 · busca mentor») y le contesta por susurro `1a|v|<nivel>`: quien busca ve «Beto quiere echarte la mano» con «Susurrar». Nada se acepta solo.
- **Archivos:** `src/Alfa_Manada/Mentor.lua`, `Pagina.lua`.
- **CHANGELOG:** «“Busco mentor”: si vas empezando, pídeselo a tu hermandad con un clic; a los lobos que quieren ayudar les llega con “Adoptar”, y tú ves quién quiere echarte la mano.» / «“Find a mentor”: if you're just starting, ask your guild with one click; wolves who want to help get it with “Adopt”, and you see who wants to give you a hand.»

### 66. Lista de ignorados de la manada (opcional, nunca automática)
- **Qué:** ventana «Ignorados de la manada» (`/alfa ignorados`, o «Más de la manada»): «Pedir la lista» pregunta a tu hermandad (`1z|?`); quien prendió «Compartir mis ignorados» (`manada.ignoradosCompartir`, **apagado**) contesta por susurro oculto solo los nombres de su lista de ignorados del juego (`1z|l|nombre,nombre`, de 6 en 6, hasta 30). Ves cada nombre y cuántos lobos lo ignoran; «Ignorar» (tu clic) lo agrega a tu lista del juego (`C_FriendList.AddIgnore`, sin restricciones en su documentación). Nada se difunde solo ni se ignora a nadie solo.
- **Archivos:** `src/Alfa_Manada/Ignorados.lua` (nuevo), `Pagina.lua`.
- **CHANGELOG:** «Ignorados de la manada: si alguien molesta, mira a quién ignora tu hermandad (solo quien quiso compartirlo) y decide tú, uno por uno, a quién ignorar.» / «Pack ignore list: if someone is bothering people, see who your guild ignores (only those who chose to share) and decide yourself, one by one, who to ignore.»

### 67. «Con quién cazaste»: notas propias y estrellas
- **Qué:** clic en la tarjeta de un compañero: arriba sale «Tu nota de Ana» (un campo, de 0 a 5 estrellas y «Guardar»). La nota y las estrellas salen en su tarjeta y en el aviso cuando te invita; a quien tiene nota o estrellas no se le olvida con los días. `/alfa companeros nota <nombre> <texto>` y `/alfa companeros estrellas <nombre> <0-5>`. Solo tuyas. Las estrellas son el ícono de raro de Alfa (`icon-rare`) en el texto, nada de letras especiales.
- **Archivos:** `src/Alfa_Manada/Companeros.lua`.
- **CHANGELOG:** «Con quién cazaste: ponle a cada compañero tu nota (“buen tanque, paciente”) y de 0 a 5 estrellas; te las recuerdo cuando te invita.» / «Who you hunted with: give each companion your own note (“good tank, patient”) and 0 to 5 stars; I'll remind you when they invite you.»

### 68. Aviso suave cuando alguien se queda atrás o muere lejos
- **Qué:** en un grupo de 5 (no banda), cada 10 s: si un compañero cayó a más de 100 yardas, «Ana cayó lejos: está a 150 yd de ti» con «Llévame» (la flecha a donde cayó); si lleva 30 s a más de 200 yardas, «Beto se quedó atrás». Una vez por persona cada 5 min. Nunca en combate, en banda ni en instancias (ahí el juego no da posiciones). Solo lee tu grupo. Ajuste `manada.rezagados` (prendido). Es un aviso `detalle` (no sale en Alfa sencillo).
- **Archivos:** `src/Alfa_Manada/Rezagados.lua` (nuevo), `Pagina.lua`.
- **CHANGELOG:** «Nadie se queda atrás: en tu grupo, un aviso suave si alguien cae lejos o se queda muy atrás, con “Llévame” para ir por él.» / «Nobody gets left behind: in your group, a gentle notice if someone falls far away or lags far behind, with “Take me there” to go get them.»

### 69. Aniversario
- **Qué:** el cumpleaños de tu personaje con Alfa ya lo festejaba Lya (`Alfa_Lya/Cumple.lua`); ahora la manada también: ese día (una vez al año) sale a tu hermandad (`1E|c|<años>`, con tu permiso de siempre `manada.logrosCompartir`) y los demás ven «¡Hoy Ana cumple un año con Alfa!». La fecha es la de Lya (`N.DatosPersonaje("lya").nacio`, sin tocarla) o, sin Lya, la que anota La Jauría. Y el **aniversario de tu primera caza** con alguien: Alfa anota el día que cazaste por primera vez con cada persona (aunque su registro se olvide) y al año te lo recuerda: «Hoy hace un año que cazaste por primera vez con Caro», con «Susurrar».
- **Archivos:** `src/Alfa_Manada/Logros.lua` (`Lo.Nacio`, `Lo.Cumple`, `Lo.DecirCumple`), `Companeros.lua` (`Cp.AnotarPrimera`, `Cp.Aniversarios`, `Cp.DecirAniversarios`).
- **CHANGELOG:** «Aniversarios de la manada: el día que tu personaje cumple años con Alfa, tu hermandad lo festeja contigo; y al año de tu primera caza con alguien, te lo recuerdo.» / «Pack anniversaries: on the day your character turns another year with Alfa, your guild celebrates with you; and a year after your first hunt with someone, I'll remind you.»

### 70. La manada esta semana
- **Qué:** ventana «La manada esta semana» (`/alfa semana`, «Ver lo que pasó» en la tarjeta de la semana y «Más de la manada»): el resumen de la semana arriba y, por grupos, lo que pasó: raros cazados, jefes vencidos, niveles redondos y el máximo, primeras monturas, cumpleaños y tus hazañas, cada uno con día y hora. Sale de los logros que ya se comparten (`1E`, con el permiso de cada quien) más dos nuevos: `1E|j|<jefe>` (tu jefe vencido; sale al salir de la mazmorra, por la cola de pendientes de 1.3.1) y `1E|v|<nivel>` (nivel 10, 20, 30…; los demás lo festejan como el 60). Se vacía cada lunes. Un Alfa viejo ignora `j`, `v` y `c`.
- **Archivos:** `src/Alfa_Manada/Semana.lua` (nuevo), `Logros.lua`, `Pagina.lua` (bloque «Más de la manada» con La manada esta semana, Con quién cazaste e Ignorados de la manada).
- **CHANGELOG:** «La manada esta semana: en una ventana, quién cazó qué raro, qué jefes vencieron y quién subió de nivel en tu hermandad, día por día, junto con tus hazañas.» / «The pack this week: in one window, who hunted which rare, which bosses fell and who leveled up in your guild, day by day, along with your feats.»

## (b) Lo que no se pudo o quedó a medias
- **17:** solo migré mis tres escuchadores; los de Mazmorras, Mundo y Núcleo/Zonas quedan para el coordinador (lista arriba). Los **filtros** del chat (Conexiones, Red) no se unificaron: son otra cosa (el juego llama al filtro por cada ventana de chat).
- **63:** solo contesta quien abrió alguna vez la ventana de su oficio con Alfa (Comercio guarda las recetas entonces). Pegar un enlace en el campo de La Jauría con Mayús+clic no está enganchado (no toqué `ChatEdit_InsertLink`): se escribe el nombre, o se usa `/alfa encargo` con el enlace en el chat.
- **64:** las hazañas no se comparten (nadie más las ve). «Primer jefe juntos» pide alguien de tu **hermandad** en el grupo (la Red no sabe con certeza quién de un grupo usa Alfa).
- **68:** sin posiciones del grupo en instancias, no hay aviso dentro de mazmorras (a propósito, además).
- **Códigos de Red nuevos:** `1e` (encargos) y `1z` (ignorados). Reusé `1a` (q, v), `1b` (campos al final) y `1E` (j, v, c). Si otro agente quiere un tipo por `AlfaManada.Red.Escuchar`, `e` y `z` ya no se pueden pisar.

## (c) Líneas para CLAUDE.md
- **1.4.3 (manada):** un solo oído del sistema: `N.AlSistema(clave, fn)` / `N.QuitarSistema` (`src/Alfa_Nucleo/Sistema.lua`); el molde de un texto del juego con huecos, `N.MoldeSistema(global, archivo, abierto)` (sin el texto o sin huecos: nil y una nota en `/alfa errores`). Calma social: `N.SocialEnPausa()` (banda, o combate con grupo / en instancia) y `U.SocialEnPausa()`: la vuelta de La Jauría (`M.Cada`), `R.Tick`, la cola de la Red (salvo `X`) y «Quién se conecta» no corren. Manada: `Encargos.lua` (Red `1e`, `AlfaManada.QuienMeLoHace`), `Hazanas.lua` (NO son `I.LISTA`), `Ignorados.lua` (Red `1z`, `manada.ignoradosCompartir` apagado; `AddIgnore` solo con clic), `Rezagados.lua`, `Semana.lua` (`/alfa semana`, diario de `1E`; nuevos `1E|j/v/c`); citas `c.semanal` y `Ci.Recordarme`; tablón `1b|…|<busca>|<min-max>` y `1b|s|<papel>|<nivel>` (`manada.papel`, `Tb.TeSirve`); mentor `1a|q` por la hermandad (`R.Libres.a`) y `1a|v`, `manada.mentorAyudo`; Compañeros nota/estrellas (`Cp.Nota`, `Cp.Estrellas`) y `N.Datos("manada").primeraCaza` (aniversario). Prueba `prueba_143_manada.lua`.
- **Scratchpad compartido:** los agentes de una misma sesión comparten la carpeta temporal: cada uno en su subcarpeta (otro agente me pisó `faltan.py`).

## (d) Para probar en el juego real
1. **Quién se conecta / Avisarme:** que un amigo entre: la línea dice su clase y nivel; en una banda (o peleando con tu grupo) la línea sale como la del juego y «Avisarme» te lo dice al terminar («Se conectó mientras peleabas»). `/alfa errores` no debe tener nada de `ERR_FRIEND_ONLINE_SS` en español (si aparece, el texto de Forever es distinto: pégamelo).
2. **Banda:** en una banda, `/alfa manada estado` no debe ir enviando posiciones; al salir de la banda vuelve solo.
3. **Cita de cada semana:** propón una «Cada semana» para dentro de unos minutos; al pasar la hora (+1 h) debe reaparecer la semana siguiente. En la cita de otro, «Recuérdamela» y que el recordatorio llegue 15 min antes (y, si estabas peleando, al terminar).
4. **Tablón con papel:** con dos personajes de la hermandad: uno pone «Minas» buscando sanador; al otro (sanador, nivel parecido) le sale la tarjeta; a un guerrero no. «Me apunto» llega con «(sanador, nivel N)».
5. **Encargos:** abre tu ventana de oficio una vez (Comercio guarda tus recetas); desde otro personaje de la hermandad, «capa» en Encargos de oficio: debe salir «X sabe hacerlo» y al que sabe, la tarjeta «Te lo hago».
6. **Hazañas:** mata un jefe con alguien de tu hermandad en el grupo: festejo «Primer jefe juntos» y en `/alfa semana`.
7. **Mentor:** un personaje bajo pulsa «Busco mentor»; otro de 10+ niveles con «Quiero ser mentor» recibe «Adoptar»; el bajo ve «quiere echarte la mano».
8. **Ignorados:** con «Compartir mis ignorados» prendido en uno, el otro abre `/alfa ignorados` > «Pedir la lista» y ve los nombres; «Ignorar» agrega a la lista del juego (y nada se ignora solo).
9. **Con quién cazaste:** `/alfa companeros`, clic en alguien, nota y 4 estrellas, «Guardar»: que las estrellas se vean bien (ícono de raro) y que nada se corte en alemán o ruso.
10. **Nadie se queda atrás:** en grupo de 5, que alguien se aleje 200+ yardas 30 s o muera lejos: aviso con «Llévame» que pone la flecha.
11. **La manada esta semana:** `/alfa semana` con raros, jefes y niveles de la hermandad (los que comparten logros).

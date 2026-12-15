# 1.7.9, equipo «errores» (ronda 1): mejoras 1-14

Pruebas nuevas (todas en `tools/banco/`): `prueba_179_errores_guardado.lua`, `_talentos`, `_seguida`, `_cortes`,
`_diario`, `_entregar`, `_pestanas`, `_censo`, `_cajanegra`, `_nombres` y `_rastro`. Las once pasan con el código
de ahora y `tools/falla_antes.py` dice que las once **sí fallan con HEAD** (46e74128). Las 2, 3 y las 9 y 10 van
juntas en una prueba cada par.

Textos nuevos (9): inglés en `docs/notas-1.7.9/en-errores.json`, traducciones en
`textos/<loc>/Alfa_1.7.9-errores.json`.

## 1. «Lo guardado es de antes» salía sin razón

- **Qué cambió:** el testigo (`src/Alfa_Nucleo/Guardado.lua`, `leerPrevio`) comparaba el `/played` anotado con el
  fin de una sesión que podía ser OTRA (la anotación de `Jugado.lua` era de antes de la sesión que se cerró).
  Ahora `Jugado.lua` guarda con el `/played` el inicio de su sesión (`jugado.sesion`) y el testigo solo compara
  si ambos son de la misma sesión; si no, dice «sin datos» (`previo.otraSesion`), nunca «otro».
- **Medido:** la escena de dos vueltas con un `/played` de la sesión anterior: antes «otro» (hueco negativo),
  ahora «sinDatos».
- **En el juego:** tras varias entradas seguidas, `/alfa errores` ya no muestra «guardado: otro (-26228 s)».

## 2. Talentos «aplicados» sin comprobar

- **Qué cambió:** `src/Alfa_Builds/Arbol.lua` (`T.Aplicar`) toma una foto de los rangos de cada nodo antes de
  comprar y, a los `T.PLAZO` (6 s), los vuelve a leer: solo con rangos subidos dice «aplicado»; si nada subió,
  avisa con la razón nueva `noconfirmo` («El juego no confirmó tus talentos…»). Una confirmación tardía (hasta
  `T.PLAZO_TARDE`, 20 s) solo corrige si de verdad subieron; un rechazo tardío ya no repite el aviso.
- **Medido:** con el árbol del banco que no sube rangos: antes «aplicado», ahora el aviso de que no se confirmó.

## 3. Dos textos de Talentos que no cuadran

- **Qué cambió:** `src/Alfa_Builds/Builds.lua`: la línea de compra dice cuántos de tus puntos libres se usan
  («Con 1 de tus %d puntos libres…» / «Con %d de tus %d puntos libres…») cuando no los usa todos, y en el nivel
  máximo sin puntos ya no dice «sube de nivel», sino que el plan pide más puntos de los que hay.
- **Medido:** los 2 casos de la escena (sobran puntos; nivel máximo) salían con el texto falso; ahora 0.

## 4. La misión elegida se puede quedar pegada tras un error

- **Qué cambió:** `src/Alfa_Rutas/Seguida.lua`: `quitar()` y `Se.Seguir` corren lo del motor de guías en
  `N.Intentar`; si truena, se olvida la misión, `poniendo` siempre se suelta y el motivo es «error».
- **Medido:** con el motor que truena a propósito: antes el estado quedaba pegado (no se podía elegir otra);
  ahora se puede elegir otra al momento.

## 5. Al entrar lento, se suelta la misión que seguías

- **Qué cambió:** al entrar, `Seguida.lua` espera hasta `Se.ESPERA_REGISTRO` (60 s) a que el registro del juego
  traiga misiones (`Se.RegistroListo`) antes de decidir; si se acaba el tiempo con el registro vacío, no suelta
  tu misión (solo busca otra si hace falta).
- **Medido:** banco de dos vueltas con el registro llegando a los 8 s: antes la misión se perdía tras el
  `/reload`; ahora sigue.

## 6. Textos cortados a media letra

- **Qué cambió:** `N.Cortar(s, n, puntos)` nuevo en `motor/Alfa/Base/Varios.lua` (por letras UTF-8, «…» si se
  pide, deja pasar secretos). Lo usan los 3 cortes por bytes que había en texto visible: Lya (`Aprende.lua`,
  `Ap.Nombre`), Curación (`Perfiles.lua`, nombre del mapa de clics) y Comercio (`Semana.lua`, lo vendido).
- **Medido:** 3 cortes por bytes → 0; la prueba mete letras de 2 y 3 bytes justo en el borde.

## 7. Tu diario olvida oro, misiones y muertes de días viejos

- **Qué cambió:** cuando una sesión sale del diario (`Sesion.lua`, `cerrar` y `S.Recortar`), su oro, ganado,
  gastado, misiones, muertes, niveles y tiempo se suman a su día (`Camino.lua`, `Ca.SumarSesion`, sin contar dos
  veces: `d.hastaSes`). `Ca.Dias` da esos campos con lo sumado más lo que sigue en el diario.
- **Medido:** 35 sesiones de prueba: los días cuentan las 70 misiones, 35 muertes y 3500 de oro (antes, solo
  lo de las sesiones que seguían en el diario); lo guardado del personaje queda en ~10 KB.

## 8. «Entregar lo listo» cierra la ventana antes de saber si hay ruta

- **Qué cambió:** `H.Entregar(alListo)` (`src/Alfa_Rutas/Hacer.lua`) avisa cuando la ruta ya quedó puesta
  (`alListo(true)`), si no se pudo (`alListo(false, porqué)`) o si salió el aviso de peligro (`alListo(false)`).
  `src/Alfa_Rutas/Pagina.lua` cierra la ventana solo con la ruta puesta; mientras, el botón dice «Armando tu
  ruta…» y otro clic no hace nada (tope de 60 s por si la tarea nunca contesta). Los toques de más se cuentan en
  `N.Uso` (`rutas`/`entregarOtraVez`). `Vuelta.lua` llama a `Entregar()` sin función: sigue igual.
- **Medido:** ventana cerrada sin ruta: antes al primer clic, ahora 0; un segundo clic mientras se arma: 0
  pedidos de más.
- **En el juego:** toca «Entregar lo listo» y mira que el botón diga «Armando tu ruta…» antes de cerrarse.

## 9. «Deshacer» de quitar planes los regresa en desorden

- **Qué cambió:** `src/Alfa_Rutas/EnCurso.lua` (`QuitarOtras`) anota el lugar de cada guía ANTES de cerrar
  ninguna; «Deshacer» las reabre de menor a mayor con ese lugar (`G.ReabrirCerrada(id, en)`, parámetro nuevo en
  `Motor.lua`).
- **Medido:** con 4 guías: antes volvían en otro orden; ahora el mismo orden y la misma guía activa.

## 10. Dos guías pedidas en pelea: solo se abre la última

- **Qué cambió:** `src/Alfa_Rutas/Motor.lua`: lo que espera el fin de la pelea usa una clave por guía
  (`"rutas.guia.abrir:" .. id`) y `AbrirPestana` pasa su lugar (`en`).
- **Medido:** dos guías pedidas en pelea: antes 1 de 2 se abría; ahora 2 de 2.

## 11. Un envío de la manada pisa a otro

- **Qué cambió:** `Ce.Programar(seg, forzar)` en `src/Alfa_Manada/Censo.lua`: un envío normal (cambio de zona)
  nunca reemplaza a uno forzado que espera (subir de nivel, entrar, cambiar lo que compartes). Lo usan
  `PLAYER_LEVEL_UP`, `ZONE_CHANGED_NEW_AREA`, la entrada y `Hermandad.lua`.
- **Medido:** subir de nivel y cambiar de zona en 5 s: antes 0 envíos (el freno de un minuto callaba al
  normal); ahora 1. Cambiar de zona sin subir sigue respetando el freno.

## 12. La caja negra cuenta como falla lo que no es falla

- **Qué cambió:** lista nueva de «avisos del sistema» en `src/Alfa_Nucleo/Errores.lua` (`N.AnotarSistema`,
  `N.AvisosDelSistema`, `N.EsAvisoDelSistema`): entra en lo que se copia («Avisos del sistema - n»), en
  «Borrar» y en lo que se aparta por versión, y `/alfa errores` le da su línea («%d avisos del sistema»). La
  usan el testigo (`Guardado.lua`) y «Alfa lo destrabó solo» (`Nucleo.lua`). Al cargar, lo de antes con clave
  `guardado` o `destrabado: …` se pasa de las fallas a esa lista. `tools/leer_juego.py` lo cuenta aparte.
- **Medido:** con lo guardado del juego (14/12): antes «1 falla que Alfa atrapó», ahora 0 fallas y «1 aviso del
  sistema». `prueba_162_destrabar` busca en las dos listas.

## 13. El último jefe de la mazmorra se queda sin nombre

- **Qué cambió:** `src/Alfa_Mazmorras/Nombres.lua`: lo pendiente lleva su mazmorra (`{ key, enc }`) y la pantalla
  de carga ya no lo tira: pasa a `Nm.PorCompletar()` y, al salir (con los datos de Alfa ya abiertos, nunca
  cargándolos al entrar), se nombra con el PNJ conocido del encuentro (`j.npc`, `D.NpcsDelEncuentro`) por
  `AlfaDatos.Nombre` o `PedirNombre`. Sin pelea se aprende al momento; si el cierre del juego aún no lo da por
  vencido, se vuelve a leer hasta 3 veces cada 2 s. Sonda callada en `/alfa confirmar`
  (`mazmorras.jefesNombre`, `Nm.Sonda`).
- **Medido:** vencer al último jefe y salir enseguida: antes sin nombre; ahora con su nombre. Cierre tardado
  dentro: antes sin nombre; ahora se nombra dentro.
- **Ojo:** un jefe sin PNJ conocido sigue sin nombre (la sonda lo cuenta como «sin nombre»).

## 14. «Tu camino de hoy» se borra a medianoche jugando

- **Qué cambió:** `src/Alfa_Mundo/Rastro.lua`: `datos()` ya no compara la fecha. El rastro guarda la hora de su
  último punto (`r.t`) y empieza de nuevo solo al entrar al juego (`PLAYER_ENTERING_WORLD` con inicio de
  sesión, no con `/reload`) si es de otro día o tras `Ra.QUIETO` (4 h) sin moverte; sin salir del juego, solo
  tras 4 h quieto y con otra fecha.
- **Medido:** caminar de 23:58 a 00:01: antes quedaban 5 de 15 puntos; ahora 15 de 15; un `/reload` a las 00:05
  no lo borra; entrar al día siguiente empieza de cero.

## Revisión de la 8: con «Ojo antes de salir» la ventana no se cerraba

El revisor tenía razón. `H.Entregar` (Rutas/Hacer.lua) avisa dos veces cuando hay peligro en el camino: primero que
salió el aviso (aún sin ruta) y luego, cuando eliges «Ir de todos modos», el aviso se cierra solo a los 30 s o
«Buscar otra» arma la ruta, que ya quedó puesta. Rutas/Pagina.lua soltaba el pedido con el primer aviso y tiraba el
segundo: la ruta quedaba puesta y la ventana de Alfa seguía abierta encima del juego.

- Hacer.lua: el primer aviso ahora es `alListo(false, nil, true)` («espera»; el comentario de arriba lo explica).
- Pagina.lua: con «espera» el botón vuelve a «Entregar lo listo» pero el pedido sigue siendo el mismo; cuando llega
  el final, la ventana se cierra como antes. Si mientras tanto tocas el botón otra vez, manda el pedido nuevo.
- Prueba: `prueba_179_errores_entregar.lua` (pasos nuevos con «Ir de todos modos», «Buscar otra» y un segundo clic);
  falla con el código anterior a este arreglo y con HEAD.
- En el juego: con una misión lista que pase por una zona peligrosa, toca «Entregar lo listo»; sale «Ojo antes de
  salir». Elige «Ir de todos modos» (o espera a que se cierre): la flecha sale y la ventana de Alfa se cierra.

## Revisión de la 12: lo que el juego no puede guardar sí es una falla

El revisor tenía razón. Con la misma clave «guardado» se anotaban dos cosas: el testigo («lo guardado es de antes»,
aviso del sistema) y lo que `N.RevisarGuardado` encuentra al abrir el testigo (`G.Contar`): una función o un dato raro
dentro de lo que Alfa guarda, que se pierde al salir. Eso es un defecto del código de Alfa y no debe esconderse.

- Guardado.lua: `G.Contar` vuelve a anotar entre las fallas, con su propia clave `guardado.datos`.
- Errores.lua: lo de antes con la clave «guardado» solo pasa a los avisos del sistema si es del testigo
  («perdido (N s)» / «otro (N s)»); lo demás se queda entre las fallas.
- tools/leer_juego.py: `aviso_del_sistema(clave, msg)` con la misma regla.
- Pruebas: `prueba_179_errores_guardado_datos.lua` (dos vueltas: lo de antes se reparte bien y `G.Contar` anota una
  falla; falla con el código anterior y con HEAD) y casos nuevos en `tools/prueba_leer_juego.py`.
- En pantalla: nada nuevo; si Alfa guardara algo que el juego no puede guardar, `/alfa errores` lo cuenta como falla.

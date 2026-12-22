# 1.9.1, frente «fluidez» (mejoras 15 a 27)

Cómo se midió: en el banco, con la cuenta copiada y la PC lenta (`tools/banco/lento.lua`, todo cuesta x2), que da casi lo
mismo que midió el juego de Toxic (seguir una misión: 54 ms en el banco, 53 en el juego). «Antes» es el código de la 1.9.0
con la misma escena. Los ms del juego solo los dirá el juego.

| Mejora | Antes (banco) | Después (banco) | Escena | Archivos |
|---|---|---|---|---|
| 15. Seguir o entregar una misión (juego 53, meta 16) | 35 ms; 49 con la guía sin leer | 20; 28. **No llega a 16** | `prueba_191_seguida` | Rutas/Seguida, Motor, MotorPasos |
| 16. PLAYER_ENTERING_WORLD (59, meta 25) | 41 ms en contar la memoria | 0: ya no se cuenta ahí | `prueba_191_medir` | Nucleo/Medidas |
| 17. «Recoger basura» (44, meta 10) | los mismos 41 ms | 0 | `prueba_191_medir` | Nucleo/Medidas |
| 18. Tocar la ventana (35, meta 16) | clic más largo 55 ms (Talentos) | 15-16 ms (una de cuatro corridas dio 28) | `prueba_191_ventana` | Bienvenida/Ventana, Base/Pedazos, UI/Options |
| 19. Fondo «desbloquear» (12,3, meta 8) | 11,0 ms | 6,3-7,6 ms | `prueba_191_desbloquear` | Rutas/Recoger |
| 20. Cuadro al entrar (118, meta 60) | 103-118 ms | 48-57 ms (PC x3: 74-77) | `prueba_191_entrar_cuadros` | Base/Tiempos, Eventos, Pedazos, Rutas/Rastreador y los que cargaban ese cuadro |
| 21. Memoria (72 MB, meta 60) | buscar equipo aparta 55,6 MB cada vez | 11,9 MB, mismo resultado. **Que baje a 60 no se comprobó** | `prueba_191_equipo_basura` | Builds/Equipo |
| 22. Carga (1,1 s, meta 0,8) | ver abajo | **No se tocó** | - | - |
| 23. Guardado (788 KB, meta 500) | 787 KB (archivo de verdad) | unos 555 KB; unos 470 al vencer la copia | `prueba_191_guardado` | Comercio/Precios, Recetas, Comodidades/Limpieza, Nucleo/Respaldos, Guardado, Base/Eventos |
| 24. PC lenta: 3 fallas (meta 0) | entrar 118; página Mis misiones 47 (tope 40) | 0 fallas; la página, 26 ms | `prueba_184_pc_lenta`, `prueba_184_paginas`, `prueba_191_ventana` | Rutas/Pagina, ParaTi |
| 25. Talentos e Inicio (66 y 44, meta 40) | 69-72 y 53-55 ms | 35-41 y 29-35 ms | `prueba_191_ventana` | Builds/Pagina, Inicio/Portada, Kit/Estilos |
| 26. Fichas (personaje 36, objeto 31, meta 16; PC normal) | con PC x2: 31-41 y 61-112 ms | con PC x2: 19 y 13-25 ms (o sea, menos de 13 en una normal) | `prueba_191_ficha` | Enciclopedia/Ventana, Fichas, Datos, Kit/Plantillas |
| 27. Tirones sin causa (2, meta 0) | un clic largo y la basura salían sin causa | «al tocar «X»» con sus ms, y «el juego recogió la basura» | `prueba_191_causa` | Base/Eventos (`N.Clic`), Nucleo/Medidas, los botones del Kit |

Cada escena `prueba_191_*` de la tabla falla con el código de la 1.9.0 y pasa con este.

## Lo que se halló
- **16 y 17 eran lo mismo, y no era basura.** Los 44 ms de `Medidas.lua:687` eran `UpdateAddOnMemoryUsage`: el juego contando la
  memoria de cada addon. Consecuencia: en los archivos nuevos ya no habrá `memL`/`memLA`; `tools/leer_juego.py` usa `mem`.
- **23: la compresión de precios de la 1.8.7 nunca llegó al archivo de nadie.** Al salir se cerraban, y el oyente que seguía (el
  recetario) los volvía a abrir. `N.AlFinal(fn)` corre después de todos los de `PLAYER_LOGOUT`. Además hay un formato más corto
  («2;», base 36 y diferencias): los 4 000 precios del archivo de Toxic pasan de 175 a 71 KB y vuelven idénticos los 4 000. No se
  recorta ninguno. Lo guardado por versiones de antes se abre igual.
- **23, copias:** la de la limpieza (182 KB) y la de tus datos (40 KB) se comprimen con `C_EncodingUtil` del juego, solo si al
  volver a abrirlas quedan idénticas. Sus tamaños nuevos (87 y 10 KB) son un cálculo con zlib. «/alfa limpieza volver» y
  «Restaurar» la abren solas. Vence el mismo día de siempre (en la cuenta de Toxic, el 28/12).
- **18: la barra se pintaba dos veces en cada clic** que mostraba u ocultaba el «‹».
- **25: Talentos se armaba dentro de un `pcall`** y con «llenando» puesto: no podía soltar el cuadro en ningún punto.
- **26: abrir una ficha desde fuera medía dos veces la ficha anterior** y armaba la nueva en un solo cuadro.
- Los topes de `prueba_184_paginas` para Talentos (95) e Inicio (65) se quitaron: ahora valen los 40 de todas.

## Lo que no se alcanzó
- **15 (meta 16):** quedan 21-28 ms con PC x2 en el peor cuadro.
- **21 (memoria):** lo que se ve en el juego (72-77 MB) es lo vivo más la basura sin recoger. Lo vivo, medido en el banco: 24 MB de código
  compilado y 14-18 MB de datos y ventanas; en el juego, 51 MB al entrar. En una sesión había 21 MB de basura al salir. O sea que lo
  que hay que bajar es la basura, y la mayor de una sesión era la búsqueda de equipo (78 MB apartados): se bajó casi 5 veces. Lo que
  más aparta ahora es `Viaje/Buscador.lua:696` (119 MB en otra sesión), del frente de la flecha. Si con esto el total baja de
  60 solo lo dirá el juego.
- **22 (carga):** el juego de Toxic anotó 0,65 s y 1,12 s con la misma 1.9.0: depende de la PC en ese momento. Quitar los comentarios
  del código (3,5 de 13,8 MB) solo bajó 5 % el tiempo de lectura en el banco y dejaría el código publicado sin explicaciones: no se hizo.
  Leer lo guardado tarda unas 2,6 veces menos, pero abrir los precios se lleva casi todo lo ahorrado.
- La **primera** ficha de la sesión, que además arma la ventana y carga datos, todavía tiene cuadros de 41-46 ms con PC x2 (antes, uno de 180).

- El rastreador sale en el cuadro 4 después de entrar (antes, en el 3): el precio de repartir la entrada.

## Qué solo se ve en el juego
- Los ms de cada mejora con su PC, los MB y los segundos de carga.
- Que `C_EncodingUtil` funcione al salir en Forever: su documentación lo trae, pero no se ha corrido ahí. Si no, la copia queda como hoy.
- El tamaño del archivo después de entrar y salir una vez.
- Cómo se ve la ficha al abrirse: espera de 2 a 4 cuadros antes de aparecer.

## Para quien integra
- Se tocaron archivos de otros frentes: `Combate/Rotacion.lua`, `Mundo/MapaJuego.lua` y `Kit/Anuncio.lua` (reparto de la entrada y `N.Clic`).
- `N.Clic(boton, fn)` en vez de `SetScript("OnClick", fn)` para que un tirón diga qué botón fue.
- `Buscador.lua:696` (Alfa/Viaje) es lo que más memoria aparta por sesión: 119 MB en 57 minutos. No se tocó.
- Textos nuevos por traducir: ninguno. Las causas de los tirones son internas y van en español, como las de antes.

## Escenas que no pasan, y por qué
- `prueba_145_ux` y `prueba_156_ruido`: faltan las notas de la 1.9.1 en `Novedades.lua`, que pone quien integra.
- `prueba_150_carga_entrada` (tope de tiempo real, 734 ms): falla igual con el código de la 1.9.0 (935-1205 ms) y con este (1023-1290), con la
  prioridad baja y media PC. `prueba_170_optimo`, lo mismo: 11,9 s antes y 11,1 ahora, con espera de 8.
- `prueba_182_azar_flecha`: cortada a los 300 s sin acabar (el buscador de la flecha). No se comparó con la 1.9.0.
- 120 escenas que solo tocan estos archivos de paso no se corrieron; las cubre `tools/prueba.py` completo.

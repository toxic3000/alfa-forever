# Alfa - Mundo

Página **Mundo** de la ventana de Alfa (sección Mundo) y el **mapa de Alfa**: todo el mundo en un solo mapa con zoom, tus **marcadores** y un solo control para todo lo que se pinta. Interfaz hecha con el Kit (`docs/KIT.md`).

- **Mapa de Alfa** (`Ventana.lua`, una `K.Ventana` propia que no toca el mapa de Blizzard): rueda = zoom suave donde está el cursor; arrastrar = mover, con inercia al soltar rápido; doble clic = acercar; botones +, – y centrar en mí abajo a la derecha. Arriba: **buscar cerca** (lupa, solo si Alfa_Rutas publica `AlfaCerca.Menu`: vuelo, posada, banco, reparar, buzón, entrenadores, subasta...), tus marcadores, las capas, el modo limpio, el mapa del juego y el **engrane** (estilo del mapa y "Más opciones de Mundo"). Se mueve por la cabecera, cambia de tamaño por la esquina y recuerda las dos cosas. Abre centrado en tu zona. El marco sigue el estilo de Alfa (Alfa, Clásico WoW, Cristal): en Clásico WoW el mapa, el pie y el asa quedan dentro del borde del cuadro de diálogo.
- **El arte del mapa (1.5.0, `Lienzo.lua`, escrito de nuevo)**: el del juego y nada más. El mundo (947), cada continente (desde el zoom 1,12, con su orilla fundida hacia el mundo: `Media/Borde/borde-continente.tga`), las piezas de exploración de cada zona (desde el zoom 2,4) y el mapa de cada ciudad cuando llena parte de la vista (con una orilla redonda propia: `Media/Borde/borde-ciudad.tga`). Con «Más detalle» (`mundo.detalle`), el arte base de cada zona recortado a su tierra, **solo** si esta versión trae su máscara (`Territorios.lua` y `Media/Territorios/<zona>.tga`, que arma `tools/territorios.py` con la rejilla que mide Alfa en el juego, `/alfa mapas`); sin ellas, entre zona y zona se ve el continente. Una zona arma sus texturas la primera vez que se ve (3 por cuadro), sus archivos se piden 40 por cuadro, lo pedido junto aparece junto con un fundido y, si algo no llega en 2 s, aparece lo demás. Dos zonas que se tocan nunca comparten nivel de marco (sin parpadeo en las fronteras).
  - **El terreno (estilo de fábrica, de vuelta en la 1.5.0 como en la 1.4.6)**: `mundo.estiloMapa` = **"terreno"** (de fábrica) o **"clasico"**. Con terreno, al acercarte se ve el **suelo real del minimapa** (montañas, ríos, caminos, los mismos tonos), cosido sin costura: la capa `terreno` de `Lienzo.lua`, encima de las zonas y debajo de las ciudades (los mosaicos no traen el interior de las ciudades) y de nombres, etiquetas y pines. Del continente se pasa directo al terreno (las bases y piezas de las zonas no se pintan): el terreno entra cuando el arte del continente estaría a 1,5–1,8 píxeles por texel (`TERRENO_PX`) y el continente se va cuando el terreno ya llegó (la tapa; nunca a más de 2). **Tope de mosaicos**: el terreno entra solo si los de la vista con su margen caben en 400 (ya adentro, se va con más de 440); si no, el continente se queda hasta casi su techo (1,9–1,97 px por texel, `FORZADO`) y ahí entra sin margen; los que no se ven se sueltan con más de 440 cargados. Recorriendo rápido cada continente, el pico es de 599 mosaicos a 1365x768 y 530 a 1920x1080 (sin el tope: 1573 y 1212; `prueba_150_terreno.lua` paso 11 no lo deja crecer). Los mosaicos se colocan con el marco del continente en yardas (`N.Cliente.MarcoDeMapa`: lo medido con `/alfa mapas` o `C_Map.GetWorldPosFromMapPos`) y su rectángulo en 947, con la fórmula de la 1.4.6; se piden 40 por cuadro con su fundido, solo los de la vista, y se sueltan los lejanos. Cada uno se mete medio texel bajo su vecino (sin rayas) y los lados que dan a un hueco se funden hacia el agua de Alfa (`Media/Borde/borde-1..15.tga`, `tools/bordes.py`). En combate también llega (1.7.1), de 12 por cuadro (`POR_CUADRO_PELEA`): antes no se pedía y el mapa abierto en pelea era la pintura del continente, borrosa. El tono del terreno baja apenas y las ciudades encima van un poco más apagadas (`TONO_TERRENO`, `TONO_CIUDAD`). Clásico: el arte pintado de siempre, con las máscaras de abajo. Se elige en el engrane del mapa y en la página. La tabla de mosaicos (`TerrenoDatos.lua`) es de TerrainWorldMap (MIT, `LICENSE-TerrainWorldMap.txt`, `VENDOR.md`, `tools/terreno.py`).
  - **Zonas sin descubrir (1.5.0, `Exploracion.lua`)**: el juego solo dice lo que exploró este personaje; Alfa anota en la cuenta cada pieza que exploró cualquiera de tus personajes (`AlfaNucleoDB.mundo.piezas`) y con eso las enseña (en otro tono con «Reveladas con otro tono»). «Por descubrir» y el modo explorador usan lo mismo; una zona de la que Alfa no conoce nada que te falte no dice «completa».
- **Nitidez**: el zoom nunca agranda un texel a más de ~2 píxeles de la pantalla, según la mejor capa que hay donde acercas (`Lz.Densidad`: los mosaicos del terreno, el arte de la zona, del continente o del mundo; `Lz.DensidadMin` mira todo lo que queda a la vista). Al arrastrar no se aleja solo.
- **Tu camino (1.2.1, `Trayecto.lua`)**, entre el arte y los pines:
  - **La ruta de la flecha (1.5.0, dibujo propio)**: la de Alfa (`N.Viaje.Trazos`: cada tramo con sus puntos, la caminata por la red a pie de Alfa), con su estilo (`nav.lineStyle`: línea o puntos), su grosor (`nav.lineWidth`) y desde donde vas (el pedazo más cercano a ti, a 150 yd, nunca para atrás). Cada pedazo que cruza la ventana (más 40 unidades) es una línea con su contorno o una fila de puntos (texturas propias en `Media/Ruta/`, de `tools/bordes.py`). Los caminos se rearman solo cuando cambia la ruta (su versión) y lo que mide cada uno se guarda con esa versión (C51). Capa "Línea de la ruta" (`nav.routeLines`).
  - **El vuelo en grifo**: al elegir el destino (`TakeTaxiNode`, enganchado) se arma con sus escalas (`GetNumRoutes`, `TaxiGetNodeSlot`, los lugares de `N.Viaje.Nodo`); se dibuja por sus escalas desde que despegas (el juego te quita el control) hasta que aterrizas y se guarda por si haces /reload en el aire.
  - **El destino** con un aro que late (quieto con `ui.reduceMotion`) y, arriba a la izquierda, **la ficha**: a dónde vas, cuánto falta por el camino (`N.Viaje.Distancia`) y en tiempo (lo mismo que la flecha: `N.Viaje.Seguimiento().Remaining`; en el aire, lo que dura el vuelo según `N.Viaje.TiempoVuelo` menos lo que llevas). Clic: la vista se desliza hasta mostrar todo el camino (`V.VerCamino`).
- **Tú (1.2.1)**: tu flecha lleva una sombra que la despega del suelo, un halo, un aro del color de acento y un pulso que sale cada 2 s (`Mc.Latir`; quieto con `ui.reduceMotion`).
- **La tecla M** (`mundo.teclaM`, **encendida de fábrica**) abre el mapa de Alfa; en él, "Ir al mapa del juego" abre el del juego en la misma zona (con el abridor del cliente, `Compat.OpenWorldMap`: nunca en combate). En el mapa del juego, junto a la lupa, el botón **"Mapa de Alfa"** cambia al de Alfa (el del juego queda debajo: cerrarlo desde un addon lo contamina).
- **Marcadores** (`Marcadores.lua`, `Editor.lua`, `PanelMarcadores.lua`), guardados para la cuenta en `N.Datos("mundo").marcadores`:
  - **Poner**: en el mapa de Alfa, clic derecho o Mayús+clic; en el del juego, **Mayús+clic derecho** (`mundo.marcarEnMapaJuego`). Se abre su ficha: nombre, 13 íconos (huella, lobo, cofre, peligro, misión, mazmorra, raro, recurso, pesca, oro, comercio, posada, destino) y 10 colores del tema. "Guardar" o "Guardar y seguir".
  - **Ficha de uno tuyo**: clic en su pin (cualquier mapa) o en "Cambiar o borrar" de la lista: cambiarlo, compartirlo, borrarlo (con "Deshacer") o seguirlo.
  - **Seguir**: la flecha y la ruta del motor (`Nav.SetTarget` + `Nav.StartTrip`): al llegar, la flecha vuelve a la guía. Desde la ficha, la lista, Mayús+clic en el pin o el aviso al recibir uno. **Cualquier otro pin** del mapa de Alfa (mazmorras, vuelos, raros, misiones...): clic derecho → "Seguir (flecha y ruta)" o "Guardar como marcador". Ctrl+clic en el mapa de Alfa: la flecha y la ruta a ese punto, sin guardar nada. **Al empezar a seguir algo** (cualquiera de estas acciones, todas pasan por `Mk.SeguirPunto`) se llama a `N.EmpezarRuta()` del núcleo: se cierran el mapa y las ventanas de Alfa y se ve el rastreador. `AlfaMundo.SeguirPunto` / `SeguirMarcador` (desde otro módulo) no lo llaman: ese módulo decide.
  - **Lista**: botón de la huella en el mapa de Alfa (con buscador desde 7) y sección "Tus marcadores" de la página. Clic en uno: el mapa va hasta él.
  - **Compartir con el grupo**: mensaje de addon oculto (prefijo `AlfaMarca`, al grupo o la banda). Quien usa Alfa lo recibe en sus marcadores con tu nombre y un aviso para seguirlo (`mundo.recibirMarcadores`). En una instancia el juego no deja mandarlo: queda en espera y sale solo al salir. Las cuentas de prueba no pueden.
  - Se ven en el mapa de Alfa, en el del juego y en el minimapa: capas propias de `N.Pines` (1.4.9, `Pines.lua`: `mundo.marcadores`, `mundo.marcadoresMini`) con su grupo "Tus marcadores" en el control de capas. Son esenciales: el modo limpio las deja.
- **Zonas sin descubrir reveladas**, **coordenadas**, **niveles de zona**, **entradas de mazmorras**, **puntos de vuelo** y **barcos** (los tres últimos los trae apagados el motor: Mundo los enciende una sola vez, con `N.Datos("mundo").iniciado`, `.vuelos` y `.entradas`; si después los apagas, se quedan apagados).
- **Puntos de vuelo** (`viaje.vuelo` = `maps.taxiPins`, capa `maps.taxi` del motor, `Maps/TravelPins.lua`): los maestros de vuelo de tu facción y los neutrales, verdes si ya los conoces y ámbar con "?" si no; el nombre y los vuelos desde ahí al pasar el ratón. Entran en el mapa de Alfa desde el zoom 1,5 (el continente entero). Clic (o clic derecho): "Seguir (flecha y ruta)" o "Guardar como marcador". La misma capa sale en el mapa del juego; en el minimapa solo con "Iconos de viaje en el minimapa".
- **Entradas y salidas** (grupo propio en el control de capas):
  - **Entradas de mazmorras** (`viaje.mazmorras`, del motor): ícono de mazmorra o de banda, nombre y rango de niveles al pasar el ratón; clic: su página; clic derecho: seguirla. El motor no tiene datos de la salida ni de la piedra de encuentro de cada instancia.
  - **Salidas de zona** (`entradas.salidas` = `mundo.salidas`, `Entradas.lua`, 1.5.0): de la red a pie de Alfa (`src/Alfa_Viajes`, de CMaNGOS): cada tramo cuyos dos extremos caen en zonas distintas (lo dice el juego) es un paso; se busca dónde cruza la frontera y se pone un pin de cada lado, "Hacia <zona> (niv. x–y)", con una flechita hacia la otra zona. Se arman una vez, poco a poco, con la red ya armada (N.Viaje la arma la primera vez que alguien pide un camino o al abrir el mapa de Alfa).
  - **Barcos, zepelines y tranvía** (`viaje.barcos`, del motor): las dos puntas de cada viaje con su destino ("Barco a Menethil").
  - **Portales** (`entradas.portales` = `mundo.portales`): los portales a pie de la red de Alfa (`N.Viaje.Portales`) que llevan de un lugar del mundo a otro (las entradas de mazmorra no), "Portal a <zona>".
- **Un solo control de capas**: en la página (un grupo a la vez), en el botón de capas del mapa de Alfa, junto a la lupa del mapa del juego y dentro del menú de esa lupa.
- **Modo limpio**: un clic deja solo lo esencial (tú, tu grupo, tus marcadores y el siguiente paso de la guía) y al salir devuelve todo como estaba. 1.5.6: es de los **mapas**: lo que solo se ve en el minimapa no se toca, y la recolección sigue en el minimapa como la elegiste. El clic es una sola cosa para «Lo más usado» (`ALFA_CAMBIO_MASIVO`); la migración 10 repara lo que el modo limpio de antes dejó guardado.
- **1.5.6 (B3)**: el tope de pines del mapa de Alfa (320) se reparte: lo que sale siempre (destino, marcadores, prioridad alta) primero; luego cada capa a la vista tiene su parte (las chicas enteras, el resto igual entre las grandes) y, en cada una, lo más cerca del centro primero.
- **1.5.6 (R5)**: al cerrar el mapa la recolección armada se queda; la primera apertura arma por partes (N.Tarea) y crea a lo más 60 pines por cuadro; las piezas de un pin (brillo, aro, texto, insignia, flechita, nombre) nacen al usarse (`Pn.Parte`); quien ya usa el mapa tiene sus índices listos en un rato libre tras entrar (`V.PrepararEnLibre`).

## Comandos y tecla

- `/alfa mapa`: abre o cierra el mapa. `/alfa limpio`: cambia el modo limpio. `/alfa mundo`: la página.
- Tecla propia en Opciones > Teclado > Alfa ("Abrir o cerrar el mapa de Alfa", `Bindings.xml`).

## Ajustes (`mundo.*`)

`teclaM` (sí), `botonMapa` (sí), `menuMapa` (sí), `marcarEnMapaJuego` (sí), `recibirMarcadores` (sí), `estiloMapa` (`"terreno"` | `"clasico"`, terreno), `salidas` (sí), `portales` (sí), `vueloEnMapa` (sí), `grupo`, `nombres`, `detalle`, `ventana` (`{ ancho, alto }`), `limpio`, `antes` y `suprimidas` (lo que el modo limpio apagó), `capas.<id>` (capas de otros módulos). El resto son los del motor (`nav.*`, `qol.*`, `rares.*`, `maps.*`).

## Costo

- Arte: cada zona arma sus texturas la primera vez que se ve; las piezas de exploración se leen del juego y de lo aprendido (`Exploracion.lua`) solo al armar la zona. Las piezas de todas las zonas se aprenden una vez por sesión, una zona por cuadro, 20 s después de entrar (nunca en combate).
- Salidas: se arman una vez, en pedazos de 3 ms por cuadro (nunca en combate), con la red a pie de Alfa ya armada, y otra vez solo si cambia el tema.
- Mapa de Alfa quieto: el latido (10 veces por segundo) mueve solo tu flecha y tu grupo; los pines se recorren solo si alguna capa de N.Pines cambió (una tabla nueva en cada `Capa`). Los marcos de pines se reusan y solo se crean para los que caen en la vista. La ruta solo se rearma si cambia su versión.

## Contrato de capas (para otros módulos)

```lua
-- En su .toc:  ## OptionalDeps: Alfa_Mundo   (así Mundo carga antes)
if AlfaMundo and AlfaMundo.RegistrarCapa then
	AlfaMundo.RegistrarCapa({
		id = "recoleccion.mineria",       -- único; no puede ser uno de Mundo
		grupo = "Recolección",            -- "Guía", "Zonas", "marcadores"... caen en el grupo de Mundo
		nombre = "Minería",
		icono = "Interface\\...",         -- ruta o fileID (opcional)
		color = "quest",                  -- color del tema para teñir el ícono (opcional)
		ayuda = "Vetas en el mapa y el minimapa.", -- opcional
		activa = true,                    -- estado de fábrica
		esencial = false,                 -- true: se queda en el modo limpio
		minimapa = false,                 -- 1.5.6: true si solo pinta en el minimapa (el modo limpio no la toca)
		alCambiar = function(activa, guardada) end, -- al cambiar (y una vez al registrar, en el siguiente cuadro);
		                                  -- activa cuenta el modo limpio (los mapas), guardada es lo que elegiste
		                                  -- (1.5.6: lo que se copia en un ajuste propio y lo que ve un minimapa)
		pines = "otra.capa",              -- capa de N.Pines (o, si no la hay, de Alfa.Pins) que dibuja el mapa de Alfa (por omisión, el mismo id)
		zoom = 2,                         -- desde qué zoom se ven esos pines en el mapa de Alfa
	})
end
AlfaMundo.CapaActiva(id)        --> boolean (ya cuenta el modo limpio)
AlfaMundo.CapaActiva(id, "minimapa") --> 1.5.6: sin el modo limpio (que es de los mapas)
AlfaMundo.CapaGuardada(id)      --> 1.5.6: lo que elegiste (el interruptor)
AlfaMundo.GuardarCapa(id, on)   -- 1.5.6: cambiar tu elección desde otra página (como el interruptor del panel)
AlfaMundo.ActivarCapa(id, on)   -- (= PonerCapa) pedir el estado que ya manda no cambia nada
AlfaMundo.AlPrepararMapa(fn)    -- 1.5.6: fn() -> true si armó algo; corre en un rato libre tras entrar si usas el mapa
AlfaMundo.ModoLimpio(), AlfaMundo.PonerModoLimpio(on)
AlfaMundo.Capas()               --> { { id, grupo, nombre, activa, esencial }, ... }
AlfaMundo.Abrir(uiMapID?)       -- AlfaMundo.Alternar(), AlfaMundo.Cerrar()
```

`RegistrarCapa` devuelve el id, o `nil, error` sin ventana de error. El estado de fábrica es el `activa` de la primera vez que se registró (se recuerda); después manda lo guardado. Se puede registrar en cualquier momento: la página y los paneles se rearman solos. Si un módulo carga antes que Mundo puede dejar sus specs en `AlfaMundo = { pendientes = { spec, ... } }`. El estado se guarda en `mundo.capas.<id>`.

Ids de Mundo que se pueden consultar: `esencial.grupo`, `marcadores.mapas`, `marcadores.minimapa`, `guia.mapa`, `guia.ruta`, `guia.vuelo`, `guia.siguientes`, `guia.minimapa`, `guia.rutaMinimapa`, `misiones.disponibles`, `misiones.entregas`, `misiones.objetivos`, `misiones.minimapa`, `raros.mapa`, `raros.tesoros`, `raros.minimapa`, `raros.tesorosMinimapa`, `viaje.mazmorras`, `entradas.salidas`, `entradas.portales`, `viaje.vuelo`, `viaje.barcos`, `viaje.posadas`, `viaje.servicios`, `viaje.minimapa`, `viaje.serviciosMinimapa`, `zonas.descubrir`, `zonas.niveles`, `zonas.nombres`, `zonas.coordenadas`, `zonas.coordMinimapa`.

Lo que un módulo publica con `N.Pines.Capa` (`Pines.lua`: la reserva propia de Alfa) se ve en el mapa del juego y en el minimapa; en el mapa de Alfa se dibujan las capas que lista `Marcas.lua` (`CAPAS_MOTOR`, por su nombre) y la de cada capa registrada (su `id` o su `pines`) mientras está activa. 1.5.0: el mapa de Alfa ya no lee las capas del motor (`Alfa.Pins`). Lo que un módulo pinta con marcos propios sobre el mapa del juego no sale en el de Alfa.

## Marcadores (para otros módulos)

```lua
AlfaMundo.Marcadores()                  --> { { id, nombre, mapa, x, y, icono, color, de }, ... }
AlfaMundo.PonerMarcador({ mapa, x, y, nombre, icono, color }) --> id   (x, y: 0-100 del mapa)
AlfaMundo.SeguirMarcador(id)            -- la flecha y la ruta del motor hasta él
AlfaMundo.SeguirPunto(mapa, x, y, nombre) -- lo mismo a un punto cualquiera, sin guardarlo
```

## Para verificar en el juego

1. **M** abre el mapa de Alfa centrado en tu zona; M otra vez lo cierra. "Ir al mapa del juego" abre el del juego en la zona que veías y cierra el de Alfa. En el mapa del juego, "Mapa de Alfa" (junto a la lupa) abre el de Alfa encima. Apagar "Abrir el mapa de Alfa con la tecla del mapa": M vuelve a abrir el del juego.
2. Zoom con la rueda y con +/–, suave y sin tirones; arrastrar y soltar rápido: sigue un poco y se frena; "centrar en mí" se desliza hasta ti.
3. Clic derecho en el mapa de Alfa: la ficha junto al cursor, el nombre listo para escribir; elegir ícono y color; Enter guarda. El pin sale en el mapa de Alfa, en el del juego (abrir la zona) y en el minimapa al acercarte, con su aro de color.
4. Mayús+clic derecho en el mapa del juego: la ficha de un marcador nuevo, y el mapa **no** se aleja. El clic derecho solo sigue alejando. Sin "acción bloqueada" al abrir el mapa del juego en combate después.
5. Seguir (ficha, lista o Mayús+clic en el pin): la flecha y su ruta (vuelos, barcos) van al marcador; al llegar, la flecha vuelve a la guía. "Dejar" en la lista la devuelve antes.
6. Clic derecho en una entrada de mazmorra o un maestro de vuelo del mapa de Alfa: "Seguir (flecha y ruta)" y "Guardar como marcador".
7. Compartir con alguien del grupo que use Alfa: le llega el aviso con "Seguir" y el marcador con tu nombre. Dentro de una mazmorra: dice que sale al salir, y sale.
8. Borrar uno: el aviso con "Deshacer" lo devuelve. "Borrar todos" pide confirmación.
9. Panel de capas (mapa de Alfa y junto a la lupa): cada interruptor apaga y enciende lo suyo en los dos mapas y en el minimapa, también "Tus marcadores". Modo limpio: quedan tú, tu grupo, tus marcadores y la guía.
10. Con la interfaz de mando (gamepad) no aparecen botones ni manejadores de Alfa en el mapa del juego.
11. (1.5.0) Acercar en Vallefresno y en Durotar: el arte del continente y luego el de cada zona entran con un fundido, sin rayas; las ciudades con su orilla redonda; nunca un hueco ni un cuadro verde. Sin la fila «Estilo del mapa» en la página ni en el engrane.
12. El zoom se detiene antes de pixelarse.
13. Estilo de Alfa en Clásico WoW y en Cristal: el marco del mapa se ve con ese estilo y el mapa no tapa el borde.
14. Puntos de vuelo en un personaje nuevo: salen verdes los conocidos y ámbar con "?" los que faltan, solo los de tu facción y los neutrales; el nombre al pasar el ratón; clic: "Seguir (flecha y ruta)".
15. Salidas de zona: al acercarte a una zona, flechas en sus bordes ("Hacia Vallefresno (niv. 18–30)") que apuntan hacia la otra zona; clic: seguirla. Portales: el de Darnassus a Rut'theran (alianza). Barcos con su destino.
16. Con Alfa_Rutas que publica `AlfaCerca.Menu`: la lupa de la cabecera abre "lo que hay cerca"; sin él, la lupa no aparece.
17. (1.5.0) Con otro personaje que ya exploró una zona: «Zonas sin descubrir» la enseña completa (lo no explorado en otro tono) y «Por descubrir» marca sus rincones. Un personaje nuevo sin alts: el mapa como el del juego.
18. (1.2.1) Con un paso de la guía activo, abrir el mapa: la línea de la ruta desde tu flecha hasta el destino, el destino latiendo y arriba a la izquierda la ficha (nombre, distancia, tiempo). Caminar: la línea empieza donde vas y la distancia baja. Clic en la ficha: el mapa muestra todo el camino. Apagar "Línea de la ruta" en las capas: se va.
19. (1.2.1) Tomar un vuelo con escalas y abrir el mapa en el aire: la línea del vuelo por donde vuela el grifo, desde ti hasta donde aterrizas; la ficha dice "En vuelo a ..." con el tiempo. `/reload` en el aire: sigue. Al aterrizar: se va. Apagar "Tu vuelo en el mapa": se va.
20. (1.2.1) Tu flecha se ve en la nieve de Dun Morogh y en la arena de Tanaris, con su aro y su pulso; con "Menos movimiento" el pulso queda quieto.

# La Enciclopedia «más lenta» de la 1.6.2 (10/12/2026)

Al cerrar el botín, `prueba.py` falló en `prueba_156_datos` (R2): «la lista de objetos tardó 56 cuadros
en salir» (tope 45). Toxic pidió buscar qué de la 1.6.2 la hizo más lenta.

## Lo que se midió

Cuadro en que sale la lista, varias corridas una a la vez (`prueba_156_datos`, R2):

| Código | Corridas | Media |
|---|---|---|
| 1.6.1 publicada | 49, 39, 52, 51 | 47,8 |
| `8e93934c` (1.6.2 antes del último commit) | 49, 32, 48, 48 | 44,2 |
| Hoy (1.6.2 + botín) | 50, 52, 47, 51 | 50,0 |

**No era la 1.6.2**: la 1.6.1 publicada falla igual. El número se mueve ±10 entre corridas (los cuadros
dependen del tiempo real de la máquina) y en la batería, con 8 pruebas a la vez, llegó a 56.

Quién gastaba el cuadro de fondo mientras se armaba la lista (`tools/banco/analisis170_tarea.lua`):
la Enciclopedia ~300 ms, la búsqueda de la flecha ~150 ms, el índice de raros y peligros (`Peligros.lua`)
~80 ms y el de servicios (`Servicios.lua`) ~50 ms.

## La causa

En el banco todo marco nace a la vista, también `WorldMapFrame`: para Alfa el mapa del juego estaba
**abierto**, y sus índices (que solo corren con un mapa a la vista) seguían como si lo estuvieras
mirando. En el juego el mapa empieza cerrado. Las herramientas de medida (`perfil.lua`,
`medir_entrada.lua`, `paridad.lua`) ya lo cerraban; R2 no.

Con el mapa cerrado, como en el juego: **24-28 cuadros** con el código de hoy y con el de antes (tope 45).

## Lo que se arregló

1. **La prueba**: R2 cierra el mapa del juego antes de medir (`prueba_156_datos.lua`).
2. **Lo de fondo cede a la ventana que abriste** (mejora real, salió de la misma medida): el mapa se arma
   sus índices «en un rato libre» (`V.PrepararEnLibre`, 40 s después de entrar si usas el mapa) y, una vez
   empezados, seguían ~2 ms de cada cuadro de 8 aunque abrieras la Enciclopedia. Ahora:
   - `N.Tarea.Urgente(clave)` (Reloj.lua): una ventana que el jugador abrió se está armando. Vale 2 cuadros
     (`N.Tarea.URGENTE_CUADROS`), en cuadros y no en segundos: no depende de los cuadros por segundo.
   - `N.Tarea.Cede()`: lo que se arma en un rato libre con el mapa cerrado (raros y peligros, servicios,
     colores de misiones) espera y vuelve a mirar a los 0,25 s.
   - La Enciclopedia lo dice en cada pedazo mientras está abierta (`Alfa_Enciclopedia/Base.lua`, `tick`).

   `prueba_170_ceder.lua`: con los índices de un rato libre armándose, la lista sale en el cuadro 49 en vez
   del 68, ellos gastan 0 pedazos mientras (antes 194 + 108) y al terminar la Enciclopedia acaban solos.
   Falla con HEAD.

## Pendiente

- Que `WorldMapFrame` nazca escondido en todo el banco (`tools/banco/api.lua`), como en el juego. Hay
  pruebas que lo abren y cierran a mano (`prueba_130/131_rutas`, `galeria142`); cambiarlo para todas pide
  correr la batería entera y revisar cada una.
- Otras ventanas que se arman a la vista (Comercio, Bolsas) pueden usar `N.Tarea.Urgente` igual.

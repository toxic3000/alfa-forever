# Enciclopedia (1.7.1): de vuelta en el menú, lo que sueltan los enemigos por zona y búsquedas personalizadas

Pedido de Toxic (11/12/2026): «¿en dónde quedó lo de enciclopedia?», «Sí, regrésala» y «que incluya mejoras, así como
drop de ítems de los enemigos por zonas y búsquedas personalizadas». Todo medido en el banco (`dist171-coord`); nada se ha
visto todavía en el juego.

## Lo que se sabía (H) y lo que se supuso (I)

| | Hecho | Interpretación |
|---|---|---|
| H1 | La 1.5.9 sacó la Enciclopedia del menú y prometió un enlace en «Mis misiones» que nunca se puso | Quien no sabe el comando no la encuentra: no era menos ruido, era una pérdida |
| H2 | El paquete del botín (1.7.0) tiene 4 611 criaturas, pero ninguna lista de quién vive en qué zona | El dato «qué cae aquí» no existía; había que abrir criatura por criatura |
| H3 | Los filtros se perdían al cerrar, y la barra de Objetos tenía 9 controles a la vista | Repetir una búsqueda costaba volver a armarla; y casi nadie usa los nueve a la vez |
| H4 | Lo nuevo de Forever no está en las bases | Solo se sabe cazando: lo que abre el jugador tiene que contar |

## Los cinco modelos

- **El mapa no es el territorio (Korzybski):** los % salen de bases del juego clásico, no de Forever. Por eso la ficha dice que
  son aproximados, cuenta lo que viste tú, y la primera vez que una zona trae su botín en el juego queda marcado solo en
  `/alfa confirmar` (`enciclopedia.zona`, con la cifra).
- **Explicarlo simple (Feynman):** la pregunta es «¿qué cae aquí y a quién mato?». Cada fila contesta eso: el objeto, la
  criatura, cuántas hay en la zona y su %. Nada de tablas.
- **Segundo orden (Marks):** ordenar solo por % manda a cazar una criatura que sale una vez, o a una muy fuerte. La que se
  recomienda pesa su % por cuántas hay (hasta 5) y baja a un cuarto si está muy por encima de tu nivel. «Lo que más deja
  primero» pesa igual: en la primera foto ganaba la seda de una criatura que sale una vez, y con eso no se hace oro. Más filtros eran más
  ruido: se ven los cinco más usados y los demás en «Más filtros»; uno puesto siempre se ve.
- **Al revés, ¿cómo falla? (Munger):** (1) un guardia amigo como enemigo: pasó y lo encontró la prueba, abajo; (2) un tirón al
  juntar una zona grande: va en pedazos; (3) una lista vacía sin explicación: dice por qué y qué hacer; (4) lo de misión
  arriba de todo con 100 %: va al final; (5) cargar datos en combate: nunca, espera a que termine.
- **Círculo de competencia (Buffett):** lo que cae al azar en todas partes no sale como «de esta zona», porque no es de ella. Y
  lo que Alfa no conoce (una zona de Forever donde no has cazado) lo dice en vez de inventar.

## Lo que se hizo

| # | Mejora | KPI (base → ahora) | Prueba |
|---|---|---|---|
| E1 | Enciclopedia es la tercera pestaña de Misiones. El menú sigue en siete nombres | Encontrarla sin saber el comando: imposible → **2 clics** | `prueba_171_enciclopedia` |
| E2 | Filtro **Zona** en Objetos y en PNJ: 46 zonas y 26 mazmorras y bandas, o «Donde estoy», que cambia contigo | Zonas con su botín a la mano: 0 → **72**. Saber qué cae donde estás: criatura por criatura → **2 clics** | `prueba_171_botin_zona` |
| E3 | Orden **Lo que más deja primero** (valor × probabilidad), **Cae X % o más** y calidad **o mejor** | Filtros por probabilidad: 0 → **2** | idem |
| E4 | **Mis búsquedas:** guardar lo que buscas con un clic (hasta 20, por cuenta, con su nombre puesto solo) y cuatro ya hechas | Repetir una búsqueda de 4 filtros: 4 menús → **2 clics** | idem |
| E5 | La ficha de una zona dice lo que sueltan sus enemigos y quiénes son (los que puedes cazar, primero), con «Todo lo que cae aquí» | Secciones de botín en la ficha de una zona: 0 → **2** | idem |
| E6 | `/alfa botin zona` y `AlfaEnciclopedia.BotinZona(ref)` para otros módulos | — | idem |

Las cuatro ya hechas: «Lo que cae donde estoy», «Lo que más deja donde estoy», «Mejoras para mi nivel» (verde o mejor, que
puedes usar y sueltan los enemigos) y «Enemigos de donde estoy». También están a un clic en la página de la Enciclopedia.

## Cómo

- **El dato** (`tools/botin.py` → `src/Alfa_Datos_Botin/Zonas.lua`, 27 KB): cada enemigo, en qué zona está y en cuántos puntos,
  de VMaNGOS; CMaNGOS solo para lo que la primera no pone. Sin eventos ni guardias. Va en el paquete a pedido: no pesa al entrar.
- **El lector** (`Alfa_Nucleo/DatosBotin.lua`): `AD.EnemigosDeZona(ref)` (un `uiMapID`, o `"m36"` para una mazmorra) y
  `AD.ZonasConEnemigos()`. Suma las criaturas de Forever que cazaste y viste en esa zona.
- **La zona** (`Alfa_Enciclopedia/BotinZona.lua`): voltea el botín por objeto, en pedazos, y guarda las últimas tres zonas.
- **Las búsquedas** (`Alfa_Enciclopedia/Busquedas.lua`): `N.Datos("enciclopedia").busquedas`. «Donde estoy» se guarda así, no como
  la zona de ese día.

## Lo que encontró la prueba

- **Un guardia de Ventormenta salía como enemigo.** CMaNGOS no trae la tabla de bandos, así que todo lo suyo parecía
  hostil. Ahora las dos bases usan la de VMaNGOS, y la primera que conoce a una criatura decide: 3 006 pares → 2 612. El
  mismo hueco estaba en los grupos del plano de mazmorra; ahí no cambió ningún dato.
- La etiqueta «Horda» en una fila elegida quedaba en 4,43:1 de contraste (mínimo 4,5): ahora tiene un rojo más claro.

## Medidas (banco)

| | ms |
|---|---|
| Juntar Los Baldíos, la más grande (188 enemigos) | 18 en total, en pedazos; el más largo, 9 |
| Abrir la lista ya filtrada y ordenada por dinero | 14–20, con tu clic |

## Para mirar en el juego

1. Misiones > Enciclopedia > «Lo que cae donde estoy»: ¿los nombres y las criaturas son los de esa zona?
2. Con el escaneo de la subasta al día, «Lo que más deja donde estoy»: ¿el orden tiene sentido?

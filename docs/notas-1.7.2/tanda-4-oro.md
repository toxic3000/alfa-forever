# 1.7.2, tanda 4: oro (42, 43 y 46)

Textos nuevos: `textos4-oro.json` (13, siete idiomas; el inglés ya está en cada `Textos.lua`). Falta pasarlos a `textos/` y correr
`textos.py fuente` y `generar`. Cuatro textos de antes ya no se usan (los pasos viejos del tranvía, del cuadro y de la Enciclopedia, y
la pregunta «¿Salen dos líneas de Alfa como mucho…»).

## 42. Las dudas de `/alfa confirmar` se contestan jugando

**Base.** El plan decía 10 pendientes. Lo guardado en el juego (sesión del 11/12 con la 1.7.1; la 1.7.2 aún no se juega) dice: 13 dudas
registradas, 2 contestadas, 2 que no tocan a ese personaje y **9 pendientes, 5 de ellas pidiendo que hiciera algo**.

**Ahora.** Con esos mismos datos: 7 al entrar y, tras una noche normal simulada (24 cuadros, 10 botines, 20 misiones, ninguna
mazmorra ni tranvía), **quedan 4 y solo 1 pide algo**. Con la versión anterior, la misma noche deja 9 y 5.
**No llega a 3 con cualquier noche:** hace falta además entrar a una mazmorra por su puerta, tomar el tranvía o acabar una vuelta de oro.

| Duda | Antes | Ahora |
|---|---|---|
| `comercio.comision` | contestada: sí | igual |
| `ligera.fondo` | contestada: no (16,5 ms, «hacer:mirar») | se mide sola otra vez con 20 min de la 1.7.2 |
| `comercio.desencantar`, `manada.lobos` | no tocan (sin Encantamiento, sin hermandad) | igual; el censo espera a que llegue la lista de la hermandad |
| `ruido.cuadro` | lo decía el ojo | se marca sola: Alfa cuenta sus renglones en 20 cuadros (4 de objeto, 4 de criatura, 1 con Mayús); dos mal = «no» |
| `enciclopedia.zona` | había que abrir la lista y opinar | se marca sola al abrir 8 botines: ¿está cada criatura en la lista de su zona? (7 de cada 10) |
| `manada.gruposJuego` | pedía buscar en la ventana del juego | pregunta por todas tus misiones y las junta entre sesiones: ninguna de 15 = «no». Si una deja, pide la búsqueda como antes |
| `rutas.tranvia` | pedía ir con la flecha | se marca sola en cualquier viaje en tranvía, con flecha o sin ella |
| `mazmorras.coincide` | sola, al visitar una mazmorra | igual |
| `ruido.vueltaOro` | un solo «no» bastaba | las tres últimas, y un «no» pide dos (punto 43) |
| `mazmorras.plano` | lo dice el ojo | **igual: solo tú sabes si se entiende sin paredes** |
| `comercio.escaneo` | pedía dos escaneos con 15-30 min entre ellos | **fuera de la lista**: los dos de Toxic llegaron a las 21,8 y 27,5 h; nadie los hace así jugando. Si alguna vez falla con los 15 min cumplidos, sale como «no» |
| `mazmorras.lugar` | pendiente aparte | **fuera de la lista**: se contesta en la misma visita que `mazmorras.coincide`; sale cuando la sonda la vio |

Además, lo que solo se ve a media sesión ya no se pierde: se repasa al recoger botín, cada 10 min como mucho y nunca en pelea (antes,
solo al minuto de entrar o al abrir la lista).

Piezas: `callado = true` y `N.FaltaProbar(id)` (`Alfa_Nucleo/Confirmar.lua`), `B.AlPintarGlobo` (`Base/Ganchos.lua`; se apaga al saberse),
`N.Viaje.TUNEL`. Prueba: `prueba_172_confirmar.lua` (8 pasos).

**Sin comprobar en el juego:** los renglones del cuadro y el túnel (mapa 369, andenes) se probaron con los del banco.

## 43. La vuelta de oro: lo prometido, lo ganado y por qué se cortó

**Base.** Guardaba lo prometido por hora, lo calculado, lo ganado y los minutos, pero no por qué acabó. Un rato lejos del teclado contaba
como caza: 25 min cazando y 15 quieto salían «ganaste el 50 % de lo calculado». Y la cifra nunca cambiaba.

**Ahora,** cada vuelta (`AlfaRuta.Hacer.VueltasOro()`, las 20 últimas) guarda también:

- `corte`: `hecha`, `dejada` (Terminar), `pestana` (la ✕) u `otra` (otra ruta encima). Solo una `hecha` sirve para medir;
- `quieto`: los ratos de 2 min o más sin moverte, sin pelear y sin que entre oro. No cuentan como caza: la misma vuelta da 100 %;
- `crudo`: el cálculo sin ajustar, y `nv`, tu nivel.

**La cifra aprende** (`VueltaOro.Factor()`, la usa `Oro.Mejor`): de las últimas 6 vueltas que sirven, a menos de 8 niveles del tuyo, con el
cálculo como si fuera una vuelta más, y nunca menos de la mitad ni más del doble. Sin vueltas no cambia nada.

| Si tus vueltas dan la mitad | 1.ª | 2.ª | 3.ª | 4.ª | 5.ª | 6.ª | 7.ª |
|---|---|---|---|---|---|---|---|
| promete de más, antes | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| promete de más, ahora | 100 % | 50 % | 33 % | 25 % | 20 % | 17 % | 14 % |

Con /reload a la mitad y diez horas fuera: 5 500 de 5 500 de cobre, 25 de 25 min, y los 5 min quieto de antes siguen contados.

Lo ajustado también llega a «Conseguir oro» y a «¿comprar o juntar?», que usan la misma cifra. No hay textos ni avisos nuevos en la
vuelta. Prueba: `prueba_172_vuelta_oro.lua` (7 pasos, con /reload).

**Lo que falta:** el ±30 % solo lo dirá el juego. No hay todavía ninguna vuelta real con qué medirlo.

## 46. El escaneo de la subasta

**Con franqueza: el `pairs` de `Subasta.lua:141` no era una falla.** Recorría una tabla propia del escaneo, que nadie más tocaba. Al
revisarlo salieron tres que sí lo eran, y se arreglaron:

- cerrar la subasta a media lectura decía «Escaneo completo» y lo marcaba como de hoy, con media lista;
- si el juego fallaba al leer un renglón, se perdía todo lo leído;
- si la lista crecía mientras se leía, lo nuevo se quedaba fuera (3 000 de 3 800).

Ahora, si se corta, guarda lo leído sin subir precios de hoy, lo dice y no lo da por completo. Prueba: `prueba_172_escaneo.lua` (8 pasos;
12 fallas con lo de antes).

**El mismo patrón en lo demás:** 4 sitios en el código (`DatosPropios.lua:3232`, `Llevar.lua:376`, `MotorFlecha.lua:370` y `Subasta.lua`).
Se corrieron 305 escenas con un vigía que avisa si una tabla cambia mientras se recorre y se cede: **ninguna cambió**.

**`tools/trampas.py` lo vigila:** ahora reconoce todas las formas de ceder del proyecto y `in next,`, y no acusa a una tabla que nació
vacía en la misma función. 11 casos de prueba bien; el código da 0 trampas y 0 aceptadas. Lo que no ve: una tabla local que se le pasó a
otra función que la cambia.

## Archivos fuera del encargo (cambios chicos)

- `motor/Alfa/Base/Ganchos.lua`: 4 líneas, avisa a quien mira los cuadros.
- `motor/Alfa/Viaje/Seguir.lua`: 1 línea, `V.TUNEL`.
- `src/Alfa_Rutas/Hacer.lua` (por qué se cortó, el cálculo sin ajustar) y `src/Alfa_Rutas/Oro.lua` (2 líneas, el ajuste).
- `src/Alfa_Rutas/MotorFlecha.lua:370`: solo un comentario.
- `src/Alfa_Manada/Censo.lua` y `GruposJuego.lua`, `src/Alfa_Mazmorras/Brujula.lua`, `src/Alfa_Enciclopedia/BotinZona.lua`: sus sondas.

Memoria al entrar: 55,9 MB (tope 56,36), igual que antes.

## Qué mirar en el juego

1. Juega normal un rato y abre `/alfa confirmar`: «El cuadro de un objeto y de una criatura», «Lo que sueltan los enemigos de tu zona» y «El buscador de
   grupos del juego» deben haberse marcado solas, con su dato. Pasa el ratón una vez con Mayús.
2. En una mazmorra, abre el plano y contesta si se entiende sin paredes: es la única que necesita tu ojo.
3. Haz una vuelta de oro entera y termina vendiendo. La lista dirá qué parte de lo calculado ganaste; la segunda debería prometer algo más
   cercano.

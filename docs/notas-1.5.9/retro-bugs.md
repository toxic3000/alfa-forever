# Retrospectiva «fallas»: qué se rompió o se perdió de la 1.4.6 a la 1.5.8

Medido el 07/12/2026 con la 1.4.6 y la 1.5.8 tal como se publicaron, con un guerrero humano nivel 35 y una copia de tus datos.
No se cambió nada de Alfa. Aquí no se repite lo del candado (ya se está arreglando), ni lo de `retro-menu.md` (entregar, oro, el
menú, el buscador), ni lo de `retro-calma.md` (mensajes, el lobo, el peligro).

## En corto

- **Tu sensación es correcta y tiene explicación.** En la 1.5.0 se rehízo el motor y se quedaron fuera cosas de todos los días.
  No truenan: **se quedan calladas**. En tu archivo no hay ni un error anotado con la 1.5. Haces clic, o dejas un ajuste
  prendido, y no pasa nada.
- **La peor:** Alfa dejó de **tomar y entregar solo las misiones de tu guía**. La 1.4.6 lo hacía al hablar con el personaje.
- **La segunda:** tu guía 30–40 empieza pidiéndote **una capa que solo hace un peletero**. Parece que la marcaste a mano para
  salir de ahí.
- **La tercera:** hay **unos 20 ajustes que no hacen nada**. Tú tienes cambiados 5 de ellos.
- Para la versión estable haría **siete arreglos, casi todos chicos**: los números 1, 2, 3, 4, 5, 6 y 8 de la tabla. Los demás
  pueden esperar.

---

## 1. Fallas confirmadas

De la que más estorba a la que menos.

| # | Qué haces | Qué pasa en la 1.5.8 | Qué debería pasar | Arreglo | Riesgo |
|---|---|---|---|---|---|
| **1** | Hablas con quien te da o te recibe una misión de tu guía | **Nada: la tomas y la entregas tú.** Los dos interruptores de la guía están prendidos y nadie los obedece. Con «Aceptar y entregar todas las misiones» prendido (como lo tienes) sigue igual: se aparta justo de las de la guía, y las otras las entrega pero no las toma | Se toma y se entrega sola, como en la 1.4.6; Mayús para que no | Chico a mediano | Medio: son ventanas del juego, hay que probarlo jugando |
| **2** | Empiezas la guía 30–40 de la Alianza | En la de humano, casi lo primero que pide es una capa de peletería (misión 565). Si no eres peletero, te atoras. Las otras 4 guías de la Alianza la piden más adelante; en la Horda, 5 guías piden una poción de alquimia (misión 515) | Que lo que solo fabrica un oficio sea opcional | Chico | Bajo |
| **3** | Cambias un ajuste de Guía o de Misiones | **Unos 20 no hacen nada** (lista abajo), y unas 10 preguntas de la configuración inicial tampoco. Los 5 que tú cambiaste: saltar las grises, seguir solo al terminar, ir a la zona recomendada, avisar de misiones que se pierden y compartir horarios de barcos | Quitar los que sobran y revivir tres: saltar las grises, seguir solo con la siguiente guía y poder apagar «Mientras estás aquí» | Chico quitarlos; mediano revivir los tres | Bajo |
| **4** | Bolsas llenas: tocas dos veces el botón de hacer lugar | Si lo que propone no es gris, **el segundo clic no hace nada**. Y si es gris, lo deja en tu cursor aunque el globo dice «Dos clics para tirarlo» | Que el segundo clic siempre responda y el globo diga la verdad | Chico | Bajo |
| **5** | Planeas un viaje largo con misiones listas aquí | Ya no te dice «antes de irte, entrega estas» (solo con el maestro de vuelo o la piedra). El aviso de camino peligroso revisa una vez, a veces antes de que la ruta exista | Que los dos revisen cuando la ruta queda lista | Chico | Bajo |
| **6** | Subes de nivel y tienes hechizos por aprender | El recordatorio del instructor casi no sale: solo en ciudad y si ya lo visitaste con Alfa. Y después del nivel 20 la guía nunca te manda a entrenar ni a comprar | El recordatorio, al subir. Lo de la guía, en otra versión | Chico | Bajo |
| **7** | Buscas algo por su nombre en la Enciclopedia | Muchas cosas **no salen**: tarda hasta 20 minutos con la ventana abierta en aprenderse los nombres, y **los olvida al salir** | Que los recuerde entre sesiones. La 1.4.6 los encontraba al instante | Mediano | Medio: cuidar la memoria |
| **8** | Buscas las misiones de tu clase (el arma del guerrero, por ejemplo) | Ni te las ofrece ni vienen en la guía: de 20 a 50, un guerrero humano tiene **cero**. La 1.4.6 traía 81 guías de clase y te avisaba | Un aviso al nivel que toca y un «Llévame». Alfa ya sabe cuáles son | Mediano | Bajo |
| **9** | Juegas las misiones propias de Forever | La 1.4.6 conocía **972**; la 1.5.8, **ninguna**. Por eso la guía rellena con cacería: humano 30–40, el 25 % del tiempo; **40–50, el 52 %**; 50–60, el 41 % | Aprenderlas jugando, entre todo el clan (ya se puede, pero apenas empieza) | Grande | Bajo |
| **10** | Abres el mapa de una zona que no has pisado | **Hay niebla**, aunque el ajuste diga «Reveladas»: solo enseña lo que ya pisó otro personaje tuyo. La 1.4.6 revelaba todo | Revelar todo, leyendo las piezas del mapa del juego instalado | Mediano | Bajo |
| **11** | Haces la guía en grupo | Ya no espera a tu compañero ni te dice que va pasos atrás | Como en la 1.4.6, o quitar lo que queda | Mediano | Medio |
| **12** | Detalles sueltos | «Acomodar» ofrece mover «Tus instancias», que ya no existe. El engrane de «Líneas de ruta» desapareció, y con él el grosor y el color | Quitar lo primero; devolver o quitar lo segundo | Chico | Bajo |

**Mientras se arregla el 1:** apaga «Aceptar las misiones de la guía» y «Entregar las misiones de la guía», y deja prendido «Aceptar y
entregar todas las misiones». Suena al revés, pero así sí las toma y las entrega (probado en el banco, no en el juego).

**Por qué creo que el 2 te pasó a ti:** en tu archivo, las cuatro metas de esa misión están marcadas a mano, y después cerraste la
guía en el paso 63 de 357.

### Los ajustes que no hacen nada (número 3)

| Están en | Cuáles |
|---|---|
| Guía, «Mientras estás aquí» | El interruptor (no se apaga nunca), qué tan cerca, también entregas cercanas, cuánto desvío, vuelos por los que pasas, sonido, la tecla del paso |
| Misiones | Cerrar lo que la guía no toma · Avisar de misiones que se pierden · Saltar las grises · Si abandonas una misión de la guía |
| Guía, automático | Al terminar una guía · Dónde seguir · Morir a propósito · Recordar al instructor · Ofrecer las misiones de clase |
| Otros | Compartir horarios de barcos · Puntos por el camino · Sonido de misiones de clase · Esperar a Spoken |

Quitarlos también ayuda a tu «menos es más»: son 20 perillas menos, y nadie pierde nada.

### Dónde está cada una (para quien lo arregle, v1.5.8)

| # | Archivo y línea |
|---|---|
| 1 | `src/Alfa_Comodidades/Misiones.lua:67-80` (`motorAcepta`, `motorEntrega`: ceden a un motor que ya no existe) y sus salidas en 354, 382, 398, 414-418 y 451-454. El único `AcceptQuest` del addon es el de la 375. `ruta.soloRuta` viene prendido. Escena: `analisis159_bugs_misiones.lua` (1.5.8: 0 tomadas y 0 entregadas; 1.4.6: 1 y 1) |
| 2 | `tools/guias.py` (al generar) o, mejor, `src/Alfa_Rutas/MotorPasos.lua:~560` (`estadoObjetivo`, al leer): **no regenerar las guías por esto**, hoy pasan el tope de cacería. Escena: `analisis159_bugs_fabrica.lua` |
| 3 | `motor/Alfa/UI/Options.lua` 461, 480-506, 578, 598-602, 612, 619-629, 694, 767 y 936; preguntas en `src/Alfa_Bienvenida/Pasos.lua:182-233`; `motor/Alfa/UI/Interfaz.lua:46-52` los registra sin que nadie los lea. «Mientras estás aquí»: `Rutas/Rastreador.lua:1183` y 150 yardas fijas en `MotorFlecha.lua:401` |
| 4 | `src/Alfa_Comodidades/EspacioBolsas.lua:334`: revisa con `sirve(info, j.bolsa, j.ranura)` sin avisar que la propuesta vino de Bolsas (`j.deBolsas`). Escena: `analisis159_bugs_lugar.lua` |
| 5 | Nadie emite `ROUTE_CHANGED`: `Rutas/SalirZona.lua:148`, `Peligro.lua:370-376`, `Grifo.lua:295`, `Viaje.lua:413`. Hay que oír `ALFA_VIAJE_RUTA` (`motor/Alfa/Viaje/Seguir.lua:357`). Va junto con el peligro de `retro-calma.md` |
| 6 | Nadie emite `TRAIN_DUE` ni `CLASS_TRAINED`: `src/Alfa_Inicio/Recordatorios.lua:474-481`; `G.Entrenar` (`Rutas/MotorFlecha.lua:380`) no tiene quien la llame; queda el de ciudad (824) |
| 7 | `src/Alfa_Enciclopedia/Nombres.lua:24-29`, `Base.lua:182, 194`, `Nucleo/DatosPropios.lua:3274`. Son 17 718 objetos a 15 por segundo. Ya estaba anotado en `notas-1.5.6/analisis-economia-mundo.md:293` |
| 8 | Nadie dispara `CLASS_TOAST` ni `CLASS_CARD`: `src/Alfa_Inicio/AvisosMotor.lua:199`, `Builds/Avisos.lua:312`, `motor/Alfa/Core/Reemplazos.lua`. El dato está en `AlfaDatos.Mision(q).clases`; `tools/guias.py:1437` (`con_clase`) solo mete las cercanas |
| 9 | `tools/aprende.py` y `src/Alfa_Nucleo/Aprende.lua`. No se pueden tomar de la 1.4.6 (`docs/LEGAL.md`) |
| 10 | `src/Alfa_Mundo/Exploracion.lua:1-25`, `InfoMapa.lua:144-170`, `Lienzo.lua:442`, `Descubrir.lua:87-126`; el texto que lo promete, en `Mundo.lua:187-192`. Se puede con `tools/casc.py` (solo números) |
| 11 | `src/Alfa_Manada/Grupo.lua:93` (`party.waitForGroup` solo se registra); `Rutas/RutaGrupo.lua` cubre una parte |
| 12 | `src/Alfa_Bienvenida/Acomodar.lua:207`; `motor/Alfa/UI/Options.lua:103` (`B.LineasRuta` no existe) |

### Por qué las pruebas no lo vieron

1. **Dos partes creyeron que la otra lo hacía.** Es el número 1: las notas de la 1.5.0 dicen que las misiones las toma
   Comodidades, y Comodidades dice que las toma la guía.
2. **Se cuidó que el ajuste existiera, no que sirviera.**
3. **Avisos que alguien espera y nadie manda** (números 5, 6 y 8).

Con tres revisiones automáticas no vuelve a pasar: un ajuste a la vista que nadie lee, un aviso que se espera y nadie manda, y la
escena de las misiones de la guía.

---

## 2. Sospechas: falta verlas en el juego

| Sospecha | Cómo confirmarla |
|---|---|
| **El número 1, en vivo.** Es lo más importante de confirmar | Con la 1.5.8, habla con alguien que te dé la misión del paso, sin tocar Mayús: ¿se toma sola? Luego haz lo mismo con la 1.4.6 |
| Alt+clic en un comerciante compra la pila **y además** abre la Enciclopedia (`Comercio/Pila.lua:110`, `Enciclopedia/Pagina.lua:131`; pariente del fallo del candado) | Alt+clic en cualquier cosa barata que se venda por pila |
| El botón «Seleccionar al enemigo» no sale al llegar, hasta que matas o recoges algo (`Comodidades/Botones.lua`) | Entra al juego con un paso de matar y ve a donde están: ¿sale el botón antes de pelear? |
| Abrir las bolsas con B en pelea saca las del juego, y al terminar hay que cerrarlas a mano. Es a propósito, pero puede parecer falla | B en medio de una pelea y esperar a que acabe |
| La Enciclopedia puede estar menos mal de lo que medí, si tu juego ya tiene guardados muchos nombres | Recién entrado, busca «Tela de lino» y algo raro que nunca hayas visto |
| Al entrar, una tarjeta dice por un instante que una misión «ya no está en tu registro» (`Rutas/MotorPasos.lua:1974`) | Entra con una misión de la guía sin terminar y mira el rastreador |
| La línea de ruta «Chispas» se ve igual que la normal en el mapa del juego (`LineaJuego.lua:165`) | Cambia el estilo y abre el mapa con M |

---

## 3. Lo que la 1.5.8 ya hace igual o mejor: no tocarlo

Lo revisé contra la 1.4.6, leyendo o en el banco.

- **Errores:** ninguno anotado con la 1.5 en tu archivo (los 6 que hay son de la 1.3).
- **Bolsas y banco en pelea:** sin bloqueos. Tu archivo de la 1.4.6 traía 167.
- **Vender y reparar:** una sola venta, «Ver lo que vendí» y recomprar, Mayús para no vender; respeta misiones, guía y candado.
- **Teclas y comandos:** siguen las 44 teclas (y hay una nueva). Solo faltan 2 comandos, de uso interno.
- **Mapa de Alfa:** todo lo de antes, más «Seguirme», recordar la vista y el tope del zoom. Los clics en el mapa del juego, igual.
- **Buscar cerca:** los 16 servicios salen bien en Menethil, Ventormenta, Bahía del Botín, Theramore y Gadgetzan.
- **Recompensas y equipo:** elegir la mejor recompensa y los pesos según tu build.
- **Lo automático del juego:** invitaciones, invocaciones, resurrecciones, duelos, botín rápido, texto al instante, abrir el mapa
  de vuelo.
- **Misiones:** preguntar al abandonar, la misión fallida y las de grupo; «Ponerte al día».
- **Avisos buenos:** raros con su botón, montura al 40 y al 60.

## Cómo se comprobó

Escenas nuevas en `tools/banco/` (solo miden): `analisis159_bugs_misiones.lua`, `_fabrica.lua` y `_lugar.lua`. Se corren con
`python -I tools/escena.py <escena>` y `ALFA_DIST` apuntando a un build de la 1.5.8. El banco no es el juego: lo que toca ventanas de
personajes (número 1) hay que verlo jugando antes de darlo por arreglado.

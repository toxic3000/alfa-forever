# Equipo «ruido» (1.7.1): U2, el cuadro en dos líneas; U3, cómo salió tu vuelta de oro

Todo medido en el banco (`ALFA_DIST=dist171-ruido`). Nada se probó en el juego: lo que hay que mirar, al final.

## U2. El cuadro de un objeto o una criatura: dos líneas de Alfa, y con Mayús todas

### Líneas de Alfa por caso (`prueba_171_cuadro.lua`)

| Caso | 1.7.0, sin Mayús | Ahora, sin Mayús | 1.7.0, con Mayús | Ahora, con Mayús |
|---|---|---|---|---|
| una mena | 5 | **2** | 7 | 7 |
| una tela | 5 | **2** | 7 | 7 |
| un arma verde | 6 | **2** | 8 | 8 |
| un objeto de misión | 6 | **2** | 7 | 7 |
| un jabalí | 2 | **2** | 3 | 3 |
| un jefe de mazmorra | 3 | **2** | 4 | 4 |
| un jugador de la manada | 7 | **2** | 7 | 7 |

Con Mayús no se perdió ninguna. Falla con HEAD: sí (`falla_antes.py`, 6 de 7 pasos). Los casos del objeto de misión y del
jugador están armados con todo prendido a la vez, para medir el peor caso: en el juego casi siempre serán menos.

### Cómo

- **Un solo lugar decide:** `motor/Alfa/Base/Ganchos.lua`. Ya era el único gancho de los cuadros; ahora, mientras corren los
  dueños, lo que ponen se junta en vez de escribirse, y al final escoge y pinta. A un cuadro del juego no se le pueden
  quitar líneas ya puestas, por eso hay que decidir antes. No se tocó ningún método del cuadro del juego.
- **El orden** (`B.ORDEN_GLOBO`), de lo más útil a lo menos:
  - Un objeto: lo que te pide una misión o tu guía; qué hacer con él y cuánto deja (Comercio); si te mejora el equipo
    (Mejora, Comparar); lo que tú marcaste (candado, marcas, una pila); de dónde sale; cuántos tienes (en tus bolsas ya se
    ve en el ícono).
  - Una criatura o un jugador: la misión; cuándo vuelve un raro; lo que suelta o lo que tiene para ti; quién es de la
    manada y su guarida; a quién apunta, su rango o tu nota; su montura.
  - El ID, al último (solo sale con Mayús).
- **Qué se escoge:** primero la línea principal de cada módulo en ese orden; si queda lugar, las segundas líneas; al final las
  pistas de un gesto («Alt+clic: de dónde sale»). Un candado que puso Alfa solo («automático: objeto de misión») es detalle;
  el que pusiste tú, no.
- **El encargo sugería el valor primero y va segundo:** solo le gana la línea de una misión o de tu guía, porque vender lo que
  te piden cuesta más que no ver su precio. Sin misión, el valor es la primera.
- **«Mayús: más»**, tenue y en una de las dos líneas que ya salen (nunca una tercera), solo si de verdad se escondió algo.
- **Mayús con el cuadro abierto** lo rehace una vez (`MODIFIER_STATE_CHANGED` → `RefreshData`) y al soltarla vuelve a dos. En
  combate no se rehace nada (si el cuadro se abre con Mayús ya presionada, sí salen todas).
- **Lo que pediste tú no se esconde:** con «Ver el ID siempre» el ID sale además de las dos, y con «Con todo el detalle»
  de Comercio sus dos líneas son principales. La ganga con la subasta abierta también.
- Si un módulo de otro equipo escribe directo en el cuadro, sus líneas no se pueden esconder pero sí cuentan en el tope.
- **Costo:** el cuadro de un objeto, 1.06–1.20 ms (antes 0.99–1.04 ms) y la misma basura (44 KB contra 43) en
  `tools/perfil.py` (tres corridas; el cuadro simulado de esa medida es casi vacío, así que es una cifra de orden de
  magnitud). Es el precio de juntar y ordenar; no hay trabajo nuevo en combate.

### Para quien agregue una línea

`N.AgregarLinea/AgregarTexto` (principal), `N.AgregarDetalle` (segunda), `N.AgregarPista` (gesto). Nunca
`tooltip:AddLine`: la prueba falla. Un dueño nuevo va en `B.ORDEN_GLOBO`; si no está, queda después de todos.

## U3. Al terminar una vuelta de oro, una tarjeta

### Antes y ahora, la misma vuelta (25 min: 1 de oro de botín y venta, 5 de oro del buzón, 20 de plata en reparar)

| | Lo que dice |
|---|---|
| 1.7.0 | «Ganaste **5 de oro 80 de plata** en 25 min.» (contaba el correo y restaba la reparación; el cálculo no salía) |
| Ahora | «Ganaste **1 de oro** en 25 min, sin contar el correo. Alfa calculaba unos 99 de plata: salió casi igual.» |

Falla con HEAD: sí (`prueba_171_vuelta_oro.lua`, 6 de 7 pasos; el de combate ya pasaba).

### Cómo (`src/Alfa_Rutas/VueltaOro.lua`, nuevo)

- **Lo ganado** sale de la cuenta única (`N.Oro`, mensaje `ALFA_ORO`): botín, venta y misiones. El correo no cuenta. Lo
  gastado se guarda pero no se resta ni sale en la tarjeta (el cálculo tampoco cuenta reparaciones). Se guarda con la ruta:
  un `/reload` no la pierde, y el rato fuera del juego no cuenta.
- **Lo calculado** es el oro por hora del lugar (`Oro.lua`) por el rato que te quedó para cazar: el tiempo de la vuelta menos
  la ida y, si la cerraste, menos el cierre.
- **Lo de la subasta, aparte:** lo que Alfa sabe que se vende mejor ahí y juntaste en la vuelta (no lo que ya traías), con
  `AlfaComercio.ValorNeto`. Se suma al comparar, nunca a «Ganaste».
- **Una sola tarjeta**, también si la dejas con «Terminar», con la X de su pestaña o con otra ruta encima (esas dos antes ni
  se anotaban). Con menos de 5 min no compara. Si la dejas, dice que falta vender y no juzga el cálculo.
- Espera con `N.AlLibre` («util»: ni en combate ni con un PNJ abierto) y lleva `suceso` (una sola voz).
- **`/alfa comercio cifras`** dice cómo va, con las últimas 20 vueltas (el tope que ya había): «Vueltas de oro (3): ganaste el
  83 % de lo calculado; a menos de 30 % del cálculo, 2: coincide». Solo cuentan las que terminaste y vendiste.

### Lo que no se sabe todavía

- **La meta de ±30 % no está medida:** los datos de Toxic no traen ninguna vuelta de oro guardada. Hacen falta vueltas reales.
- Los nodos se cuentan como si dejaran lo mismo que la caza (Alfa no tiene una cifra por hora de ellos): con recolección, la
  comparación es menos justa.
- De lo que vale más en la subasta solo se sigue lo que Alfa te nombró (hasta 3 por lugar y la mena o hierba de la vuelta).

## Textos y ajustes nuevos

- **Ajuste:** `comodidades.cuadroTodo` (apagado): «Ver siempre todas las líneas de Alfa», en Comodidades > Cuadro de
  información. Lo lee `Ganchos.lua`. **Pedido al coordinador: `fabrica.py --aceptar`.**
- 13 textos nuevos (1 en `motor/Alfa/Interfaz/Textos.lua`, 2 en Comodidades, 10 en Rutas), con su inglés y
  `textos/<loc>/Alfa_1.7.1-ruido.json` en los 7 idiomas. **Pedido: `textos.py fuente` y `generar`.**

## Archivos tocados

- U2: `motor/Alfa/Base/Ganchos.lua`, `motor/Alfa/Interfaz/Textos.lua`; un cambio de una o dos líneas en
  `Alfa_Bolsas/{Candado,Comparar,Datos}.lua`, `Alfa_Comercio/{Pila,Tooltip}.lua`, `Alfa_Comodidades/{Ids,Mejoras}.lua`,
  `Alfa_Enciclopedia/GloboOrigen.lua`, `Alfa_Manada/{Guaridas,Insignias,Reloj}.lua`; el ajuste en
  `Alfa_Comodidades/{Comodidades,Pagina,Textos}.lua`.
- U3: `Alfa_Rutas/VueltaOro.lua` (nuevo), `Alfa_Rutas.toc`, `Alfa_Rutas/Textos.lua`, enganches en `Alfa_Rutas/Hacer.lua`
  (compartido con «ligera»).
- **Fuera del encargo:** `Alfa_Comercio/Pagina.lua`, tres líneas en el comando `cifras`.

## Pedidos al coordinador

1. `fabrica.py --aceptar` y `textos.py fuente/generar` (arriba); `tools/mapa.py` por el archivo nuevo.
2. Para «confirmar»: si la lista de pruebas lleva la vuelta de oro, `AlfaRuta.VueltaOro.Resumen()` da
   `{ n, dentro, razon }` (nil sin datos). `Sondas.lua` no hay que tocarlo; si las cifras pasan a `Sd.Lineas`, quitar las
   tres líneas de `Pagina.lua` para no decirlo dos veces.

3. **Una prueba vieja falla por otro equipo:** `prueba_143_rutas` («en Orgrimmar falta la categoría «mailbox»»). Con
   `CercaBuscar.lua`, `Ciudades.lua` y `Datos.lua` de HEAD y todo lo mío, pasa: es de «ligera» (visto en una copia suya a medio
   hacer, puede que ya la tenga).
4. `prueba_156_ruido` y `prueba_145_ux` fallan porque la 1.7.1 aún no tiene sus notas en `Novedades.lua`; `prueba_145_ux`
   falla igual con HEAD.

De 78 escenas viejas del área, 76 bien y esas dos (`143` y `156`); aparte, las que escriben en los cuadros se
corrieron otra vez con la última versión, bien. Guardianes de solo lectura y `humo.py`: sin nada nuevo.

## Lo que Toxic debe mirar en el juego

1. Pasa el ratón por una mena, un arma verde y alguien de la hermandad: dos líneas de Alfa y «Mayús: más» tenue. Sin soltar el
   ratón, presiona Mayús (salen todas) y suéltala (vuelven a dos).
2. Lo mismo con un objeto puesto en el chat (el cuadro que se queda abierto) y en las bolsas con un arma, donde Mayús también
   abre la comparación del juego: que no parpadee ni se mueva.
3. En una mazmorra, el cuadro de un enemigo: sin errores en `/alfa errores`.
4. Una vuelta de oro de 30 minutos completa, vendiendo al final: una sola tarjeta. Luego `/alfa comercio cifras`.

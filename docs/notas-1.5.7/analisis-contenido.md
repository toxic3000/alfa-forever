# 1.5.7 — Análisis «contenido»: lo que quedó pendiente y contenido nuevo

Área: los pendientes de las notas de la 1.5.1, 1.5.5 y 1.5.6 que siguen vivos en el código, y de 8 a 12 ideas de
contenido nuevo. Solo análisis: armé y medí en `dist157-contenido` (`ALFA_DIST=dist157-contenido python -I tools/build.py`).
Escenas nuevas de medición (no fallan, solo imprimen): `tools/banco/analisis157_contenido_bolsas_criterio.lua`,
`analisis157_contenido_xph.lua` y `analisis157_contenido_ponte.lua`.

## Resumen

1. **Las bolsas casi llenas tienen hoy dos voces que no coinciden.** Con las mismas bolsas, el botón de Comodidades
   ofrece tirar una cosa y el aviso de Bolsas ofrece vender otra. Además hay 5 ajustes y 3 umbrales distintos (4, 2 y 0).
   La propuesta: un solo orden, un solo umbral y el botón como acción del aviso. Quedan 3 ajustes.
2. **«XP por hora» da tres números a la vez:** 6 000, 11 495 y 17 008 tras 20 min de caza y 10 de vuelo.
   «Empezar la sesión de cero» solo reinicia una de las tres cuentas y no dice nada. Una sola cuenta, `N.Experiencia`,
   lo arregla y también arregla ese botón.
3. **Apagar «Ofrecerme piezas mejores» no apaga «Ponte esto»** (medido: sigue saliendo). Ese camino de respaldo, además,
   no respeta «Esta no», ni la guía, ni lo que marcaste como basura.
4. **La Jauría: una sola pregunta, «¿Compartes con tu hermandad?».** Prende `botinCompartir`, `semanaCompartir`,
   `logrosCompartir` y `quienTiene` de una vez, nunca la ubicación. El censo lleva un 5.º campo con lo que comparte cada
   lobo, compatible con los Alfa de antes. Nada sale al chat.
5. **Contenido nuevo, 10 ideas sin equivalente hoy en Alfa**, con datos que ya están en `fuentes/` (cifras abajo):
   - para subir: lo que tu mascota aprende al domar, tus armas y sus maestros, tu siguiente bolsa;
   - para los oficios: las especializaciones, y cuál oficio elegir;
   - propias de Forever: los retos del Legado en tu camino, las 3 historias de Forever, la fiesta de hoy;
   - para La Jauría: una meta de reputación en Mis planes y la meta de la manada.

---

## Parte 1 — Lo que quedó pendiente

Ordenado por lo que se nota. Cada punto lo revisé en el código de hoy (no solo en las notas).

### P1. Bolsas casi llenas: dos voces, dos criterios, cinco ajustes (ECO-B9)

**Qué nota el jugador hoy:**
- Con 4 casillas libres sale el aviso de Bolsas («Tus bolsas se están llenando») y la franja de la ventana.
- Con 2 libres aparece además el botón flotante `AlfaBagButton` de Comodidades.
- Con 0 libres vuelve el aviso («Tus bolsas están llenas»).
- El botón dice «tirar» y el aviso dice «vender». Y no hablan del mismo objeto.

**Evidencia:**
- Escena `analisis157_contenido_bolsas_criterio.lua` (`BANCO_FIEL=1`). Con las mismas bolsas, 2 libres:
  ```
  BOLSAS (aviso, «vender»): umbral aviso 4 · casi 2 · primero: Hueso viejo (12 c) · lista: 4 cosas
  COMODIDADES (botón, «tirar»): umbral 2 · elige: Colmillo astillado ×1 (0 c)
  ajustes que deciden: 5 · bolsas.avisoLleno=true bolsas.avisoLibres=4 bolsas.avisoCasiLleno=true qol.bagSpace=true qol.bagsLow=2
  ```
- Escena de la 1.5.6 corrida hoy (`analisis156_economia-mundo_bolsas_llenas.lua`): con 4 libres, 1 aviso; con 2, el
  botón; con 0, otro aviso. Son tres momentos distintos para lo mismo.
- **Tres criterios en el código:**
  - `Comodidades/EspacioBolsas.lua:79-103` (`EB.Buscar`): lo gris o marcado como basura de calidad ≤ común; el más
    barato **por pila**; los objetos sin valor de venta cuentan como 0 y van primero; un objeto sin precio conocido va al final.
  - `Bolsas/Sugerencias.lua:116-204` (`analizar`): primero la chatarra, luego el valor **por casilla**. Los objetos sin
    valor (`sinValor`) **quedan fuera**. Usa el consejo de Comercio.
  - `Inicio/Recordatorios.lua:120-140` (`R.LoQueMenosVale`, cuando el módulo Bolsas no está): solo lo gris, el más barato por pila.
- **Tres maneras de contar las casillas libres:** `Sugerencias.lua:73` (bolsas 0-4), `Calidad.lua:296` (`Ca.Libres`,
  sin la bolsa de componentes) y `Recordatorios.lua`.
- Ajustes en 2 páginas: `Bolsas/Bolsas.lua:237-245`, `Bolsas/Pagina.lua:646-652` y `Comodidades/Opciones.lua:163-165`.
  Hoy (`Inicio/Inicio.lua:115-118`) reusa los de Bolsas.

**Propuesta: un solo criterio y un solo umbral.**
- **El criterio** (en Bolsas, `S.Estado().vender`): *lo que menos te dan por casilla*.
  - Primero lo que el comerciante no compra (sin valor de venta: solo sirve tirarlo, no pierdes nada).
  - Luego lo gris y la chatarra marcada.
  - Luego lo demás que Comercio dice que solo vale para el comerciante. Siempre por valor ÷ casillas.
  - Nunca entra lo protegido de hoy: candado, guía, misión, «conservar», lo que vale más en la subasta, la piedra de hogar.
  - Se agrega `AlfaBolsas.LoPrimero() -> g, accion`, con `accion` = «vender» si hay un comerciante abierto; si no,
    «tirar» (solo si es gris, chatarra o sin valor) o «llevar al comerciante».
- **Un solo umbral:** `bolsas.avisoLibres` (4 de fábrica).
  - El aviso sale al cruzarlo y su acción es la mano para hacer lugar: «Vender (N)» con el comerciante abierto; si no,
    «Hacer lugar» (los dos toques de hoy sobre el mismo objeto que nombra) y «Llévame al comerciante».
  - Con 0 libres se repite una sola vez, como hoy hace `avisoCero`.
  - El botón flotante (mismo nombre `AlfaBagButton`: la tecla sigue sirviendo) sale con el mismo umbral, y su globo dice
    las mismas palabras que el aviso.
- **Los ajustes pasan de 5 a 3:**
  - `bolsas.avisoLleno` («Avisarme cuando se llenen»).
  - `bolsas.avisoLibres` (el umbral).
  - `qol.bagSpace`, que pasa a ser la fila hija «Con el botón para hacer lugar» en Bolsas y en Comodidades.
  - Se retiran `bolsas.avisoCasiLleno` y `qol.bagsLow` (en `fabrica_quitadas.json`, con su razón).
- **La migración 12:**
  - Quien cambió `qol.bagsLow` y dejó `avisoLibres` de fábrica: `avisoLibres = bagsLow`.
  - Quien apagó `avisoCasiLleno` y dejó el aviso prendido: no cambia nada (el de 0 libres sigue siendo uno solo).
  - Se prueba en `prueba_ajustes.lua` (3 fases).
- **Sin el módulo Bolsas:** `EB.Buscar` y `R.LoQueMenosVale` llaman a `AlfaBolsas.LoPrimero` si existe; si no, su regla
  de hoy (como respaldo).

**Cómo se va a notar:** un solo aviso que nombra un objeto, y el botón que tira ese mismo objeto. La escena da el mismo
nombre en las dos líneas. Con 2 libres ya no aparece un botón «nuevo» de la nada.

**Esfuerzo:** S-M. **Riesgo:** bajo-medio. Lo que hay que cuidar:
- la migración;
- `prueba_131_bolsas`, `prueba_143_bolsas`, `prueba_150_bolsas_*` y `prueba_156_limpieza`, que leen el texto del aviso;
- la galería de Bolsas.

### P2. Tres cuentas de XP por hora que no dicen lo mismo (ECO-B11)

**Qué nota el jugador hoy:**
- Sin moverse de lugar, ve tres números de XP por hora: la barra de información, `/alfa xp` (y el «≈ N a tu ritmo» de
  Rutas) y Hoy.
- En Comodidades > Pantalla > Experiencia, «Empezar la sesión de cero» no dice nada. El botón está en
  `tools/botones.json`: `Kit/Piezas.lua | Reiniciar`.

**Evidencia:** escena `analisis157_contenido_xph.lua`: 20 min cazando a 300 XP/min y luego 10 min en grifo.
```
tras 20 min cazando (18 000/h)     barra   17156 · /alfa xp   18000 · Hoy   17400
tras 10 min más en grifo          barra   11495 · /alfa xp    6000 · Hoy   17008
números distintos a la vez: 3 (de 6000 a 17008 XP/h)
3 min después de reiniciar        barra   12029 · /alfa xp   17419 · Hoy   17008
```
- **La barra:** `Comodidades/Info.lua:139-144` (`I.XPHora`). Promedio de toda la sesión; el vuelo cuenta como tiempo.
- **`/alfa xp`:** `Comodidades/Experiencia.lua:237-238`. Los últimos 15 min de reloj; el vuelo también cuenta.
  Es la cuenta que usa Rutas (`Rutas/Nivel.lua:261-267`).
- **Hoy:** `Inicio/Sesion.lua:184-201` (`S.Medir`). Los últimos 15 min de **juego activo**: sin vuelo, ausente ni subasta.
  La usan `Inicio/Subir.lua:56` y `Camino.lua:137`.
- **Una cuarta:** `Inicio/Camino.lua:133` usa el ritmo «de tus días». Con su propio nombre está bien.
- **El botón de reiniciar:** `Comodidades/Opciones.lua:249-250` llama a `Experiencia.Reiniciar()` (solo `/alfa xp`). La
  barra sigue en 12 029 y Hoy en 17 008: el clic no se ve.

**Propuesta:** `N.Experiencia`, una sola cuenta (como `N.Viaje.Segundos` en la 1.5.5).
- Un anillo de ganancias con su momento y el tiempo **activo** (la regla de `S.Pausado`).
- `Ritmo()`: los últimos 15 min de juego activo, con un mínimo de 2 min; sin medida, el promedio activo de la sesión.
- También `Sesion()` y `Reiniciar()`.
- Info, Experiencia, Sesión y Nivel la leen. `/alfa xp` dice «ahora» y «en la sesión» con su etiqueta.
- «Empezar la sesión de cero» reinicia todas las cuentas y lo dice: «Listo: tu sesión de experiencia empieza de cero».
- Archivo nuevo `src/Alfa_Nucleo/Experiencia.lua`. Cambian `Comodidades/Info.lua`, `Comodidades/Experiencia.lua`,
  `Inicio/Sesion.lua` (`S.Medir` → `N.Experiencia`), `Rutas/Nivel.lua` y `Comodidades/Opciones.lua:249`.
- El oro de la sesión tiene la misma enfermedad (4 cuentas: Info, Inicio, Bolsas `Sesion`, Comercio `OroHora`). Va en la
  misma tanda solo si sobra tiempo.

**Cómo se va a notar:** la barra, Hoy y `/alfa xp` dicen el mismo número. Volar no te «baja» el ritmo. «Reiniciar» se ve.

**Esfuerzo:** M. **Riesgo:** medio. Lo que hay que cuidar:
- el bono de descanso (`e.ritmoBase`), que usan Subir y Rutas;
- las pruebas de Hoy y de la sesión (`prueba_148*`, `prueba_137*`).

### P3. «Ponte esto» con dos interruptores, y el de Comodidades no apaga nada (ECO-B11)

**Qué nota el jugador hoy:**
- Apaga en Ajustes > Misiones > Recompensas y equipo «Ofrecerme piezas mejores». Su ayuda dice «Nada se pone sin tu clic».
- Igual le sigue saliendo «Ponte esto». Para callarlo hay que encontrar otro interruptor en Bolsas.

**Evidencia:**
- Escena `analisis157_contenido_ponte.lua`:
  ```
  qol.wearOffer=true bolsas.ponteEsto=true · «Ponte esto» salió 1 vez/veces
  qol.wearOffer=false bolsas.ponteEsto=true · «Ponte esto» salió 1 vez/veces (lo esperado al apagarlo: 0)
  ```
- Por qué pasa, en `Bolsas/Mejora.lua`:
  - `:47-53`: sin `qol.wearOffer`, `vigia()` es nil.
  - `:190`: entonces `Mj.Revisar` usa `mirarBolsas()`, el respaldo propio de Bolsas.
  - `:209`: y lo corre en cada `BAG_UPDATE_DELAYED`.
- Ese respaldo no pasa por lo que cuida Comodidades (`Comodidades/Mejoras.lua:276-293`): «Esta no» (`wearDeclined`), lo
  protegido para la guía y la basura marcada.
- Hay dos ajustes para lo mismo: `qol.wearOffer` (`Comodidades/Opciones.lua:123`) y `bolsas.ponteEsto`
  (`Bolsas/Bolsas.lua:245`, `Pagina.lua:657`).

**Propuesta:**
- Un solo interruptor, `qol.wearOffer`, que sale en las dos páginas con la misma clave (como Hoy reusa `bolsas.avisoLleno`).
- `Mejora.lua` (`encendido`): `N.Ajuste("qol.wearOffer") ~= false`.
- `mirarBolsas` solo cuando el **módulo** Comodidades no está, nunca porque el ajuste esté apagado.
- La migración 12 lleva un `bolsas.ponteEsto = false` a `qol.wearOffer = false`.

**Cómo se va a notar:** apagarlo lo apaga, desde cualquiera de las dos páginas. Y una pieza que rechazaste no vuelve.

**Esfuerzo:** S. **Riesgo:** bajo (`prueba_129_bolsas`, `prueba_142_*`, la escena de arriba como prueba que falla con HEAD).

### P4. La Jauría: «Compartir con tu hermandad» con una sola pregunta (propuesta de `combate.md` ~137-145)

**Qué nota el jugador hoy:**
- La semana de la manada, el botín, «¿Quién tiene…?» y los logros salen vacíos o dicen «Tú no contestas».
- Cada uno pide que **los dos** lobos prendan algo que viene apagado.
- Son 4 interruptores repartidos en 2 secciones de los ajustes de La Jauría (`Pagina.lua:1797-1803` y `:1871`), más el
  botón del bloque Botín (`:1572`).
- El censo no sabe quién comparte qué. Una sección no puede decir «2 de 5 lobos comparten su semana» ni esconderse
  cuando son 0.

**Evidencia:**
- `Manada.lua:82-91`: `quienTiene`, `logrosCompartir`, `semanaCompartir` y `botinCompartir` vienen en `false`.
- `Censo.lua:105-108`: el mensaje es `v|<versión>|<nivel>|<mapa>`; no dice qué comparte cada lobo.
- WTF de Toxic: `AlfaNucleoDB.manada.censo = {}` (vacío).
- Todo viaja por mensajes de addon a la hermandad (`Red.EnviarHermandad`, `EnviarLibre` por susurro oculto). Ningún
  archivo de `src/Alfa_Manada` llama a `SendChatMessage`: lo busqué con grep.

**Propuesta (sin romper la regla 3 y sin la ubicación):**
1. **La pregunta, aparte de la ubicación:**
   - Dónde sale:
     - en el paso 8 del asistente, debajo de la elección del mapa (`Bienvenida/Asistente.lua:676-704`, otro `eleccion`
       en la misma pantalla);
     - para quien ya configuró, como tarjeta arriba en la página de La Jauría (la que hoy dice «nadie se deja ver»).
   - Ninguna ventana sale sola.
   - El texto: «¿Compartes con tu hermandad tu clase y nivel, tu semana y tus logros, y contestas cuando alguien busca un
     objeto? Nunca dónde estás.»
   - Las opciones: «Solo mi versión de Alfa» (lo de hoy) o «Sí, con mi hermandad».
2. **Un clic prende los 4** con `N.ConDeshacer` y emite `ALFA_CAMBIO_MASIVO` (así «Lo más usado» lo cuenta como 1).
   - No hay ajuste nuevo: lo preguntado se guarda como dato (`N.Datos("manada").hermandadPreguntado`). `fabrica.py` no cambia.
   - Los 4 interruptores siguen en «Avanzado» para quien quiera afinar.
   - La lista de «Lo que compartes» (`LoQueCompartes.lua:32-47`) los junta en una fila con «Cambiar».
   - «Dejar de compartir todo» los apaga como hoy.
3. **El censo dice qué comparte cada lobo:** `1k|v|<versión>|<nivel>|<mapa>|<marcas>`, con letras `b` (botín),
   `s` (semana), `l` (logros) y `t` (¿quién tiene?).
   - Es compatible con los Alfa de antes: `Ce.AlMensaje` (`Censo.lua:181-224`) solo lee los campos 2 a 4, así que un 5.º
     campo se ignora.
   - Lo nuevo se limpia con `^[bslt]*$` y un máximo de 8 letras, y se guarda en `d[clave].comparte`.
   - Un lobo con un Alfa viejo sale como «no se sabe» y no cuenta.
   - El mapa sigue en 0 si `manada.compartir` está apagado. El nivel ya viaja hoy con `botinCompartir` (`Censo.lua:104`):
     es la clase y el nivel, nunca el lugar.
4. **Cada sección dice cuántos comparten:**
   - «La semana de la manada · 2 de 5 lobos con Alfa 1.5.7 comparten la suya»; lo mismo en botín, «¿Quién tiene…?» y logros.
   - Con 0 (y tú sin compartir) la sección se pliega a una línea con «Compartir con mi hermandad»
     (`bloqueLista … vacioAccion`, ya existe).
   - Archivos: `Manada/Pagina.lua`, `Censo.lua`, `LoQueCompartes.lua`, `Manada.lua` (`AlfaManada.CompartirHermandad(si)`)
     y `Bienvenida/Asistente.lua`.
5. **Lo que no se toca:**
   - `Clan.lua` (los oficiales necesitan el permiso de cada persona).
   - `manada.compartir` (la ubicación), `notasCompartir`, `spotsCompartir`, `ignoradosCompartir` y `aprendeCompartir`:
     siguen sueltos, cada uno con su pregunta de hoy.
   - Nada nuevo se manda: solo se prende de un clic lo que ya existía.

**Regla 3 (`docs/REGLAS-BLIZZARD.md`):** todo sigue siendo mensaje de addon, oculto, solo a la hermandad, con el freno de
la Red y nunca dentro de instancias. Nada se escribe en el chat de nadie.

**Cómo se va a notar:** una decisión en lugar de 4 interruptores escondidos. Las secciones dicen la verdad («nadie de tu
hermandad comparte su semana todavía») o se pliegan.

**Esfuerzo:** M. **Riesgo:** bajo-medio. Lo que hay que cuidar:
- el formato del censo: probar los mensajes viejos de 4 campos y los nuevos de 5;
- `prueba_133_manada`, `prueba_143_manada` y `prueba_156_combate` (censo por susurro).

Prueba sugerida: `prueba_157_jauria.lua`, que falle con HEAD:
- una pregunta prende los 4;
- el censo nuevo lleva las marcas y los dos formatos se leen;
- el mapa sigue en 0;
- 0 llamadas a `SendChatMessage`;
- «Deshacer» vuelve a lo de antes.

### P5. Botones «sin efecto» que de verdad deberían responder (`tools/botones.json`, `calidad.md` ~200-210)

De las 23 claves de «sin efecto», revisé el código de cada una.

| Botón | Qué pasa hoy (código) | ¿Responder? | Propuesta | Equipo |
|---|---|---|---|---|
| `Kit/Piezas.lua \| Reiniciar` (Comodidades > Pantalla > Experiencia) | Reinicia solo 1 de las 3 cuentas de XP y no dice nada (`Opciones.lua:249`) | **Sí** | P2: reinicia `N.Experiencia` y lo dice | contenido |
| `Rutas/VistaConseguir.lua \| ‹ Otra cosa` | `:362-365` borra el plan y vuelve a leer **el mismo texto** del buscador; con «100 de oro», `alEscribir` arma otra vez el mismo plan de oro: no hay vuelta | **Sí** (bug) | Vaciar el buscador (`ui.buscador:SetTexto("", true)`) antes de `alEscribir` | Rutas |
| `Nucleo/Momentos.lua \| Reactivar todos` | `:1635` crea el botón dentro del `control` de la fila; `refrescarCentro` (`:1622`) lo atenúa con 0 callados, pero en `prueba_botones` sale clicable y mudo (el clic vacía una lista vacía, `:1608-1611`) | **Sí** | `SetActivo(N.Callados() > 0, L["No hay avisos callados"])` al crearlo, o que el clic diga «Ya estaba todo activo» | experiencia |
| `Lya/Lya.lua \| Volver a Combate` | `clicBoton` (`:814-821`) sale si el globo ya no tiene su mensaje (`actual`), aunque el botón siga a la vista | **Sí** | Correr `a.fn` aunque `actual` sea nil: «Volver a Combate» sigue valiendo | Lya |
| `Enciclopedia/Pagina.lua \| # / Misión, PNJ, Tesoro`, «Mi primera montura», «Puntos del legado» | La tarjeta abre la ficha que ya está abierta (`:217`, `V.Abrir`) | **Sí** | Marcar `elegida = true` la tarjeta de lo que la ventana ya muestra (se ve y el detector la toma por «ya elegido»), o alternar (cerrar), como Bolsas en la 1.5.6 | Enciclopedia |
| `Rutas/VistaPlanes.lua \| Editar` y las tarjetas de plan | Tarjeta y «Editar» llaman a lo mismo (`:913-915`, `VP.Abrir(id)`); con el plan ya abierto no pasa nada | **Sí** | La tarjeta alterna (abre/cierra); «Editar» sobra: cambiarlo por algo que no esté («Copiar» o «Compartir») o quitarlo | Rutas |
| `Mundo/Ventana.lua \| ic-raros` | Es «Centrar en mí» con el ícono de raros (`:923-925`); si ya estás centrado no pasa nada | **Sí** | Un latido sobre tu marca («Aquí estás»); y revisar si el ícono debe ser `ic-cerca` o `ic-personaje` | mapa |
| `Mundo/PanelCapas.lua \| Servicios en el minimapa` | `Servicios.lua:457` solo dibuja en el minimapa si la capa «Servicios» está prendida | **Sí** | Fila hija de «Servicios», atenuada con su porqué si la madre está apagada | mapa |
| `Base/Base.lua \| + / –`, `Mundo/Ventana.lua \| –` | Zoom ya en su tope (`Ventana.lua:201-213`, `Z_MIN/Z_MAX`) | Atenuar | `SetActivo(false)` en el tope | mapa |
| `Inicio/Inicio.lua \| Tu sesión` | Solo enseña su globo | Opcional | Que abra el resumen de la sesión: con P2 ya hay una sola | Hoy |
| Ficha (girar), Tomar foto, «Ir al mapa del juego», «Objeto n.º #» | Del banco o a propósito | No | — | — |

**Esfuerzo:** S cada uno. **Riesgo:** bajo. Al arreglar cada uno: `python -I tools/botones.py --aceptar` (quita la clave).

### P6. Los gestos que nada enseña (ECO-B11)

**Qué nota el jugador hoy:** tres gestos útiles que solo se descubren leyendo Ajustes.
- **Alt+clic en el comerciante compra una pila** (`Comercio/Pila.lua`): ni una línea en el globo del objeto del comerciante.
- **Mayús al hablar con el comerciante no vende** (`Comodidades/Mercader.lua:7`): la ayuda de «Vender lo gris»
  (`Opciones.lua:185-186`) no lo dice, aunque las demás filas sí («Mayús: nada»).
- **Alt+clic derecho pone el candado:** este sí sale en el globo del objeto que ya lo tiene y en «Pregúntale a Lya»
  (`Candado.lua:439, 954`), pero nunca antes de que lo uses.

Lo que dijo el análisis de la 1.5.6 («Bolsas y Comercio tienen 0 `Ensenar`») ya no es cierto: Bolsas enseña 7 cosas a
Lya (`Guardar.lua:212-229`, `Candado.lua:954`) y Comercio 4 (`Pagina.lua:1365-1377`). Lo que falta es la pista en el
momento.

**Propuesta:**
- Una pista de pocas veces, en lo que ya se ve, sin ventanas nuevas:
  - una línea tenue «Alt+clic: una pila» en el globo de lo que vende el comerciante, las primeras 5 visitas con
    `comercio.pila` prendido;
  - «(Mayús al hablar: esta vez no vende)» al final de la línea «Vendí…», las primeras 3 ventas;
  - «Alt+clic derecho: candado» en el globo de un objeto de tus bolsas, las primeras 5 aperturas.
- Un ayudante `N.Pista(clave, max)` en el Núcleo que cuenta las veces en `AlfaNucleoDB.pistas`.
- Dos entradas más para Lya: `comercio.pila` y `comodidades.venta`.

**Esfuerzo:** S. **Riesgo:** bajo (líneas de globo con el procesador de globos que ya usa Alfa; nada en combate).

### P7. Los 7 controles declarados dos veces en Pesca (ECO-B11)

**Evidencia:** `Pesca/Pagina.lua:485-491` declara `barra`, `barraVertical`, `barraPlegar`, `vistaMinima`, `resumen`,
`metasVentana` y `ocultarUI` sin padre ni ayuda. Los mismos 7 vuelven en `:502-521`, con su jerarquía (`barraVertical` y
`barraPlegar` hijas de `barra`) y su ayuda. En el buscador de Ajustes gana la primera: sin ayuda y sin atenuar.

**Propuesta:** borrar `:485-491` y pasar sus palabras de búsqueda («barra, bar…») a las de `:502-521`.
**Esfuerzo:** S. **Riesgo:** bajo (`prueba_letras`, buscar «barra» en Ajustes).

### P8. Otros pendientes chicos que siguen vivos

| Pendiente | De dónde | Estado hoy | Propuesta | Esfuerzo |
|---|---|---|---|---|
| El minimapa cambia sin preguntar | ECO-B11 | `Comodidades.lua:43`: `minimapa`, `minimapaCuadrado`, `minimapaBotones` y `minimapaMenu` en `true`; el asistente solo pregunta el estilo (`Pasos.lua:126`). Toxic apagó `minimapa` | Una fila «El minimapa de Alfa (cuadrado, con sus botones juntos)» en ese paso, sin cambiar la fábrica | S |
| La tarjeta de Desuello lleva «Instructor de Minería» | ECO-B11 | `Recoleccion.lua:274` | Quien enseña Desuello (y Minería o Herboristería en el menú) | S |
| Enciclopedia con 0 resultados mientras aprende nombres | ECO-B8 | No existe «aún aprendo nombres (X de Y)» | Decirlo en el vacío de la búsqueda | S |
| Cebos en dos tablas | `limpieza.md` L3 | `Pesca/Datos.lua:48` y `Rutas/OficiosDatos.lua:57` dicen lo mismo | Que Rutas lea `M.CEBOS` de Pesca si está (no se ve) | S |
| Un solo motor de minimapa | `mapa.md` (1.5.6) | Siguen 3 (`Pines.lua`, `Recoleccion/Minimapa.lua`, `LineaJuego.lua`) | Del equipo de mapa | M-L |
| O72/O73 (Escritorio y Enciclopedia como paquetes a pedido) | `notas-1.5.0/integracion.md` | Sin hacer | Del equipo de rendimiento | L |
| Consejos de jefes 52+ y bandas | `forever.md`, `analisis-combate-social.md` | 15 de 26 mazmorras clásicas sin consejos | Del equipo de mazmorras | L |
| Quitar a un comerciante que ya no vende algo; cuántas veces se mina una veta en Forever | `notas-1.5.5/datos2.md` | Sin hacer | Llevar la cuenta de visitas sin verlo y de saqueos seguidos | M, poco visible |

**Ya hechos (no volver a proponer):**
- `Manada/Mapa.lua` ya no publica capas vacías (`firma`, `:285-292`).
- `Mazmorras/Capa.lua` ya trae `minimapa = true` (`:135`).
- «1 guía: síguela o quítala» (`Rutas/Pagina.lua:111`).
- PL20, «llegaste a tu tope», con cómo se aprende (`Rutas/Asistente.lua:136-146, 193`).
- El rojo del tanque sigue al daltonismo (`Curacion/Marcos.lua:97-106`).
- `nav.goals` ya tiene quien la publique (`Rutas/MetasMapa.lua:25`).
- «Bolsas» y «Banco» de «Tus personajes» alternan (`Bolsas/Pagina.lua:437`).
- La tecla de la Enciclopedia (`Enciclopedia/Bindings.xml`).
- Fuera «Mercaderes» (`Options.lua:800`).
- «No, gracias» en las comodidades recomendadas.
- `enMazmorra` de Lya (`Cerebro.lua:1488`).
- Del inventario de la 1.5.0: la casilla, «Lo que sigue», «Atenuar», el ancho, el tamaño y el fondo del rastreador,
  «Reportar un problema», «Todos los pasos», `m.carried` y `G.OtroPunto`.

---

## Parte 2 — Contenido nuevo

**Criterios:**
- Que se note al subir del 1 al 60, en los oficios, en Forever o con la manada.
- Que no exista ya: busqué en `src/`, `motor/` y el `CHANGELOG.md`; lo que se parece está anotado.
- Solo datos del juego (API) y datos propios de Alfa sacados de VMaNGOS/CMaNGOS (ids y relaciones, nunca textos de
  Blizzard: los nombres los da el juego).
- Nada automático en combate, nada al chat de otros.
- Al tocar `tools/datos.py`: `python -I tools/legal.py --huellas`.
- Las cifras son de `fuentes/cmangos/mundo.sqlite`.

**Descartadas porque ya existen:**
- el mejor equipo por ranura con «Cómo conseguirlo» (`Builds/Equipo.lua`);
- cuánto cuesta entrenar a tu nivel (`Inicio/Nivel.lua` `N.PorAprender`, `Recordatorios.lua:363`);
- misiones de clase (`Builds/Avisos.lua`);
- descanso (`Lya/Descanso.lua`);
- encargos de oficio (`Manada/Encargos.lua`);
- metas de la semana tuyas (`Manada/Logros.lua` `Lo.Metas`);
- mazmorras, que analizan otros.

### C1. «Lo que tu mascota puede aprender» (cazador): domar para enseñar

- **Qué ve el jugador:**
  - Una tarjeta en «Para tu cazador» de Hoy (`Inicio/Clase.lua` ya arma 3 tarjetas por clase): «<Habilidad> <rango> la
    sabe <bestia> en <zona> (nivel a-b); tú puedes domarla», con «Llévame».
  - Una ficha «Habilidades de mascota» en la Enciclopedia: cada rango, qué bestias lo saben, dónde y a qué nivel.
- **Por qué importa:**
  - En el Clásico el cazador sube las habilidades de su mascota domando bestias que ya las saben. No hay nada en el juego
    que diga cuál.
  - Hoy Alfa solo saluda a la mascota y avisa del hambre (`Lya/Mascota.lua`).
- **Datos:**
  - Las bestias que se pueden domar (`creature_template.Family` y `CreatureTypeFlags & 1`): 597; 266 de ellas con
    habilidades en `creature_template_spells`. Más los lugares que Alfa ya tiene (`pnj`).
  - Lo que ya sabes, del juego: `IsSpellKnown(id, "Pet")` y `C_PetInfo.GetPetTrainingPoints` (están en
    `referencia/…/PetInfoDocumentation.lua`). Si no responden, lo anotado al abrir la ventana de adiestrar bestias, solo leyéndola.
- **Archivos:**
  - `tools/datos.py`: un tipo nuevo `bestias`, `npc<TAB>familia;hechizo,hechizo`.
  - `Nucleo/DatosPropios.lua` (`AD.Bestias`, `AD.BestiasQueEnsenan`).
  - Un archivo nuevo `Builds/Domar.lua`.
  - `Inicio/Clase.lua` y `Enciclopedia/Base.lua` (la categoría).
- **Esfuerzo:** M. **Riesgo:** medio. Revisar en el juego qué API de mascota responde en Forever; las bestias de Forever
  que no están en las bases se aprenden con `Aprende.lua`.

### C2. «Tus armas»: tu habilidad y quién te enseña la que te falta

- **Qué ve el jugador:**
  - En su ficha y en una línea de Hoy: «Mazas 45/150: fallas más hasta subirla (pega a enemigos de tu nivel)», solo
    cuando acaba de cambiar de arma y la habilidad está a menos de la mitad.
  - Cuando una mejora pide un arma que no sabe usar (hoy el globo solo dice «te falta entrenar esa arma»,
    `Comodidades/Mejoras.lua:47`): «Bastones: el maestro de armas de Ventormenta, 10 de plata — Llévame».
- **Por qué importa:**
  - Subiendo, cambiar a un arma con la habilidad baja es fallar golpes sin saber por qué.
  - Y aprender armas nuevas es un paseo a la capital que nadie explica.
- **Datos:**
  - `C_SkillInfo.GetSkillLineInfoByID` (habilidad y tope; está en `SkillInfoDocumentation.lua`).
  - Maestros de armas: 8 entrenadores con 40 enseñanzas de armas en `npc_trainer` (los hechizos 15983-15997 y 1847,
    1 000-10 000 de cobre). Más sus lugares (`pnj`).
- **Archivos:**
  - `tools/datos.py`: el campo «enseña armas» en `instructores`.
  - Un archivo nuevo `Inicio/Armas.lua`.
  - `Inicio/Ficha.lua`, `Comodidades/Mejoras.lua` (la acción del globo) y `Enciclopedia/Base.lua` (los maestros de armas
    ya tienen su categoría, `:516`).
- **Esfuerzo:** M. **Riesgo:** bajo.

### C3. «Tu siguiente bolsa»

- **Qué ve el jugador:**
  - Cuando las bolsas se llenan seguido (el aviso de P1 dos veces en una semana) o en Bolsas > Tus bolsas:
    «Tus bolsas: 6, 6, 8 y 10. Tu bolsa más chica es de 6: la más barata que la mejora es la de N casillas que vende
    <comerciante> en <ciudad>, o la que haces con Sastrería <rango>, o la de la subasta a <precio>». Los números salen de
    los datos y de tus precios, no de una lista fija.
  - Con «Llévame» o «Agregar a mi lista».
- **Por qué importa:** en los primeros 20 niveles las bolsas son el cuello de botella de todo (vender, misiones, botín).
  Completa P1: además de hacer lugar, crecer.
- **Datos:**
  - 83 bolsas comunes con casillas (`item_template.ContainerSlots`, clase 1/0): un campo nuevo en el catálogo, solo número.
  - De dónde sale cada una, con lo que Alfa ya tiene: comerciantes (`vende`), recetas (`recetas`), misiones (`elegir`/`recompensas`).
  - Precios de la subasta, de Comercio si escaneaste.
- **Archivos:**
  - `tools/datos.py` (catálogo: casillas).
  - `Nucleo/DatosPropios.lua` (`AD.Objeto(...).casillas`).
  - Un archivo nuevo `Bolsas/Siguiente.lua`.
  - `Bolsas/Sugerencias.lua` (una acción en el aviso de P1) y `Bolsas/Pagina.lua`.
- **Esfuerzo:** S-M. **Riesgo:** bajo.

### C4. Especializaciones de oficio

- **Qué ve el jugador:**
  - Al llegar al rango (Herrería 200, Peletería 225, Ingeniería 200), en su guía de oficio: «Es hora de elegir:
    Armero o Forjador de armas».
  - Qué abre cada una (cuántas recetas y para qué ranuras), la cadena de misiones con «Guíame» y que no se puede deshacer
    sin perder recetas (Ingeniería sí se puede cambiar).
- **Por qué importa:** hoy la guía de 1 a 300 llega a ese punto y sigue de largo. Es una decisión grande e invisible.
- **Datos:**
  - 20 misiones de especialización en `quest_template` (`RequiredSkill` 164/165/202 con `RewSpell`); Alfa ya guarda el
    oficio (`c[13]`) y el hechizo (`c[22]`) de cada misión (`DatosPropios.lua:789-796`).
  - Las recetas que piden cada especialización: el hechizo que exige la receta (`npc_trainer.ReqAbility`/`spell_template`),
    solo como id.
- **Archivos:**
  - `Rutas/OficiosDatos.lua` (el paso «elegir especialización») y `Rutas/Oficios.lua`.
  - `Comercio/VentanaOficios.lua`.
  - `tools/datos.py` si hace falta el lazo receta→especialización.
- **Esfuerzo:** M. **Riesgo:** bajo. Revisar en el juego que Forever las tenga como en el Clásico.

### C5. Metas de reputación en «Mis planes»

- **Qué ve el jugador:**
  - Un tipo de meta nuevo, «Reputación»: «Bastión Fauces de Madera hasta Amistoso».
  - El plan arma los pasos: «≈ N furbolgs del clan enemigo en Frondavil» (cuántos sale de lo que da cada muerte y lo que
    te falta; la flecha va al grupo más cercano), las misiones que dan esa reputación (las que puedes tomar) y las
    entregas repetibles.
  - También desde la tarjeta de reputación de Hoy (`Inicio/Reputacion.lua`, que hoy solo estima «~5 misiones»): «Armar un plan».
- **Por qué importa:** Fauces de Madera (el túnel a Cuna del Invierno), el Alba Argenta y la Hermandad del Torio son
  metas de nivel 48-60 que hoy se buscan en webs.
- **Datos:**
  - 470 criaturas dan reputación al morir (`creature_onkill_reputation`), 28 de ellas a Fauces de Madera: una relación
    nueva en los datos.
  - 2 285 misiones con reputación (35 facciones), que Alfa ya guarda (`rep`, `c[20]`).
  - El avance, del juego (la reputación de cada facción).
- **Archivos:**
  - `Rutas/Planes.lua` (`Pl.TIPOS` + «rep»), `Rutas/VistaPlanes.lua` y `Rutas/Plan.lua`.
  - `Nucleo/DatosPropios.lua` (`AD.RepPorMuerte`), `tools/datos.py`.
  - `Inicio/Reputacion.lua` (el botón).
- **Esfuerzo:** M-L. **Riesgo:** medio (planes y su prueba, `prueba_14x_planes`).

### C6. Los retos del Legado en tu camino (propio de Forever)

- **Qué ve el jugador:**
  - En Hoy y en la guía: «Reto del Legado: te faltan 2 de 5 jefes, el más cercano está en tu ruta (Minas de la
    Muerte)», o «Explora Bosque del Ocaso: te faltan 3 rincones», con «Guíame».
  - Al avanzar un reto, una línea de Lya.
- **Por qué importa:**
  - El Legado da puntos a toda la cuenta y es lo propio de Forever.
  - Hoy Alfa lo explica en la Enciclopedia (`Enciclopedia/Legado.lua`, con «Lo siguiente para ti»), pero no lo junta con
    lo que haces.
- **Datos:**
  - Solo del juego: `GetAchievementCriteriaInfo(id, i)` da el tipo de cada parte y su id (criatura, misión, área, nivel,
    oficio). Ya se usa en `Legado.lua:95-109` para el avance.
  - El lugar, de los datos de Alfa (`pnj`, misiones, zonas).
- **Archivos:**
  - `Enciclopedia/Legado.lua` (`Lg.Partes(id)`).
  - Un archivo nuevo `Rutas/Legado.lua` (lo que está cerca de la ruta).
  - `Inicio/ParaTi.lua` o `Franja.lua`, y `Lya/Festejos.lua`.
- **Esfuerzo:** M. **Riesgo:** medio (qué tipos de parte usa Forever en sus retos: revisarlo en el juego con `/dump`).

### C7. Las historias de Forever

- **Qué ve el jugador:**
  - Una tarjeta «Historias de Forever»: cada línea de historia con su nombre (del juego), «5 de 11» y la siguiente misión
    con «Llévame» (el punto del mapa del juego, `poi`).
  - Lya lo festeja al terminar una línea.
- **Por qué importa:** son las misiones propias de Forever (ids ≥ 90000) y hoy solo se usan para armar las guías.
- **Datos:**
  - Ya están en el paquete: `Alfa_Datos/Historia.lua`, 3 líneas (5963, 6026, 6293) con 22 misiones.
  - `AD.LineasHistoria()` y `AD.POI(qid)` (`DatosPropios.lua:1460-1510`).
  - Hoy nadie del lado del jugador las lee: lo revisé con grep.
  - Nombres con `C_QuestLine.GetQuestLineInfo`; lo hecho con `C_QuestLog.IsQuestFlaggedCompleted`.
- **Archivos:** un archivo nuevo `Rutas/Historias.lua`, `Inicio/ParaTi.lua` y `Lya/Festejos.lua`.
- **Esfuerzo:** S-M. **Riesgo:** medio (si alguna línea es solo de Skyborne o de una facción: filtrar por lo que el juego dé).

### C8. «La fiesta de hoy»

- **Qué ve el jugador:** cuando el calendario dice que hay fiesta (Halloween de Azeroth, el Festival de Invierno…), una
  tarjeta en Hoy: «Fiesta: 4 misiones de la fiesta a tu nivel, 2 comerciantes de la fiesta cerca», con «Guíame» a cada uno.
- **Por qué importa:**
  - Hoy Lya solo comenta la fiesta (`Lya/Ahora.lua:8-12`).
  - Los datos de la fiesta se usan para **sacar** a sus PNJ de las guías (`MisionesColor.lua:129`), pero nunca para
    enseñarlos cuando es su momento.
- **Datos:**
  - `pnj_fiesta` y `obj_fiesta`, que Alfa ya tiene.
  - 61 misiones de fiesta en `game_event_quest`, 14 fiestas: una relación nueva fiesta→misión.
  - Qué fiesta hay hoy, de `C_Calendar` (ya se lee en `Ahora.lua:121`).
- **Archivos:** un archivo nuevo `Rutas/Fiesta.lua`, `Nucleo/DatosPropios.lua`, `tools/datos.py`, `Inicio/ParaTi.lua` y
  `Lya/Ahora.lua` (que lo diga una vez).
- **Esfuerzo:** M. **Riesgo:** medio (que Forever corra las fiestas clásicas: lo dice el calendario; sin fiesta no sale nada).

### C9. «¿Qué oficio elijo?» (para quien empieza)

- **Qué ve el jugador:**
  - Con menos de 2 oficios principales y nivel 5 o más, una tarjeta en Hoy y en Comercio > Oficios.
  - Para tu clase: las parejas que se ayudan (Minería + Herrería; Herboristería + Alquimia; Desuello + Peletería).
  - Lo que ganas ahora juntando, con los precios de tu reino si escaneaste la subasta, y lo que te deja hacer al 60 para
    tu clase (piezas que puedes usar).
  - «Aprender» lleva al instructor más cercano.
- **Por qué importa:** es la primera decisión económica del jugador nuevo, y hoy Alfa empieza a ayudar solo después de elegir.
- **Datos:**
  - Recetas y catálogo (piezas que crea cada oficio, con la clase que las usa y su nivel), que Alfa ya tiene.
  - Instructores (`pnj_info` entrenador) y Comercio (precios).
  - Nada de opiniones copiadas: solo cuentas con los datos.
- **Archivos:** un archivo nuevo `Comercio/Elegir.lua`, `Comercio/Pagina.lua` e `Inicio/ParaTi.lua`.
- **Esfuerzo:** M. **Riesgo:** medio (que no suene a consejo absoluto: «con tus datos, así se ve»).

### C10. La meta de la manada (sin mandar nada nuevo)

- **Qué ve el jugador:**
  - En La Jauría, «Esta semana, entre todos: 300 misiones (212)», con una barra.
  - La meta se arma sola con lo que la manada hizo la semana pasada, +10 %.
  - Lya festeja cuando se cumple, y cada quien ve cuánto aportó.
- **Por qué importa:**
  - Hoy «La semana de la manada» suma números (`Manada/Logros.lua`, `Semana.lua`) y las metas son solo tuyas (`Lo.Metas`).
  - Una meta común es la razón para compartir la semana. Va de la mano con P4.
- **Datos:** solo lo que ya viaja (`1S`, `semanaCompartir`). No sale nada nuevo de tu juego.
- **Archivos:** `Manada/Logros.lua` (`Lo.MetaManada`), `Manada/Pagina.lua` (el bloque de la semana) y `Lya/Festejos.lua`.
- **Esfuerzo:** S. **Riesgo:** bajo (sin lobos que compartan, el bloque dice cuántos faltan para que haya meta).

**Orden sugerido (lo que más se nota por esfuerzo):**
1. C3, tu siguiente bolsa (con P1).
2. C2, tus armas.
3. C7, las historias de Forever.
4. C10, la meta de la manada (con P4).
5. C4, especializaciones.
6. C1, domar.
7. C6, el Legado.
8. C8, la fiesta.
9. C5, la reputación.
10. C9, qué oficio elijo.

---

## Lo que está bien (no tocar)

- **La venta única** de la 1.5.6 (`AlfaComodidades.Vender`): una línea en el chat y «Recomprar». P1 y P6 la usan tal cual.
- **El aviso de bolsas no sale al entrar** con las bolsas ya llenas (`Sugerencias.lua:473-489`, la base de 8 s) ni en
  combate. Y antes del análisis completo revisa primero lo barato (`:495-503`): lejos del umbral no analiza nada.
- **La Red de La Jauría:** 1,2 mensajes por minuto de fábrica (análisis de la 1.5.6). El censo ya responde por susurro
  oculto solo a quien pregunta. «Lo que compartes» con «Dejar de compartir todo» y «Deshacer».
- **La pesca:** una ventana al prender el modo, la guía de Rutas y los datos de Alfa (`DatosAlfa.lua`).
- **El Legado** se lee solo del juego (`Legado.lua`), sin datos de webs: C6 sigue esa regla.
- **Los datos de Alfa** ya traen lo necesario para C4, C7 y en parte C5 (`rep`, `hechizo`, `oficio`, `Historia.lua`).

## Para repartir (que dos equipos no choquen)

| Propuesta | Archivos |
|---|---|
| P1 Bolsas una voz (+ migración 12) | `Bolsas/Sugerencias.lua`, `Bolsas/Bolsas.lua`, `Bolsas/Pagina.lua`, `Comodidades/EspacioBolsas.lua`, `Comodidades/Opciones.lua` (`:163-165`), `Inicio/Recordatorios.lua`, `Inicio/Inicio.lua` (`:115-118`), `Bienvenida/Pasos.lua` (`N.Migracion(12)`), `tools/banco/referencia/fabrica_quitadas.json`, `tools/banco/prueba_ajustes.lua` |
| P2 `N.Experiencia` | **nuevo** `Nucleo/Experiencia.lua` (+ `.toc`), `Comodidades/Info.lua`, `Comodidades/Experiencia.lua`, `Comodidades/Opciones.lua` (`:249`), `Inicio/Sesion.lua`, `Rutas/Nivel.lua` |
| P3 Ponte esto | `Bolsas/Mejora.lua`, `Bolsas/Bolsas.lua` (`:168, :245`), `Bolsas/Pagina.lua` (`:657`), `Bienvenida/Pasos.lua` (la misma migración 12 que P1: **un solo dueño de la migración**) |
| P4 La Jauría con una pregunta | `Manada/Censo.lua`, `Manada/Pagina.lua`, `Manada/LoQueCompartes.lua`, `Manada/Manada.lua`, `Bienvenida/Asistente.lua` (`pasoJauria`) |
| P5 Botones | `Rutas/VistaConseguir.lua`, `Rutas/VistaPlanes.lua`, `Nucleo/Momentos.lua`, `Lya/Lya.lua`, `Enciclopedia/Pagina.lua`; **mapa:** `Mundo/Ventana.lua`, `Mundo/PanelCapas.lua`/`Capas.lua`; `tools/botones.json` (`--aceptar`) |
| P6 Pistas | **nuevo** ayudante en `Nucleo/` (`N.Pista`), `Comercio/Pila.lua`, `Comodidades/Mercader.lua` (`LineaVenta`), `Bolsas/Candado.lua`, `Comodidades/Opciones.lua` (`:185`, la ayuda) |
| P7 Pesca | `Pesca/Pagina.lua` |
| P8 chicos | `Bienvenida/Pasos.lua` (fila del minimapa: **mismo archivo que la migración 12**), `Recoleccion/Recoleccion.lua`, `Enciclopedia/Ventana.lua`, `Rutas/OficiosDatos.lua` |
| C1 Domar | **nuevo** `Builds/Domar.lua`, `Inicio/Clase.lua`, `Enciclopedia/Base.lua`, `Nucleo/DatosPropios.lua`, `tools/datos.py` |
| C2 Armas | **nuevo** `Inicio/Armas.lua`, `Inicio/Ficha.lua`, `Comodidades/Mejoras.lua`, `tools/datos.py` |
| C3 Siguiente bolsa | **nuevo** `Bolsas/Siguiente.lua`, `Bolsas/Sugerencias.lua` (**choca con P1: el mismo equipo**), `Bolsas/Pagina.lua`, `Nucleo/DatosPropios.lua`, `tools/datos.py` |
| C4 Especializaciones | `Rutas/OficiosDatos.lua`, `Rutas/Oficios.lua`, `Comercio/VentanaOficios.lua` |
| C5 Reputación | `Rutas/Planes.lua`, `Rutas/VistaPlanes.lua` (**choca con P5**), `Rutas/Plan.lua`, `Inicio/Reputacion.lua`, `Nucleo/DatosPropios.lua`, `tools/datos.py` |
| C6 Legado | `Enciclopedia/Legado.lua`, **nuevo** `Rutas/Legado.lua`, `Inicio/ParaTi.lua`, `Lya/Festejos.lua` |
| C7 Historias de Forever | **nuevo** `Rutas/Historias.lua`, `Inicio/ParaTi.lua`, `Lya/Festejos.lua` |
| C8 Fiesta | **nuevo** `Rutas/Fiesta.lua`, `Lya/Ahora.lua`, `Inicio/ParaTi.lua`, `Nucleo/DatosPropios.lua`, `tools/datos.py` |
| C9 Qué oficio | **nuevo** `Comercio/Elegir.lua`, `Comercio/Pagina.lua`, `Inicio/ParaTi.lua` |
| C10 Meta de la manada | `Manada/Logros.lua`, `Manada/Pagina.lua` (**choca con P4: el mismo equipo**), `Lya/Festejos.lua` |

**Choques a cuidar:**
- `tools/datos.py` y `Nucleo/DatosPropios.lua` (C1, C2, C3, C5 y C8): un solo equipo de datos que agregue los campos
  y corra `legal.py --huellas` una vez.
- `Inicio/ParaTi.lua` (C6, C7, C8 y C9) y `Lya/Festejos.lua` (C6, C7 y C10): un solo dueño o turnos.
- `Bienvenida/Pasos.lua` (P1, P3 y P8): la migración 12 tiene un solo dueño.
- `Manada/Pagina.lua` (P4 y C10) y `Bolsas/Sugerencias.lua` (P1 y C3): juntarlos en el mismo equipo.

# Retrospectiva «calma»: los mensajes, el lobo de la entrada y el peligro

Medido el 07/12/2026 con la 1.4.6 (`paquetes/Alfa-1.4.6.zip`) y la 1.5.8 (tag `v1.5.8`), con tus ajustes guardados de
verdad. Aquí no se cambió nada de Alfa: solo se leyó y se midió.

## En corto

| Lo que dijiste | Lo que encontré | Qué hacer |
|---|---|---|
| «Hay muchos mensajes» | Es cierto, y **la 1.4.6 hace el mismo ruido**: 48 cosas en la misma hora en las dos. El 06/12, ya en la 1.4.6, callaste a Lya a los 13 minutos de entrar. | Fábrica tranquila: **de 48 a 4 por hora** (y 2 renglones en el chat). Nada se borra: queda en Hoy y en la campanita. |
| «El lobo ya no anuncia su llegada» | Se perdieron dos cosas, seguro: **el aullido está mudo desde la 1.4.7** (una falla) y **desde la 1.4.9 el lobo sale solo en la primera entrada del día** (lo cambiamos nosotros). | Tres arreglos chicos: que aúlle, que salga en cada entrada y que Lya corra cuando ya la puedes ver. |
| «Cocina me manda a zonas muy altas… te das cuenta hasta que vas» | **Alfa sí sabía** que Tanaris es 42–50; el renglón donde lo dice estaba ocupado por otro aviso. Y al escoger a dónde mandarte, casi no mira tu nivel. | Una sola regla para todo Alfa: primero lo de tu nivel; si no hay, un aviso corto antes de empezar. |

---

## 1. Demasiados mensajes

### Cuántos salen

La misma hora, con guion: nivel 35 en Los Humedales, peleas, botín, 2 misiones entregadas, 3 cambios de zona, una muerte,
10 minutos en Forjaz y dos amigos en el grupo que andan lejos (como en tu última sesión). Repetida 5 veces, da lo mismo.

| Cómo está puesto | 1.4.6 | 1.5.8 |
|---|---|---|
| **Con tus ajustes** | **48** | **48** |
| Con tus ajustes, jugando solo | 43 | 40 |
| Cuenta nueva, como viene de fábrica | 39 | 23 |
| Con Lya en «Lo importante» | – | 36 |
| Con Lya en «Cuando la llame» | – | 34 |
| Con «¿Cuánto ruido?» en **Tranquilo** | – | 23 |

En los dos primeros minutos no sale nada (la entrada en silencio sí funciona). Todo viene después.

**Y en tu juego de verdad** (05/12, 1.5.8): de las 22:30 a las 23:16 Lya habló **20 veces en 46 minutos**. 7 fueron «Fulano se
quedó atrás» o «cayó lejos», 3 de plática o salchichas, 4 respuestas a tus clics (3 de ellas de golpe, en el mismo segundo) y
6 de lo demás.

### De qué son esos 48 (1.5.8)

| Qué es | Cuántos | Qué haría |
|---|---|---|
| Nombres de lugares en grande (8 rincones, 3 zonas) | 11 | **Fuera** los rincones (el juego ya escribe el nombre). La zona, solo la primera vez en tu vida que la pisas. |
| Lya platicando (historia, consejos, salchichas) | 10 | **Fuera** de salto: te platica si la tocas. |
| «Tu amigo se quedó atrás / cayó lejos» | 9 | **Fuera** hasta rehacerlo (ver abajo). |
| Lo que Lya guardó mientras entrabas, soltado uno por minuto | 5 | **Callado**: ya está en Hoy. |
| Morir: ánimo, cuánto falta al cuerpo y otra vez cuánto falta al cuerpo | 3 | **Se queda uno**: dónde está tu cuerpo. |
| Misión lista para entregar (1 en el chat, 1 por Lya) | 2 | **Se quedan en el chat**, sin saltar. |
| Tu equipo se gasta (30 %) y ¡Repara! (10 %) | 2 | **Se queda** el urgente. |
| De vuelta a la ciudad (dos mensajes juntos) | 2 | **Se queda uno** (tú lo prendiste). |
| ¡Cerraste tu ruta! | 1 | **Se queda**. |
| Estás descansando · Ruta al día · Misiones sin terminar aquí | 3 | **Callado**. |

**Quedan 4 que saltan y 2 renglones en el chat.** Con tu sesión real del 05/12, de 20 globos quedarían 3.

### Por qué hay tanto: cinco causas

1. **A los que ya tenían Alfa les dejamos a la Lya habladora.** La 1.5.0 la trae en «Lo importante», pero a ti y a todo el clan
   una regla de actualización los dejó en «Acompáñame», que habla cada 3 o 4 minutos. Solo las cuentas nuevas tienen calma.
2. **El silencio de la entrada no calla: hace fila.** Al acabarse, Lya suelta lo guardado uno por minuto hasta el minuto 7. Y lo
   hace **aunque hayas puesto «Cuando la llame» o «Tranquilo»** (falla: lo cuenta como si tú se lo hubieras pedido).
3. **«Se quedó atrás» está mal pensado.** Avisa cada 5 minutos por cada persona del grupo que esté a más de 200 yardas, aunque
   nunca haya ido contigo. Tus amigos iban a 9,000 yardas, en otra zona, en lo suyo.
4. **Varios dicen lo mismo.** La misión lista la dicen el chat y Lya; al morir hablan tres; un clic en «entregar» contesta con
   tres mensajes juntos.
5. **Para callarlo hay unas cien perillas** en seis páginas. «¿Cuánto ruido?» ya existe, pero «Tranquilo» deja 23 por hora.

### La fábrica tranquila que propongo

- **Un solo control, «¿Cuánto ruido?»**, a la vista: **Tranquilo** (de fábrica), Normal y Todo. Lo demás, dentro de «Más».
- **Tranquilo es:** salta lo urgente (te atacan, repara, bolsas llenas, tu cuerpo), lo que pediste (tu ruta, tu plan, tu cita), lo
  que es ahora o nunca (el barco, un raro, el nivel, el peligro) y nada más.
- **Un tope:** lo que no es urgente, uno cada 10 minutos como mucho. Lo que sobre, a la campanita.
- **Un suceso, un mensaje.** Si dos partes de Alfa quieren decir lo mismo, habla una.
- **Para todo el clan, no solo para los nuevos:** al actualizar, una sola vez, «Alfa ahora habla menos» con «Déjalo como estaba».
- **Lo padre sigue:** Lya llega corriendo, se sienta, duerme, aúlla y festeja tu nivel. La plática, las historias y las salchichas
  están a un clic en ella.

---

## 2. El lobo que anunciaba su llegada

| Cuándo | 1.4.6 | 1.5.8 |
|---|---|---|
| Primera entrada del día | El lobo en pantalla, **su aullido** (tres sonidos), «¡De vuelta en la manada!»; al terminar, Lya llega corriendo | El lobo y el saludo, **sin aullido**; Lya llega corriendo |
| Otra entrada el mismo día | Igual que la primera | **Nada de lobo.** Lya corre a los 0.7 segundos de entrar |
| Al recargar (/reload) | Nada; Lya ya está en su lugar | Igual |
| Al llegar una versión nueva | Lo de siempre | El lobo con «Alfa 1.5.8 ya está aquí», **sin aullido** |

**Qué se perdió y por qué:**

1. **El aullido, desde la 1.4.7. Es una falla, comprobada.** Al cambiar el motor, el aullido quedó pidiéndole al juego un sonido
   con el número equivocado: el juego no encuentra nada y no suena. Está mudo en todos lados: la entrada, al abrir Alfa, al
   entregar misiones (tú lo tienes prendido) y en el botón «Escuchar». Nadie lo vio porque el banco no oye.
2. **El lobo en cada entrada, desde la 1.4.9. Lo decidimos nosotros** (una mejora para hacer menos ruido): solo la primera del
   día. El 05/12 entraste tres veces (14:17, 15:24 y 21:44); solo te pudo recibir a las 14:17.
3. **Lya corriendo, en las demás entradas (sospecha fuerte).** Antes esperaba a que acabara el lobo, 12 segundos después de
   entrar. Ahora, sin lobo, sale a los 0.7 segundos: casi seguro corre detrás de la pantalla de carga. Falta verlo en el juego.

El saludo hablado de Lya tampoco se oye en ese momento, pero **eso ya pasaba en la 1.4.6**: el silencio de la entrada lo guarda.

**Qué haría:** que aúlle; que reciba en cada entrada (dura 6 segundos y un clic lo salta); que Lya espere a que se quite la
pantalla de carga; y que su saludo salga ahí mismo, cuando llega. Más una prueba que falle si el aullido vuelve a quedar mudo.

**Cómo lo compruebas en 5 segundos** (con la 1.5.8): `/alfa bienvenida aullido`. No se oye nada.

---

## 3. Avisar del peligro antes de ir

### Por qué no te avisó

Puse tu personaje en Menethil con la guía de Cocina. Esto pasó por dentro:

- La flecha apunta a Tanaris. **Alfa ya sabe que es «Tanaris 42–50»** y que eres 35.
- El rastreador tiene **un solo renglón** para avisos y el del peligro va casi al último de la fila. Ese renglón decía «Te falta 1
  material para este tramo». También le ganan «Tienes 2 misiones listas» y otros.
- Y como el rastreador está a la vista, Alfa **no saca el aviso suelto**. Resultado: nunca te lo dice.

Además, aunque el renglón estuviera libre:

- **Solo cuenta si toda la zona está 4 niveles arriba.** Vega de Tuercespina (32–44), Pantano de las Penas (36–48), Tierras
  Inhóspitas (36–43) y Marjal Revolcafango (35–43) salen como «seguras» para un 35.
- **No mira de qué bando es la zona.** Los Baldíos, Durotar u Orgrimmar no avisan. «Pueblo enemigo» sale 8 segundos, ya llegando.
- **No mira la ruta completa**, solo a dónde apunta la flecha en ese momento.
- La capa «Peligros» del mapa la tienes apagada: la apagó **«Limpiar mapa»** junto con otras.
- `/alfa seguro` no es de esto (apaga lo nuevo de cada versión). Nombre confuso.

### Por qué te manda a zonas altas

1. **«Guíame» (Enciclopedia, lista de compras y la cocina de Pesca) no mira tu nivel: escoge lo que calcula más rápido.** De 197
   materiales de oficio revisados, en **57 manda a un nivel 35 con criaturas de 38 o más, o élites**; en 28 de esos había otra
   opción. Ejemplos desde Menethil:

   | Material de cocina | A dónde te manda | Lo que había a tu nivel |
   |---|---|---|
   | Carne misteriosa | Nivel 54, Estepas Ardientes | Nivel 34, Desolace |
   | Carne de araña blanca | Nivel 45, Garganta de Fuego | Nivel 36, Pantano de las Penas |
   | Carne de tigre | Nivel 40, Tierras Inhóspitas | Nivel 30, Vega de Tuercespina |
   | Serviola moteada cruda | **Tiburón élite de nivel 52** | Se pesca (tu Pesca 225 alcanza) |

2. **La guía sí mira, pero acepta hasta 8 niveles arriba de ti** (a los 35, criaturas de 43). Eso es morir.
3. **La receta la escoge por barata**, sin ver en qué zona se consigue.
4. La 1.4.6 no era mejor en esto: de 225 a 300 pedía **120 huevos gigantes**, que sueltan criaturas de 41 a 45.

### Tu Cocina de 225 a 300, paso por paso

| Paso | A dónde manda la 1.5.8 | Qué tan alto | Lo bueno para un 35 |
|---|---|---|---|
| **Rango Artesano** (misión «Sorpresa de almejate») | Gadgetzan, Tanaris | Zona 42–50 | Hay que ir (la misión solo está ahí), **pero sin cazar**: por el camino, la ciudad es neutral |
| – 12 huevos gigantes | Rocs de Tanaris | 41–43 | **Comprarlos en la subasta**: nadie de tu nivel los suelta |
| – 10 carnes de almeja | La guía no sabe dónde | Las almejas las sueltan de 44 para arriba | **Comprarlas en la subasta** |
| – 20 quesos de Alterac | Se compran | – | El posadero de Costasur, a unos minutos de Menethil |
| **225–286:** serviola moteada (70 peces) | Receta en el puerto de Tanaris; el pez sale sobre todo en Tanaris, Feralas y Azshara | 41–55 | **225–260: Estofado de kodo pesado, en Desolace** (zona 31–38, kodos de 34–35; la receta la venden ahí y ya tienes el vuelo a Punta de Nijel) |
| **286–293:** salmón escama de sol | Receta en Tanaris; pez en Tierras del Interior y más alto | 42–55 | **260–300: comprar el pescado en la subasta o esperar al nivel 40.** No hay ruta segura a los 35, y Alfa debe decirlo |
| **293–300:** langosta | Receta en Feralas; pez solo en Azshara | 41–55 | Igual |

(El agua exacta de cada pez la da el juego, no el banco; las zonas salen de los datos. «A tu nivel» = hasta 2 niveles arriba.)

En los demás oficios pasa lo mismo: la guía no tiene semáforo de nivel y el «Guíame» falla en Primeros auxilios, Herrería,
Peletería, Sastrería e Ingeniería.

### La regla, una sola para todo Alfa

> **1. Primero lo de tu nivel:** lo que se compra, se pesca o se caza hasta 2 niveles arriba de ti, sin élites y en tierra que no
> sea del otro bando. De eso, lo más cercano.
> **2. Si no hay, se avisa antes de empezar,** una vez por ruta:

```
  Tanaris es nivel 42–50 y eres 35.
  [ Ir de todos modos ]   [ Buscar otra ]
```
```
  Los Baldíos es territorio de la Horda.
  [ Ir de todos modos ]   [ Buscar otra ]
```

- Sale **al empezar** (al abrir la guía, en «Guíame», «Llévame» o un plan), por fuera del rastreador, para que nada lo tape.
- No estorba: si lo ignoras, la flecha sigue. No se repite en esa ruta. No cuenta para el tope de mensajes.
- «Buscar otra» da la siguiente opción de tu nivel; si no existe, lo dice: «A tu nivel no hay: cómpralo en la subasta o vuelve al 40».
- El bando de cada zona **ya viene en los datos libres que usamos** (VMaNGOS); falta pasarlo a Alfa.

---

## Orden de trabajo

| # | Qué | Tamaño |
|---|---|---|
| 1 | El aullido vuelve a sonar, con su prueba | Chico |
| 2 | El lobo recibe en cada entrada; Lya espera la pantalla de carga y saluda al llegar | Chico |
| 3 | «Guíame» y las guías con la misma regla de nivel (+2, sin élites) | Mediano |
| 4 | El aviso antes de empezar, con sus dos botones y el bando de la zona | Mediano |
| 5 | Lo guardado al entrar ya no gotea; «Cuando la llame» se respeta | Chico |
| 6 | Apagar «se quedó atrás», los rincones y la plática de Lya de fábrica, también para el clan, con «Déjalo como estaba» | Chico |
| 7 | Tope de uno cada 10 minutos y un mensaje por suceso | Mediano |
| 8 | «¿Cuánto ruido?» como único control a la vista | Mediano |
| 9 | Las guías de oficio escogen receta por tu nivel (Cocina: kodo en Desolace) | Grande |

**Lo que necesito que decidas:**
1. ¿El lobo en **cada** entrada? (Yo digo que sí.)
2. ¿«Tranquilo» para todo el clan al actualizar, con su botón para regresar? (Yo digo que sí; si no, nadie lo va a notar.)

---

## Anexo A. Todo lo que Alfa dice solo

**S** = se queda · **C** = callado (campanita u Hoy) · **F** = fuera. Son las clases de mensaje; varias tienen muchos textos. Las
familias que no salieron en la hora medida están tomadas del código. «Dónde» es la carpeta `src/Alfa_…`.

**Al entrar**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| La intro del lobo | Primera entrada del día | Bienvenida/Bienvenida | S, siempre |
| Lya llega corriendo | Cada entrada | Lya/Cerebro | S |
| Saludo de Lya | Se guarda; lo dice al minuto 3 | Lya/Cerebro | S, al llegar |
| Tu última sesión | Cada entrada | Inicio/Sesion | C |
| «La última vez cazamos…» | Primera del día | Lya/Dia | F, repite |
| Quién de la hermandad está | 30 s tras entrar | Manada/Saludo | C |
| Lo nuevo de la versión | Al actualizar | Bienvenida | C |
| «El juego cambió de versión», respaldos, carpetas viejas | Cuando pasa | Mundo/Mundo, Nucleo/Respaldos, Viejas | C |
| Tu bando, dos pantallas, estilos, «usas tal addon», página nueva | Una vez cada uno | Kit/Bando, Escritorio, Estilos, Diagnostico, Lya/Guia | C |

**Lugares y viaje**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| Nombre de la zona en grande | Cada cambio; la misma, cada 10 min | Nucleo/Zonas | S la 1.ª vez; si no, F |
| Nombre del rincón | Cada rincón; el mismo, cada 30 min | Nucleo/Zonas | F |
| Ciudad y «Estás descansando» | Al entrar, cada 10 min | Zonas, Inicio/Recordatorios | C |
| Poca experiencia descansada | Al bajar | Inicio/Recordatorios | C |
| Zona peligrosa | Ya que llegaste | Rutas/Peligro, Zonas | S, **antes** de ir |
| Barco, zepelín, tranvía | Al llegar o zarpar | motor Nav/Alerts | S |
| Maestro de vuelo sin aprender | Al pasar cerca, una vez | Mundo/VueloCerca | S |
| «Toma el grifo», «Usa tu piedra» | Al seguir la flecha; cada 20 min | Rutas/Grifo, Hogar | C |
| «El juego te pasó a otra guarida» | Cada cambio, mín. 2 min | Manada/Guaridas | F |
| «Esto está lleno de cazadores» | Cada 15 min | Manada/Plano | C |
| Entras a una mazmorra | Cada 30 min | Nucleo/Zonas | S |

**Misiones y guías**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| Objetivos, lista, completada (chat) | Cada misión | motor Quests/PartyChat | S, en el chat |
| ¡Lista para entregar! | Cada misión que tu guía no lleva | Rutas/ListaAviso | C, repite |
| Cerrar mis misiones: al día, sigue… | Cada cambio | Rutas/Cerrar, CerrarTodo | C |
| ¡Cerraste tu ruta!, guía o plan terminado | Al terminar | Rutas/CerrarTodo, Planes, Inicio/Tiempo | S |
| Misiones sin terminar aquí | Una por zona | Rutas/Pendientes | C |
| «Antes de irte, entrega aquí» | Antes de volar; cada 10 min | Rutas/SalirZona | S |
| Registro casi lleno, misión fallida | Cuando pasa | Rutas/Diario | S |
| Escolta o misión con tiempo | Al verla | Rutas/Escolta | S |
| «Ya lo tienes en el banco» | Al tomarla (dos partes lo dicen) | Rutas/EnBanco, Bolsas/ParaMisiones | S, uno |
| Sigue la cadena, misiones nuevas por nivel, mientras estás aquí | Cuando pasa | Rutas/Cadena, AlSubir, Inicio/AvisosMotor | C |
| Misión de tu clase | Una vez | Inicio/AvisosMotor, Builds/Avisos | S |
| ¿Te pongo al día? | Al abrir una guía a medias | Rutas/AlDia | S |
| Consejo o historia de la misión | Cada 20 min | Lya/SuVoz, LoreMisiones | F |
| 5, 10, 25 misiones hoy | Al llegar | Lya/Dia, Cerebro | C |

**Tu personaje**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| ¡Nivel N! | Cada nivel | Inicio/Nivel | S |
| Habilidades por aprender | Cada nivel (tres partes lo dicen) | Inicio/Recordatorios, Nivel, Lya | C, dentro del nivel |
| Punto de talento, montura | Cuando toca | Builds, Comodidades/Montar | S |
| Equipo al 30 % · al 10 % | Al bajar | Inicio/Recordatorios, Lya | C · S |
| Bolsas casi llenas · llenas | Al llenarse (tres partes) | Recordatorios, Bolsas/Sugerencias, Lya | C · S |
| Comida, mejora de clase (cada 10 min), arma floja | Al faltar | Inicio/Comida, Recordatorios, Armas | C |
| Ponte esto, ponte la bolsa | Al recibirlo | Bolsas/Mejora, BolsaNueva | S |
| Abrir o aprender algo | Al recibirlo | Bolsas/Abrir | C |
| Morir (hasta 4 cosas) | Cada muerte | Lya/Cerebro, Muerte, Combate/Caida | S, una |
| Oficio en su tope | Al llegar | Lya/Oficios | S |
| Recurso nuevo, receta en verde, hechizo nuevo | Al pasar | Recoleccion/Avisos, Comercio/RecetasVerde, Lya/Clase | C |

**Lya platicando**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| Historia, consejos, curiosidades | Cada 3–4 min («Acompáñame») | Lya/Charla, Historias | F, a un clic |
| Pide y agradece salchichas | A ratos | Lya/Momentos | F, a un clic |
| La hora, la fiesta, tu mascota, la plática del grupo | A ratos | Lya/HoraReal, Ahora, Mascota, EnGrupo | F |
| Retos, recuerdos, tu historia, logros | Al cumplirse | Lya/Retos, Recuerdos, TuHistoria, Logros | C |
| Su cumpleaños | Una vez al año | Lya/Cumple | S |
| Descansa un rato | Cada 2 h | Lya/Pausa | S |
| «Antes de irte, tienes listas» | Al salir | Lya/Momentos | S |

**La Jauría y tu grupo**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| Se quedó atrás, cayó lejos | Cada 5 min por persona | Manada/Rezagados | F |
| Llamado de ayuda, tu cita | Cuando pasa | Manada/Llamado, Cita | S |
| Se conectó quien esperabas, te invita alguien que conoces, susurros en pelea | Cuando pasa | Manada/Vigilar, Companeros, Comodidades/Pendientes | S |
| Cazar juntos, ¿quién va a…?, lobo cerca | Una por persona o zona | Manada/Juntos, QuienVa, Cerca | C |
| Busca grupo, encargos, mentor, botín para otro, raro de la manada | Cuando llega | Manada/Tablon, Encargos, Mentor, Botin, Guaridas, Reloj | C |
| Festejos de otros y de la semana | Cuando llega | Manada/Logros, Hazanas, Bienvenida | C |

**Pelea y mazmorras**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| ¡Sal de ahí!, corte, amenaza, cuenta atrás, te atacan pescando | En la pelea | Combate, Pesca/Pelear | S |
| Lo que te falta antes de entrar | Una vez (dos partes) | Mazmorras/Cotejo, Inicio/Listo | S, una |
| Primera vez, para ti aquí, marcas, consumibles, aprendí esto | Hasta 5 al entrar | Mazmorras (varios) | C, en la tarjeta |
| Consejo del jefe | Una por jefe | Mazmorras/AntesDelJefe, Lya/Jefes | S |
| Intento, completaste, podio, resumen, final de Lya | Hasta 4 al terminar | Mazmorras, Lya/FinMazmorra | S, una |
| Revivir, ¿listos? | Cuando pasa | Curacion | S |

**Comercio, recolección y pesca**

| Qué | Cuándo | Dónde | |
|---|---|---|---|
| Vendí, reparé, compré (chat) | Cada comerciante | Comodidades/Mercader, Compras | S, en el chat |
| Reponer, cartas por vencer, se vendió, lista completa | Al abrir tienda, buzón o subasta | Comercio (varios) | S, uno por visita |
| Reventa, gangas, recetas | Al abrir tienda o subasta | Comercio/Reventa, Buscados, Recetas… | C |
| Raro o tesoro a la vista | Al verlo | Nucleo/Raros, motor Rares/Toast | S |
| Te falta la herramienta | Al intentarlo | Recoleccion/Avisos | S |
| Récords, meta del día, la hora del pez | Al pasar | Pesca/Barra, MetaDia, Temporada | C |
| Se acabó la calma · ya te lo dije 3 veces | Cuando pasa | Nucleo/Momentos | F |
| Errores de Alfa | Al fallar | Nucleo/Errores, Bienvenida/Reporte | C |

## Anexo B. Para quien lo arregle (v1.5.8)

| Falla | Dónde |
|---|---|
| Aullido mudo: `sonar()` llama a `N.Sonido(564211)`, que con un número usa `PlaySound` (pide un SoundKit) y no `PlaySoundFile`. Desde el commit d75fc05 (1.4.7) | `src/Alfa_Bienvenida/Bienvenida.lua:157`, `motor/Alfa/Base/Varios.lua:29` |
| Una vez al día: `introCada = "dia"` (U11, 1.4.9); emite `ALFA_INTRO_FIN` a los 0.5 s y Lya corre | `Bienvenida.lua:425-465`, `Pagina.lua:615`, `Lya/Cerebro.lua:1138` |
| El goteo: `Ce.QueHayDeNuevo(true)` en cada latido, con `pedido = true` | `Lya/Cerebro.lua:892, 1017` |
| La migración 9 deja `lya.frecuencia = "muchos"` a las cuentas viejas | `Lya/Cerebro.lua:84-92` |
| Rezagados no pide que hayan ido juntos | `Manada/Rezagados.lua:95-110` |
| El peligro va al final de la fila y el suelto se calla con el rastreador a la vista | `Rutas/Rastreador.lua:2100-2115`, `Rutas/Peligro.lua` (`Pg.RevisarCamino`) |
| La regla de zona usa solo el nivel más bajo (`lo >= nivel + 4`); hay dos tablas de niveles de zona | `Rutas/Peligro.lua` (`ARRIBA`), `Nucleo/Zonas.lua` (`Z.NIVELES`) y `AlfaMundo.NivelesZona` |
| `AD.MejorFuente` no mira nivel ni rango | `Nucleo/DatosPropios.lua:1916` (la usan `Rutas/Guias.lua:443`, `Comercio/Lista.lua:346`, `Pesca/Ventana.lua:200`) |
| `NIVEL_ARRIBA = 8`, y sin nadie de ese nivel acepta cualquiera | `Rutas/MotorPasos.lua:1148, 1187, 1217-1230` |
| El costo de una receta (`pesoDe`) no mira nivel ni zona | `Rutas/Oficios.lua:453`, `Rutas/OficiosCrear.lua:480` |
| Bando por zona: `area_template.team` de VMaNGOS (2 Alianza, 4 Horda) | `tools/datos.py` |

**Escenas** (solo miden; `python -I tools/escena.py <escena>` con `ALFA_DIST` puesto): `analisis159_calma_entrada.lua`
(`CALMA_CASO=login1|login2|reload|version`), `_hora.lua` (`CALMA_FREC`, `CALMA_RUIDO`, `CALMA_SOLO`), `_cocina.lua`,
`_recetas.lua`, `_oficios.lua` y `_peligro.lua`. Para la 1.4.6: `tools/banco/run.py` con el zip extraído y los módulos de
`git show v1.4.6:tools/prueba.py`. La hora y la entrada se corrieron con una copia de lo guardado en `BANCO_GUARDADAS`
(`respaldos/WTF-20261207-…`; los `.bak` para la 1.5.8): **pásale siempre una copia, el banco la sobrescribe**.

**Lo que el banco no ve:** los mensajes que llegan de otros lobos por la red (por eso se usó también tu historial real), el sonido
y la pantalla de carga.

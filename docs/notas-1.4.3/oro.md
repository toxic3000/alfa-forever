# 1.4.3 — área oro (Un plan para conseguir…, Recolección y Pesca)

Prueba: `tools/banco/prueba_143_oro.lua` (13 pasos, 0 errores con `dist-oro`). Textos: `M.EN` de Rutas, Recolección y Pesca + `textos/<loc>/Alfa_1.4.3-oro.json` (7 idiomas, huecos revisados).

## (a) Lo hecho

### Lo principal: «Un plan para conseguir…» (pedido de Toxic)
- **Qué:** escribes «40 lingotes de cobre», «20 tela de seda», «10 vendas de lino» o «100 de oro» y Alfa arma el plan por pasos. Lee plurales y sinónimos («lingotes» = barras, «tela» = paño), cantidad al principio o al final, y el oro en «100 de oro», «100g», «50 de plata».
- **Recetas (nada inventado ni de webs):** fundiciones de Minería (`D.FUNDIR`, `D.ALEACION`, nuevo `D.RINDE`: el bronce da 2), las metas «craft» con reactivos de las guías de oficios del motor y el recetario que Comercio lee del juego (`AlfaComercio.CatalogoRecetas`, con lo que rinde cada receta). Pasos encadenados de lo más hondo a la meta (bronce → fundir cobre y estaño → juntar menas).
- **Lo que tienes:** bolsas y banco (`AlfaBolsas.Cuantos`) y tus otros personajes (`Of.Otros`) se descuentan; si hay algo guardado, sale un paso «Sacar del banco / correo».
- **Dónde, según tu zona:** cada paso de juntar dice «Cerca de ti», «El lugar recomendado» (tu nivel y facción) y ahora también «La de más nodos» (`Ll.Opciones`), con distancia y si conviene volar. «¿Dónde?» abre el menú con todas y «Llévame» arma la ruta de Recolección en esa zona. Se rehace al cambiar de zona (caché por mapa, 30 s). La tela dice de qué nivel de humanoides sale y en qué zonas de tu facción; el cuero, que se desuella; lo que venden los comerciantes, quién y dónde (de las guías).
- **Comprar contra juntar:** con precios de Comercio, «en la subasta ≈ X c/u», lo que cuestan los materiales y lo que cuesta ya hecho; juntar dice cuántos nodos y cuánto tiempo (con tu ritmo real de Recolección si hay sesiones, si no ≈ 2 por nodo y 1 min).
- **Fundir/Fabricar:** cuántas veces, «A la forja» (instructor de Minería), «Al yunque» (Herrería), «A un fuego» (Cocina), o al instructor si te falta el oficio.
- **Se sigue como un plan:** «Seguir este plan» crea un plan de «Mis planes» con metas `objeto` + `paso`; el rastreador dice el paso y dónde («Juntar 5 × Mena de cobre · Cerca de ti: Durotar · 122 yd»), avanza solo con tus bolsas y su botón va al lugar correcto. «Agregar a mi plan» lo suma al plan activo.
- **Oro (revisado):** va por **oro por hora** (lo mejor primero, con la insignia «≈ X por hora» y «Lo mejor para ti»); lo que pasa de 8 h (`Cs.TOPE_MIN`) no se ofrece y se dice «Dejé fuera N formas que te llevarían más de 8 horas»; lo que no se mide (misiones) va al final. Un paso de juntar de más de 8 h dice «Es muchísimo…: comprarlo te sale mejor» o «pártelo en varios días». Bug arreglado: el comerciante «más cercano» no medía tu posición (`C and llamar(...)` dejaba solo el primer valor).
- **Oro:** «quiero 100 de oro» compara, con tiempo estimado: vender lo que no usas (Bolsas), cobrar misiones listas, juntar y vender lo que tu habilidad junta y más vale, fabricar y vender lo que sabes hacer con ganancia (precios de la subasta) y la ruta de misiones de oro. Cada una es un plan que se sigue. Si ya tienes ese oro, ofrece «N más».
- **Dónde está:** Asistente > Hacer oro (primera opción, «¿Qué quieres conseguir?»), Asistente > Mi propio plan, la sección «Mis planes» (primera tarjeta) y `/alfa conseguir 40 barras de cobre`. Ventana compacta del Kit (560×600, movible por la cabecera, recuerda su lugar), se cierra al entrar en combate y no abre en combate.
- Archivos: `src/Alfa_Rutas/Conseguir.lua` y `VistaConseguir.lua` (nuevos, en el .toc), `Planes.lua`, `Asistente.lua`, `VistaPlanes.lua`, `OficiosDatos.lua`; `src/Alfa_Recoleccion/Llevar.lua`.
- CHANGELOG: «**Un plan para conseguir…**: dile a Alfa "quiero 40 barras de cobre" o "quiero 100 de oro" y te arma los pasos: dónde juntar según la zona en la que estás (la más cercana, la mejor para tu nivel y la de más nodos), dónde fundir o fabricar, lo que ya tienes descontado y si te sale más barato comprarlo. Se sigue con la flecha como cualquier plan.» / «**A plan to get…**: tell Alfa "I want 40 copper bars" or "I want 100 gold" and it builds the steps: where to gather based on the zone you're in (the nearest, the best for your level and the one with the most nodes), where to smelt or craft, what you already have counted, and whether buying is cheaper. Follow it with the arrow like any plan.»

### 7. Reaparición de nodos medida
- Recolectar el mismo nodo otra vez anota el hueco (1 min a 3 h) por tipo de nodo (`N.Datos("recoleccion").reaparicion[clave] = { n, min, suma }`); con 3 o más, el hueco más corto reemplaza los 8 min fijos en lo tenue del mapa (`P.Reciente`) y en las paradas vacías de la ruta; el cuadro del pin dice «Según lo que has visto, vuelve en unos N minutos».
- Archivos: `Nodos.lua` (`R.AnotarReaparicion`, `R.Reaparece`), `Pines.lua`, `Ruta.lua`.
- CHANGELOG: «Recolección aprende cuánto tarda en volver cada mina y cada hierba según lo que tú ves, y deja de atenuarlas de más.» / «Gathering learns how long each mine and herb takes to come back from what you see, and stops dimming them too long.»

### 19. Pesca y Recolección duermen sin su oficio
- Recolección: sin Minería, Herboristería ni Pesca (con los oficios ya leídos) **y sin nada a la vista que no pida oficio** (los tesoros), el minimapa no vigila ni dibuja y la detección suelta los lanzamientos y el botín; al aprender un oficio o encender los tesoros despierta solo. Con los tesoros encendidos (de fábrica) todo sigue igual para quien no tiene oficios (revisión del coordinador: antes se apagaban los tesoros). `R.Dormido`, `R.SinOficioActivo`, aviso «sueno»: `Minimapa.lua`, `Deteccion.lua`; `R.Refiltrar` vuelve a revisar.
- Pesca: los 17 eventos frecuentes (cada clic, moverse, botín, bolsas, equipo, interacción…) pasan por `M.Pesado` (`Compat.lua`) y se sueltan sin Pesca; despierta con `SKILL_LINES_CHANGED` o al abrir el modo a mano (`M.RevisarSueno`, `AlfaPesca.Dormida`).
- CHANGELOG: «Si tu personaje no pesca ni recolecta, esas partes de Alfa se quedan dormidas y no gastan nada; despiertan solas al aprender el oficio.» / «If your character doesn't fish or gather, those parts of Alfa stay asleep and cost nothing; they wake up on their own when you learn the profession.»

### 58. La vuelta de tu nivel por zona
- En Recolección, con «Todos», el botón principal es «Vuelta de mi nivel»: una vuelta cerrada por las 40 paradas más cercanas de lo que todavía te da puntos (naranja, amarillo y verde), con cuánto tarda montado (con 3 s por parada) y cuántos lugares por hora, avisando si la acabas antes de que vuelvan los nodos (`Ruta.Estimado`, `Su.Vuelta`, `/alfa recoleccion vuelta`). La ruta lista también muestra ese estimado.
- CHANGELOG: «Recolección arma "la vuelta de tu nivel" en tu zona: solo lo que te da puntos, cuánto tarda cada vuelta y cuántos lugares por hora.» / «Gathering builds "your level's loop" in your zone: only what gives you points, how long each lap takes and how many spots per hour.»

### 59. Peces de evento y de horario
- Nuevo `src/Alfa_Pesca/Temporada.lua`: aviso 15 min antes del concurso de Tuercespina y al empezar (con «Guíame»), y los peces de horario aprendidos de tus propias capturas (al menos 6, todas en 12 h o menos mientras a otras horas pescabas otras cosas): tarjeta en la Guía y aviso al llegar a su zona en su hora (una vez al día). Ajuste `pesca.avisoEventos` (sí) en la página.
- CHANGELOG: «Pesca te avisa 15 minutos antes del concurso de Tuercespina, y aprende de tus capturas qué peces pican solo a ciertas horas para decírtelo cuando llegas.» / «Fishing warns you 15 minutes before the Stranglethorn contest, and learns from your catches which fish bite only at certain hours to tell you when you arrive.»

## (b) Lo que no se pudo (o a medias)
- **Datos de eventos:** Alfa solo trae un evento de pesca (el concurso). No hay datos propios de peces de temporada ni de horario; la estructura (`Tm.EVENTOS`) acepta más y los horarios salen solo de tus capturas.
- **Forja:** no hay datos de forjas; «A la forja» lleva al instructor de Minería (casi siempre hay una al lado).
- **Recetas sin datos:** lo que no está en las guías del motor ni en tu recetario (p. ej. la Poción de sanación sin haber abierto Alquimia) sale como «Conseguir» con «Guíame» (la guía del motor). Al abrir tu oficio una vez, Comercio lo aprende y el plan sí lo desarma.
- **Costo del comerciante:** las guías no traen precio de compra; solo se dice quién lo vende y dónde.
- **Tiempos de oro:** estimados (sin sesiones de Recolección tuyas, ≈ 2 por nodo y 1 min por nodo; se dice en la tarjeta).
- **Recolección dormida:** como los tesoros no piden oficio y vienen encendidos, un personaje sin oficios no duerme salvo que apague los tesoros; el ahorro del plan 19 en Recolección es para quien no los usa (en Pesca sí duerme siempre sin el oficio).

## (c) Para CLAUDE.md
- **1.4.3 (oro):** «Un plan para conseguir…» `src/Alfa_Rutas/Conseguir.lua` (`Cs.Interpretar/Buscar/Armar/Metas/Seguir/Ir/Oro/Donde`; recetas = `D.FUNDIR/ALEACION/RINDE` + metas craft de las guías del motor + `AlfaComercio.CatalogoRecetas`) y `VistaConseguir.lua` (`AlfaRuta.Conseguir`, `/alfa conseguir`). Las metas `objeto` de Planes llevan `paso` (`juntar/fundir/fabricar/comprar/traer/conseguir`), `veces`, `oficio`, `receta`, `como`; `Pl.Titulo/Estado/Ir/TextoIr` las mandan a Conseguir. `Ll.Opciones` agrega «La de más nodos»; `AlfaRecoleccion.ZonasDeNivel/Ritmo/LoQueJuntas/Pedido/Vuelta`.
- **Oro por hora (1.4.3):** `Cs.Oro` descarta lo de más de `Cs.TOPE_MIN` (8 h, `r.lentas`) y ordena por `o.porHora` (de `o.gana`). Ojo con `local a, b = C and f()`: solo llega el primer valor; usa `if C then a, b = f() end`.
- **Recolección 1.4.3:** reaparición medida `R.AnotarReaparicion/R.Reaparece(clave, defecto)` (3 huecos de 1 min a 3 h; usada en `P.Reciente` y `Ruta` libre); `R.Dormido()` sin oficios de recolección y sin tesoros a la vista (`R.SinOficioActivo`; aviso «sueno»: minimapa y detección se apagan; los tesoros nunca se apagan por esto); `Su.Vuelta(tipo, mapa)` + `Ruta.Estimado(r)`.
- **Pesca 1.4.3:** `M.Pesado(evento, fn)` (Compat.lua) en vez de `A.RegisterEvent` para eventos frecuentes: `M.Dormir/M.Dormido`, `M.RevisarSueno` (al leer oficios; abrir el modo despierta). `Temporada.lua`: `Tm.EVENTOS`, `Tm.Horario/Horarios/Tarjeta/Revisar`, ajuste `pesca.avisoEventos`, datos `DatosPersonaje("pesca").temporada`.

## (d) Para probar en el juego
1. `/alfa conseguir 40 barras de cobre`: ver los pasos (juntar menas, fundir), que «¿Dónde?» ofrezca cerca/recomendado/más nodos con distancias; cambiar de zona con la ventana abierta y ver que cambia.
2. «Seguir este plan»: el rastreador dice «Juntar 40 × Mena de cobre · Cerca de ti: …»; minar y ver que avanza; en «Fundir», «A la forja» lleva al instructor de Minería.
3. `20 barras de bronce` con algo de cobre en bolsas y estaño en el banco: lo descuenta y pide sacarlo del banco; confirmar que el bronce rinde 2 barras.
4. Con Alquimia o Sastrería abiertas una vez: `10 pociones…` / un rollo de tela se desarman en reactivos.
5. `/alfa conseguir 100 de oro`: las opciones con tiempos; seguir una.
6. Asistente > Hacer oro: primera opción «¿Qué quieres conseguir?». Entrar en combate con la ventana abierta: se cierra.
7. Un personaje sin oficios: minimapa sin pines de Recolección y la pesca sin escuchar clics (`/alfa rendimiento`); aprender Minería/Pesca y que despierten sin `/reload`.
8. Recolectar el mismo nodo varias veces (esperar a que vuelva): el cuadro del pin dice cuánto tarda en volver.
9. Recolección > «Vuelta de mi nivel»: la vuelta y su aviso con tiempo y lugares por hora.
10. Un domingo: aviso 15 min antes del concurso; tras pescar mucho a distintas horas, la tarjeta «Peces de horario» en la Guía.

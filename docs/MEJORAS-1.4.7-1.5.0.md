# Las 300 mejoras de la 1.4.7 a la 1.5.0

Cuatro listas de 75 (robustez R, optimización O, calidad C, trato amable U), cada mejora con su versión. Al hacer una, se marca `[x]` y se anota su prueba. Las rutas son relativas a la raíz.

## R. Robustez y funciones inteligentes

### Núcleo
- [x] R1 · 1.4.7 · `/alfa errores` como comando (lista, copiar, borrar); hoy solo desde Respaldos (`Rs.CopiarErrores`) aunque los textos lo nombran (Bolsas/Reemplazo.lua:521, Comercio/Pestanas.lua:121).
- [x] R2 · 1.4.7 · Guardar la pila del error (Errores.lua:82): `xpcall(fn, debugstack)` en reloj/eventos/FueraDeCombate, 2–3 marcos `Alfa_*` en `e.pila`.
- [x] R3 · 1.4.8 · Contexto en `N.AnotarError`: última página, combate, instancia, clave de tarea (sin nombre ni reino).
- [x] R4 · 1.4.7 · Volver a poner el manejador de errores en PLAYER_LOGIN y tras ADDON_LOADED de otros (Errores.lua:137-188).
- [x] R5 · 1.4.7 · Tarea apagada tras 5 fallos (Reloj.lua:167) se anota y Diagnóstico ofrece «Volver a encender».
- [x] R6 · 1.4.8 · Migración que falla 3 veces se salta y las demás corren; «Reintentar» en Diagnóstico (Nucleo.lua:689-693).
- [x] R7 · 1.4.8 · `N.Forma(t, plantilla)`: reparar datos guardados de tipo equivocado (Nucleo.lua:348-358).
- [ ] R8 · 1.4.9 · Respaldos fuera de AlfaNucleoDB (SavedVariables propio) y respaldo de lo valioso de `N.Datos`.
- [ ] R9 · 1.4.9 · Huella de los datos; si AlfaNucleoDB llega vacío, `ALFA_DATOS_DANADOS` con «Restaurar».
- [x] R10 · 1.4.8 · `N.FueraDeCombate` reparte lo pendiente en varios cuadros (Nucleo.lua:617-625).
- [ ] R11 · 1.5.0 · `N.MigracionDatos(id, n, fn)` por módulo (`AlfaNucleoDB[id]._v`).
### Datos propios
- [x] R12 · 1.4.7 · **Error:** `entregaPropia` (Rutas/Ligero.lua:125-146) empareja `Lugares[i]` con `Mundo[i]`, pero `AD.Lugares` se salta puntos sin mapa: guardar `c/wx/wy` en cada lugar.
- [x] R13 · 1.4.7 · Paquete cargado a medias: exigir todos los tipos y leer la razón de LoadAddOn (DISABLED/MISSING → «Activar»).
- [x] R14 · 1.4.8 · Índice de `linea()` medido; probar `string.find` con caché (memoria y tiempo).
- [x] R15 · 1.4.7 · datos.py escribe un objeto del mundo con id 0: filtrar `i > 0` y `revisar(d)` (ids ≤ 0, sin lugar, objetivos a ids inexistentes, % > 100).
- [x] R16 · 1.4.8 · Tipo `pnj_info` (rango, niveles, npcflag, clase de entrenador, spawntimesecs) y `AD.Info(npc)`.
- [x] R17 · 1.4.8 · Objetos ampliados: reactivos, munición, comida, agua, lo que vende cada comerciante (`maxcount`), precios de compra/venta.
- [x] R18 · 1.4.8 · Índices al revés en lotes (`M.Ceder`): `AD.DaMisiones(npc)`, `AD.PideObjeto(item)`, `AD.Siguientes(qid)`.
- [ ] R19 · 1.4.9 · PNJ de fiestas (`game_event_creature/gameobject`) marcados con su evento.
### Rutas
- [ ] R20 · 1.4.9 · «Misiones para ti cerca» en Buscar cerca, con `AD` (nivel, raza, clase, previas, excluyentes).
- [ ] R21 · 1.4.9 · «¿De dónde sale?» por objetivo de juntar (3 PNJ con % + comerciante, en `Ll.Opciones`).
- [ ] R22 · 1.4.9 · Plan de oro con lo que sueltan los enemigos (valor esperado × densidad) en `Cs.Oro`.
- [ ] R23 · 1.5.0 · Disponible.lua desde `AD.Mision` (motor solo para id ≥ 30000).
- [ ] R24 · 1.5.0 · Cadenas.lua desde `AD.Mision.antes` + `AD.Siguientes`, «esta misión abre…».
- [ ] R25 · 1.5.0 · (cubierto por «Alfa aprende Forever» de la 1.4.7).
### Inicio, Lya, Pesca
- [ ] R26 · 1.4.9 · «Para ti ahora»: «Te quedan 4 misiones verdes aquí» / «Aquí todo es gris: sube a X».
- [x] R27 · 1.4.7 · Podar «Tus personajes» (90 días) y reparar entradas.
- [x] R28 · 1.4.7 · Historial de Lya guardado por personaje (sobrevive a /reload).
- [ ] R29 · 1.4.9 · Aviso: «Este jefe suelta X para una misión que no tienes» (`AD.Botin` % negativo).
- [x] R30 · 1.4.8 · Pesca devuelve sonido y `SoftTarget*` al entrar si quedaron cambiados.
- [ ] R31 · 1.5.0 · Tipo «pesca» en datos.py (fishing_loot por área, bancos tipo 25) para «Aquí pescas».
### La Jauría
- [x] R32 · 1.4.7 · Mensajes de la Red de más de 255 tras `ConFaccion` (Red.lua:319-322): medir al final.
- [x] R33 · 1.4.7 · Separar mensaje malo de error del oyente (Red.lua:546-553); el error va a `N.AnotarError`.
- [x] R34 · 1.4.7 · Escena de mensajes basura por tipo (vacíos, largos, secretos, nan, otra facción, versión 9).
- [x] R35 · 1.4.8 · Posición cada 60 s si nadie escucha en 10 min; vuelve a 10 s al oír a alguien.
- [x] R36 · 1.4.8 · Costo de la Red por tipo en `/alfa manada estado`.
- [ ] R37 · 1.4.9 · Pines de la manada tras /reload (tenues hasta confirmar).
### Mazmorras
- [x] R38 · 1.4.8 · Validar lo aprendido en PinJefe (`jefesNpc`), los datos mandan.
- [ ] R39 · 1.4.9 · Fin de la vuelta por `ENCOUNTER_END` + `AD.JefeDeEncuentro`.
- [ ] R40 · 1.4.9 · Revisión antes de entrar: durabilidad, casillas, misiones sin tomar (`Co.Faltas`).
- [ ] R41 · 1.5.0 · Botín de jefes desde `AD.Botin` en `D.BotinDe` (sin Codex).
- [ ] R42 · 1.5.0 · «Prepárame» sin el motor (misiones de la instancia y botín de misión).
### Comercio, Bolsas, Combate, Curación
- [ ] R43 · 1.4.9 · «Siempre a la mano»: el comerciante más cercano que vende lo tuyo.
- [ ] R44 · 1.4.9 · Conseguir compara también el precio del comerciante (`buyprice`).
- [ ] R45 · 1.5.0 · Recetas de existencias limitadas (`maxcount`).
- [x] R46 · 1.4.8 · Juntar registros duplicados del mismo personaje («Toxic-» y «Toxic-Reino»).
- [ ] R47 · 1.4.9 · No vender lo que pide una misión que puedes tomar (`AD.PideObjeto`).
- [ ] R48 · 1.5.0 · ParaMisiones.lua con `AD.PideObjeto` + `C_QuestLog`.
- [ ] R49 · 1.5.0 · MarcaMision.lua con `AD.Mision.objetivos` + `AD.Fuentes`.
- [x] R50 · 1.4.7 · Curación: cambios del grupo en combate encolados, sin `SetAttribute`.
- [x] R51 · 1.4.8 · «Tu clic derecho ya no tiene hechizo» tras SPELLS_CHANGED.
### Mundo, Recolección, Comodidades, Enciclopedia, Builds, Bienvenida
- [ ] R52 · 1.5.0 · Peligros.lua con `AD.Info` (élites y raros).
- [ ] R53 · 1.5.0 · Servicios.lua con las banderas npcflag de `AD.Info`.
- [ ] R54 · 1.5.0 · Capa de raros con reloj («suele volver en ~1 h»).
- [ ] R55 · 1.5.0 · Llevar.lua completa zonas con nodos de `objetos_mundo` («sin ver aún»).
- [ ] R56 · 1.5.0 · Puntos de recolección que salen vacíos pesan menos.
- [x] R57 · 1.4.8 · No aceptar sola una misión con bolsas llenas si te da un objeto; decir el tiempo si lleva.
- [ ] R58 · 1.5.0 · Comodidades/Misiones.lua con `AD.Mision.exclusiva` (fuera `Alfa.Closes`).
- [ ] R59 · 1.4.9 · Origen.lua con `AD.Fuentes` sin Codex.
- [ ] R60 · 1.5.0 · Ficha del PNJ en el blanco: qué da, qué vende, qué suelta.
- [x] R61 · 1.4.8 · Talentos aplicados a medias: «Te faltan 3 puntos: Seguir».
- [x] R62 · 1.4.7 · Diagnóstico revisa Alfa_Datos (falta, apagado, otra versión).
- [ ] R63 · 1.4.9 · «Aligerar» en «Lo que más pesa» (`N.Podador(id, fn)`).
- [x] R64 · 1.4.8 · Perfiles con línea final «#fin n=… s=…»: detectar pegado cortado.
- [ ] R65 · 1.5.0 · Perfil por personaje ofrecido con un clic.
### Herramientas
- [x] R66 · 1.4.7 · tools/red.py: tabla de tipos de la Red desde el código, falla si se repite una letra; docs/RED.md.
- [x] R67 · 1.4.7 · El banco atrapa errores como el juego (`seterrorhandler`/`geterrorhandler` reales, api.lua:476-477).
- [x] R68 · 1.4.7 · Escena sin «PRUEBA:»/«errors:» falla («ESCENA SIN FIN»); migrar las ~30 viejas.
- [x] R69 · 1.4.7 · Trampas por regex en prueba.py: `local a, b = X and f()`, `tonumber(N.Leer(`, `ShowUIPanel(` en src/, `pairs(` en funciones que ceden.
- [x] R70 · 1.4.7 · empaquetar.py revisa Alfa_Datos y licencias, nada de desarrollo, sello de build (HEAD), tamaños contra el zip anterior.
- [x] R71 · 1.4.8 · tools/claves.py: `Get` sin `RegisterDefaults`, claves de reloj repetidas, migraciones repetidas.
- [x] R72 · 1.4.8 · Eventos y funciones del juego usados en src/ existen en referencia/.
- [ ] R73 · 1.4.9 · Resumen de datos.py comparable entre corridas (avisa caídas > 2 %, crecimiento > 20 %).
- [ ] R74 · 1.4.9 · tools/publicar.py con estado (pasos de VERSIONES.md, se detiene en CurseForge).
- [ ] R75 · 1.4.9 · Cuentas viejas reales anonimizadas en el banco (tools/fixture_wtf.py).

## C. Calidad y precisión

### Datos propios y mapas
- [x] C1 · 1.4.7 · (= R12) desfase de índices `Lugares`/`Mundo` en `entregaPropia`.
- [x] C2 · 1.4.7 · `AD.Lugares` no cachea listas vacías (C_Map aún no responde).
- [x] C3 · 1.4.7 · `AD.Cargar` guarda el motivo de LoadAddOn, reintenta en ADDON_LOADED, mensaje por motivo.
- [x] C4 · 1.4.8 · Índice por tramos o búsqueda con `find` (< 16 ms por cuadro).
- [x] C5 · 1.4.8 · Versión de formato del paquete (`D.Agregar("esquema","N")`).
- [ ] C6 · 1.4.9 · (cubierto por «Alfa aprende Forever»; extender a las ~100 sin «quién la da»).
- [ ] C7 · 1.4.9 · Corregir lugares de PNJ al hablar con ellos (GOSSIP/MERCHANT/TRAINER/QUEST_GREETING).
- [ ] C8 · 1.5.0 · Botín aprendido («visto por ti: 3 de 40») junto al % de la base.
- [x] C9 · 1.4.7 · `Mp.ZonaEn` acota x=1/y=1 como `zona_en` de datos.py.
- [x] C10 · 1.4.8 · `/alfa mapas` sigue tras /reload a medias.
- [ ] C11 · 1.4.9 · `Mp.TOPE` dinámico (hasta N huecos seguidos).
- [ ] C12 · 1.4.9 · Presupuesto de ms dentro de cada fila de la rejilla.
- [ ] C13 · 1.5.0 · Si cambió la versión del juego, sugerir `/alfa mapas` una vez.
- [ ] C14 · 1.5.0 · mapas.py convierte campo por campo (no lista por claves 1..n).
### tools/datos.py
- [x] C15 · 1.4.7 · Fuentes de objetos con `_probabilidades` (grupos con 0 %).
- [x] C16 · 1.4.7 · Referencias con `maxcount`: `1-(1-p)^maxcount`.
- [x] C17 · 1.4.8 · «antes»: `NextQuestId < 0` (activa) y `ExclusiveGroup` «una de»/«todas».
- [x] C18 · 1.4.8 · Sección «VMaNGOS contra CMaNGOS» en datos.md.
- [ ] C19 · 1.4.9 · (= R19) PNJ y objetos de eventos.
- [ ] C20 · 1.4.9 · `grupos()` parte los de r > 2·RADIO; histograma de radios.
- [ ] C21 · 1.5.0 · `pool_creature/pool_gameobject` marcados «uno de estos».
- [ ] C22 · 1.5.0 · Exportar z y escoger piso con lo que aprende la Brújula.
- [x] C23 · 1.4.7 · **Legal:** la base de Recolección (Base.lua:1-9) dice venir de Wowhead: cambiarla por VMaNGOS/CMaNGOS (adelantado a la 1.4.7 con los nodos propios).
### Rutas
- [x] C24 · 1.4.7 · `enemigosPropios` incluye objetos del mundo (`f.obj`) y el tipo 3 (usar).
- [x] C25 · 1.4.7 · `T.EnZona` por `AD.Mision(q).area`/uiMap, no por encabezado (Tiempo.lua:151, 427).
- [x] C26 · 1.4.7 · Conseguir descuenta el 5 % de la subasta y el depósito.
- [x] C27 · 1.4.7 · Reactivo solo de comerciante usa `Cs.PrecioComerciante` (no costo 0).
- [x] C28 · 1.4.8 · `Lg.Entrega` sin `desde` usa tu lugar.
- [x] C29 · 1.4.8 · «unos %d enemigos» cuenta el descanso (Nivel.lua:276).
- [x] C30 · 1.4.8 · Mis planes guarda el id, no «Objeto 1234»; nombre al pintar.
- [ ] C31 · 1.5.0 · `Ligero.mundo` siempre con `C_Map` (fuera `Compat.MapToWorld`).
### Inicio
- [x] C32 · 1.4.7 · Descanso de hasta 1,5 niveles (`Sb.Descanso` con ciclo).
- [x] C33 · 1.4.7 · `e.prom` resta pausas (AFK, subasta, vuelo).
- [x] C34 · 1.4.7 · Druida en forma: el festejo dice maná, no ira.
- [x] C35 · 1.4.8 · Sesion aparte el bono de descanso.
- [x] C36 · 1.4.8 · Medida cerca del nivel; «≈» en lo medido.
- [ ] C37 · 1.4.9 · Último festejo guardado una hora (`/alfa nivel` tras /reload).
- [ ] C38 · 1.4.9 · Instructor con TRAINER_UPDATE y pista del filtro «solo disponibles».
- [ ] C39 · 1.4.9 · Instructor por rango de niveles (si se saltó uno).
### Mazmorras
- [x] C40 · 1.4.7 · `Pj.Npc`: datos primero; aprender solo si el PNJ de datos está en boss1..5.
- [x] C41 · 1.4.7 · `armarPines`: número del diario contra encuentro (Brujula.lua:184).
- [x] C42 · 1.4.8 · «Cargando…» con tiempo límite y un reintento.
- [x] C43 · 1.4.8 · `D.MazmorraActual` con alas que comparten mapa (uiMap de `GetBestMapForUnit`).
- [x] C44 · 1.4.8 · Límite de instancias con la huella del GUID (zoneUID).
- [x] C45 · 1.4.8 · Intentos sobreviven /reload; clave por encuentro.
- [ ] C46 · 1.4.9 · `jefesNombre` por idioma.
- [ ] C47 · 1.4.9 · `Pj.AprenderBlanco` por GUID, no por nombre (secreto).
- [ ] C48 · 1.5.0 · `GetServerTime` para límite y vueltas.
### Flecha, mundo y viajes
- [x] C49 · 1.4.7 · Velocidad de cierre acotada (±40 yd/s) y reinicio ante saltos (Arrow.lua:2447).
- [ ] C50 · 1.4.9 · Una sola velocidad real (`GetUnitSpeed` con `N.LeerNumero`) por estado.
- [ ] C51 · 1.5.0 · Caché de `acumulado` con versión del camino (Trayecto.lua:335).
- [x] C52 · 1.4.8 · `dondeVoy` salta tramos sin lugar (Comodidades/Vuelo.lua:119).
- [ ] C53 · 1.4.9 · Tiempos de vuelo reales por origen→destino (va con la navegación propia).
- [ ] C54 · 1.5.0 · DistanciaPines y `R.Limites` sin `Compat.MapToWorld`.
### Recolección y Comercio
- [ ] C55 · 1.4.9 · `Ll.Ritmo` por tipo también en objetos por nodo.
- [ ] C56 · 1.5.0 · Plata y oro pesados con la probabilidad de las bases.
- [x] C57 · 1.4.8 · Comerciante leído también en MERCHANT_UPDATE.
- [ ] C58 · 1.4.9 · Guardar las 10 subastas más baratas (precio y cantidad) para costo de N.
- [ ] C59 · 1.5.0 · Tendencia por mediana.
- [ ] C60 · 1.5.0 · Día local en el historial de precios.
### Núcleo, idioma, Kit, Red
- [x] C61 · 1.4.7 · `N.Numero` redondea antes (12.97 → «13»).
- [x] C62 · 1.4.8 · `N.Duracion` por textos traducidos.
- [ ] C63 · 1.4.9 · `N.Plural` por idioma (francés 0, ruso 3 formas).
- [ ] C64 · 1.4.9 · `N.NivelMaximo()` en vez de 60 fijo.
- [x] C65 · 1.4.8 · `N.ObjetoListo(id, fn)` común (GET_ITEM_INFO_RECEIVED + ITEM_DATA_LOAD_RESULT).
- [x] C66 · 1.4.7 · (= R32) Red: reservar 6 caracteres para las marcas.
### Banco de pruebas
- [x] C67 · 1.4.7 · Ampliar prueba_146_datos_juego (desfase, orden de Fuentes, Botin negativo, JefeDeEncuentro, entradas raras, reintento).
- [x] C68 · 1.4.8 · Integridad del paquete real en prueba.py.
- [ ] C69 · 1.4.9 · `tools/prueba_datos.py` (SQLite en memoria).
- [ ] C70 · 1.4.9 · Escena de la estimación de la flecha.
- [ ] C71 · 1.4.9 · Escena de mapas raros (tipo 4, ciclos, bordes).
- [ ] C72 · 1.5.0 · `referencia/entregas.json`: 20 entregas medidas.
- [ ] C73 · 1.5.0 · `BANCO_RECARGA` (SavedVariables y recarga de módulos).
- [ ] C74 · 1.5.0 · `BANCO_SECRETOS=azar` en prueba_140_dia.
- [ ] C75 · 1.5.0 · Prueba de idiomas para números, duraciones, plurales y dinero.

## U. Trato amable (las que cambian valores de fábrica llevan migración)

### Bienvenida
- [x] U1 · 1.4.7 · Duración del asistente de una sola función (Asistente.lua:938/999).
- [x] U2 · 1.4.8 · «Para leer mejor» en la bienvenida corta (Asistente.lua:907, Pagina.lua:77-86).
- [x] U3 · 1.4.7 · Aviso final con botón «Ver mi configuración» (Asistente.lua:699).
- [x] U4 · 1.4.8 · Portada con `Ln.Todos(versión)`; versiones viejas plegadas (Asistente.lua:1015/1029/1195, Novedades.lua:38).
- [ ] U5 · 1.4.9 · «Equilibrado» dice que repara con fondos de la hermandad, o se apaga (migración) (Pasos.lua:395).
- [ ] U6 · 1.4.9 · «¿Cuánto ruido?» Tranquilo/Normal/Todo con `N.ConDeshacer` (Perfiles.lua:220).
- [ ] U7 · 1.5.0 · Lya en 3 niveles (acompáñame / lo importante / cuando la llame), fábrica «normal» con migración.
- [x] U8 · 1.4.8 · `K.Asistente` con teclado (Enter, Alt+←) fuera de combate (Plantillas.lua:212).
- [x] U9 · 1.4.7 · Textos de la primera vez para recoleccion, vista, comodidades, pantallas, bienvenida (PrimeraVez.lua:39).
- [ ] U10 · 1.5.0 · «Enséñame» señala controles reales por página.
- [ ] U11 · 1.4.9 · Intro del lobo una vez al día de fábrica (migración).
- [x] U12 · 1.4.8 · «Tus atajos» por módulo, con buscador y filtro «Sin tecla» (Teclas.lua:74).
- [x] U13 · 1.4.7 · Sección «Con el ratón» con los gestos escondidos.
- [ ] U14 · 1.4.9 · Tecla ocupada dice quién la usa (Basicos.lua:446).
- [ ] U15 · 1.4.9 · Acomodar: «Cancelar» y Ctrl+Z (Acomodar.lua:576).
- [x] U16 · 1.4.7 · Botón «‹» con ayuda «Volver a … (Alt+←)» (Bienvenida/Ventana.lua:227).
- [x] U17 · 1.4.7 · «Recargar ahora» en Respaldos (Respaldos.lua:56).
- [ ] U18 · 1.5.0 · Una sola escala de ventanas o las dos juntas (Pagina.lua:89).
### Núcleo y Kit
- [ ] U19 · 1.4.9 · Clic derecho en un interruptor del Kit = valor de fábrica con Deshacer (Basicos.lua:645).
- [x] U20 · 1.4.8 · Toda la fila de `K.FilaAjuste` clicable (Bloques.lua:1023).
- [x] U21 · 1.4.8 · Fila apagada dice «Prende «X» para usarlo» (Bloques.lua:1054).
- [x] U22 · 1.4.8 · Insignia «Nuevo» en filas de la versión actual; buscar «nuevo».
- [ ] U23 · 1.4.9 · `K.BotonIcono` con zona de clic ≥ 24 px.
- [ ] U24 · 1.5.0 · Letra en 3 escalones (migración); la de Lya la sigue.
- [ ] U25 · 1.5.0 · Tab/Mayús+Tab y Espacio en ventanas del Kit.
- [x] U26 · 1.4.8 · «Se puede al salir de combate» → lo deja en espera y lo abre al terminar (38 lugares).
- [x] U27 · 1.4.7 · «Calma 30 min / Quitar la calma» en el menú de Alfa (`O.MenuItems`).
- [ ] U28 · 1.4.9 · Clic derecho en un aviso: «Callar los avisos de «Módulo»» con Deshacer.
- [ ] U29 · 1.5.0 · Tras 3 cierres con X del mismo módulo, preguntar una vez «¿Callo estos?».
- [ ] U30 · 1.5.0 · Una sola ventana de «lo que te perdiste» con pestañas.
- [x] U31 · 1.4.7 · Fuera palabras técnicas («Codex», «Lua», «/reload») en textos; regla en revisar.py.
- [x] U32 · 1.4.7 · Subtítulos ≤ 60 letras con punto final; `prueba_letras` revisa el largo.
- [x] U33 · 1.4.8 · Ctrl+clic en «Comandos de Alfa» corre los que no piden nada.
### Opciones y búsqueda
- [x] U34 · 1.4.8 · Filas del Kit en la búsqueda (índice en `grupo:Fila`, clic con `O.IrAlAjuste`).
- [x] U35 · 1.4.8 · Siempre hasta 2 preguntas de Lya que coincidan en la búsqueda.
- [ ] U36 · 1.4.9 · Palabras parecidas en la búsqueda («plata» → Comercio).
- [ ] U37 · 1.5.0 · Filtro «Lo que cambiaste» con «Volver a como venía».
### Lya, Hoy
- [x] U38 · 1.4.8 · Lya enseña Conseguir, mapa por dentro, podio, ¡Nivel N!, dos pantallas, acomodar, modo, perfiles, calma (`AlfaLya.Ensenar`).
- [x] U39 · 1.4.7 · Respuestas de Lya con botón en vez de «Escribe /alfa…» (Guia.lua:96/119/135).
- [x] U40 · 1.4.7 · «Lo nuevo para ti» de la 1.4.6 con podio, ¡Nivel N!, botín del jefe, cada uno con «Ver».
- [x] U41 · 1.4.7 · «Callada 42 min más · Quitar» en su menú (Lya.lua:501).
- [ ] U42 · 1.4.9 · «Tus avisos» de Hoy como enlace (Inicio.lua:1966).
- [ ] U43 · 1.5.0 · Lugares rápidos de Buscar cerca elegibles (Inicio.lua:1318).
### Rutas, planes y oro
- [x] U44 · 1.4.7 · Ayuda en «Agregar a mi plan» y «Seguir este plan» (VistaConseguir.lua:239).
- [x] U45 · 1.4.8 · «Llévame a la subasta» y «Abrir mi oficio» cuando no sabe qué deja más.
- [x] U46 · 1.4.7 · Ejemplos de Conseguir como botones que llenan el buscador.
- [ ] U47 · 1.5.0 · Nombres distintos para cada «plan»; Lya explica la diferencia.
- [ ] U48 · 1.4.9 · Quitar una meta con «Deshacer».
- [x] U49 · 1.4.8 · Botón «⋯» en el rastreador con el menú del clic derecho.
- [ ] U50 · 1.5.0 · Cada paso del plan dice por qué va así.
### Mundo, Mazmorras
- [x] U51 · 1.4.7 · «Centrar en mí» igual en los dos mapas.
- [x] U52 · 1.4.8 · Ícono propio de capas.
- [x] U53 · 1.4.8 · Color del marcador con nombre y palomita (daltonismo).
- [x] U54 · 1.4.8 · Mapa de mazmorra vacío con «Ver la que te toca», «Llévame a la entrada», «Ver su camino».
- [ ] U55 · 1.4.9 · Línea corta «¿Por qué aproximado?», leyenda y pista de controles en el mapa de mazmorra.
- [ ] U56 · 1.4.9 · Botín desconocido con «Buscar en la Enciclopedia» y «lo aprendo al pelear».
- [ ] U57 · 1.4.9 · Primera vez en una mazmorra: Lya ofrece el mapa por dentro una vez.
### La Jauría, Bolsas, Comercio, Vista, Combate, Curación
- [ ] U58 · 1.5.0 · Tarjeta «Lo que compartes con la manada» y «Dejar de compartir todo».
- [ ] U59 · 1.5.0 · Decir en el asistente que `censo` y `ficha` comparten (y en la tarjeta).
- [ ] U60 · 1.5.0 · Tarjeta de cómo funciona la Red (vía y último mensaje).
- [x] U61 · 1.4.7 · «Prenderlo» en «Con quién cazaste» apagado (Companeros.lua:534).
- [ ] U62 · 1.4.9 · La Jauría: «Lo esencial» primero y «Más de la manada» plegable.
- [x] U63 · 1.4.7 · «Llévame al banco» cuando no hay foto del banco (Bolsas/Ventana.lua:836).
- [ ] U64 · 1.4.9 · Botones de la cabecera de Bolsas con texto si cabe y leyenda.
- [ ] U65 · 1.4.9 · Tras vender grises: «Ver lo que vendí» y «Recomprar».
- [x] U66 · 1.4.7 · «Reiniciar gráficos» con un solo estilo de botón (Vista/Ventana.lua:487/683).
- [ ] U67 · 1.4.9 · «Restablecer» posición de marcos con Deshacer.
- [ ] U68 · 1.4.9 · La × cierra; «No volver a mostrar» aparte (Reacciones, Rotacion).
- [ ] U69 · 1.5.0 · Colores de Curación con los del Kit (daltonismo).
### Banco y textos
- [x] U70 · 1.4.8 · `prueba_botones` falla con botones de solo ícono sin ayuda («SIN NOMBRE»).
- [x] U71 · 1.4.8 · `prueba_botones` anota vacíos sin salida.
- [ ] U72 · 1.5.0 · `prueba_letras` mide contraste (4,5:1; 7:1 alto contraste).
- [ ] U73 · 1.5.0 · Escena del primer día con tope de avisos en 10 min.
- [ ] U74 · 1.5.0 · Galería de accesibilidad.
- [x] U75 · 1.4.7 · revisar.py: textos que mandan a otro lado sin botón.

## O. Optimización (medir con tools/perfil.py: CARGA, ENTRAR, RELOJ 60 s, MAPA, RÁFAGA x100, CUADROS x300, COMBATE, VIVA)

### Banco
- [x] O1 · 1.4.7 · `tools/memoria.py`: desglose de AlfaNucleoDB por claves desde respaldos/; topes en prueba.py.
- [x] O2 · 1.4.7 · Ráfagas nuevas en perfil.lua (NAME_PLATE_UNIT_ADDED, SPELL_UPDATE_COOLDOWN, CHAT_MSG_LOOT, GET_ITEM_INFO_RECEIVED, MODIFIER_STATE_CHANGED, UNIT_SPELLCAST_SUCCEEDED party1, UNIT_AURA raid1..40).
- [x] O3 · 1.4.8 · Escenas «MAZMORRA 60 s» y «BANDA 40».
- [x] O4 · 1.4.8 · Escena de cuadro de objeto 5 s (4 ganchos ItemLines) con tope.
### Núcleo y Kit
- [x] O5 · 1.4.7 · `N.Ligero()` en local refrescado con SETTING_CHANGED (Reloj.lua:184).
- [x] O6 · 1.4.7 · `N.UnaSiNo` (no reinicia el plazo si ya hay tarea) (Reloj.lua:207).
- [ ] O7 · 1.4.9 · `olvidar()` de cachés solo si cambió la firma del diario (Reloj.lua:349).
- [ ] O8 · 1.4.9 · `N.Diario()`/`N.AlDiario(clave, fn)`: una lectura por ráfaga de QUEST_LOG_UPDATE con firma (22 oyentes).
- [x] O9 · 1.4.7 · `N.Antirrebote(clave, seg, fn)` en lugar de `pendiente + A.After(...)` (10 lugares).
- [x] O10 · 1.4.7 · Caché de rutas en `N.Get` (Nucleo.lua:342).
- [x] O11 · 1.4.8 · En inglés, `L[...]` guarda con `rawset` (Nucleo.lua:102).
- [ ] O12 · 1.4.9 · `N.Tarea`: un solo presupuesto por cuadro para los 4 planificadores por lotes.
- [x] O13 · 1.4.7 · Caché de `K.Hex` por token (Tokens.lua:119).
- [ ] O14 · 1.5.0 · `K.Repintar` solo lo visible; el resto en OnShow.
- [x] O15 · 1.4.7 · `K.Encajar` recuerda texto+ancho (Tokens.lua:811).
- [x] O16 · 1.4.7 · Raton.lua: MODIFIER_STATE_CHANGED solo con Mayús, cada 0,5 s, nada en combate; Movible.lua:664 con `N.UnaSiNo`.
- [ ] O17 · 1.4.9 · Índice de AlfaDatos sin copiar líneas (posiciones + `find`), caché fija con tope.
- [ ] O18 · 1.4.9 · Respaldos solo si cambió la firma y solo lo que difiere de fábrica.
- [ ] O19 · 1.5.0 · `M.EN` a un paquete en inglés a pedido (~1,4 MB que en español sobran).
- [x] O20 · 1.4.8 · Anuncio: comprobaciones a la revisión de 0,5 s; el chico con AnimationGroup.
### Flecha y motor propio
- [x] O21 · 1.4.8 · Reloj de arena: `SetRotation` solo si cambia (Arrow.lua:231).
- [x] O22 · 1.4.8 · Aro, halo y huella con AnimationGroup (Arrow.lua:2707).
- [x] O23 · 1.4.8 · `SAMPLE_INTERVAL` según distancia y quietud (Arrow.lua:55).
- [x] O24 · 1.4.7 · `W.SetProgress` y huella solo si cambia el píxel (Alerts.lua:232, Toast.lua:347).
### Rutas
- [x] O25 · 1.4.8 · Vuelta.lua:374 con `N.UnaSiNo`.
- [ ] O26 · 1.5.0 · Meta «lugar» según distancia; nada en taxi (Planes.lua:656).
- [x] O27 · 1.4.8 · ObjetoMision.lua:173 pinta por eventos.
- [ ] O28 · 1.4.9 · Guías guardadas sin campos fijos; podar las de 30 días (Guias.lua:104, 49 KB).
- [ ] O29 · 1.4.9 · Oyentes de QUEST_LOG_UPDATE de Rutas a `N.AlDiario`.
### Curación y Combate
- [x] O30 · 1.4.7 · Eventos por unidad de Curación solo con `opt("activo")` (Marcos.lua:1690).
- [x] O31 · 1.4.7 · UNIT_HEALTH solo del jugador para `DetectarEscalaVida` (Marcos.lua:1753).
- [x] O32 · 1.4.7 · Listos.lua: UNIT_AURA solo con la placa a la vista, `N.UnaSiNo`.
- [ ] O33 · 1.4.9 · SinBuff.lua por eventos, sin sondeo.
- [x] O34 · 1.4.7 · Amenaza solo de player/target (Combate.lua:497).
- [x] O35 · 1.4.8 · SPELL_UPDATE_COOLDOWN solo con recargas largas activas.
- [ ] O36 · 1.4.9 · MarcaMision por GUID y generación del diario.
- [x] O37 · 1.4.7 · MarcaMision: una pasada por cuadro para placas nuevas (sin un `A.After` por placa).
### Comodidades y Bolsas
- [ ] O38 · 1.4.9 · Recargas: ajuste en local, no enganchar con el ajuste apagado (Recargas.lua:231).
- [x] O39 · 1.4.8 · Info.lua: solo lo que cambió; acomodar si cambió un ancho.
- [x] O40 · 1.4.8 · Bolsas/Ventana.lua:1748 sin cierres por BAG_UPDATE.
- [ ] O41 · 1.4.9 · `D.LineaCuadro` con caché por id.
- [ ] O42 · 1.4.9 · `Co.Linea` con caché por enlace hasta PLAYER_EQUIPMENT_CHANGED.
- [ ] O43 · 1.4.9 · Guardar el enlace solo si trae más que el id.
- [x] O44 · 1.4.8 · Guardar.lua: QUEST_ACCEPTED/QUEST_REMOVED, no cada QUEST_LOG_UPDATE.
### Comercio
- [x] O45 · 1.4.8 · Presupuesto de escaneo 3 ms y pausa en combate (Precios.lua:114).
- [ ] O46 · 1.5.0 · `M.Anotar` reutiliza tablas.
- [ ] O47 · 1.4.9 · comercio.reinos compacto (757 KB): cadena, tope 4000, poda 30 días.
- [ ] O48 · 1.4.9 · comercio.catalogo sin nombres (104 KB).
- [ ] O49 · 1.5.0 · Envios.lua sin sondeo (gancho al OnShow).
- [x] O50 · 1.4.7 · Forjas.lua: UNIT_SPELLCAST_SUCCEEDED solo del jugador.
### Manada y Mazmorras
- [ ] O51 · 1.5.0 · `N.AlVerUnidad`: un solo oído de placas y ratón.
- [x] O52 · 1.4.8 · Guaridas: no repartir el GUID si la capa se confirmó hace < 10 s.
- [x] O53 · 1.4.8 · Red: patrón constante y tablas reutilizadas.
- [ ] O54 · 1.4.9 · Juntos.lua manda solo si cambió la firma del diario.
- [x] O55 · 1.4.8 · Brújula: giro cada 0,2 s, repintado completo por eventos y cada 2 s.
- [x] O56 · 1.4.7 · EnVivo.lua:436 con antirrebote.
- [ ] O57 · 1.5.0 · Consejos de mazmorras a pedido (paquete aparte).
### Mundo, Recolección, Pesca, Lya
- [x] O58 · 1.4.8 · Mundo/Ventana.lua: comparar valores sueltos, no firmas con `format`.
- [ ] O59 · 1.4.9 · Rastro.lua: yardas enteras y poda en una pasada.
- [ ] O60 · 1.5.0 · Base de recolección a pedido (va con los nodos propios).
- [ ] O61 · 1.5.0 · `R.Indice` por mapa y sin repetidos al construir.
- [x] O62 · 1.4.7 · Recolección/Ruta.lua pausa en combate.
- [ ] O63 · 1.5.0 · Minimapa de Recolección: mover solo si cambió el píxel.
- [ ] O64 · 1.4.9 · pesca.registro compacto.
- [x] O65 · 1.4.7 · Barra de pesca: escribir el tiempo solo al cambiar el segundo; estilo fijo.
- [ ] O66 · 1.5.0 · `N.Pesado` para eventos de unidad de módulos dormidos.
- [ ] O67 · 1.4.9 · lya.historias: tope 150 000 y sin campos repetidos.
- [ ] O68 · 1.5.0 · Animación de Lya con AnimationGroup (Ticker de respaldo).
### Hoy, Bienvenida, Enciclopedia, Builds, Vista
- [ ] O69 · 1.5.0 · `firmaPaso` sin tablas cada segundo.
- [ ] O70 · 1.5.0 · `alertas()` armadas solo si cambió la firma.
- [x] O71 · 1.4.8 · Escritorio revisa el ratón solo si se movió.
- [ ] O72 · 1.5.0 · Escritorio y Asistente a pedido (paquete aparte).
- [ ] O73 · 1.5.0 · Enciclopedia a pedido.
- [ ] O74 · 1.5.0 · Builds: solo tu clase al entrar.
- [ ] O75 · 1.5.0 · Grano de Vista con AnimationGroup (no despierta el reloj).

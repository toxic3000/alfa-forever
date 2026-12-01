# Paridad 1.5.0 contra 1.4.6

Generado por `python -I tools/paridad.py` (no editar a mano: se reescribe). Las dos versiones corren
la misma escena (`tools/banco/paridad.lua`) en su propio banco, con el mismo juego fiel
(`tools/banco/fiel.lua`, `BANCO_FIEL=1`: pantalla de 768, mapas medidos, objetos que llegan tarde,
letras de verdad, lo protegido en pelea). Ver `docs/notas-1.5.0/banco-vs-juego.md`.

- 1.4.6: 1.4.6 · 1.5.0: 1.5.0
- Acciones: 804 · igual: 414 · mejor: 18 · nuevo: 256 · peor: 3 · quitado: 111 · roto: 2
- **Rotas o peores sin firmar: 0** (se firman en `tools/banco/referencia/paridad_aceptada.json`)


## Abrir cada página (mediana de 3 corridas, ms del banco)

| página | 1.4.6 | 1.5.0 | |
|---|---:|---:|---|
| bienvenida | 36.0 | 36.0 |  |
| bolsas | 18.0 | 19.0 |  |
| builds | 29.0 | 12.0 |  |
| combate | 20.0 | 22.0 |  |
| comercio | 23.0 | 23.0 |  |
| comodidades | 19.0 | 21.0 |  |
| curacion | 17.0 | 18.0 |  |
| enciclopedia | 7.0 | 5.0 |  |
| inicio | 34.0 | 30.0 |  |
| lya | 21.0 | 22.0 |  |
| manada | 25.0 | 25.0 |  |
| mazmorras | 67.0 | 31.0 |  |
| mundo | 19.0 | 18.0 |  |
| pantallas | 7.0 | 7.0 |  |
| pesca | 19.0 | 22.0 |  |
| planes | 5.0 | 4.0 |  |
| recoleccion | 12.0 | 10.0 |  |
| rutas | 17.0 | 16.0 |  |
| vista | 8.0 | 8.0 |  |

## Acciones

| acción | veredicto | evidencia | firmada |
|---|---|---|---|
| `comando:dungeontoast` | roto | la 1.5.0 no lo reconoce: Alfa: No conozco «/alfa dungeontoast». Todos los comandos: /alfa comandos. | Comando de prueba del motor para mostrar la tarjeta de mazmorra a mano (docs/KIT.md): no era para jugadores; se fue con el motor (BRIEF-oleada3). |
| `comando:questdb` | roto | la 1.5.0 no lo reconoce: Alfa: No conozco «/alfa questdb». Todos los comandos: /alfa comandos. | Comando de depuración de la base de misiones del motor de Polestar (Alfa_QuestDB): no era para jugadores y la 1.5.0 quitó el motor a propósito (docs/notas-1.5.0/BRIEF-oleada3.md). |
| `comando:next` | peor | no hace nada que se vea (la 1.4.6: Alfa: No hay ninguna gu�­a seleccionada. Usa /alfa guides para elegir una.) | Igual que comando:prev: con guía avanza el paso (lo ve el rastreador, no el chat); sin guía dice «No sigues ninguna guía: /alfa guides para elegir una.». |
| `comando:prev` | peor | no hace nada que se vea (la 1.4.6: Alfa: No hay ninguna gu�­a seleccionada. Usa /alfa guides para elegir una.) | Con la guía que la 1.5.0 elige al entrar, /alfa prev en el primer paso no tiene a dónde ir (mover() devuelve false); en la 1.4.6 del barrido no había guía y decía «No hay ninguna guía seleccionada». Sin guía, la 1.5.0 dice «No sigues ninguna guía: /alfa guides para elegir una.» (motor/Alfa/UI/Interfaz.lua, conGuia). |
| `comando:welcome` | peor | no hace nada que se vea (la 1.4.6: AlfaBienvenidaVentana; cambiaba lo que se ve) | Falso positivo del orden: /alfa bienvenida (justo antes) ya dejó abierta la bienvenida; solo, /alfa welcome la abre en las dos versiones (alias nuevo en Alfa_Nucleo/Comandos.lua). |
| `comando:aprende` | nuevo |  |  |
| `comando:errores` | nuevo |  |  |
| `comando:montura` | nuevo |  |  |
| `comando:niveles` | nuevo |  |  |
| `comando:ruido` | nuevo |  |  |
| `comando:viaje` | nuevo |  |  |
| `botones:bolsas` | mejor | 1.4.6: 24 de 24 con efecto; 1.5.0: 30 de 30 |  |
| `botones:builds` | mejor | 1.4.6: 15 de 15 con efecto; 1.5.0: 19 de 19; no se pudieron volver a encontrar: 11 / 11 | Consecuencia de pagina2:builds en el barrido (la página no estaba abierta para buscar sus botones); revisado aparte. |
| `botones:combate` | mejor | 1.4.6: 14 de 14 con efecto; 1.5.0: 27 de 27 |  |
| `botones:comercio` | mejor | 1.4.6: 24 de 24 con efecto; 1.5.0: 30 de 30 |  |
| `botones:comodidades` | mejor | 1.4.6: 16 de 16 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 2 / 0 |  |
| `botones:curacion` | mejor | 1.4.6: 18 de 18 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 1 / 0 |  |
| `botones:enciclopedia` | mejor | 1.4.6: 21 de 22 con efecto; 1.5.0: 24 de 25 |  |
| `botones:lya` | mejor | 1.4.6: 23 de 23 con efecto; 1.5.0: 30 de 30 |  |
| `botones:manada` | mejor | 1.4.6: 13 de 13 con efecto; 1.5.0: 30 de 30 |  |
| `botones:mundo` | mejor | 1.4.6: 21 de 21 con efecto; 1.5.0: 28 de 28; no se pudieron volver a encontrar: 1 / 2 |  |
| `botones:pantallas` | mejor | 1.4.6: 8 de 8 con efecto; 1.5.0: 23 de 23 |  |
| `botones:pesca` | mejor | 1.4.6: 18 de 18 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 1 / 0 |  |
| `botones:recoleccion` | mejor | 1.4.6: 8 de 8 con efecto; 1.5.0: 23 de 23 |  |
| `botones:rutas` | mejor | 1.4.6: 29 de 29 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 1 / 0 |  |
| `botones:vista` | mejor | 1.4.6: 10 de 10 con efecto; 1.5.0: 17 de 17 |  |
| `pelea:bolsas-abiertas-botin` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 167 bloqueos en pelea |  |
| `pelea:morir-y-revivir` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 2 bloqueos en pelea |  |
| `pelea:paginas` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 2 bloqueos en pelea |  |
| `anuncio` | igual | 1 → 2 ms |  |
| `aviso:acciones` | igual | 1 → 0 ms |  |
| `aviso:largo` | igual | 0 → 0 ms |  |
| `aviso:simple` | igual | 0 → 1 ms |  |
| `botones:bienvenida` | igual | 1.4.6: 30 de 30 con efecto; 1.5.0: 30 de 30 |  |
| `botones:inicio` | igual | 1.4.6: 30 de 30 con efecto; 1.5.0: 30 de 30 |  |
| `botones:mazmorras` | igual | 1.4.6: 3 de 3 con efecto; 1.5.0: 3 de 3; no se pudieron volver a encontrar: 14 / 13 |  |
| `botones:planes` | igual | 1.4.6: 9 de 10 con efecto; 1.5.0: 9 de 10; no se pudieron volver a encontrar: 1 / 1 |  |
| `comando:acomodar` | igual | 8 → 6 ms |  |
| `comando:alts` | igual | 31 → 4 ms |  |
| `comando:arrow` | igual | 1 → 0 ms |  |
| `comando:audio` | igual | 0 → 0 ms |  |
| `comando:avisame` | igual | 0 → 0 ms |  |
| `comando:avisos` | igual | 2 → 2 ms |  |
| `comando:ayuda` | igual | 54 → 51 ms |  |
| `comando:bags` | igual | 0 → 33 ms |  |
| `comando:banco` | igual | 6 → 7 ms |  |
| `comando:basico` | igual | 4 → 4 ms |  |
| `comando:bienvenida` | igual | 24 → 18 ms |  |
| `comando:bolsas` | igual | 11 → 16 ms |  |
| `comando:builds` | igual | 43 → 13 ms |  |
| `comando:calma` | igual | 0 → 1 ms |  |
| `comando:camino` | igual | 30 → 10 ms |  |
| `comando:cerca` | igual | 2 → 2 ms |  |
| `comando:cita` | igual | 31 → 26 ms |  |
| `comando:classtoast` | igual | 9 → 0 ms |  |
| `comando:close` | igual | 1 → 0 ms |  |
| `comando:comandos` | igual | 16 → 19 ms |  |
| `comando:combate` | igual | 26 → 28 ms |  |
| `comando:comercio` | igual | 27 → 30 ms |  |
| `comando:comodidades` | igual | 25 → 28 ms |  |
| `comando:companeros` | igual | 8 → 3 ms |  |
| `comando:confirmar` | igual | 3 → 3 ms |  |
| `comando:conseguir` | igual | 48 → 35 ms |  |
| `comando:copiar` | igual | 0 → 0 ms |  |
| `comando:curacion` | igual | 20 → 21 ms |  |
| `comando:datos` | igual | 27 → 17 ms |  |
| `comando:diagnostico` | igual | 8 → 5 ms |  |
| `comando:discord` | igual | 1 → 1 ms |  |
| `comando:dps` | igual | 0 → 0 ms |  |
| `comando:dungeons` | igual | 97 → 45 ms |  |
| `comando:encargo` | igual | 16 → 14 ms |  |
| `comando:enciclopedia` | igual | 12 → 6 ms |  |
| `comando:escritorio` | igual | 5 → 9 ms |  |
| `comando:estilo` | igual | 45 → 49 ms |  |
| `comando:ficha` | igual | 4 → 1 ms |  |
| `comando:filtrado` | igual | 0 → 0 ms |  |
| `comando:gamepad` | igual | 5 → 1 ms |  |
| `comando:gear` | igual | 0 → 8 ms |  |
| `comando:graficos` | igual | 53 → 44 ms |  |
| `comando:guia` | igual | 1 → 1 ms |  |
| `comando:guide` | igual | 0 → 0 ms |  |
| `comando:guides` | igual | 14 → 5 ms |  |
| `comando:hide` | igual | 0 → 0 ms |  |
| `comando:historias` | igual | 6 → 3 ms |  |
| `comando:ignorados` | igual | 1 → 1 ms |  |
| `comando:import` | igual | 16 → 0 ms |  |
| `comando:inicio` | igual | 29 → 23 ms |  |
| `comando:instances` | igual | 0 → 5 ms |  |
| `comando:ir` | igual | 5 → 6 ms |  |
| `comando:legado` | igual | 18 → 7 ms |  |
| `comando:limpia` | igual | 1 → 1 ms |  |
| `comando:limpio` | igual | 4 → 3 ms |  |
| `comando:listo` | igual | 0 → 1 ms |  |
| `comando:llevame` | igual | 1 → 2 ms |  |
| `comando:lobito` | igual | 1 → 1 ms |  |
| `comando:lobos` | igual | 2 → 2 ms |  |
| `comando:logros` | igual | 13 → 10 ms |  |
| `comando:lookup` | igual | 13 → 2 ms |  |
| `comando:lya` | igual | 1 → 0 ms |  |
| `comando:manada` | igual | 15 → 12 ms |  |
| `comando:mapa` | igual | 4 → 2 ms |  |
| `comando:mapas` | igual | 0 → 0 ms |  |
| `comando:mascotas` | igual | 13 → 2 ms |  |
| `comando:mazmorras` | igual | 6 → 4 ms |  |
| `comando:mentor` | igual | 0 → 0 ms |  |
| `comando:mision` | igual | 1 → 0 ms |  |
| `comando:monturas` | igual | 27 → 2 ms | Falso positivo del banco: la línea de chat de la 1.4.6 («Mapas medidos…») es de /alfa mapas, que mide en segundo plano y terminó justo en esta acción; /alfa monturas no escribe en el chat en ninguna de las dos. |
| `comando:mount` | igual | 0 → 0 ms |  |
| `comando:mundo` | igual | 28 → 18 ms |  |
| `comando:near` | igual | 0 → 1 ms |  |
| `comando:nivel` | igual | 1 → 0 ms |  |
| `comando:nota` | igual | 0 → 0 ms |  |
| `comando:options` | igual | 8 → 7 ms |  |
| `comando:packs` | igual | 7 → 1 ms |  |
| `comando:paisaje` | igual | 10 → 8 ms |  |
| `comando:party` | igual | 1 → 0 ms |  |
| `comando:path` | igual | 0 → 15 ms |  |
| `comando:perdi` | igual | 8 → 5 ms |  |
| `comando:perfil` | igual | 0 → 0 ms |  |
| `comando:pesca` | igual | 0 → 1 ms |  |
| `comando:plano` | igual | 1 → 0 ms |  |
| `comando:podio` | igual | 0 → 0 ms |  |
| `comando:questlog` | igual | 0 → 0 ms |  |
| `comando:rares` | igual | 32 → 2 ms |  |
| `comando:raton` | igual | 0 → 0 ms |  |
| `comando:recoleccion` | igual | 17 → 10 ms |  |
| `comando:recorrido` | igual | 10 → 9 ms |  |
| `comando:rendimiento` | igual | 367 → 190 ms |  |
| `comando:reopen` | igual | 3 → 1 ms |  |
| `comando:report` | igual | 6 → 5 ms |  |
| `comando:restock` | igual | 0 → 0 ms |  |
| `comando:revisar` | igual | 0 → 0 ms |  |
| `comando:route` | igual | 0 → 9 ms |  |
| `comando:rutas` | igual | 12 → 10 ms | Falso positivo del banco: la línea de la 1.4.6 («Revisar: N páginas revisadas…») es de /alfa revisar, que corrió antes y terminó en esta acción; /alfa rutas abre la página en las dos. |
| `comando:seguro` | igual | 1 → 2 ms |  |
| `comando:semana` | igual | 3 → 2 ms |  |
| `comando:sesion` | igual | 0 → 0 ms |  |
| `comando:show` | igual | 2 → 1 ms |  |
| `comando:silenciar` | igual | 0 → 1 ms |  |
| `comando:skip` | igual | 4 → 1 ms |  |
| `comando:skipleg` | igual | 0 → 0 ms |  |
| `comando:sonido` | igual | 0 → 0 ms |  |
| `comando:spot` | igual | 0 → 0 ms |  |
| `comando:status` | igual | 0 → 0 ms |  |
| `comando:susurros` | igual | 0 → 0 ms |  |
| `comando:tab` | igual | 0 → 1 ms |  |
| `comando:tabs` | igual | 0 → 1 ms |  |
| `comando:talentos` | igual | 9 → 7 ms |  |
| `comando:talents` | igual | 9 → 7 ms |  |
| `comando:teclas` | igual | 18 → 19 ms |  |
| `comando:temporada` | igual | 6 → 5 ms |  |
| `comando:update` | igual | 0 → 0 ms |  |
| `comando:way` | igual | 1 → 0 ms |  |
| `comando:whatsnew` | igual | 6 → 0 ms |  |
| `comando:where` | igual | 1 → 1 ms |  |
| `comando:wiki` | igual | 21 → 1 ms |  |
| `comando:xp` | igual | 0 → 0 ms |  |
| `comando:zen` | igual | 1 → 0 ms |  |
| `entrar` | igual | 193 → 114 ms |  |
| `evento:botin` | igual | 0 → 0 ms |  |
| `evento:mision` | igual | 1 → 0 ms |  |
| `evento:nivel` | igual | 3 → 12 ms |  |
| `evento:zona` | igual | 0 → 0 ms |  |
| `flecha:cerca banco` | igual | 23 → 10 ms |  |
| `flecha:cerca posada` | igual | 24 → 146 ms |  |
| `flecha:cerca vuelo` | igual | 22 → 22 ms |  |
| `flecha:llevame Orgrimmar` | igual | 13 → 15 ms |  |
| `flecha:mision` | igual | 10 → 7 ms |  |
| `lya:decir` | igual | 0 → 0 ms |  |
| `mapa:abrir` | igual | 3 → 4 ms |  |
| `mapa:cerca:1429` | igual | 275 → 199 ms |  |
| `mapa:zona:1411` | igual | 44 → 51 ms | Basura de índices que se arman una vez por sesión con los datos propios de Alfa (peligros, servicios y colores de misiones del mapa, Alfa_Mundo/Peligros.lua, Servicios.lua, MisionesColor.lua) mientras miras las primeras zonas; la 1.4.6 los traía hechos en su Codex, que pagaba al entrar (al entrar: 54,7 MB contra 37,6 MB de ahora). En toda la visita al mapa la 1.5.0 está a la par o mejor (abrir + 1411 + 1413: 20 179 KB contra 20 448 KB al firmarlo; desde que los tres índices comparten 3 ms por cuadro, unos 10 800 KB). Lo vigila prueba_150_mapa_visita.lua: la visita entera a la par de la 1.4.6 o menos y 1411 en 5,5 MB o menos (29/11/2026). |
| `mapa:zona:1413` | igual | 73 → 51 ms |  |
| `mapa:zona:1429` | igual | 84 → 83 ms |  |
| `mapa:zona:1437` | igual | 98 → 107 ms |  |
| `pagina2:bienvenida` | igual | 22 → 19 ms |  |
| `pagina2:bolsas` | igual | 15 → 17 ms |  |
| `pagina2:builds` | igual | 8 → 7 ms | Falso positivo del orden del barrido (el estado que dejaron los botones de la página anterior): abrir Builds dos veces seguidas, sola, la deja abierta en las dos versiones (revisado el 29/11/2026). |
| `pagina2:combate` | igual | 8 → 9 ms |  |
| `pagina2:comercio` | igual | 12 → 15 ms |  |
| `pagina2:comodidades` | igual | 3 → 3 ms |  |
| `pagina2:curacion` | igual | 17 → 14 ms |  |
| `pagina2:enciclopedia` | igual | 4 → 4 ms |  |
| `pagina2:inicio` | igual | 10 → 10 ms |  |
| `pagina2:lya` | igual | 15 → 16 ms |  |
| `pagina2:manada` | igual | 21 → 13 ms |  |
| `pagina2:mazmorras` | igual | 4 → 5 ms |  |
| `pagina2:mundo` | igual | 9 → 8 ms |  |
| `pagina2:pantallas` | igual | 7 → 6 ms |  |
| `pagina2:pesca` | igual | 18 → 15 ms |  |
| `pagina2:planes` | igual | 3 → 3 ms |  |
| `pagina2:recoleccion` | igual | 7 → 8 ms |  |
| `pagina2:rutas` | igual | 11 → 9 ms |  |
| `pagina2:vista` | igual | 8 → 6 ms |  |
| `pagina:bienvenida` | igual | 31 → 21 ms |  |
| `pagina:bolsas` | igual | 30 → 24 ms |  |
| `pagina:builds` | igual | 13 → 10 ms |  |
| `pagina:combate` | igual | 27 → 28 ms |  |
| `pagina:comercio` | igual | 22 → 36 ms |  |
| `pagina:comodidades` | igual | 22 → 28 ms |  |
| `pagina:curacion` | igual | 23 → 20 ms |  |
| `pagina:enciclopedia` | igual | 14 → 12 ms |  |
| `pagina:inicio` | igual | 47 → 38 ms |  |
| `pagina:lya` | igual | 17 → 18 ms |  |
| `pagina:manada` | igual | 32 → 32 ms |  |
| `pagina:mazmorras` | igual | 83 → 35 ms |  |
| `pagina:mundo` | igual | 8 → 9 ms | La basura de más no es de la página: es la red de salidas de zona (Alfa_Mundo/Entradas.lua) que se arma en segundo plano mientras se mide. En la 1.4.6 del banco fiel el juego no contestaba la zona de cada punto y no se armaba nada; ahora Geo.Cadena la sabe (RejillaDatos.lua) y se arma como en el juego: una sola vez por sesión y de a 3 ms por cuadro (lo revisa prueba_150_mapa_fiel.lua, «las salidas de zona se arman una vez y por partes»). |
| `pagina:pantallas` | igual | 11 → 7 ms |  |
| `pagina:pesca` | igual | 35 → 24 ms |  |
| `pagina:planes` | igual | 9 → 8 ms |  |
| `pagina:recoleccion` | igual | 16 → 12 ms |  |
| `pagina:rutas` | igual | 35 → 32 ms |  |
| `pagina:vista` | igual | 13 → 8 ms |  |
| `ventana:bolsas` | igual | 12 → 11 ms |  |
| `ventana:comandos` | igual | 17 → 13 ms |  |
| `ventana:enciclopedia` | igual | 9 → 6 ms | Coordinador (30/11/2026): la basura al abrir es la carga del paquete de objetos de Alfa (~4 MB, el banco la cuenta dos veces: texto fuente y cadena) más crear la ventana (~1,7 MB) y las primeras vueltas del armado por partes (~1,3-2 MB). La 1.4.6 cargaba su Codex al entrar, así que aquí no lo paga. En total la 1.5.0 cuesta menos (paridad --carga: entrar + Enciclopedia + Planes 2625 ms / 217 MB contra 3360 ms / 287 MB; Enciclopedia sola 90 MB contra 204 MB asignados). Topes en prueba_150_enciclopedia_abrir (cuadro ≤ 2,6 MB; tres vueltas sin paquetes ≤ 3,9 MB). |
| `ventana:ficha` | igual | 5 → 4 ms |  |
| `ventana:rastreador` | igual | 1 → 1 ms |  |

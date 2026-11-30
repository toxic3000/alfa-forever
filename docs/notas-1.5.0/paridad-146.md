# Paridad 1.5.0 contra 1.4.6

Generado por `python -I tools/paridad.py` (no editar a mano: se reescribe). Las dos versiones corren
la misma escena (`tools/banco/paridad.lua`) en su propio banco, con el mismo juego fiel
(`tools/banco/fiel.lua`, `BANCO_FIEL=1`: pantalla de 768, mapas medidos, objetos que llegan tarde,
letras de verdad, lo protegido en pelea). Ver `docs/notas-1.5.0/banco-vs-juego.md`.

- 1.4.6: 1.4.6 · 1.5.0: 1.5.0
- Acciones: 803 · igual: 412 · mejor: 18 · nuevo: 255 · peor: 4 · quitado: 112 · roto: 2
- **Rotas o peores sin firmar: 1** (se firman en `tools/banco/referencia/paridad_aceptada.json`)


## Abrir cada página (mediana de 3 corridas, ms del banco)

| página | 1.4.6 | 1.5.0 | |
|---|---:|---:|---|
| bienvenida | 38.0 | 37.0 |  |
| bolsas | 19.0 | 20.0 |  |
| builds | 32.0 | 14.0 |  |
| combate | 20.0 | 22.0 |  |
| comercio | 22.0 | 24.0 |  |
| comodidades | 20.0 | 22.0 |  |
| curacion | 18.0 | 19.0 |  |
| enciclopedia | 7.0 | 6.0 |  |
| inicio | 40.0 | 32.0 |  |
| lya | 23.0 | 22.0 |  |
| manada | 27.0 | 27.0 |  |
| mazmorras | 68.0 | 32.0 |  |
| mundo | 19.0 | 19.0 |  |
| pantallas | 8.0 | 7.0 |  |
| pesca | 23.0 | 23.0 |  |
| planes | 5.0 | 4.0 |  |
| recoleccion | 12.0 | 10.0 |  |
| rutas | 18.0 | 17.0 |  |
| vista | 8.0 | 8.0 |  |

## Acciones

| acción | veredicto | evidencia | firmada |
|---|---|---|---|
| `comando:dungeontoast` | roto | la 1.5.0 no lo reconoce: Alfa: No conozco «/alfa dungeontoast». Todos los comandos: /alfa comandos. | Comando de prueba del motor para mostrar la tarjeta de mazmorra a mano (docs/KIT.md): no era para jugadores; se fue con el motor (BRIEF-oleada3). |
| `comando:questdb` | roto | la 1.5.0 no lo reconoce: Alfa: No conozco «/alfa questdb». Todos los comandos: /alfa comandos. | Comando de depuración de la base de misiones del motor de Polestar (Alfa_QuestDB): no era para jugadores y la 1.5.0 quitó el motor a propósito (docs/notas-1.5.0/BRIEF-oleada3.md). |
| `comando:next` | peor | no hace nada que se vea (la 1.4.6: Alfa: No hay ninguna gu�­a seleccionada. Usa /alfa guides para elegir una.) | Igual que comando:prev: con guía avanza el paso (lo ve el rastreador, no el chat); sin guía dice «No sigues ninguna guía: /alfa guides para elegir una.». |
| `comando:prev` | peor | no hace nada que se vea (la 1.4.6: Alfa: No hay ninguna gu�­a seleccionada. Usa /alfa guides para elegir una.) | Con la guía que la 1.5.0 elige al entrar, /alfa prev en el primer paso no tiene a dónde ir (mover() devuelve false); en la 1.4.6 del barrido no había guía y decía «No hay ninguna guía seleccionada». Sin guía, la 1.5.0 dice «No sigues ninguna guía: /alfa guides para elegir una.» (motor/Alfa/UI/Interfaz.lua, conGuia). |
| `comando:welcome` | peor | no hace nada que se vea (la 1.4.6: AlfaBienvenidaVentana; cambiaba lo que se ve) | Falso positivo del orden: /alfa bienvenida (justo antes) ya dejó abierta la bienvenida; solo, /alfa welcome la abre en las dos versiones (alias nuevo en Alfa_Nucleo/Comandos.lua). |
| `ventana:enciclopedia` | peor | más basura: 7771 KB contra 3801 KB |  |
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
| `botones:mundo` | mejor | 1.4.6: 21 de 21 con efecto; 1.5.0: 26 de 26; no se pudieron volver a encontrar: 1 / 4 |  |
| `botones:pantallas` | mejor | 1.4.6: 8 de 8 con efecto; 1.5.0: 23 de 23 |  |
| `botones:pesca` | mejor | 1.4.6: 18 de 18 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 1 / 0 |  |
| `botones:recoleccion` | mejor | 1.4.6: 8 de 8 con efecto; 1.5.0: 23 de 23 |  |
| `botones:rutas` | mejor | 1.4.6: 29 de 29 con efecto; 1.5.0: 30 de 30; no se pudieron volver a encontrar: 1 / 0 |  |
| `botones:vista` | mejor | 1.4.6: 10 de 10 con efecto; 1.5.0: 17 de 17 |  |
| `pelea:bolsas-abiertas-botin` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 167 bloqueos en pelea |  |
| `pelea:morir-y-revivir` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 2 bloqueos en pelea |  |
| `pelea:paginas` | mejor | la 1.4.6 daba un error de Lua aquí; la 1.5.0 no; la 1.4.6 tenía 2 bloqueos en pelea |  |
| `anuncio` | igual | 2 → 1 ms |  |
| `aviso:acciones` | igual | 1 → 1 ms |  |
| `aviso:largo` | igual | 1 → 0 ms |  |
| `aviso:simple` | igual | 1 → 0 ms |  |
| `botones:bienvenida` | igual | 1.4.6: 30 de 30 con efecto; 1.5.0: 30 de 30 |  |
| `botones:inicio` | igual | 1.4.6: 30 de 30 con efecto; 1.5.0: 30 de 30 |  |
| `botones:mazmorras` | igual | 1.4.6: 3 de 3 con efecto; 1.5.0: 3 de 3; no se pudieron volver a encontrar: 14 / 13 |  |
| `botones:planes` | igual | 1.4.6: 9 de 10 con efecto; 1.5.0: 9 de 10; no se pudieron volver a encontrar: 1 / 1 |  |
| `comando:acomodar` | igual | 8 → 9 ms |  |
| `comando:alts` | igual | 43 → 6 ms |  |
| `comando:arrow` | igual | 1 → 1 ms |  |
| `comando:audio` | igual | 0 → 0 ms |  |
| `comando:avisame` | igual | 1 → 0 ms |  |
| `comando:avisos` | igual | 3 → 2 ms |  |
| `comando:ayuda` | igual | 224 → 49 ms |  |
| `comando:bags` | igual | 1 → 36 ms |  |
| `comando:banco` | igual | 7 → 5 ms |  |
| `comando:basico` | igual | 5 → 4 ms |  |
| `comando:bienvenida` | igual | 31 → 21 ms |  |
| `comando:bolsas` | igual | 15 → 16 ms |  |
| `comando:builds` | igual | 46 → 15 ms |  |
| `comando:calma` | igual | 1 → 0 ms |  |
| `comando:camino` | igual | 32 → 10 ms |  |
| `comando:cerca` | igual | 3 → 2 ms |  |
| `comando:cita` | igual | 38 → 36 ms |  |
| `comando:classtoast` | igual | 12 → 1 ms |  |
| `comando:close` | igual | 2 → 1 ms |  |
| `comando:comandos` | igual | 23 → 19 ms |  |
| `comando:combate` | igual | 32 → 32 ms |  |
| `comando:comercio` | igual | 29 → 28 ms |  |
| `comando:comodidades` | igual | 28 → 39 ms |  |
| `comando:companeros` | igual | 10 → 4 ms |  |
| `comando:confirmar` | igual | 4 → 3 ms |  |
| `comando:conseguir` | igual | 52 → 30 ms |  |
| `comando:copiar` | igual | 0 → 0 ms |  |
| `comando:curacion` | igual | 26 → 19 ms |  |
| `comando:datos` | igual | 35 → 19 ms |  |
| `comando:diagnostico` | igual | 10 → 6 ms |  |
| `comando:discord` | igual | 1 → 1 ms |  |
| `comando:dps` | igual | 0 → 0 ms |  |
| `comando:dungeons` | igual | 106 → 37 ms |  |
| `comando:encargo` | igual | 18 → 15 ms |  |
| `comando:enciclopedia` | igual | 10 → 8 ms |  |
| `comando:escritorio` | igual | 6 → 5 ms |  |
| `comando:estilo` | igual | 61 → 42 ms |  |
| `comando:ficha` | igual | 5 → 1 ms |  |
| `comando:filtrado` | igual | 0 → 0 ms |  |
| `comando:gamepad` | igual | 5 → 1 ms |  |
| `comando:gear` | igual | 0 → 11 ms |  |
| `comando:graficos` | igual | 67 → 44 ms |  |
| `comando:guia` | igual | 1 → 0 ms |  |
| `comando:guide` | igual | 0 → 0 ms |  |
| `comando:guides` | igual | 12 → 5 ms |  |
| `comando:hide` | igual | 1 → 0 ms |  |
| `comando:historias` | igual | 5 → 4 ms |  |
| `comando:ignorados` | igual | 1 → 1 ms |  |
| `comando:import` | igual | 22 → 0 ms |  |
| `comando:inicio` | igual | 36 → 26 ms |  |
| `comando:instances` | igual | 0 → 5 ms |  |
| `comando:ir` | igual | 5 → 5 ms |  |
| `comando:legado` | igual | 21 → 10 ms |  |
| `comando:limpia` | igual | 1 → 0 ms |  |
| `comando:limpio` | igual | 5 → 3 ms |  |
| `comando:listo` | igual | 1 → 1 ms |  |
| `comando:llevame` | igual | 2 → 1 ms |  |
| `comando:lobito` | igual | 1 → 1 ms |  |
| `comando:lobos` | igual | 3 → 1 ms |  |
| `comando:logros` | igual | 20 → 9 ms |  |
| `comando:lookup` | igual | 12 → 2 ms |  |
| `comando:lya` | igual | 1 → 0 ms |  |
| `comando:manada` | igual | 17 → 13 ms |  |
| `comando:mapa` | igual | 5 → 3 ms |  |
| `comando:mapas` | igual | 1 → 0 ms |  |
| `comando:mascotas` | igual | 18 → 1 ms |  |
| `comando:mazmorras` | igual | 5 → 4 ms |  |
| `comando:mentor` | igual | 0 → 0 ms |  |
| `comando:mision` | igual | 1 → 0 ms |  |
| `comando:monturas` | igual | 30 → 2 ms | Falso positivo del banco: la línea de chat de la 1.4.6 («Mapas medidos…») es de /alfa mapas, que mide en segundo plano y terminó justo en esta acción; /alfa monturas no escribe en el chat en ninguna de las dos. |
| `comando:mount` | igual | 0 → 0 ms |  |
| `comando:mundo` | igual | 28 → 19 ms |  |
| `comando:near` | igual | 0 → 0 ms |  |
| `comando:nivel` | igual | 0 → 0 ms |  |
| `comando:nota` | igual | 1 → 1 ms |  |
| `comando:options` | igual | 12 → 6 ms |  |
| `comando:packs` | igual | 8 → 1 ms |  |
| `comando:paisaje` | igual | 14 → 8 ms |  |
| `comando:party` | igual | 0 → 1 ms |  |
| `comando:path` | igual | 0 → 16 ms |  |
| `comando:perdi` | igual | 11 → 4 ms |  |
| `comando:perfil` | igual | 0 → 0 ms |  |
| `comando:pesca` | igual | 0 → 1 ms |  |
| `comando:plano` | igual | 0 → 0 ms |  |
| `comando:podio` | igual | 0 → 0 ms |  |
| `comando:questlog` | igual | 1 → 0 ms |  |
| `comando:rares` | igual | 56 → 1 ms |  |
| `comando:raton` | igual | 1 → 0 ms |  |
| `comando:recoleccion` | igual | 17 → 9 ms |  |
| `comando:recorrido` | igual | 12 → 8 ms |  |
| `comando:rendimiento` | igual | 510 → 178 ms |  |
| `comando:reopen` | igual | 3 → 0 ms |  |
| `comando:report` | igual | 7 → 5 ms |  |
| `comando:restock` | igual | 0 → 0 ms |  |
| `comando:revisar` | igual | 1 → 0 ms |  |
| `comando:route` | igual | 0 → 9 ms |  |
| `comando:rutas` | igual | 10 → 10 ms | Falso positivo del banco: la línea de la 1.4.6 («Revisar: N páginas revisadas…») es de /alfa revisar, que corrió antes y terminó en esta acción; /alfa rutas abre la página en las dos. |
| `comando:seguro` | igual | 1 → 2 ms |  |
| `comando:semana` | igual | 4 → 2 ms |  |
| `comando:sesion` | igual | 0 → 0 ms |  |
| `comando:show` | igual | 1 → 1 ms |  |
| `comando:silenciar` | igual | 1 → 1 ms |  |
| `comando:skip` | igual | 6 → 1 ms |  |
| `comando:skipleg` | igual | 0 → 0 ms |  |
| `comando:sonido` | igual | 0 → 1 ms |  |
| `comando:spot` | igual | 0 → 0 ms |  |
| `comando:status` | igual | 0 → 0 ms |  |
| `comando:susurros` | igual | 0 → 0 ms |  |
| `comando:tab` | igual | 0 → 1 ms |  |
| `comando:tabs` | igual | 0 → 1 ms |  |
| `comando:talentos` | igual | 9 → 7 ms |  |
| `comando:talents` | igual | 8 → 7 ms |  |
| `comando:teclas` | igual | 17 → 18 ms |  |
| `comando:temporada` | igual | 5 → 5 ms |  |
| `comando:update` | igual | 0 → 0 ms |  |
| `comando:way` | igual | 1 → 0 ms |  |
| `comando:whatsnew` | igual | 7 → 0 ms |  |
| `comando:where` | igual | 1 → 1 ms |  |
| `comando:wiki` | igual | 19 → 1 ms |  |
| `comando:xp` | igual | 0 → 0 ms |  |
| `comando:zen` | igual | 0 → 0 ms |  |
| `entrar` | igual | 632 → 121 ms |  |
| `evento:botin` | igual | 0 → 0 ms |  |
| `evento:mision` | igual | 0 → 1 ms |  |
| `evento:nivel` | igual | 5 → 17 ms |  |
| `evento:zona` | igual | 0 → 1 ms |  |
| `flecha:cerca banco` | igual | 29 → 11 ms |  |
| `flecha:cerca posada` | igual | 27 → 146 ms |  |
| `flecha:cerca vuelo` | igual | 29 → 13 ms |  |
| `flecha:llevame Orgrimmar` | igual | 18 → 11 ms |  |
| `flecha:mision` | igual | 12 → 7 ms |  |
| `lya:decir` | igual | 0 → 0 ms |  |
| `mapa:abrir` | igual | 4 → 4 ms |  |
| `mapa:cerca:1429` | igual | 350 → 201 ms |  |
| `mapa:zona:1411` | igual | 41 → 32 ms | Basura de índices que se arman una vez por sesión con los datos propios de Alfa (peligros, servicios y colores de misiones del mapa, Alfa_Mundo/Peligros.lua, Servicios.lua, MisionesColor.lua) mientras miras las primeras zonas; la 1.4.6 los traía hechos en su Codex, que pagaba al entrar (al entrar: 54,7 MB contra 37,6 MB de ahora). En toda la visita al mapa la 1.5.0 está a la par o mejor (abrir + 1411 + 1413: 20 179 KB contra 20 448 KB al firmarlo; desde que los tres índices comparten 3 ms por cuadro, unos 10 800 KB). Lo vigila prueba_150_mapa_visita.lua: la visita entera a la par de la 1.4.6 o menos y 1411 en 5,5 MB o menos (29/11/2026). |
| `mapa:zona:1413` | igual | 102 → 52 ms |  |
| `mapa:zona:1429` | igual | 122 → 51 ms |  |
| `mapa:zona:1437` | igual | 137 → 90 ms |  |
| `pagina2:bienvenida` | igual | 29 → 27 ms |  |
| `pagina2:bolsas` | igual | 15 → 15 ms |  |
| `pagina2:builds` | igual | 10 → 9 ms | Falso positivo del orden del barrido (el estado que dejaron los botones de la página anterior): abrir Builds dos veces seguidas, sola, la deja abierta en las dos versiones (revisado el 29/11/2026). |
| `pagina2:combate` | igual | 8 → 13 ms |  |
| `pagina2:comercio` | igual | 15 → 15 ms |  |
| `pagina2:comodidades` | igual | 3 → 3 ms |  |
| `pagina2:curacion` | igual | 16 → 12 ms |  |
| `pagina2:enciclopedia` | igual | 6 → 3 ms |  |
| `pagina2:inicio` | igual | 16 → 18 ms |  |
| `pagina2:lya` | igual | 19 → 21 ms |  |
| `pagina2:manada` | igual | 20 → 17 ms |  |
| `pagina2:mazmorras` | igual | 5 → 6 ms |  |
| `pagina2:mundo` | igual | 10 → 11 ms |  |
| `pagina2:pantallas` | igual | 7 → 7 ms |  |
| `pagina2:pesca` | igual | 19 → 20 ms |  |
| `pagina2:planes` | igual | 4 → 4 ms |  |
| `pagina2:recoleccion` | igual | 9 → 6 ms |  |
| `pagina2:rutas` | igual | 11 → 11 ms |  |
| `pagina2:vista` | igual | 8 → 6 ms |  |
| `pagina:bienvenida` | igual | 27 → 25 ms |  |
| `pagina:bolsas` | igual | 28 → 26 ms |  |
| `pagina:builds` | igual | 10 → 10 ms |  |
| `pagina:combate` | igual | 29 → 30 ms |  |
| `pagina:comercio` | igual | 28 → 32 ms |  |
| `pagina:comodidades` | igual | 26 → 30 ms |  |
| `pagina:curacion` | igual | 25 → 23 ms |  |
| `pagina:enciclopedia` | igual | 42 → 15 ms |  |
| `pagina:inicio` | igual | 125 → 65 ms |  |
| `pagina:lya` | igual | 21 → 18 ms |  |
| `pagina:manada` | igual | 34 → 34 ms |  |
| `pagina:mazmorras` | igual | 93 → 79 ms |  |
| `pagina:mundo` | igual | 10 → 10 ms | La basura de más no es de la página: es la red de salidas de zona (Alfa_Mundo/Entradas.lua) que se arma en segundo plano mientras se mide. En la 1.4.6 del banco fiel el juego no contestaba la zona de cada punto y no se armaba nada; ahora Geo.Cadena la sabe (RejillaDatos.lua) y se arma como en el juego: una sola vez por sesión y de a 3 ms por cuadro (lo revisa prueba_150_mapa_fiel.lua, «las salidas de zona se arman una vez y por partes»). |
| `pagina:pantallas` | igual | 10 → 10 ms |  |
| `pagina:pesca` | igual | 29 → 38 ms |  |
| `pagina:planes` | igual | 33 → 16 ms |  |
| `pagina:recoleccion` | igual | 19 → 14 ms |  |
| `pagina:rutas` | igual | 100 → 41 ms |  |
| `pagina:vista` | igual | 11 → 8 ms |  |
| `ventana:bolsas` | igual | 13 → 9 ms |  |
| `ventana:comandos` | igual | 23 → 12 ms |  |
| `ventana:ficha` | igual | 5 → 3 ms |  |
| `ventana:rastreador` | igual | 1 → 0 ms |  |

# 1.8.3, frente «ruido» (mejoras 21 a 25, 44 y 45)

Regla seguida: menos es más. Todo es quitar, juntar y ordenar lo que ya había; ninguna ventana nueva. Escenas en `tools/banco/prueba_183_ruido_*.lua`, todas fallan con HEAD (`tools/falla_antes.py`) y pasan ahora.

## 21. Avisos que aprenden: hecho
- Un TIPO de aviso (su `id`, o su título sin números) que se va solo o con la X tres veces seguidas deja de salir y queda en «Lo que me perdí». Una sola vez sale «Dejo de avisarte de esto» con «Volver a avisar». Tocarlo (un botón o clic) reinicia la cuenta; leerlo con el ratón encima no cuenta como ignorado. Se guarda en la cuenta (`N.Datos("kit").aprendidos`).
- Nunca se callan: peligro, importante, urgente (prioridad 1 y 2), lo que pediste, botón seguro, `tope = false`, `aprende = false`.
- Código: `N.AvisoAprende / N.AvisoAprendeFin / N.AvisosAprendidos` en `src/Alfa_Nucleo/Momentos.lua`; ganchos en `K.Aviso` y `quitar` de `Kit/Ventanas.lua`. «Reactivar todos» del Centro de avisos también regresa lo aprendido.
- KPI: avisos tocados 8 % a 25 % o más; avisos por semana 50 a 30 o menos: se miden jugando (`N.Uso`); lo que el banco prueba: 3 ignorados callan el tipo, tocar reinicia, peligro e importante salen 5 de 5.
- Escena: `prueba_183_ruido_avisos.lua`.

## 22. La flecha, simple (👁): hecho
- Cómo queda: el clic derecho trae como mucho 6 opciones a la vista (otro lugar, saltar este tramo, por aquí no, volver a la guía, ver el camino en el mapa, esconder la flecha; las que aplican) y al final «Más ›», que abre un segundo menú con: la misión más cerca, tus misiones, entregar lo listo, Llévame a…, misiones cerca, camino a pie o montura, devolver la flecha a su lugar. Peor caso: 7 renglones (antes 14). Nada se quitó.
- Lya (aviso con voz de Alfa, una sola vez): la primera vez que el viaje pasa de 3 minutos dice «La flecha tiene más» (`Fl.EnsenarLejos`, escucha `ALFA_VIAJE_RUTA`).
- `Fl.Opciones()` sigue trayendo todo (con `mas = true` en lo de «Más»); el menú lo arma `Fl.Vista()`.
- KPI: opciones a la vista 14 a 7 o menos (por construcción); usos por sesión 0 a 1 o más: se mide en el juego (N.Uso «flecha»; la nueva opción «Más» no tiene clave propia: cada opción de adentro sigue contando).
- Escena: `prueba_183_ruido_flecha.lua`. Archivo: `src/Alfa_Rutas/Flecha.lua`.

## 23. El mapa, con lo que se usa (👁): hecho
- Cómo queda: la barra del mapa deja capas, «Llévame a…» y buscar, más el engrane, que ahora se llama «Más» y trae: Modo limpio, Tus marcadores (con su cuenta), Seguirme, Ir al mapa del juego y, abajo, el estilo del mapa y «Más opciones en la página Mundo». En la esquina quedan acercar, alejar y centrar (se fue «Seguirme»). Total a la vista: 7 (antes 11 en el banco, 16 contando todo). El engrane se marca si el modo limpio o los marcadores están activos; en el menú, lo activo lleva la palomita.
- `V.BotonesAVista()` los cuenta. El conteo de uso sigue por clave (`V.UsoMenu`).
- Escena: `prueba_183_ruido_mapa.lua`. Archivo: `src/Alfa_Mundo/Ventana.lua`.

## 24. Ajustes más cortos (👁): hecho
- Cómo queda «Estilo y sonido»: a la vista, 10 filas de ajustes (antes 18 en el banco; 31 botones en el juego): ¿Cuánto ruido? (+ «Cosa por cosa»), Letra más grande, Alto contraste, Colores para daltonismo, Tamaño de las ventanas, Cómo ves Alfa, Reportar, «Más ajustes» y «Copias, perfiles y errores» (ya plegado). Todo lo demás (recorrido, modo seguro, solo lo básico, revisar, «¿Qué es esto?», voz, adornos, bando, modo aprendiz, acomodar la pantalla, pantalla limpia, la ventana, atajos) va plegado bajo «Más ajustes»; el buscador lo despliega solo (`alfaDesplegar`).
- Hallazgo: «Acomodar la pantalla» y «La ventana de Alfa» se armaban pero no estaban en la lista de la página (grupos huérfanos desde la 1.7.9). Ahora están en la lista, plegados.
- `tools/indice_ajustes.py` regenerado (solo suma la fila «Más ajustes»).
- Escena: `prueba_183_ruido_ajustes.lua`. Archivo: `src/Alfa_Bienvenida/Pagina.lua`.

## 25. Un solo buscador (👁): lo mínimo útil
- Ya buscaba en ajustes, acciones (`O.Accion`), misiones, objetos, PNJ, raros, comandos, atajos y bolsas. Faltaban los lugares: ahora «Lugares» (zonas, ciudades, mazmorras y tus marcadores, con su nivel). Clic: la flecha te lleva; Mayús+clic: verlo en el mapa. Sin PNJ en ese grupo (los busca el suyo). Mundo registra `N.Ventana.FuenteLugares` (`Alfa_Mundo/Buscar.lua`); la ventana solo pregunta (`Pr.buscarLugares`, `Options.lua`).
- No hecho: que las cajas de la Enciclopedia, del mapa y de las bolsas usen esta misma (cajas 4 a 1). Es grande y no se puede ver de noche; queda para otra versión.
- KPI búsquedas terminadas: se mide jugando (N.Uso ya cuenta el buscador de la ventana).
- Escena: `prueba_183_ruido_buscador.lua`.

## 44. «Lo nuevo en Alfa» en un solo lugar: hecho
- Se quitó el botón de «Estilo y sonido» (y su fila del buscador) y el punto de novedades de esa página (lo avisa la franja de Inicio). El texto de «Ya lo vi» de la franja ya no manda a Ajustes: dice que lo nuevo sigue con Lya, en «Lo nuevo de esta versión» (renombrado con `renombrar_texto.py`). No encontré el tercer lugar de «Cómo voy»: el único botón propio queda en la franja (`Alfa_Inicio/Franja.lua`).
- Escena: `prueba_183_ruido_ajustes.lua` (ninguna fila «Lo nuevo en Alfa»).

## 45. Talentos desde la tarjeta de nivel: hecho
- La parte «talento» del resumen de nivel (`Momentos.lua`) dice «2 puntos de talento (sigue Golpe Mortal)» y su botón es «Aplicar» (el diálogo de Talentos con vista previa; fuera de combate lo espera solo). Lo ven el anuncio de nivel y la ventana «Lo que ganaste» (`Alfa_Inicio/Nivel.lua` ya mostraba los botones de las partes; no se tocó).
- KPI «puntos sin poner después de subir → 0»: se mide jugando (`N.Anotar("talento:nivel")` ya existía).
- Escena: `prueba_183_ruido_talento.lua`.

## Lo que solo se ve en el juego
- Los menús «Más» de la flecha y del mapa (que se abran al lado del botón y no tapen la barra).
- Estilo y sonido plegado: cómo se ve «Más ajustes» y que el buscador despliegue lo escondido.
- El aviso «Dejo de avisarte de esto» y «Volver a avisar».
- «Lugares» en el buscador con su clic.

## Pendiente / para el integrador
- `src/Alfa_Bienvenida/Novedades.lua`: falta la entrada 1.8.3 (no la creé para no pisar a los otros frentes). Puntos sugeridos: «Los avisos que ignoras tres veces dejan de salir», «La flecha y el mapa con menos botones: lo demás en Más», «Estilo y sonido más corto», «El buscador también encuentra lugares», «Aplica tu talento desde la tarjeta de nivel».
- `src/Alfa_Inicio/Inicio.lua:1506-1509` (frente oro, mejora 17): `local partes = S.OroPartes(...)` sombrea la tabla `partes` de la función y `table.concat(partes, DOT)` truena con nil: rompe `prueba_150_ventana` y `tools/indice_ajustes.py` (lo regeneré con el Inicio de HEAD en mi carpeta de build, sin tocar el archivo).
- Textos: 14 nuevos con sus 7 idiomas en `textos/<loc>/Alfa_1.8.3-ruido.json`; falta 1 texto del frente «compañía» («Nadie de tu hermandad usa Alfa todavía…»).

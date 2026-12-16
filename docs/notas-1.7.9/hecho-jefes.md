# 1.7.9, paquete B: botín por jefe

## Qué hace
- Enciclopedia > Objetos: con una banda o mazmorra en «Zona» sale el filtro «Jefe», en el orden de los jefes. Lo que Alfa trae dice su %; lo que cayó en tus bandas, «visto en 2 de 5 veces».
- «Botín por jefe» es la primera de «Búsquedas a un clic». También con `/alfa botin jefes`.
- Las bandas de Forever (mapas 2981 y 3052) salen en la lista y empiezan vacías, con su explicación. Se llenan al repartir el botín, aunque la ventana esté abierta.
- El cuadro de un objeto dice «Lo suelta Ragnaros | Núcleo de Magma · 8,0 %», dentro del tope de dos líneas.
- Sin ajustes nuevos, sin avisos, sin chat. Al entrar al juego no se carga el catálogo.

## Dónde
- `src/Alfa_Mazmorras/BotinJefe.lua`: anota lo que cae (`AlfaMazmorras.BotinJefeVisto/QuienLoSolto/Jefes/Bandas`). Solo bandas y las instancias que los datos no traen. Tope: 120 jefes y 60 objetos por jefe; lleno, cede la mazmorra más vieja y nunca una banda. Lleno del todo pesaría 1,9 MB (medido en el banco).
- `src/Alfa_Enciclopedia/BotinJefe.lua`: opciones y objetos del filtro. Lo demás, en `Ventana`, `Catalogo`, `Datos`, `GloboOrigen`, `Busquedas` y `Pagina`.
- `src/Alfa_Mazmorras/Datos.lua`: las dos bandas de Forever. Los encuentros 3337-3349 (mapa 2981) se leyeron del juego instalado. Del 3052 solo aparecen cinco (3484, 3486, 3488, 3490, 3491): no se puso lista, se aprende jugando.
- Pruebas: `tools/banco/prueba_179_jefes_*.lua` (siete) con `jefes179.lua`. Fotos: `galeria179_jefes.lua`.

## Arreglado tras la revisión (`prueba_179_jefes_repaso.lua`: 20 errores con el código de antes, 0 ahora)
- Las mazmorras de siempre ya no se anotan: llenaban el tope y las bandas dejaban de guardarse.
- Un jefe de una banda de Forever ya no se cuela en la otra. El mapa sale de lo anotado, los datos o la lista de Forever; un encuentro que no se sabe de dónde es solo se toma por de «donde estás» si es tu única banda de la sesión.
- El chat solo cuenta «recibe botín» (no lo fabricado ni lo de misiones) y no apunta lo que los datos ya explican.
- El cuerpo abierto enseguida sí cuenta. La ficha y la lista leen la misma cuenta, también con la ficha abierta.
- El número viejo de un encuentro se acomoda aunque ya se haya preguntado por el objeto.
- Una mazmorra nueva sale como mazmorra. El título de un objeto de Forever lleva su color.
- De paso: `A` pasó a `Maz` en la Enciclopedia, porque `sin_polestar.py` lo contaba como 21 usos del motor viejo; vuelve a 0.

## Qué falta (quien integra)
- CHANGELOG, Novedades, manual, `docs/MAPA.md`, `pruebas-juego.md`, `textos.py generar` y `prueba.py` completa.
- `prueba_159_menu_ventana` falla porque el paquete A renombró «Curación» a «Grupo y curación» en el menú.
- Por error se corrió `tools/galeria.py --help`, que no tiene ayuda y rehace la galería: cambió 23 PNG de `curseforge/galeria/` y `tools/galeria.json`. No son parte de este paquete; decidir si se regresan.

## Qué ver en el juego (no se puede comprobar en el banco)
1. Vencer a un jefe en banda y repartir: `/alfa confirmar` marca solo «Lo que cayó en tus bandas, por jefe» y dice por dónde llegó (historial de tiradas, aviso del jefe o cuerpo).
2. Con la Enciclopedia abierta en esa banda, el objeto aparece sin tocar nada.
3. Vencer al mismo jefe otra semana: «visto en 1 de 2 veces», no el doble.
4. Nombres y orden de los jefes de las bandas de Forever.
5. El cuadro de un objeto de banda: una sola línea del jefe, junto con el precio.

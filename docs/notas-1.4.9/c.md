# 1.4.9 — paquete C: La Jauría, Lya, Bienvenida, Hoy y Comercio

Build: `ALFA_DIST=dist9-c`. Textos: `textos/<loc>/Alfa_1.4.9-c.json` (48 por idioma; el inglés en cada `Textos.lua`). Prueba nueva: `tools/banco/prueba_149_c.lua` (22 pasos; los 21 de mejoras fallan con HEAD, `tools/falla_antes.py`).

## Migración a N.Viaje

`python -I tools/migrar.py` en las cinco carpetas (53 cambios) y a mano `Manada/Seguir.lua` (Destino, DestinoActual, Retenido, Retener, Empezar, Mover, ViajeActual, Terminar, Soltar).

| Módulo | Antes | Después |
|---|---:|---:|
| Alfa_Manada | 83 | 64 |
| Alfa_Inicio | 108 | 99 |
| Alfa_Bienvenida | 44 | 34 |
| Alfa_Lya | 41 | 29 |
| Alfa_Comercio | 31 | 28 |
| **Total** | **307** | **254** |

Nada sube. **Queda (sin pareja propia, no se inventó):**
- `Nav.nearby` (el comerciante/instructor/posada más cercano del motor): Lya `Cerebro.lua`, `Oficios.lua`; Inicio `Recordatorios.lua`; Comercio `Pagina.lua` (`irA`), `Subastas.lua`.
- `Nav.SayHandedOff` / `Nav.SayGuideHidden` (Manada `Seguir.lua`, por `A.Nav` para que el conteo lo vea).
- `Nav.ResetArrowPosition` (Bienvenida `Acomodar.lua`, paquete E).
- `Pins.*` (Manada `Mapa.lua`, `Notas.lua`, `Guaridas.lua`): falta `N.Pines`.
- `Rares.History` / `Rares.FOUNDER` (Manada `Cerca.lua`, `Reloj.lua`, `Retrato.lua`): no hay raros propios.

## Compartir lo aprendido al viajar (Red `v`)

`src/Alfa_Manada/Viajes.lua` (al final del .toc). `1v|f|a|b|segundos` y `1v|b|barco|a/b|salida|viaje`, solo `GUILD`, con la marca de facción, mismo interruptor `manada.aprendeCompartir` (sin ajuste nuevo). Lo de otro entra con `V.Anotar(..., true)` cuando dos lobos distintos coinciden (vuelo ±15 % o 5 s; barco: salida ±25 s módulo su período y viaje ±25 s). Nunca se reenvía lo que vino de otros (`N.Datos("manada").viajes.deOtros`). Frenos por remitente; de lo tuyo 150 por sesión, uno cada 3 s, fuera de combate y de instancias; lo mismo una vez al día o si cambia. `/alfa aprende` suma una línea. `docs/RED.md` al día.
- El período del barco se lee de `AlfaViaje._p.Red()` (por dentro). Mejor un `V.Transporte(id)` público en la base.
- Quién dijo qué vive solo en la sesión (no se guardan nombres).

## Mejoras

- **R37** `Gente.lua` `G.Recordar/G.Restaurar` (PLAYER_LOGOUT → `N.DatosPersonaje("manada").rastros`, hasta 40, se borra al usarse); al volver, tenues (`f.recordado`, alfa 0,55 y línea en el cuadro) hasta que hablan.
- **O54** `Juntos.lua`: `N.AlDiario("manada.juntos")`; relee solo si cambió el conjunto de misiones (`J.SoloIds`).
- **U62** `Manada/Pagina.lua`: guarida, citas, clan y Lya arriba; `«Más de la manada»` plegado de fábrica (`N.Datos("manada").masAbierto`) con calendario, tablón, guaridas en vivo, notas, raros, ¿Quién tiene?, encargos, semana, mentor, botín y el bloque «La semana y tus compañeros» (antes también se llamaba «Más de la manada»). `prueba_132_manada` abre el pliegue para revisar esos bloques (comentado).
- **O67** `Lya/Historias.lua`: tope 150 000 letras; zona una vez (`historias.zonas`), idioma una vez (`historias.l`), `p` no se guarda si repite `d/o/r`, `e = true` si es el mismo que `g`; compactación única (`historias.v = 2`); lectores `H.ZonaDe/H.Entrega/H.Idioma` (VentanaHistorias los usa).
- **U5** el texto de «Equilibrado» dice que repara con el dinero de la hermandad (sin cambiar valores: sin migración).
- **U6** `Perfiles.lua` `Pf.RUIDO` Tranquilo/Normal/Todo con `N.ConDeshacer`, fila con segmentos en Estilo y sonido > Sonido, `/alfa ruido`.
- **U11** `bienvenida.introCada` = `"dia"` (nuevo, ruta nueva en fábrica) | `"siempre"`. `introSiempre` sigue mandando (apagado = nunca), por eso **no hizo falta migración** (quien la apagó sigue igual; quien no la tocó pasa a una vez al día, que es lo pedido). Si hoy ya salió, se emite `ALFA_INTRO_FIN` («hoy») para que Entrada.lua y Lya no esperen la intro.
- **U15** `Acomodar.lua`: historia de cambios (arrastre, clic derecho, rueda, «Volver todo»), `Ac.Deshacer` (Ctrl+Z en el panel, sin imán) y botón «Cancelar» (todo como al entrar).
- **R63** `Diagnostico.lua`: `N.Podador(id, fn)` / `N.Podadores()` (definido aquí si el Núcleo no lo trae: **conviene moverlo a Alfa_Nucleo**) y «Aligerar» en «Tus datos guardados» (lo más pesado con podador, desde 100 KB). Podadores: `lya` (historias a 2/3 del tope) y `comercio` (poda + recetario sin nombres).
- **R26** `Inicio/ParaTi.lua` `Pt.Aqui`: «Te quedan N misiones aquí» (del registro, las del encabezado de tu zona que no son grises) o «Aquí todo es gris: sube a X» (zona del tramo del camino al 60).
- **C37** `Inicio/Nivel.lua` `Nv.Guardar/Nv.Recuperar` (una hora, `ultimoFestejo`).
- **C38** `TRAINER_UPDATE` relee la lista; pista (2 por personaje) si `GetTrainerServiceTypeFilter("unavailable")` esconde lo «No disponible».
- **C39** `nivelVisto`: si te saltaste niveles, `Nv.Instructor(nivel, desde)` da lo de todos.
- **U42** `Inicio.lua`: «Tus avisos» plegado es una sola fila con enlace («Tus avisos: elige cuáles y cuándo»).
- **O47** `Precios.lua`: precio en cadena `"precio,fecha,cantidad,fuente"` (`M.LeerPrecio` lee también la tabla vieja; la poda la reescribe), poda 30 días, tope 4000.
- **O48** `Recetas.lua`: el recetario ya no guarda `n`; `M.NombreReceta` (del juego) y `M.CompactarCatalogo` (a los 45 s, fuera de combate).
- **C58** `r.b[id]` = las 10 subastas más baratas de tu búsqueda; `M.CostoDeN` (lista de compras y su página).
- **R43** `Reponer.lua`: `reponerDonde` (comerciantes que visitaste, por eso de tu facción) y `Rp.MasCerca` con `N.Viaje.Estimar` (o línea recta); la tarjeta de «Siempre a la mano» dice quién y a cuánto, con «Llévame». AlfaDatos no trae la facción del PNJ: por eso no usa sus vendedores.
- **U65** `Grises.lua`: el resumen trae «Ver lo que vendí» (diálogo con cada cosa) y «Recomprar» (de la pestaña de recompra, mientras sigues con el comerciante).
- **U26** vender los grises y «Comprar» de Reponer en combate quedan en espera («Lo hago en cuanto termine la pelea»). Lo demás que dice «fuera de combate» en mis carpetas no es seguro de aplazar (pantallas, comercio con otro).
- **U31/U75**: `revisar.py` sin avisos en mis carpetas.
- **Lo nuevo para ti 1.4.9**: 6 puntos en `Lya/LoNuevo.lua`.

## Para quien junta / revisar en el juego

- `prueba.py` con mi build: fallan otros (Respaldos O18, Zonas, flecha, bolsas, combate, `V.Lejania`, LEGAL pfQuest): no son de mis carpetas. Visual: cambian `pagina-manada`, `pagina-inicio`, `pagina-bienvenida` (a propósito).
- Al final de mi prueba, el anuncio de nivel (`AlfaAnuncio`) toma el clic con alfa 0 unos segundos (antes de los 20 s): mirar `Kit/Anuncio.lua` (no es mío).
- Falta `tools/textos.py generar`, `fabrica.py --aceptar` (ruta nueva `bienvenida.introCada`) y `sin_polestar.py --aceptar`. Corrí `sin_polestar.py --contar` y `red.py` (reescriben `docs/SIN-POLESTAR-INVENTARIO.md` y `docs/RED.md`).
- En el juego: el pliegue de La Jauría, la fila de ruido (que quepa), Ctrl+Z en Acomodar, «Ver lo que vendí» y «Recomprar» con un comerciante, la pista del filtro del instructor.

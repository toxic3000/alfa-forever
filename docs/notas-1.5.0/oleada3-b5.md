# 1.5.0, oleada 3 — B5: el núcleo de la flecha, escrito de cero

Build: `ALFA_DIST=dist15-o3b5`. Archivo: `motor/Alfa/Nav/Arrow.lua` (LF, como estaba). Prueba nueva:
`tools/banco/prueba_150_o3b_flecha.lua` (10 pasos; **falla con HEAD**, `tools/falla_antes.py`). Sin textos nuevos
(todas las claves `Tx(...)` ya existían).

## Qué se reescribió

Lo que seguía calcado del `Nav/Arrow.lua` de Polestar (613 renglones iguales, en 70 tramos de 3 o más; ahora quedan
9 renglones sueltos tipo `GameTooltip:Hide()`): el encabezado, las constantes, el marco y las piezas del disco, la hoja
3D, el estado, los estilos, `setMode`, el tinte, la muestra del mundo, el reloj del cuadro (el giro), el arrastre, el
globo, los ajustes, `OnTheme`, `OnTarget`, `Refresh`, el reloj de arena y los `Get*`. Escrito de otra forma:

- Las piezas del disco salen de una lista (`P.brillo`, `P.cuerpo`, `P.hoja`, `P.lobo`, `P.dardo`, `P.aroPiel`…), en el
  mismo orden de dibujo; los estilos son tablas (`GIRAN`, `SUYAS`, `DE_CAMINO`): `girar(a)` y `verFlecha(si)` no
  tienen un `if` por estilo.
- La hoja 3D: las coordenadas de los 100 cuadros se calculan **una vez** (`HOJA_UV`); antes, en cada cambio de cuadro.
- El giro es una función pura `Arrow.Acercar(desde, hacia, dt)` (muelle `1 - e^(-12·dt)` con tope de 3.5 rad/s, por el
  camino corto) y `Arrow.GIRO`; el reloj de arena, `giroReloj(t)`.
- Los modos: `ponerModo(m)` arma las piezas y luego `PINTA[m]` dice lo suyo. La muestra se partió en
  `muestraEntera` / `muestraTramo` / `tiempoSinRuta` / `alDiaMeta`; la flecha mínima va en `muestra`.
- Nombres de Alfa en todo el archivo (`marco`, `disco`, `txtDist`, `txtMeta`, `modo`, `estilo`, `CADA`…); en lo que ya
  era de Alfa solo se cambiaron los nombres viejos del núcleo (con un renombrador que salta textos, comentarios,
  campos y claves de tablas). La tabla `Arrow` conserva **todos** sus campos y funciones de siempre (`frame`, `dial`,
  `distText`, `sheet`, `wolf`, `GetMode`, `GetFrame`, `Hoja`, `HojaCoords`, `StyleFor`, `SetBusy`…).
- Mismos ajustes: `nav.arrow`, `nav.arrowStyle`, `nav.arrowPos`, `nav.arrowScale`, `nav.arrowAlpha`, `nav.arrowEta`,
  `nav.arrowMinimo`, `nav.arrowColor`, `nav.hideArrowWithGuide`, `ui.lockHud`. Ya no lee nada del motor (`ns.*`: 0).

## Cómo se comprobó que se ve y se mueve igual

1. **Huella de regiones** (escena temporal, ya borrada): para los 5 estilos × camino lejos/cerca/muy cerca, llegar,
   buscar, otro continente, sin posición y de vuelta, cada textura y texto a la vista (textura, capa, tamaño, lugar,
   alfa, color, coordenadas, **giro**, mezcla, letra), los 40 cuadros de un giro, la cámara, las hojas de 17 rumbos, el
   arrastre, el bloqueo, el globo, la escala y el reloj de arena: **idéntica** entre el núcleo viejo y el nuevo.
2. **35 escenas que tocan la flecha**, con el build viejo y el nuevo uno junto al otro: el mismo resultado en todas
   (`prueba_150_flecha` 13/0, `prueba_149_flecha` 8/0, `149_eta`, `139_flecha`, `140_hud`, `141_raton`, `141_viaje`,
   `140_acomodar`, `138_avisos`, `145_opt`, `140_dia` 96/0, `prueba_letras`, rutas 129–143, revisiones…; todas 0 errores).
3. **Basura**: 300 cuadros girando la cámara, lo mismo que quieta (+0,1 KB, lo del banco); el núcleo nuevo y el viejo
   dejan exactamente lo mismo.
4. `vistas.lua` no captura la flecha (por eso la huella de arriba).

## CPU (`python -I tools/perfil.py --flecha --veces 5`, dos vueltas cada uno, la máquina cargada por los otros agentes)

| Escena | Antes: mínimo / mediana (ms) | Ahora: mínimo / mediana (ms) | Basura (KB, igual) |
|---|---|---|---|
| caminando derecho | 5.7 / 6.4 · 6.1 / 7.5 | 5.9 / 6.7 · 5.7 / 9.2 | 1907.9 |
| a la torre del zepelín | 6.8 / 7.4 · 7.1 / 16.6 | 6.8 / 7.7 · 7.0 / 8.4 | 2160.5 |
| esperando en el muelle | 4.9 / 5.2 · 4.5 / 7.3 | 4.0 / 5.2 · 4.1 / 4.8 | 900.2 |
| al maestro de vuelo | 6.0 / 7.5 · 6.7 / 9.1 | 6.0 / 7.9 · 5.8 / 6.9 | 2205.9 |

Igual o mejor dentro del ruido (los mínimos, que son los que menos mueve la carga, iguales o más bajos); la basura,
idéntica. Con la máquina libre conviene volver a medir.

## Para D / legal

- `motor/Alfa/Nav/Arrow.lua` **ya no deriva de Polestar**: se puede quitar de `DERIVADOS_POLESTAR` en `tools/legal.py`
  (renglón «~500 líneas del núcleo del HUD iguales a las de Polestar») y la mención de «partes de la flecha
  `Nav/Arrow.lua`» en `docs/LEGAL.md`. No lo toqué (son de D).
- Las texturas de la flecha (`motor/Alfa/Media/Nav/arrow*`, `glow`, `arrived`; `Media/UI` dart, skin-ring…) ya no son
  byte a byte las de Polestar, pero salen de su arte (`tools/media/*.js` de Polestar): eso es aparte (mundo.md §6.4).

## Qué revisar en el juego

1. Los cinco estilos (Ajustes > Guía > Flecha: Alfa/lobo, 3D, plano, Halo, Hearth): de camino gira igual de suave, y
   girar la cámara la mueve en el acto.
2. La flecha 3D: al girar despacio no salta cuadros ni parpadea.
3. Halo y Hearth: a 40 m el dardo cambia al color de llegada (el de Hearth deja su oro).
4. Llegar, buscar en un área (clic en la flecha: siguiente lugar), otro continente y el tranvía (sin posición).
5. Arrastrar la flecha, `/reload` (se queda), con «Fijar» (ui.lockHud) solo con Mayús; «Restablecer» la vuelve arriba.
6. El reloj de arena al ponerse al día la guía.

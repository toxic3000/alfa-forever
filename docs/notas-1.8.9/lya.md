# 1.8.9, frente «lya»: Lya, la manada y la batería de cuentas viejas

Rama de trabajo propia; escenas `tools/banco/prueba_189_*.lua`. Todas fallan con el código de antes (`tools/falla_antes.py`) y pasan hoy, salvo las de la batería (ver abajo).

| # | H (qué creíamos) | Qué se hizo | KPI (de -> a) | Escena | Archivos |
|---|---|---|---|---|---|
| 1 | Alfa se abre solo desde el minimapa (21 de 21) porque nadie ha puesto tecla | A la 5.ª apertura sin tecla, UN aviso con una tecla libre («Usar esa» / «Otra»); una vez por cuenta, nunca en pelea, nunca si ya hay tecla. Reusa la búsqueda de teclas libres del paso (`AlfaComodidades.TeclaLibre`) | aperturas con tecla ofrecida 0 -> 1 (y 0 repetidas) | `tecla_abrir` | `Alfa_Bienvenida/Teclas.lua`, `Alfa_Comodidades/Botones.lua` (una línea) |
| 2 | `revisar.py`: Guardado.lua:247 manda a escribir /alfa errores | Aviso «Algo no se puede guardar» con botón «Ver las fallas» (abre la lista lista para copiar) | avisos del guardado sin botón 1 -> 0 | `guardado_boton` | `Alfa_Nucleo/Guardado.lua` |
| 3 | «Se cerró sin guardar» era una línea de chat con palabras técnicas | Aviso callado «La última vez no se guardó todo» con «Ver qué pasó» (abre el punto del guardado de /alfa confirmar) | líneas técnicas en el chat 1 -> 0 | `guardado_boton` | `Alfa_Nucleo/Guardado.lua` |
| 4 | Lya habla de más en grupo | Con 2 o más en el grupo, lo suelto de Lya sale a la mitad de seguido (`Ce.IntervaloDe`); lo importante, lo pedido y los consejos de mazmorra, igual | hueco entre dos globos sueltos en grupo 1x -> 2x | `lya_habla` | `Alfa_Lya/Cerebro.lua` |
| 5 | Su página nunca se abrió y ella dijo 29 de 50 avisos: lo útil de la página (cuánto habla) debe vivir en su globo | `Alfa_Lya/Hablo.lua`: a los 8 globos sueltos sin que uses ningún botón suyo, pregunta UNA vez «¿Te hablo mucho?» con «Solo lo importante» / «Así está bien». Mover, no duplicar: usa el mismo modo de su página | pregunta de su modo 0 -> 1, nunca más | `lya_habla` | `Alfa_Lya/Hablo.lua`, `.toc`, `Cerebro.lua` |
| 6 | «La manada te saluda» salía otra vez con cada /reload | Se anota cuándo se dijo (por personaje) y no se repite en 3 h | saludos tras /reload 1 -> 0 | `saludo_reload` | `Alfa_Manada/Saludo.lua` |
| 7 | Batería: faltaban cuentas de las versiones entre la 1.4.6 y hoy (solo había esquemas 0 a 5 y 14) | `tools/cuentas_versiones.py` arma (en una carpeta de prueba, no en git) una cuenta por cada migración sin cuenta real (6 a 13 y 15) a partir de `cuenta_actual`, y `versiones.json` dice qué versión trae qué migración (29 versiones) | cuentas que entran 7 -> 16 | `prueba_149_cuentas` (ya las recorre todas) | `tools/cuentas_versiones.py`, `tools/banco/cuentas/versiones.json`, `tools/prueba.py` |
| 8 | Batería: entrar no basta, hay que jugar | Cada cuenta, ya migrada, abre 5 páginas y juega 30 minutos sin un solo error | cuentas jugadas 0 -> 16 | `prueba_149_cuentas` | `tools/banco/prueba_149_cuentas.lua` |
| 9 | Batería: «menos es más» medido | En esos 30 minutos Lya dice como mucho 6 globos solos con cualquier cuenta | globos solos en 30 min: medido 1 (tope 6) | `prueba_149_cuentas` | idem |
| 10 | Batería: una migración nueva sin cuenta pasaría callada | `prueba.py` falla (CUENTAS-VERSIONES) si hay una migración nueva que `versiones.json` no conoce o un número de migración sin usar | migraciones sin cuenta 0 | (guardián) | `tools/prueba.py`, `tools/cuentas_versiones.py` |

## Notas
- 5 y 6 dependen de lo que ya existía: «Aprende» (cerrar tres veces un consejo lo calla) sigue igual; «Hablo» solo agrega la pregunta por modo.
- Lya en mazmorras no cambia: ya hablaba solo al entrar y en cada jefe, con el hueco de siempre.
- Escena 7-9: las cuentas armadas corren las migraciones de después sobre datos ya migrados (prueba de idempotencia); las reales (0 a 5 y 14) son de respaldos del WTF.

## Lo que solo se ve en el juego
- Que la tecla ofrecida sea de verdad una tecla libre en sus barras (`GetBindingAction`).
- Cómo se siente «¿Te hablo mucho?» (si sale a tiempo, ni antes ni tarde) y el botón «Ver qué pasó».
- Que Lya en un grupo real se oiga más callada.

## Para integrar
- `docs/MAPA.md` (tools/mapa.py): regenerar al juntar con las otras ramas (archivo nuevo `Alfa_Lya/Hablo.lua`).
- Traducciones: `textos/<loc>/Alfa_1.8.9-lya.json` (7 idiomas) y luego `textos.py generar`.

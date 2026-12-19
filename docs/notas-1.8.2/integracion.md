# 1.8.2: lo que falta para cerrarla (integración, noche del 19/12)

Estado a las ~3:00 del 19/12. Los frentes que terminaron tienen sus notas aquí:

- `carga.md` (frente 1)
- `viaje.md` (32-33)
- `quehacer.md` (frente 2)
- `sobrevivir.md` (frente 3)

La flecha que se pierde (31) ya está en git (b8a3cb56).

## Hecho, sin commit todavía

| Frente | Mejoras | Estado |
|---|---|---|
| 1 | 1, 2, 3, 4 | Hechas |
| 1 | 34 | En parte |
| 1 | 5 | No se hizo: lo medido dice que no hay fuga, y la poda de 30 días ya existía |
| Viaje | 32, 33 | Hechas |
| 2 | 7, 8, 10, 36 | Hechas |
| 3 | 12, 13, 14, 15, 38, 39 | Hechas. La 14 va sin «Llévame por otro lado»: el buscador no sabe evitar una zona |

## Falta

1. Lo visual aprobado: 6, 9, 11, 35 y 37. Lo está haciendo un ayudante (notas en `visual.md`).
2. La 40, las partidas al azar con la flecha: después de lo visual, porque prueba todo junto.
3. Juntar y cerrar:
   - `python -I tools/mapa.py`;
   - `.venv/Scripts/python -I tools/textos.py generar`;
   - la nota de la 1.8.2 en `Alfa_Bienvenida/Novedades.lua` (`tools/notas_version.py --revisar`);
   - la sección del CHANGELOG (español e inglés);
   - `python -I tools/build.py` y `python -I tools/prueba.py` hasta «todo bien»;
   - commit «Alfa 1.8.2» y `git tag -a v1.8.2`, sin push.

## Para avisarle a Toxic en la mañana

- **`tools/juntar.py` (mejora 2):** junta los archivos de cada addon en un `Juntos.lua`, solo en lo que se instala. La carga en frío debería bajar mucho: cada archivo cuesta unos 6 ms y se abren 718. Es un cambio grande:
  - Si algo raro pasa al entrar, se instala como antes con `ALFA_SIN_JUNTAR=1`.
  - Antes de publicar en CurseForge hay que ver que acepten el `loadstring`.
- **Mejora 5:** decidir si los precios de comercio bajan su tope (de 4000 a 2000 precios, unos 86 KB menos) o se quedan.
- Lo que solo se ve en el juego está en cada nota.

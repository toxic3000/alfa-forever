# Plan de la 1.6.1 — «Pulir, no crecer»

Pedido de Toxic (09/12/2026): pensar la 1.6.1 con el método de los mapas mentales. Una idea al centro, cuatro ramas que
salen de lo que la 1.5.10 y la 1.6.0 dejaron escrito como pendiente, y la misma junta de modelos mentales de la 1.6.0
como filtro. **Nada nuevo en el menú** (memoria «versión estable, menos es más»).

## El mapa

```
                         Alfa 1.6.1
                       Pulir, no crecer
     ┌──────────────┬───────┴───────┬──────────────┐
 Escuchar el juego   La flecha        Planes          Calma y aguante
 (va primero)
```

Filtro de la junta (cada hoja pasa por los cinco; la que no, va a «Para después»):

| Quién | Pregunta |
|---|---|
| Messi (primeros principios) | ¿Es lo esencial para que el jugador llegue a donde quiere? |
| Sheinbaum (inversión) | ¿Qué haría que alguien deje Alfa? ¿Esto lo evita, o se puede quitar algo en vez de agregar? |
| Santa Claus (segundo orden) | ¿Qué más se mueve si lo tocamos? ¿Vuelve a mover algo que el jugador ya aprendió? |
| Vader (el mapa no es el territorio) | ¿Se vio en el juego o solo en el banco? |
| Snoopy (círculo de competencia) | ¿Lo sabemos medir? Si no, primero se mide. |

## Rama 1 — Escuchar el juego (va primero; manda sobre las demás)
1. **Los 6 lugares de `docs/notas-1.5.10/pruebas-juego.md`** (puente Thandol, /reload en el puente, no saltar,
   Villadorada, Bahía del Botín, barco desde Puerto Menethil) y los 4 de `docs/notas-1.6.0/resumen.md` (tope de 5,
   «Elegir otra guía» abre Planes, sin la palabra «guía», el sexto plan). Hasta hoy solo se vieron en el banco.
2. **Planes en manos de otro** (pendiente de Vader y Snoopy en la 1.6.0): dárselo a Yuki o a alguien de La Jauría sin
   explicarle nada y anotar dónde duda.
3. **Errores reales:** `/alfa errores` de Toxic, los bloqueos guardados (`AlfaNucleoDB.errores.bloqueos`), el buzón de
   Lobo Malo y los reportes de Yuki en Discord.

Cada cosa que salga de aquí: primero al banco (prueba que falla con la 1.6.0) y luego se arregla.

## Rama 2 — La flecha (`docs/notas-1.5.10/resumen.md`)
1. **Subidas:** como la mitad de los ~2 400 rodeos por continente son de abajo hacia arriba (riscos, ciudades de pisos,
   del agua al muelle). Medir cuáles son vuelta real y cuáles una rampa o escalera que Senderos no conoce
   (`tools/senderos_medir.py rodeos 0 1`). Snoopy: solo se arregla lo que se pueda medir.
2. **Sin resolver:** MacKreel (2696: su pedazo de puente no está en el mapa y lleva al agua de abajo) y 2878 (sin unir).
3. **Viajes de la Horda:** se midieron 40 de la Alianza (38 bien); la Horda no se midió.
4. **El tiempo estimado** falla 13 % en la mediana: ver si es el vuelo, el barco o la caminata (`N.Viaje.Segundos`).

## Rama 3 — Planes (`docs/notas-1.6.0/resumen.md`)
1. **Qué botón nadie toca:** con `src/Alfa_Bienvenida/Usados.lua` ver qué se usa en Planes; lo que nadie toca, se
   quita o se esconde tras «…» (Sheinbaum: quitar antes que agregar).
2. **Ideas de un clic** (mazmorra, primera montura, profesiones, plan en blanco): se quedan las que se usan.
3. **No mover Planes de lugar ni de nombre** (Santa Claus, igual que en la 1.6.0).

## Rama 4 — Calma y aguante
1. **Topes de tiempo frágiles:** con juegos abiertos fallan a ratos evaluar una guía, un camino y la Enciclopedia
   (`docs/notas-1.5.10/resumen.md`, «Estado de prueba.py»). Si al banco le pasa, al jugador también: buscar el pico.
2. **Memoria en una PC modesta:** `/alfa rendimiento` en una sesión larga con la navegación de la 1.6.0 (saltos y
   atajos nuevos, `Saltos<mapa>_<k>.lua`, `Atajos<mapa>.lua`).
3. **Lo aparcado se queda aparcado:** la rama local `aparcado/1.5.9` (código diferido, guías por pueblos, plano con
   paredes) no entra en la 1.6.1 (Santa Claus: mueve demasiado para una versión de pulir).

## Para después (no pasaron el filtro)
- Todo lo de `aparcado/1.5.9`.
- Funciones nuevas, páginas nuevas o renglones nuevos en el menú.

## Cómo se trabaja
- La rama 1 primero. Las ramas 2-4 se ajustan a lo que salga de ella; si el juego muestra algo grave, eso va antes.
- Cada arreglo con su prueba que falla primero (`prueba_161_*.lua`), notas en `docs/notas-1.6.1/`.
- Cerrar con `tools/prueba.py` en «todo bien», su nota en `Alfa_Bienvenida/Novedades.lua` y el CHANGELOG en los dos
  idiomas; **Toxic la juega antes de publicar.**

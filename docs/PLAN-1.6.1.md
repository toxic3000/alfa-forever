# Plan de la 1.6.1 — «Pulir, no crecer»

Pedido de Toxic (09/12/2026): pensar la 1.6.1 con un mapa mental y trabajarla con los modelos mentales del
AI-Leadership Certificate (Sesión 1, «El mapa no es el territorio»). **Nada nuevo en el menú.**

## Método
Cada mejora entra solo si pasa por:
1. **La fórmula del problema:** proceso → síntoma → evidencia → impacto → solución actual y su límite → hipótesis de causa.
   Cada parte marcada **H** (hecho que otro puede verificar) o **I** (interpretación).
2. **Los cinco modelos:**

| Modelo | Pregunta |
|---|---|
| Mapa ≠ Territorio (Korzybski) | ¿Qué deja fuera el banco de pruebas frente al juego real? |
| Primeros principios (Feynman) | ¿Qué es hecho y qué es supuesto? |
| Segundo orden (Howard Marks) | ¿Y luego qué? ¿Qué más se mueve si lo tocamos? |
| Inversión (Munger) | ¿Cómo podría fallar el cambio? |
| Círculo de competencia (Buffett) | ¿Lo sabemos medir, o creemos saberlo? |

3. **Un KPI con línea base y meta**, medido en el juego real (`AlfaNucleoDB.medidas`, `/alfa rendimiento`).

## El mapa
```
                         Alfa 1.6.1
                       Pulir, no crecer
     ┌──────────────┬───────┴───────┬──────────────┐
 Medir el juego      La flecha        Planes          Calma y aguante
 (va primero)
```

## Línea base: lo que guardó el juego (10 sesiones, 05/12–09/12, 1.5.8–1.6.0)
Fuente: `WTF/.../SavedVariables/Alfa_Nucleo.lua` (`medidas`) y `Alfa.lua` (`alfaViaje.vuelos`). Todo **H**.

| Medida | Rango en 10 sesiones | 1.6.0 (09/12, 24 min) |
|---|---|---|
| Pico de Alfa en los primeros 30 s (`entrada.pk`) | 121–226 ms | 148 ms |
| Pico en la sesión (`fin.pk`) | 134–579 ms | 148 ms |
| Trabajo de fondo más largo en un cuadro (`tarea`; tope 8 ms) | 41–114 ms | 41 ms |
| Cuadros de más de 10 ms en la sesión (`fin.c10`) | 11–252 | 11 |
| Núcleo: a los 30 s → al salir | 8,7–19,5 → 14–35,7 MB | 8,7 → 16,3 MB |
| Vuelos medidos contra lo que estima Alfa | 51 vuelos: error mediano 0,4 %, 30 yd/s exactos | — |

**Lo que no se sabe (I):** qué causó cada pico ni cada pedazo largo. Las medidas guardaban el tamaño, no la causa. La
1.5.9 ya lo había señalado y lo dejó aparcado (`docs/notas-1.5.9/memoria.md`, «Para el coordinador», punto 1).

## Rama 1 — Medir el juego (va primero) — HECHO
- **Problema.** Proceso: cada sesión de juego. Síntoma: tirones de 121–579 ms y pedazos de fondo de 41–114 ms (**H**).
  Evidencia: `medidas` (**H**). Impacto: el juego se traba un instante (**I**: depende de la PC). Solución actual: se
  adivina la causa en el banco; límite: el banco no reproduce el juego real (Mapa ≠ Territorio).
- **Cambio:** entra lo aparcado de la 1.5.9: cada tirón de más de 25 ms se guarda con su causa (evento, tarea del reloj
  o paquete), el pedazo de fondo más largo con su archivo y línea, la memoria cada 10 min y en cada pantalla de carga.
  `/alfa rendimiento` lo enseña. Las cargas de paquetes (Senderos, Puertas, Alfa_Datos) se miden aparte: no se pueden
  partir y antes se contaban como trabajo de fondo que se pasó.
- **Segundo orden / Inversión:** el tope de 8 ms por cuadro **no se toca** (la 1.5.9 proponía 5: cambiaría el ritmo de
  todo Alfa sin atacar la causa). El vigía hace una pregunta barata por cuadro; nada en combate cuenta la memoria.
- **KPI:** sesiones con `tirones` y `tareaDe` guardados — base 0 de 10 → meta: todas desde la 1.6.1.
- Prueba `tools/banco/prueba_161_medidas.lua` (falla con la 1.6.0).

## Rama 4 — Calma y aguante — EN CURSO
1. **Índice de instructores (HECHO).** Síntoma: `tarea` = 105 y 114 ms el 07/12 (**H**). Causa: `indiceInstructores`
   partía en campos ~7 900 líneas de `pnj_info` de un jalón al abrir Inicio (**H**, medido por la 1.5.9 y sin
   arreglar). Cambio: un patrón que lee solo el id y las banderas. Mismos 485 instructores; banco 16 → 5 ms.
   **KPI:** `tarea` máx. — base 41–114 ms → meta < 25 ms. Prueba `prueba_161_instructores.lua` (falla con la 1.6.0).
2. **Lo que diga la próxima sesión.** Con la rama 1, `/alfa rendimiento` dirá el archivo de cada pedazo largo y la causa
   de cada tirón: se arregla eso, no lo que se adivine (Círculo de competencia).
3. **Memoria del Núcleo:** sube 7–20 MB por sesión. La serie de memoria dirá cuándo y con qué. Meta: < +5 MB.
4. **Lo aparcado se queda aparcado:** `aparcado/1.5.9` (código diferido, guías por pueblos, plano con paredes).

## Rama 2 — La flecha (`docs/notas-1.5.10/resumen.md`)
1. **Vuelos: ya están bien (H).** 51 vuelos reales: error mediano 0,4 %; 34 directos a 29,8–30,2 yd/s. Lo único que
   falla son vuelos con escalas que el juego hace por otra ruta (26→80: 712 s reales, 437 estimados), y esos ya se
   corrigen solos al volarlos una vez. **No se toca** (Inversión: cambiar el modelo arriesga lo que ya está bien).
2. **Rodeos: medido (09/12), el KPI estaba mal planteado.** De 4 996 rodeos (`fuentes/senderos/<0|1>/rodeos.json`),
   por la altura entre el destino y el punto desde donde se mide (**H**):

   | | Reinos del Este | Kalimdor |
   |---|---|---|
   | Subida de más de 8 yd | 1 068 | 1 031 |
   | Bajada de más de 12 yd (lastima: no se propone) | 1 047 | 1 298 |
   | Bajada de 8-12 yd | 50 | 54 |
   | **A la misma altura (±8 yd)** | **258** (31 sin camino en 1 500 yd) | **190** (29) |

   Los desniveles van de 13 a 256 yd (barrancos, ciudades con pisos): la vuelta es real (**I**, muy probable). Los
   únicos que pueden ser un paso que Senderos no conoce son los **448 a la misma altura**, en 175 focos. Los más
   grandes: Ventormenta (-8500,500 y -8750,750: 37 destinos, canales y murallas), (-14500,500) y Durotar (1000,-4750).
   **KPI nuevo:** rodeos a la misma altura — base 448 → meta: revisar los 5 focos mayores en el juego antes de tocar
   nada (Mapa ≠ Territorio: un rodeo en el mapa a pie puede ser una muralla de verdad).
   **1.6.2 (09/12):** revisado con la recta celda por celda (`docs/notas-1.6.2/rodeos.md`): los 448 son paredes,
   cercas, escalones y puntos de salida raros (canales). Se cambia el KPI por «llegadas a otro piso», que sí era del
   buscador (vetas y hierbas en minas: 21 arreglados, 0 empeorados).
3. **Sin resolver:** MacKreel (2696) y 2878.
4. **Viajes de la Horda:** no se han medido (`tools/banco/analisis159b_nav_planes.lua` con `NAV_BANDO=Horda`; falta
   armar la lista de viajes `NAV_LISTA`).

## Rama 3 — Planes — CONTADOR HECHO
1. **Qué se usa:** `bienvenida.usados` hoy no registra nada de Planes (**H**: 10 claves, ninguna de Planes). Primero que
   cuente sus botones; luego, quitar lo que no se use. **KPI:** botones de Planes con uso registrado — base 0.
2. No mover Planes de lugar ni de nombre (Segundo orden).

## Lo que solo puede hacer Toxic (en el juego)
- Los 6 lugares de `docs/notas-1.5.10/pruebas-juego.md` y los 4 de `docs/notas-1.6.0/resumen.md`.
- Jugar una sesión con la 1.6.1 instalada y salir normal (no a la fuerza): ahí se guardan las medidas nuevas.

## Para después (no pasaron el filtro)
- Todo lo de `aparcado/1.5.9`.
- Funciones nuevas, páginas nuevas o renglones nuevos en el menú.

## Cómo se trabaja
- Cada arreglo con su prueba que falla primero (`prueba_161_*.lua`); notas en `docs/notas-1.6.1/`.
- Cerrar con `tools/prueba.py` en «todo bien», su nota en `Alfa_Bienvenida/Novedades.lua` y el CHANGELOG en los dos
  idiomas; **Toxic la juega antes de publicar.**

# Plan 1.4.4: qué mejoraría de la 1.4.3 (28/11/2026)

Propuesta, no compromiso: Toxic elige. Sale de lo que cada área dejó pendiente en `docs/notas-1.4.3/` y de la revisión de errores. **A** = vital, **B** = muy útil, **C** = pulido. Antes de hacer una, revisar en el código que no exista ya.

## 1. Confirmar en el juego lo que el banco no puede probar (A)
1. **Banco:** comprar una casilla con «Comprar» y con «Banco del juego»; si el juego aún bloquea, anotar qué contaminó (`/alfa errores`) y cerrar la causa de raíz (hoy cubrimos «tapado» y «contaminado» sin saber cuál era).
2. **Selector de color de Curación:** confirmar que `SetupColorPickerAndShow` no llama `ShowUIPanel` por dentro en Forever.
3. **Mapa de mazmorras:** que Forever dé `C_EncounterJournal.GetEncountersOnMap` en sus mazmorras; si alguna no lo da, que Alfa aprenda los jefes al pelear (ya lo hace) y lo diga en el mapa.
4. **La M dentro de la mazmorra:** que la tecla vuelva a ser la del juego al salir, al recargar y si el jugador la cambia de lugar.
5. **Escalas reales:** las barras de Comercio bajo la subasta y el buzón con escala de interfaz 0,8 / 1,2 (el banco solo simula tamaños).

## 2. El mapa y la brújula, más Zelda (A/B)
6. **Consejo por jefe en el mapa:** al pasar el ratón por un jefe, su consejo de tu papel (falta `AlfaMazmorras.ConsejoJefe`, que también pide Lya en la 75).
7. **La entrada de la mazmorra** marcada en el plano (punto de partida del camino) cuando el juego la dé.
8. **Brújula con aro propio** (un círculo con N/S/E/O en vez del ícono de la reja) y la flecha más grande.
9. **Pisos en la brújula:** «sube» o «baja» cuando el siguiente jefe está en otro piso, y el mapa cambia solo a ese piso al pedirlo.
10. **Salas aprendidas de la manada:** compartir por la Red las salas que cada lobo aprende (opcional), así el «estás por aquí» funciona desde la primera visita.

## 3. Planes de oro (B)
11. **Precio del comerciante** para comparar «comprar» contra «juntar» también con vendedores (hoy solo subasta).
12. **Forjas y yunques** marcados (hoy «A la forja» lleva al instructor de Minería).
13. **Tu ritmo real** de recolección para los tiempos (hoy ≈ 1 min por nodo hasta que recolectas un rato).
14. **Recetas que aún no abres:** aprender del Codex los materiales de una receta aunque no hayas abierto ese oficio.

## 4. Rendimiento (A/B)
15. **Entrar en 45 ms:** lo que queda es del motor (Tracker 13 ms, Data 7 ms, Theme 7 ms, guías de la facción ~12 ms): diferir el Tracker hasta que haya guía y partir los datos por continente.
16. **Basura por minuto:** seguir la línea de la vista compartida (−1,1 MB/min) con el rastreador y la flecha.

## 5. Experiencia (B/C)
17. **Esc borra el buscador** de la ventana de Alfa (`W.SearchBox`, motor).
18. **Teclado en los menús** del Kit (flechas y Enter) sin capturar teclas en combate.
19. **«¡Copiado!»** al hacer Ctrl+C en los cuadros de copiar, si Forever lo permite.
20. **Pestañas angostas** que se cortan en ruso/alemán (Talentos «Оружие», Enciclopedia «Питомцы»/«NPC», Rutas «Мои маршруты», Pesca «Рыбы», Reporte «Комментарий», Paisaje «Umgebung»): que midan su texto real en el juego.
21. **«Precio sugerido»** de la subasta que no se salga de la pantalla en monitores chicos.
22. **Marcas en la lista del registro** para las misiones grises (hoy solo en su menú de clic derecho).
23. **Encargos de oficio:** Mayús+clic para pegar un objeto en el campo de La Jauría.
24. **«Lo nuevo para ti»** con todo lo de la versión (Núcleo le pasa sus puntos con etiquetas a Lya).

## 6. Legal y datos (A)
25. **Codex de Polestar con datos de webs** (marcado `[WEB]` en `LICENSE-DATA.txt`): decidir con Toxic una de las tres opciones de `docs/notas-1.4.3/calidad.md` (rehacer esas tablas con datos del juego o de fuentes con licencia libre).
26. **Galería sin nombres inventados:** la imagen del plan muestra «Isla de Zephras» (el banco no conocía la zona): darle al banco el nombre real del juego o elegir otra zona para la captura.
27. **`tools/galeria.py`** no debe borrar imágenes viejas que ya no enlaza la descripción sin preguntar (las 7 de la 1.3.9/1.4.0 se restauraron a mano).

## 7. Calidad del banco (B)
28. **`SetScale` real en el banco** para que las pruebas de pestañas y barras midan escalas de verdad.
29. **Traducciones por gente nativa:** repartir las hojas de `tools/revisores.py` en el Discord.
30. **Revisión automática de `local a, b = X and f()`** en `tools/revisar.py` (salió 4 veces en la 1.4.3).

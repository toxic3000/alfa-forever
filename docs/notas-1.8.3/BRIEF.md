# 1.8.3: lo que vale para todos los frentes (noche del 19/12)

Usted pidió las versiones hasta la 1.9.0 con pruebas. La 1.8.2 ya está cerrada (commit 1509c3f3, etiqueta v1.8.2). Esta es la segunda entrega del plan: `docs/PLAN-1.8.2.md`, desde «Segunda entrega», mejoras 16 a 30 y 41 a 50.

## Antes de empezar

- Lee `CLAUDE.md` (las reglas del proyecto) y, de `docs/PLAN-1.8.2.md`, solo tus mejoras.
- De `docs/notas-1.8.2/`, mira lo que ya se hizo y que podrías volver a usar:
  - `SuHora.lua`, `N.SuHora`: el ritmo por actividad;
  - `PedirGrupo.lua`;
  - `Rutas/Rechazos.lua`;
  - las caídas guardadas;
  - «lo que llevas», en `Inicio/Comida.lua`.
- **Nada repetido:** cada dato tiene una sola cuenta, que todos leen.
- Antes de hacer algo, revisa en el código si ya existe. En Alfa muchas cosas ya están hechas.

## Lo visual

Usted no puede verlo antes, porque se está haciendo de noche. Por eso:

- Cambios chicos, dentro de lo que ya hay: menos botones y menos renglones, nunca una ventana nueva.
- Escribe en tus notas cómo se ve, con una foto de la galería si es fácil (`tools/banco/galeria*.lua`).
- La franja del lobo de Inicio no se toca.

## Reglas

- **Escenas:** cada mejora lleva su escena `tools/banco/prueba_183_<tema>.lua`. Debe fallar con el código de antes (`python -I tools/falla_antes.py <escena>`) y pasar ahora.
- **Tu carpeta del banco:** usa la tuya en `ALFA_DIST` (`C:\Users\FER15\AppData\Local\Temp\alfa_dist_<frente>`). Arma con `python -I tools/build.py` y corre cada escena con `python -I tools/escena.py <escena>`.
- **Herramientas que deben quedar limpias:**
  - `python -I tools/trampas.py` y `python -I tools/trampas.py --secretos`
  - `.venv/Scripts/python -I tools/revisar.py`
  - si agregas un ajuste: `python -I tools/indice_ajustes.py` y `.venv/Scripts/python -I tools/ajustes_vivos.py`
  - si agregas un mensaje: `tools/mensajes.py`
- **Textos:**
  - De «tú», cálidos, sin tecnicismos, de 200 letras como mucho.
  - Tus traducciones van en `textos/<7 idiomas>/Alfa_1.8.3-<frente>.json`. Luego corre `.venv/Scripts/python -I tools/textos.py generar`.
- **Archivos compartidos:** los `Textos.lua` y `Options.lua` los tocan varios frentes a la vez. Vuelve a leerlos justo antes de editarlos y agrega solo en tu bloque.
- **Comentarios** en español, así: `1.8.3 (N): …`.
- **Lo que no se hace:**
  - nada pesado en pelea;
  - nada se manda solo al chat;
  - ninguna función restringida fuera de un botón seguro;
  - en mazmorras, el texto secreto se pregunta antes de compararlo: `N.Secreto` / `N.Texto`.
- **Lo que no debes hacer tú:**
  - NO corras `tools/prueba.py` entero;
  - NO hagas commit;
  - NO instales ni publiques nada.
- **Gasta poco:** lee solo lo que necesites y no repitas corridas que ya pasaron.

## Al terminar

Escribe `docs/notas-1.8.3/<frente>.md` con:

- por mejora: hecho o no, y por qué;
- el KPI, de cuánto a cuánto;
- la escena;
- los archivos que cambiaste;
- lo que solo se ve en el juego.

Reporta en español y corto.

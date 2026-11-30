# 1.5.0: dónde quedamos (30/11/2026, madrugada)

Toxic juega la **1.4.6** (instalada y verificada; datos de Alfa del respaldo WTF-20261129-173617). **No se le instala nada** hasta que la 1.5.0 esté lista y él diga que sí.

## Hecho tras sus reportes del 29/11
- Mapa: recortes suaves por zona, agua de Alfa, sin continente estirado, título con zona y niveles, pines sin amontonar, sin ids («Zona 2548») a la vista, niveles de zona precalculados (`tools/niveles.py`), zona de cada punto en los datos (ESQUEMA 5).
- Flecha: destino en yardas del mundo (sin ir y volver por el mapa), portales falsos fuera, al revivir vuelve a lo de antes, nombres de PNJ, guía elegida al entrar (+3 s / datos +5 s, fuera de combate), sin «misión 884» (`N.TituloMision`).
- Bolsas: nada protegido en combate; la contaminación (ADDON_ACTION_FORBIDDEN) del banco y del Escritorio; HideUIPanel fuera; tirar objetos con el diálogo del juego. **La 1.4.6 tiene el bug del banco** (Comprar casilla / Banco del juego → /reload).
- Enciclopedia: abre al instante, construye por partes, pausa al cerrarse, no pide nombres en masa.
- Avisos y ficha rediseñados; marca «Tu ficha» en el lobo.
- Rendimiento: entrar, Enciclopedia, Planes y todas las páginas ≤ 1.4.6 o < 1,2× (mediana de 5 intercalada).
- Banco fiel (`BANCO_FIEL=1`, `tools/banco/fiel.lua`, `mancha.lua`, bolsas llenas, protección heredada, reloj real), paridad con la 1.4.6 (`tools/paridad.py`), `tools/listo.py` con dos veredictos.

## Última corrida completa de listo.py (23:54)
PRUEBA todo bien · serie 9/9 · RENDIMIENTO 0 · PELEA 0 · RUTAS bien · CARGA ≤ 1.4.6. Solo faltaba firmar `ventana:enciclopedia` (ya firmado por el coordinador en `paridad_aceptada.json`). La corrida de confirmación se detuvo al cerrar.

## Mañana
1. Pulir dos detalles vistos en las capturas de paridad:
   - Mapa: las etiquetas de salidas («Hacia Ventormenta», «Hacia Bosque de Elwynn…») se enciman y una queda bajo el tutorial.
   - Rastreador: con el título aún sin llegar, el título y la línea de meta repiten «Acepta una misión aquí».
2. `python -I tools/listo.py` → «LISTO PARA PROBAR EN EL JUEGO: sí».
3. Revisar capturas finales; paquete (`tools/empaquetar.py`), CHANGELOG al día con lo de esta ronda, commit local.
4. Avisar a Toxic con la lista corta de las 15 revisiones del juego (`docs/notas-1.5.0/revisar-en-el-juego.md`) y **esperar su sí** para instalar.

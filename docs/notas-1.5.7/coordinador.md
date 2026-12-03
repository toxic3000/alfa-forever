# 1.5.7 — Pedidos «para el coordinador» (lista para la integración)

## Ya hechos por el coordinador
- Equipo 5 (memoria) 1: `src/Alfa_Mundo/Marcas.lua`, al final: oyente `N.Pines.AlCambiar` que, con el mapa cerrado,
  suelta `cache/dibujadas/porCapa` de la capa (la propuesta decía `M.V`, que no existe: se usó `M.Ventana`).
- Equipo 5 (memoria) 2: `src/Alfa_Enciclopedia/Nombres.lua` `Nm.Empezar`: sin catálogo, `trabajo[tipo] = nil`.
- Equipo 5 (memoria) 3: `tools/banco/analisis157_rendimiento_minimapa.lua` `MOTORES` con las líneas nuevas.

- Equipo 1 (datos): `docs/LEGAL.md`, línea de lo que sale del juego instalado (`Historia.lua` y `encuentros_juego`).
- Mensajes enviados: equipo 6 (Experiencia.lua:185 con secreto; 3 ajustes de Bolsas sin fábrica), equipo 2 (contrato
  del plano listo; `Md.HayPlano`), equipo 3 (números de encuentro y jefes de Forever; `prueba_128_lya`/`146_podio`).

## Para la integración
- Equipo 1 (datos): `prueba_150_rendimiento_paginas` — abrir Hoy carga `Alfa_Datos` en ese mismo cuadro: algún módulo
  nuevo de Hoy lo pide sin mirar `AD.Listo()` (Armas, Fiesta e Historias sí lo miran; revisar Domar/`Inicio/Clase.lua`,
  `Comercio/Elegir.lua`, `Inicio/Reputacion.lua`).
- Equipo 1 (datos): `prueba_150_ventana_e` — 2 textos de Rutas salen en inglés (sin dueño claro).
- Equipo 9 (guias): `trampas.py` marca el secreto en `src/Alfa_Comercio/Elegir.lua:66` (equipo 8, ya terminó) y en
  `src/Alfa_Nucleo/Experiencia.lua:42` (equipo 6). Si `tools/alfa_datos.json` cambió después de las guías: volver a
  correr `python -I tools/guias.py` y `python -I tools/legal.py --huellas` (el JSON de caminos no hace falta).
  `tools/guias_caminos.json` va en el commit (`--revisar` falla sin él). `regresion.py --aceptar` al cerrar.
- Equipo 7 (jauria) y 8: «Mi configuración» (Bienvenida) sin efecto también con HEAD: es de antes.
- Equipo 6 (bolsas): botón mudo NUEVO «Alfa_Rutas/Rastreador.lua | Ver el siguiente» (sin dueño en la tabla): que
  responda o explicar por qué. Pruebas viejas cambiadas a propósito: `prueba_128_comercio`, `prueba_129_comercio`,
  `prueba_137_comodidades`, `prueba_148_sesion`, `prueba_150_o3b_comodidades`. Ruta de fábrica nueva
  `mazmorras.brujulaVuelta` (del equipo 2 o 3): aceptar si es a propósito.
- Mensaje enviado al equipo 4: `prueba_150_carga_entrada` 1083 ms con 646 ms de Senderos buscando al entrar.
- Equipo 2 (plano): pide el interruptor `mazmorras.brujulaVuelta` en `Mazmorras/Ajustes.lua` (mensaje enviado al equipo
  3; si no lo hizo, la línea exacta está en `plano.md`, «Para el coordinador» 1). `fabrica.py --aceptar` para esa ruta.
  «Centrar en mí» del plano usa `ic-personaje` como el del mapa del mundo (equipo 8); deben ir iguales.
- Equipo 3 (vuelta), «Para el coordinador» en `vuelta.md`:
  1. `src/Alfa_Rutas/Rastreador.lua` ~2131: usar `m.jefe.n` en vez de «vencidos + 1», y decir que Alfa aprende sus
     jefes cuando `m.aprendiendo` y no hay jefe.
  2. `docs/RED.md`: mensaje nuevo `1g|e|<mapa>|<plano>|<x>|<y>` (regenerar con `tools/red.py`).
  3. La ayuda de `/alfa mazmorras` no nombra «estado» (cambiarla con `tools/renombrar_texto.py`).
- Coordinador: notas de la 1.5.7 hechas (`Novedades.lua` 7 puntos, `LoNuevo.lua` 3, inglés y `Alfa_1.5.7.json`);
  `textos.py generar` corrido, `notas_version.py --revisar` al día. Falta el CHANGELOG (lo escribe el coordinador).
- Equipo 8 (oficios) 1: `src/Alfa_Inicio/Inicio.lua` ~1919 — el clic «Armar un plan» en la tarjeta de reputación de Hoy
  (código exacto en `oficios.md`, «Para el coordinador» 1; texto nuevo con inglés y 7 traducciones).
- Equipo 8 (oficios) 2: `src/Alfa_Enciclopedia/Fichas.lua` ~583 — sección «Al domarla, tu mascota aprende» con
  `AlfaBuilds.LoQueEnsena(id)` (solo cazadores).
- Equipo 8 (oficios) 3: `src/Alfa_Pesca/Pesca.lua` ~904 — `AlfaPesca.Cebos = function() return M.CEBOS end`.
- Equipo 8 (oficios) 4: `tools/botones.json` — «Alfa_Bienvenida/Pagina.lua | Mi configuración» salió mudo (no es del
  equipo 8); revisar la causa antes del `botones.py --aceptar` final.
- Equipo 8 (oficios), tiempos al hacer clic: el plan de reputación tarda 115 ms la primera vez y la ventana «¿Qué oficio
  elijo?» 86-108 ms al abrirse. Toxic no quiere tirones: que se partan con `N.Tarea` o se preparen fuera de combate en
  un rato libre, con la prueba que lo mida.

# 1.5.8 — Pedidos «para el coordinador» (lista para la integración)

## Mensajes enviados
- Equipo 5 → equipo 2: la altura del destino (`AlfaDatos.Altura`, `op.z2`) para elegir el piso en Forjaz/Entrañas.
- Equipo 5 → equipos 3 y 4: «Pueblo enemigo: Gadgetzan» (Seguir.lua + bando de los nodos de `Alfa_Viajes`).
- Equipo 5 → equipo 6: cadena partida en `src/Alfa_Mundo/Textos.lua:471`.
- Equipo 5 → equipo 7: línea MAPAS en `tools/prueba.py` con `python -I tools/datos.py --mapas`.
- Equipo 5 → equipo 4: `Andar.lua` cambió después del `legal.py --huellas` del equipo 5.

## Para la integración
- Equipo 5: la Enciclopedia debería pasar `l.z or l.alt` a la flecha (sin dueño).
- `python -I tools/legal.py --huellas` al final (equipos 1, 4, 5 y 6 cambiaron datos).
- Equipo 7 (banco), **bug real fuera de navegación**: en el juego `Alfa_Idioma` carga antes que `Alfa`; con ese orden
  (`BANCO_ORDEN_JUEGO=1`) la serie 150 escenario 8 falla en los 7 idiomas que no son español ni inglés («Your guide»,
  «About», «What you changed» en inglés). Causa probable: `motor/Alfa/UI/Options.lua` traduce con `AlfaBase.T` al
  cargar (~250 y ~411). Arreglarlo (traducir al usar, no al cargar) y dejar `BANCO_ORDEN_JUEGO=1` en esa corrida de
  `prueba.py` para que no vuelva. Reproducir: `BANCO_ORDEN_JUEGO=1 python -I tools/serie150.py --dist <dist> --solo 8`.
- Equipo 3 (seguidor): `prueba_155_seguir` paso 2 cambia por diseño (esperaba la red con «lejos»; la red mide 1,6013 ×
  la recta, justo arriba del tope 1,6); las pruebas viejas que sustituyen `V.Sendero` deben pasar a un
  `V.PedirCamino` falso o a `CAMINANTE`. En `prueba_158_desvio`, «la distancia subió 20-28 yd» viene del caminante que
  salta 15-30 yd en las esquinas: descontarlo o hacer que doble en arco (sin aflojar la prueba). La «forma» inmediata
  de la ruta está conectada pero no se vio en el banco: verificar con el buscador final. `/alfa viaje` podría
  mostrar `V.CaminoFlecha()`.
- `prueba_143_nucleo`: Alfa_Mundo guardaba 662-668 KB (techo 600) por `CostaDatos.lua`; el equipo 6 lo pasó a texto
  (queda en 592, a 8 KB del techo).
- Equipo 6 (bordes): agregar `python -I tools/bordes.py --revisar` a `tools/prueba.py`; una línea en `docs/LEGAL.md`
  (las máscaras de costa se derivan del minimapa del juego instalado como Senderos del terreno; no viaja ninguna imagen
  del juego).
- Equipo 4 (planificador): al cierre, cuando Senderos esté empacado final, volver a correr `python -I tools/andar.py`
  (~11 min, numpy/scipy del Python del sistema) y luego `python -I tools/legal.py --huellas`; `prueba.py` avisa si el
  mapa a pie cambió desde la tabla. Para el seguidor (equipo 3, ya terminó): que llame `V.AnotarCaminata` cuando la
  flecha tiene su camino y use su `cambia` para `S.sucio`, y que use `V.Caminata` como estimación mientras busca en
  vez de la recta. Sin confirmar en el juego: la cresta de la sierra a Tanaris, el puerto del este a pie y el barco
  11391, el nivel de la zona 2548.
- Equipo 1 (senderos): `prueba_158_cima` tiene un tope imposible (2 × la recta; el óptimo sin tope de Cima del
  Trueno → Mojache es 2,38 ×, igual con los datos de antes): ajustarlo a algo honesto (p. ej. ≤ 1,15 × el óptimo de
  `tools/senderos_revisar.py --python`) sin aflojar lo demás. Sumar a `pruebas-juego.md`: `/run print(IsIndoors())`
  en calles de Ventormenta, en Forjaz y en Entrañas («interior» del juego no es seguro `IsIndoors()`).
  `guias_caminos.json` medirlo otra vez cuando el buscador esté listo (`guias.py` ya avisa); `docs/MAPA.md`
  atrasado; `legal.py --huellas` al final. La cresta del Marjal no se cerró (43° = p99 de los bots):
  `tools/senderos_cierres.json` vacío, listo para cerrarla si Toxic confirma en el juego que no se pasa.
- Mensaje enviado al equipo 2 con los 4 pendientes de senderos (bit 3, anillos de llegada, carga al entrar, memoria).
- Equipo 7: `prueba_158_navegacion.lua` es la plantilla vacía de `nueva_version.py` (pasa sin probar nada): quitarla
  o convertirla en algo útil.

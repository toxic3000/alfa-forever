# El podio de la manada (1.4.6)

Idea tomada del addon «Podium» (solo la idea: nada de su código, arte, textos ni
nombres de premios; sin crédito porque no se copió nada, como con Mastercraft).

## Qué hace

- Al vencer al jefe final de una mazmorra o banda (el envoltorio de `Cr.Fin`, 3 s
  después del resumen) o al terminar un campo de batalla (`PVP_MATCH_COMPLETE`), un
  aviso chico «La manada sube al podio» con el botón «Ver el podio». Nunca se abre
  solo; en combate el aviso espera (`N.FueraDeCombate` + `K.Aviso`/`N.AlLibre`).
- La ventana (`AlfaMazmorrasPodio`, Kit): hasta 5 lobos sobre pedestales (el 1 al
  centro, más alto), modelo 3D (`PlayerModel:SetUnit`, sin ratón) si la unidad está a
  la vista (`UnitIsVisible`); si no, el ícono de su clase (o el lobo de Alfa). Se
  cierra si empieza una pelea y no se abre en combate.
- Premios (del medidor del juego, sesión «todo», restando lo que había al entrar):
  Colmillo de la manada (daño), Aliento de la manada (curación), Lomo de hierro
  (daño recibido), Aullido que calla (cortes), Hocico limpio (males quitados),
  Panza arriba (la broma: más caídas, tipo `Deaths` = 9). Quien no gana nada:
  Huella fiel. Con grupo, solo los del grupo (el medidor trae también mascotas).
- «Compartir en el grupo»: una sola línea (≤ 240 letras) al chat del grupo
  (PARTY / RAID / INSTANCE_CHAT), solo con el clic, fuera de combate, nunca dos
  veces en 10 s. Anotado en `tools/restringidas.json`.
- Lo secreto no se lee (`N.Leer`, `N.LeerNumero`, `N.Secreto`). Si al terminar todo
  llega secreto, no se ofrece nada adentro y se ofrece al salir (siguiente
  `PLAYER_ENTERING_WORLD` fuera de la instancia).
- Ajuste «Ofrecer el podio de la manada» (`mazmorras.podio`, prendido) en Ajustes >
  Descubrir > Mazmorras > La mazmorra en vivo. `/alfa podio` (el último, guardado por
  personaje en `DatosPersonaje("mazmorras").podio`) y `/alfa podio prueba`.

## Archivos

- `src/Alfa_Mazmorras/Podio.lua` (nuevo, al final del .toc)
- `src/Alfa_Mazmorras/Ajustes.lua` (el interruptor), `Textos.lua` (inglés al final)
- `textos/<loc>/Alfa_1.4.6-podio.json` (7 idiomas)
- `tools/banco/prueba_146_podio.lua` (falla con HEAD, pasa ahora), `tools/restringidas.json`

## Pendiente del coordinador

- `python -I tools/textos.py generar` y `python -I tools/mapa.py` (MAPA.md con el
  archivo nuevo).

## Revisar en el juego

1. Terminar una mazmorra con grupo: el aviso sale después del resumen, fuera de
   combate; «Ver el podio» abre la ventana.
2. Los modelos 3D: que se vean de cuerpo entero, de frente y que los de los lados
   miren un poco al centro (`SetFacing ±0.35`); si alguno sale muy cerca o muy lejos,
   ajustar `SetPortraitZoom`/`SetCamDistanceScale`. Alguien lejos: ícono de clase.
3. Que los premios cuadren con el medidor del juego (la resta del inicio: ¿el
   medidor reinicia «todo» al entrar a la instancia?). Que `Deaths` (9) cuente caídas.
4. Si dentro de la mazmorra los nombres del medidor llegan secretos aun fuera de
   combate: el podio se ofrece al salir (revisar que así pase).
5. «Compartir en el grupo»: una sola línea en el chat del grupo; en campo de
   batalla, al chat de la instancia.
6. Campo de batalla: que `PVP_MATCH_COMPLETE` llegue en Forever; si no, buscar otro
   evento de fin (UPDATE_BATTLEFIELD_STATUS con ganador).

# 1.4.6 — Mapa de la mazmorra: lo que suelta cada jefe y el jefe en 3D

Idea vista en «Dungeon Maps Navigation» (botín al clicar un jefe, vista 3D). Solo la idea:
nada de su código, arte ni textos.

## Qué hace

- Clic en la calavera de un jefe (mapa de Alfa de la mazmorra, también en los planos del
  Escritorio): una ventanita dentro del plano, arriba a la derecha, con el jefe en 3D
  (arrastrar lo gira), su nombre y lo que suelta (ícono, nombre del juego y %; «de misión»
  para los objetos de misión). Cabe en el plano: lo que no, «Y N cosas más, menos probables».
  Otro clic en el mismo pin la cierra; arrastrar el plano empezando sobre un pin no la abre.
- El globo del pin dice «Clic: lo que suelta y el jefe en 3D.».
- Nunca en combate: el pin no toma el clic (como antes), `Pj.Abrir` se niega y si empieza una
  pelea la ventanita se cierra. Los datos no se cargan en combate (`AlfaDatos.Cargar`).

## Archivos

- `src/Alfa_Mazmorras/PinJefe.lua` (nuevo, en el .toc después de `Brujula.lua`): `Pj.Alternar/Abrir/Cerrar/Visible/Panel`,
  `Pj.Npc(pin)`, `Pj.Botin(pin)`, `Pj.Aprender(encuentro, nombre)`, `Pj.AprenderBlanco()`. Oído de eventos propio
  (sin `A.RegisterEvent`: ninguna atadura nueva a Polestar).
- `src/Alfa_Mazmorras/MapaDentro.lua`: `OnMouseDown/OnMouseUp` del pin (antes de `EnableMouse`), cierra la ventanita al
  cambiar de piso, línea nueva en `Md.InfoPin`.
- `src/Alfa_Mazmorras/Brujula.lua`: cada pin del juego lleva `diario` (número del diario) y `dungeon` (número del encuentro).
- `src/Alfa_Nucleo/DatosPropios.lua`: `AlfaDatos.Botin(npc)` y `AlfaDatos.JefeDeEncuentro(encuentro)` (por líneas, en caché, nunca en combate).
- `tools/datos.py`: tipos nuevos `botin` y `encuentros` → `src/Alfa_Datos/Botin.lua` (en el .toc del paquete).
- Textos: `src/Alfa_Mazmorras/Textos.lua` (M.EN) y `textos/<loc>/Alfa_1.4.6-mapa.json` (7 idiomas).
- Prueba: `tools/banco/prueba_146_mapa_botin.lua`.

## Los datos (`Alfa_Datos/Botin.lua`, 36 KB)

- `botin`: `npc<TAB>objeto,%,objeto,%...` (el % negativo = objeto de misión). Solo jefes: rango 3
  (`rank` en VMaNGOS, `Rank` en CMaNGOS) o el PNJ que cierra un encuentro de mazmorra
  (`instance_encounters` de CMaNGOS, `creditType = 0`). 253 jefes (250 de VMaNGOS, 3 de CMaNGOS).
- Botín directo y por referencias (un nivel). En un grupo (`groupid > 0`) los de probabilidad 0 se reparten por igual lo
  que dejan los demás. Fuera lo de menos de 1 % (lo que sueltan todos «de todo el mundo»); tope 40 por jefe.
- `encuentros`: `encuentro<TAB>npc` (240, de CMaNGOS): el mismo número de `ENCOUNTER_START`/`ENCOUNTER_END`
  (Minas de la Muerte 161-167, Núcleo de Magma 663-672, como en Clásico).
- Solo números; los nombres e íconos los da el juego (`C_Item.GetItemNameByID` / `GetItemInfo`; si faltan,
  `C_Item.RequestLoadItemDataByID` y se rehace con `ITEM_DATA_LOAD_RESULT` / `GET_ITEM_INFO_RECEIVED`).
- Tras cambiar `datos.py`: `python -I tools/datos.py`, `python -I tools/legal.py --huellas`, `python -I tools/legal.py` (0).

## Qué PNJ es cada pin (de lo más seguro a lo menos)

1. Lo aprendido al pelear: `ENCOUNTER_START`/`ENCOUNTER_END` + el GUID de `boss1..boss5` (el que se llama como el
   encuentro; si no, el primero). Nada secreto se lee (`N.Secreto`, `N.LeerNumero`). Se guarda para la cuenta en
   `mazmorras.jefesNpc[encuentro]` (y `jefesNombre[nombre]`), tope 400.
2. Los datos de Alfa: `AlfaDatos.JefeDeEncuentro(encuentro)`.
3. El PNJ de la lista de jefes de Alfa (`j.npc`, ya existía en `D.Jefes`).
4. Último recurso, por nombre: un jefe de esta mazmorra que tuviste en el blanco fuera de combate (`Pj.AprenderBlanco`).

Sin nada: «Lo aprendo cuando lo enfrentes: ...». El encuentro de un pin: `pin.dungeon` (7.º valor de
`EJ_GetEncounterInfo`) o `pin.jefe.encuentro`.

## El modelo

`EJ_GetCreatureInfo(1, diario)` da el `displayInfo` (4.º valor; no da el PNJ). Orden: `PlayerModel:SetDisplayInfo(display)`,
si no `SetCreature(npc)` (con pcall); si el juego no arma el modelo (`GetModelFileID` vacío a los 0,6 s) o no hay con qué,
`SetPortraitTextureFromCreatureDisplayID` y si no, la calavera. En modo historia (jefe aún oculto) no sale el modelo.

## Pruebas

- `prueba_146_mapa_botin.lua`: 9 pasos, 0 errores; `falla_antes.py`: sí falla con HEAD.
- Siguen bien: `prueba_143_mapa.lua`, `prueba_145_mapa.lua`, `prueba_146_datos_juego.lua`; `revisar.py`, `humo.py`, `legal.py` (0).

## Confirmar en el juego

1. Minas de la Muerte: abrir el mapa (M), clic en la calavera de VanCleef → su botín con nombres e íconos, y el modelo 3D
   que gira al arrastrar (si sale la calavera en vez del modelo, anotar: `SetDisplayInfo`/`SetCreature` no sirven en Forever).
2. ¿`ENCOUNTER_START` de Forever usa los mismos números que CMaNGOS (167 = VanCleef)? Si un jefe dice «Lo aprendo» con los
   datos puestos, pelear con él y ver que después sí sale su botín.
3. Un nombre de objeto que el juego aún no tiene: «Cargando…» y luego su nombre, sin cerrar la ventanita.
4. Entrar en combate con la ventanita abierta: se cierra; en combate los pines no abren nada.

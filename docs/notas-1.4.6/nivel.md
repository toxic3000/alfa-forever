# El festejo de nivel (1.4.6)

Idea de otro addon (cada nivel, una pantalla con lo que ganaste y lo que ya puedes aprender), hecha a la manera de Alfa: nada de su código, arte ni textos. Sin crédito porque no se copió nada (como la ficha de la 1.4.2).

## Qué hace

- Al subir sale el anuncio grande de Alfa, estilo `nivel` (`K.Anuncio`): «La manada aúlla / ¡Nivel 24!» y abajo, hasta 3 líneas: lo que ganaste («+48 de vida · +35 de maná · +2 de aguante…», solo lo que subió), lo que conviene hacer (el resumen de Núcleo: punto de talento, mazmorra) y «2 cosas nuevas en tu instructor». Se va solo; un clic abre la ventana `AlfaInicioNivel` («Lo que ganaste»: cifras, nombres del instructor, «Para hacer ahora» con sus botones). `/alfa nivel` la vuelve a abrir.
- Lo que ganaste: los argumentos de `PLAYER_LEVEL_UP` (`UnitDocumentation.lua`: level, healthDelta, powerDelta, numNewTalents, numNewPvpTalentSlots, strength…spirit). Lo que llega secreto o no llega se mide con `UnitHealthMax`/`UnitPowerMax`/`UnitStat` (medida al entrar, al cambiar de equipo y tras cada festejo).
- El instructor: Alfa no tiene tabla propia de hechizos por nivel y no se copió ninguna. Al abrir a tu instructor de clase (`TRAINER_SHOW`) lee lo que muestra (`GetNumTrainerServices`, `GetTrainerServiceInfo`, `GetTrainerServiceLevelReq`, sin tocar sus filtros) y lo guarda en `N.Datos("inicio").instructor[CLASE] = { idioma, visto, hechizos = { ["Nombre|Rango"] = { n, r, l } } }` (tope 600). Fuera: instructores de oficios o de mascotas (`IsTradeskillTrainer`, `C_Trainer.GetTrainerType` 2/3) y los maestros de armas/equitación (sin rangos y con menos de 4 niveles distintos). La primera vez dice «Ya conozco a tu instructor».

## Una sola voz

- El resumen de nivel de Núcleo (`Momentos.lua`, `mostrarResumen`) ahora arma sus partes con clave (`talento`, `hechizos`, `mazmorra`) y se las pasa a `N.FestejoNivel(nivel, partes)`; si el festejo las toma, no sale el aviso aparte. El anuncio espera hasta 15 s esas partes.
- Sin anuncios grandes (bienvenida.anuncios, la calma): lo que ganaste entra primero en el resumen de Núcleo. Sin resumen tampoco: un aviso propio.
- Lya: con el festejo en grande solo aúlla (`N.FestejoNivelCubre`, `Cerebro.lua`); sus hitos (10, 20, 40, 60) y la racha siguen. El anuncio del 60 de `Festejos.lua` no sale encima del festejo.
- Al entrar al juego: a «Mientras entrabas» (`N.GuardarAlEntrar`). En combate, carga o con la animación del juego: espera (`N.AlLibre`, tipo `anuncio`; caduca a los 5 min y queda en tus avisos).

## Ajuste y pruebas

- `inicio.festejoNivel` (prendido de fábrica), en Hoy > Habilidades por entrenar. Falta en `src/Alfa_Nucleo/Llegadas.lua`: sale solo con `tools/llegadas.py` al cerrar la versión.
- `tools/banco/prueba_146_nivel.lua` (falla con HEAD: `tools/falla_antes.py`). `prueba_137_nivel.lua` ahora anota también el texto del anuncio (el resumen de nivel sale ahí).
- Textos: inglés en `src/Alfa_Inicio/Textos.lua`; los 7 idiomas en `textos/<loc>/Alfa_1.4.6-nivel.json` (falta `tools/textos.py generar`).

## Para revisar en el juego

- Que `PLAYER_LEVEL_UP` traiga las cifras en Forever 1.60.1 (si no, sale la medida).
- Que el instructor de clase dé `GetTrainerServiceLevelReq` y rangos («Rango 2»); que un maestro de armas no se guarde.
- El motor tiene su propia tarjeta de hechizos al subir (`qol.levelUpSpells`, con datos de Polestar): sale aparte. Cuando Alfa conozca al instructor, se podría apagar esa (decisión de Toxic; no se tocó, regla «sin ataduras»).

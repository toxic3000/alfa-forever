# 1.5.9, equipo hacer: lo hecho

## Qué cambió
- **Entregar lo listo** (`Rutas/Vuelta.lua`, `Cerrar.lua`, `CerrarTodo.lua`, `Ligero.lua`), sin sus 4 trabas: solo entran
  las listas (lo que metiste a mano otro día ya no se cuela); con una basta; las de Forever sin ficha van a donde las marca
  el juego (`Lg.DelJuego(qid, true)`, en todas las zonas); y se ofrece aunque sigas otra ruta. Con una entrega en zona
  peligrosa, avisa antes (`AlfaRuta.AvisarRiesgo` de calma): «Buscar otra» arma la ruta sin ella.
- **`Rutas/Hacer.lua`** (nuevo): `AlfaRuta.Hacer`, el contrato completo. La ruta es una guía especial (`mis-rutas/hacer`,
  «Tu ruta»): la flecha, el rastreador y /reload son los de siempre. «Parada 2 de 6» con Saltar y Terminar, un mensaje al
  acabar y vuelve la guía de antes. El instructor entra solo si te queda a 10 min o menos.
- **`Rutas/Oro.lua`** (nuevo) + 301 lugares de caza en `Alfa_Datos/Contenido.lua` (`tools/datos.py`, VMaNGOS/CMaNGOS;
  unas 14 KB): de 6 niveles menos a 2 más, sin élites ni tierra del otro bando; pesa ir y volver, por eso gana lo cercano.
- **`AlfaDatos.BandoZona(zona)`** -> "A" | "H" | nil.
- **`Ap.AlBotin`**: en los datos de Toxic solo había 9 cuerpos anotados. Ahora también oye `LOOT_READY` (antes de que
  Botín rápido se lo lleve). Es la causa probable, no segura: se confirma viendo si el número sube en el juego.

Fuera de mis archivos (mínimo): una palabra en `Rutas/Guias.lua` (`hacer` en ESPECIALES), `BandoZona` en
`Nucleo/DatosPropios.lua`, un renglón en `Nucleo/Aprende.lua`, comentarios en `Rutas/Contrato.lua`. Sin migración (la 17 queda libre).

## Qué probé
`prueba_159_hacer_{entregar,ruta,oro,botin}.lua`: pasan, y fallan con HEAD (entregar y botin por el
error; ruta y oro, porque antes no existían). El caso del 05/12 también con una copia
de los datos de Toxic. La ruta: /reload a medias, morir, cambiar de zona, pelea, entregar fuera de orden, abandonar, saltar,
terminar, cerrar la pestaña. El oro: 7 personajes en 23 lugares y niveles, dos bandos, del 5 al 60. Adapté `prueba_128/137/148_rutas`.

Quedan mal por los cambios de nombre y página de **menu** (no son míos): `prueba_137_rutas` («¡Terminaste!»),
`142_rutas` (pasos 2 y 3), `143_rutas` (31), `157_integracion` (4). Falta correr `tools/mapa.py` y `textos.py generar` al juntar.

## Qué debe ver Toxic en el juego
1. Inicio: marca «Entregar lo listo» y «Hacer oro», Empezar: solo salen las listas y al final un lugar para cazar.
2. En Menethil, Bahía del Botín y Theramore, «Hacer oro» propone lugares distintos. ¿Los enemigos son los que dice? ¿La cifra se parece?
3. A media ruta, /reload: sigue en la misma parada. Terminar: la flecha vuelve a su guía.
4. Una misión de Forever lista, con su «?» en el mapa del juego: entra a la ruta.

Ojo: los tiempos («unos 39 min») y el oro por hora son cálculos con datos del WoW clásico; Forever puede dar otra cosa.

## CHANGELOG
- **¿Qué quieres hacer?** Marca entregar, misiones cerca, hacer oro o mandados, y Alfa arma una sola ruta desde donde estás.
- **Entregar lo listo** lleva solo a las misiones listas, aunque sea una, y también a las nuevas de Forever.
- **Hacer oro** te dice dónde cazar según tu lugar y tu nivel.

EN:
- **What do you want to do?** Pick turn-ins, nearby quests, gold or errands, and Alfa builds a single route from where you are.
- **Turn in what's ready** only takes you to finished quests, even just one, including Forever's new ones.
- **Make gold** tells you where to hunt, based on where you are and your level.

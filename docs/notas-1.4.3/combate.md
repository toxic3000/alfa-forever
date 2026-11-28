# 1.4.3: notas del área combate (Combate, Curación, Mazmorras)

Prueba: `tools/banco/prueba_143_combate.lua` (15 pasos, 0 errores, sin CORTADO).
Escenas viejas corridas y en verde: `prueba_142_combate`, `136_resumen`, `137_medidor`, `137b_curacion`,
`138_curacion`, `139_modulos`, `140_diario`, `140_secretos`, `140_revision`, `141_raton`, `137/138/139_revision`.
`revisar.py`: sin errores. `humo.py`: 19 módulos, 0 errores. `globales.py`: 0. `textos.py estado`: ninguna falta es de estas áreas.

## (a) Mejoras y arreglos

**10b. «Lo que te tumbó» se cortaba** (arreglo; la prueba falla con el código de la 1.4.2: CORTADO).
`src/Alfa_Combate/Caida.lua`: nombres largos acortados por letras con «…» (`Ca.Corto`), quien ya salió en el
golpe final no se repite, la frase final se acorta («Se podía evitar el 22 %.») y, si aún no cabe, se quitan
golpes de abajo hacia arriba hasta 6 renglones (`Ca.Renglones` mide renglón por renglón).
- ES: «Lo que te tumbó» ya no se corta cuando el enemigo tiene un nombre larguísimo: se acomoda para caber completo.
- EN: «What took you down» no longer gets cut off when the enemy has a very long name: it rearranges itself to fit.

**5. «¿Qué me tumbó?» sin isDeadly** (arreglo; falla con el código viejo).
`Caida.lua` (`Ca.UltimoGolpe`): si el medidor no trae `isDeadly` ni `overkillAmount`, el golpe final sale del
registro de muertes del medidor (tipo `Deaths`: el mortal o su último golpe) o de lo último de tu daño
recibido; se dice «Lo último que te pegó: …». Si el medidor sí los trae y ninguno fue mortal, no se inventa nada.
- ES: Si el juego no dice cuál fue el golpe final, Alfa te dice lo último que te pegó.
- EN: If the game doesn't say which hit was the killing blow, Alfa tells you the last thing that hit you.

**6. Revivir a quien soltó su espíritu** (arreglo; falla con el código viejo).
`src/Alfa_Curacion/Revivir.lua`: sin botón para quien está como fantasma (`UnitIsGhost` legible); el aviso
dice «Colmillo soltó su espíritu: que vuelva a su cuerpo y lo levantas ahí». Con el dato secreto, el botón sale.
- ES: «Faltan por revivir» ya no te da un botón que no sirve para quien soltó su espíritu: te dice que vuelva a su cuerpo.
- EN: «Still to resurrect» no longer gives you a useless button for someone who released their spirit: it tells them to run back to their body.

**Extra (pedido del coordinador). El selector de color de Curación** (arreglo; falla con el código viejo).
`src/Alfa_Curacion/Color.lua`: el camino de respaldo usaba `ShowUIPanel(ColorPickerFrame)` desde Alfa, lo que
contamina el gestor de paneles del juego (podía bloquear acciones protegidas en otras ventanas, como comprar una
casilla del banco). Ahora `SetupColorPickerAndShow` si existe; si no, `:Show()`.
- ES: Elegir el color de tus marcos de curación ya no puede dejar trabadas otras ventanas del juego.
- EN: Picking your healing frames' color can no longer leave other game windows stuck.

**41. Resumen de mazmorra al final.** `src/Alfa_Mazmorras/Resumen.lua`: la tarjeta agrega tus caídas, cuántas
veces cayó el grupo ante un jefe, al intento en que cayó cada jefe difícil y quién hizo más daño, curación y
cortes (medidor del juego, sesión «todo»; lo secreto no sale). Tiempo y botín ya estaban.
- ES: Al terminar una mazmorra, su tarjeta también cuenta tus caídas, en qué intento cayó cada jefe difícil y quién hizo más daño, curación y cortes.
- EN: When you finish a dungeon, its card also shows your deaths, on which attempt each tough boss fell, and who did the most damage, healing and interrupts.

**42. Lya y los jefes.** `src/Alfa_Mazmorras/AntesDelJefe.lua` (nuevo): al apuntar a un jefe fuera de combate,
Lya dice en corto el consejo de TU papel (solo si hay uno), una vez por jefe y entrada. Ajuste `mazmorras.lyaJefes`.
- ES: Antes de un jefe, Lya te dice en corto lo que te toca a ti según tu papel: tanque, cura o daño.
- EN: Before a boss, Lya briefly tells you your part based on your role: tank, healer or damage.

**43. Poco maná del curandero.** `src/Alfa_Curacion/Mana.lua` (`Mn.AvisarBajo`): al terminar una pelea en grupo,
si un curandero (no tú) quedó bajo el 30 %, «Colmillo tiene poco maná (22 %)». Solo maná legible; una vez
cada 90 s por curandero. Ajuste `curacion.manaAviso` (página Curación).
- ES: Si tu curandero queda con poco maná al terminar una pelea, Alfa te avisa para esperarlo antes de seguir.
- EN: If your healer is low on mana after a fight, Alfa lets you know so you wait before the next pull.

**44. Tu hechizo de apoyo antes de pelear.** `src/Alfa_Curacion/Listos.lua` (`Li.Recordar`): al entrar, al cambiar
el grupo y tras cada pelea, si a alguien le falta TU Entereza / Marca / Intelecto, un aviso con botón seguro
«Dar … a …». Nunca en combate; lo mismo no se repite en 5 min. Ajuste `curacion.recordarApoyo`.
- ES: Si a alguien de tu grupo le falta tu hechizo de apoyo, Alfa te lo recuerda antes de pelear, con un botón para dárselo.
- EN: If someone in your group is missing your support spell, Alfa reminds you before the fight, with a button to cast it.

**45. Tanques: «¡Va por tu curandero!».** `src/Alfa_Combate/Cuidar.lua` (nuevo): si tanqueas, en combate (reloj
de 0,5 s solo mientras peleas) se mira `UnitThreatSituation(curandero)`; si un enemigo lo ataca, un aviso rojo
breve en el centro, sin ratón. Valor secreto: no se avisa. Ajuste `combate.cuidarCura`.
- ES: Si tanqueas, Alfa te avisa en el centro de la pantalla cuando un enemigo suelto se va contra tu curandero.
- EN: If you tank, Alfa warns you in the middle of the screen when a loose enemy goes after your healer.

**46. Contra tu mejor ante el mismo jefe.** `src/Alfa_Combate/Resumen.lua` (`Rs.ContraJefe`, `Rs.MejorJefe`):
la tarjeta de tu pelea dice «Contra tu mejor ante este jefe: +12 %» o «¡Tu mejor!».
- ES: La tarjeta de tu pelea te dice cómo te fue contra tu mejor pelea ante ese mismo jefe.
- EN: Your fight card tells you how you did against your best fight on that same boss.

**47 y 49. Lo que conviene llevar / Listo para entrar.** `src/Alfa_Mazmorras/Consumibles.lua` (`Co.Recomendados`):
pociones de salud, de maná (si curas o usas maná desde nivel 30), vendas (guerrero y pícaro), venenos (pícaro) y
antídotos o remedios si los consejos de sus jefes hablan de veneno o enfermedad, con cuántos llevas.
`Cotejo.lua`: fila «Conviene llevar: …» en «Antes de entrar» y `Ct.Avisar` (`/alfa mazmorras listo`): equipo,
bolsas, comida, componentes (de Alfa_Inicio), lo recomendado y tu grupo, en un aviso. Lo de durabilidad, bolsas y
componentes ya existía (Inicio/Listo.lua); se juntó con lo nuevo.
- ES: «Antes de entrar» te dice qué conviene llevar a cada mazmorra con tu clase (pociones, vendas, antídotos donde envenenan), y /alfa mazmorras listo lo revisa todo de un vistazo.
- EN: «Before you go in» tells you what's worth bringing to each dungeon for your class (potions, bandages, antidotes where they poison), and /alfa mazmorras listo checks it all at a glance.

**48. Calavera y cruz.** `AntesDelJefe.lua`: si tanqueas o diriges, al apuntar a un jefe fuera de combate un
aviso con «Calavera» y «Cruz», botones seguros con macro `/tm 8` y `/tm 7` (marcan a tu objetivo). Alfa nunca
marca solo. Ajuste `mazmorras.marcasJefe`. (La tarjeta en vivo del jefe no tiene ratón a propósito: los botones
van en el aviso de al lado.)
- ES: Si tanqueas o diriges, al apuntar a un jefe tienes dos botones para marcar con calavera y cruz.
- EN: If you tank or lead, targeting a boss gives you two buttons to mark with skull and cross.

**50. Historial por mazmorra.** `Resumen.lua` (`Rs.Guardar/Historial/LineaHistorial`) y `Vista.lua`: cuántas
vueltas, mejor tiempo (Cronometro) y botín conseguido (objetos y los últimos 12); tarjeta «Tu botín aquí» en el
resumen de la mazmorra y `/alfa mazmorras historial`.
- ES: Cada mazmorra guarda tu historial: cuántas veces la hiciste, tu mejor tiempo y el botín que te tocó.
- EN: Each dungeon keeps your history: how many times you did it, your best time and the loot you got.

**1 (parte Combate).** `AlfaCombate.Confirmar()` (`src/Alfa_Combate/Combate.lua`, `M.CONFIRMAR`) devuelve 10
cosas `{ id, area, titulo, texto, comoProbar }` ya traducidas: medidor con sus tipos nuevos, «¿Qué me tumbó?»,
revivir, intentos, «¡Va por tu curandero!», calavera y cruz, poco maná, hechizo de apoyo, resumen de mazmorra,
contra tu mejor ante un jefe. **No edité `src/Alfa_Rutas/Confirmar.lua`**: el coordinador debe sumarlas a su
LISTA (p. ej. en `Cf.Lista`, `for _, c in ipairs(AlfaCombate.Confirmar()) do ... end`; sus textos ya vienen traducidos, no pasarlos por L).

**Vista.lua:559 (1.3.7, `attempt to call a nil value`).** Ya no puede pasar: era `r.Mapa:Set(...)` con `r.Mapa`
pisado por el botón «Ver en el mapa» (arreglado en la 1.3.9, ahora `r.VerMapa`). Quedó un PASO que abre el
resumen de una mazmorra estando dentro (el camino de esa línea) para que no vuelva.

## (b) Lo que no se pudo o quedó a medias

- 45: dentro de mazmorras el juego puede dar `UnitThreatSituation` secreto: ahí no se avisa (no se puede saber).
- 41: «quién hizo qué» usa la sesión «todo» del medidor: si no lo reiniciaste al entrar, incluye lo de antes.
  Solo se nombra a quien va primero en daño, curación y cortes.
- 47: la lista de objetos es por id del juego (pociones, vendas, antídotos, venenos de pícaro); no recomienda
  resistencias ni frascos por mazmorra (no hay datos fiables propios para eso).
- 48: `/tm` marca a tu objetivo; para marcar a varios hay que apuntar a cada uno. En combate el aviso pierde
  sus botones seguros (como todo aviso del Kit).
- `SetupColorPickerAndShow` no está en `referencia/` (solo su llamada desde UIDropDownMenu): si en Forever ese
  método llama `ShowUIPanel` por dentro, la contaminación seguiría; confirmar en el juego (ver (d)).
- Ajusté la escena vieja `tools/banco/prueba_139_modulos.lua` (paso 86): ahora deja `Co.Recomendados` vacío
  mientras prueba la lista de cotejo (la fila nueva «Conviene llevar» cambiaba su cuenta de 4).
- Para correr mis escenas tuve que poner en MI `dist-combate` la versión de HEAD de archivos de otros agentes que
  no compilaban a medio editar (`Alfa_Lya/Lya.lua:734`, `Alfa_Inicio/Inicio.lua:1616`, `Alfa_Bienvenida/Perfiles.lua`):
  un `"\n"` escrito como salto de línea real dentro de una cadena (el mismo problema me pasó al editar con un
  script de Python por heredoc: las `\` se pierden). No toqué sus `src/`. También vi `Alfa_Pesca` con
  `N.Pesado` sin definir (otro agente a medias).

## (c) Para CLAUDE.md

- **1.4.3 (combate):** `Caida.lua`: `Ca.Texto` cabe en 6 renglones (`Ca.Corto` por letras, `Ca.Renglones` mide renglón por renglón); sin `isDeadly`/`overkillAmount` el golpe final es `Ca.UltimoGolpe` (tipo `Deaths` o lo último recibido, `final.aprox` → «Lo último que te pegó»). `Cuidar.lua` («¡Va por tu curandero!», `UnitThreatSituation(curandero) >= 2`, `N.Cada("combate.cuidar")` solo en combate, `combate.cuidarCura`). `Rs.ContraJefe` (ENCOUNTER_START, `N.DatosPersonaje("combate").jefes[encId]`). `AlfaCombate.Confirmar()` → `{ id, area, titulo, texto, comoProbar }` para `/alfa confirmar`.
- **1.4.3 (curación):** Revivir sin botón para fantasmas (`UnitIsGhost` legible). `Mn.AvisarBajo` (`curacion.manaAviso`, bajo 30 %, fuera de combate). `Li.Recordar` (`curacion.recordarApoyo`, botón seguro `/cast [@u] <hechizo>`). Nunca `ShowUIPanel` desde Alfa (contamina el gestor de paneles): `ColorPickerFrame:SetupColorPickerAndShow` o `:Show()`.
- **1.4.3 (mazmorras):** `AntesDelJefe.lua` (Lya dice el consejo de tu papel, `mazmorras.lyaJefes`; «Calavera»/«Cruz» con `/tm 8`/`/tm 7`, `mazmorras.marcasJefe`). Resumen de vuelta: `v.muertes/wipes/jefes`, `Rs.QuienHizo`, `Rs.Lineas`; historial `N.DatosPersonaje("mazmorras").vueltas[key]` (`Rs.Historial`, `/alfa mazmorras historial`). `Co.Recomendados(key)` (fila «consumibles» de `Ct.Lista`, `Ct.Avisar` = `/alfa mazmorras listo`). Prueba `prueba_143_combate.lua`.
- **Editar con scripts:** un `python - <<'EOF'` por la herramienta Bash pierde las `\` (`"\n"` se vuelve salto real, `\194` un byte 001): escribir el script con Write a un archivo y correrlo.

## (d) Para probar en el juego (Toxic)

1. Cae ante un enemigo con nombre largo: «Lo que te tumbó» completo, sin cortarse; si dice «Lo último que te pegó», el medidor no trae `isDeadly` en Forever.
2. Con sacerdote/paladín/chamán/druida: un compañero suelta su espíritu → sin botón para él; otro junto a su cuerpo → «Revivir a …» funciona.
3. Tanqueando, deja que un enemigo vaya al curandero: «¡Va por …!» en el centro (afuera y dentro de una mazmorra; dentro puede no salir).
4. Termina una pelea con el curandero bajo 30 % de maná: «… tiene poco maná», una vez.
5. Con Entereza/Marca/Intelecto, únete a un grupo sin ella: aviso «Antes de pelear» y el botón la lanza.
6. Prende el resumen de pelea, vence dos veces al mismo jefe: «Contra tu mejor ante este jefe».
7. En una mazmorra, apunta a un jefe fuera de combate como tanque: Lya dice lo del tanque; «Calavera» y «Cruz» marcan sin «acción bloqueada».
8. Termina una mazmorra: la tarjeta con caídas, intentos, quién hizo qué; luego `/alfa mazmorras historial` y la tarjeta «Tu botín aquí».
9. `/alfa mazmorras listo` antes de entrar: lo que falta (incluye «Conviene llevar»).
10. Curación > color de marcos > elegir color: el selector abre; luego compra una casilla del banco sin error de acción bloqueada.

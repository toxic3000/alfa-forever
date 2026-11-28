# 1.4.3: área uxa (experiencia de usuario en Núcleo/Kit, Bienvenida, Hoy, Lya, Comodidades, Vista y motor/Alfa/UI)

Prueba: `tools/banco/prueba_143_uxa.lua` (26 pasos, 0 errores). Comprobé que la escena falla con el código viejo: con A1, A7 y A13 quitados en `dist-uxa`, salen 5 errores (A1, A2, A7 dos veces y A13).
Textos: `textos/<loc>/Alfa_1.4.3-uxa.json`, 21 claves por idioma en los 7 idiomas, con los huecos revisados por script. «Ver todo», «Ver todas», «Quitar filtros», «Escuchar» y «Borrar la búsqueda» ya tenían traducción. El inglés nuevo está en el `M.EN` de Lya, Inicio, Bienvenida, Comodidades y Vista, y en `motor/Alfa/Interfaz/Textos.lua`.

Cómo las elegí: recorrí las vistas del banco (`vistas.lua` con las páginas inicio, bienvenida, lya, comodidades y vista) y tres auditorías del código, una por área. De unas 40 ideas, descarté las que ya existían: el Esc del buscador, Enter en los diálogos, «¿Quisiste decir?» en `/alfa`, el asistente con barra de avance y «Atrás», las flechas del buscador de guías y que las ventanas recuerden su lugar. También descarté las que traían riesgo, como el teclado en los menús del Kit, que habría capturado teclas.

## (a) Las 25 mejoras

| N.º | Qué | Archivos | CHANGELOG es / en |
|---|---|---|---|
| UX-A1 | La ventana de Alfa recuerda en qué pestaña te quedaste en cada página. Al volver a Ajustes > Comodidades abre en «Viajes» si ahí estabas. Una pestaña pedida a propósito (búsqueda, alias o clic) sigue mandando. Expone `O.PestanaRecordada(key)` y `O.PestanaActual()`. | `motor/Alfa/UI/Options.lua` | Cada página de Alfa vuelve a abrir en la pestaña donde te quedaste. / Every Alfa page reopens on the tab where you left off. |
| UX-A2 | La última página y la pestaña de cada página se guardan por personaje en `CharState().ui.optionsPage` y `.optionsTabs`. Tras /reload, Alfa abre donde lo dejaste (antes eso solo duraba la sesión). | `Options.lua` | Tras recargar, Alfa abre justo donde lo dejaste. / After a reload, Alfa opens right where you left it. |
| UX-A3 | Enter en el buscador de «Pregúntale a Lya» contesta la primera pregunta (o abre la primera página). En «Comandos de Alfa», Enter deja escrito el primer comando en tu chat. | `Alfa_Lya/Guia.lua` (`Gi.Buscador`), `Alfa_Nucleo/Comandos.lua` (`Co.Buscador`) | Enter en los buscadores de Lya y de Comandos va directo al primer resultado. / Enter in Lya's and Commands' search boxes goes straight to the first result. |
| UX-A4 | Si en un desplegable del Kit lo elegido no cabe (pasa en alemán o ruso), al pasar el ratón se lee completo. Solo cuando lo puso el Kit (`alfaInfoCorte`): la ayuda de quien llama manda. | `Kit/Basicos.lua` (`K.Desplegable:SetValor`) | Lo elegido en un menú desplegable se lee completo al pasar el ratón, aunque no quepa. / A dropdown's choice can be read in full on hover, even when it doesn't fit. |
| UX-A5 | Una tarjeta compacta del Kit con el título cortado lo muestra completo al pasar el ratón, salvo que traiga su propia `ayuda`. | `Kit/Bloques.lua` (`K.Tarjeta:Acomodar`) | Los títulos largos de las tarjetas se leen completos al pasar el ratón. / Long card titles can be read in full on hover. |
| UX-A6 | El globo de cada paso en la lista de pasos dice que el clic derecho empieza desde ahí o restablece la guía. Antes solo lo sabía quien lo descubría por accidente. | `motor/Alfa/UI/StepList.lua` | La lista de pasos te dice que con clic derecho empiezas desde ese paso. / The step list tells you right-click starts from that step. |
| UX-A7 | Arreglo: `/alfa lya <palabra desconocida>` ya no esconde ni saca a Lya. Antes «/alfa lya histroias» la mandaba a descansar. Ahora dice «No conozco… Prueba: …» con la lista (`Ce.ListaComandos()`, que incluye los comandos de los módulos). «mostrar» y «ocultar» hacen solo eso; sin palabra, alterna como siempre. | `Alfa_Lya/Cerebro.lua` | Una palabra mal escrita en /alfa lya ya no esconde a Lya: te dice cuáles entiende. / A typo in /alfa lya no longer hides Lya: she tells you which words she knows. |
| UX-A8 | `/alfa ayuda reparar` y `/alfa lya ayuda reparar` abren la ayuda de Lya ya buscando «reparar». | `Alfa_Lya/Guia.lua`, `Cerebro.lua` | /alfa ayuda y lo que quieres saber: Lya lo busca de una vez. / /alfa ayuda plus what you want to know: Lya looks it up right away. |
| UX-A9 | En Historias, cuando la búsqueda o la zona no encuentran nada, ya no dice «Aún no hay historias». Dice «Ninguna historia coincide» y ofrece «Quitar filtros» (`V.QuitarFiltros()`). | `Alfa_Lya/VentanaHistorias.lua` | En Historias, una búsqueda sin resultados te ofrece quitar los filtros. / In Stories, a search with no results offers to clear the filters. |
| UX-A10 | La ayuda de Lya abierta desde el «?» de una página trae «Ver todas» para ver las demás preguntas sin escribir nada. «Lo último que te dije» trae «Ver todo» cuando hay más de 3. | `Alfa_Lya/Guia.lua` | La ayuda de Lya abierta desde una página tiene «Ver todas» y «Ver todo». / Lya's help opened from a page has "See all" for every question and everything she said. |
| UX-A11 | Tu ficha abre en la vista que dejaste («Tu personaje» o «Tus personajes»), también tras /reload (`N.Datos("inicio").fichaVista`). `/alfa ficha` sin nada ya no te regresa a «Tu personaje». | `Alfa_Inicio/Ficha.lua` (`Fi.RecordarVista`/`VistaRecordada`) | Tu ficha recuerda si mirabas tu personaje o todos. / Your character sheet remembers whether you were looking at one character or all of them. |
| UX-A12 | En combate, «Tomar foto» dice que la foto se toma al salir de combate. Antes no pasaba nada. | `Ficha.lua` | «Tomar foto» en combate te dice por qué espera. / "Take photo" in combat tells you why it waits. |
| UX-A13 | El tiempo jugado de la ficha se pone al día solo cuando llega (`INICIO_JUGADO`) y usa el formato de Hoy («3 d 4 h»). Su «—» explica cómo llenarlo (/played). | `Ficha.lua` | El tiempo jugado de tu ficha se pone al día solo y, si falta, te dice cómo verlo. / Your sheet's time played updates by itself and, if missing, tells you how to see it. |
| UX-A14 | El aviso «Te queda poca XP descansada» trae «Llévame a la posada», que pone la flecha a la posada más cercana. | `Alfa_Inicio/Recordatorios.lua` | El aviso de poca XP descansada te lleva a la posada con un clic. / The low rested XP notice takes you to the inn in one click. |
| UX-A15 | «Tus personajes», con uno solo, explica que cada personaje aparece al entrar una vez con él. | `Ficha.lua` (`ui.pistaTodos`) | «Tus personajes» te explica cómo se llena la lista. / "Your characters" explains how the list fills up. |
| UX-A16 | Si «Para subir de nivel» sale con «—» en Hoy, su globo dice que el tiempo sale al ganar un poco de XP, igual que «XP por hora». | `Alfa_Inicio/Inicio.lua` | En Hoy, «Para subir de nivel» te dice cuándo sale su tiempo. / On Today, "To level up" tells you when its time will show. |
| UX-A17 | «Tu temporada» tiene «Ver mis logros» y «Tus logros de Alfa» tiene «Ver mi temporada», a la izquierda del pie. | `Alfa_Lya/VentanaTemporada.lua`, `Logros.lua` | De tu temporada a tus logros con un clic, y de vuelta. / From your season to your achievements in one click, and back. |
| UX-A18 | Antes de usar un perfil guardado, lo de ahora queda como «Antes de usar un perfil», igual que al importar o restaurar, y el aviso lo dice. Antes se perdía sin copia. | `Alfa_Bienvenida/Perfiles.lua` (`Pf.ANTES`), `Pagina.lua` | Usar un perfil guarda antes lo que tenías, para volver si no te gusta. / Using a profile first saves what you had, so you can go back. |
| UX-A19 | «Sonido al llegarte uno» (susurros) tiene «Escuchar» para oírlo antes de prenderlo (`Ch.ProbarSonido()`). | `Alfa_Comodidades/Charla.lua`, `Pagina.lua` | Escucha el sonido de los susurros antes de prenderlo. / Listen to the whisper sound before turning it on. |
| UX-A20 | «Ver el recorrido» desde Estilo y sonido abre Hoy antes de empezar. Antes el primer paso («Esta es Hoy») señalaba la página equivocada. «Saltar» dice cómo verlo otra vez (/alfa recorrido). La primera vez que se abre Alfa no cambia la página pedida (`Rc.Empezar(true)`). | `Alfa_Bienvenida/Recorrido.lua` (`Rc.PaginaActual`) | El recorrido siempre empieza en Hoy, y al saltarlo te dice cómo verlo otra vez. / The tour always starts on Today, and skipping it tells you how to see it again. |
| UX-A21 | La sección Respaldos, sin ningún respaldo, explica que el primero se hace solo esta semana o con «Respaldar ahora». Antes no se veía nada. | `Alfa_Bienvenida/Pagina.lua` | Respaldos te dice cuándo llega tu primer respaldo. / Backups tells you when your first backup arrives. |
| UX-A22 | Si «Respaldar ahora» no puede, lo dice con un aviso. Antes el botón parecía no hacer nada. | `Alfa_Bienvenida/Respaldos.lua` | Si un respaldo no se puede hacer, Alfa te lo dice. / If a backup can't be made, Alfa tells you. |
| UX-A23 | «Guardar mi configuración» sobre un perfil que ya existía dice «Perfil al día: actualicé «X»…» y no «Perfil guardado» como si fuera nuevo. | `Pagina.lua` | Al guardar tu configuración otra vez, Alfa dice que la puso al día. / Saving your setup again says it was updated. |
| UX-A24 | `/alfa pantallas <distribución>` sin Dos pantallas puesto dice «Primero acomoda tus pantallas». Antes no pasaba nada. | `Alfa_Bienvenida/Escritorio.lua` | /alfa pantallas con una distribución te dice qué hacer si aún no acomodas tus pantallas. / /alfa pantallas with a layout tells you what to do if your screens aren't set up yet. |
| UX-A25 | Paisaje y gráficos: «Nada coincide» trae «Borrar la búsqueda». | `Alfa_Vista/Ventana.lua` | En Paisaje y gráficos, una búsqueda sin resultados se borra con un botón. / In Scenery and graphics, a search with no results clears with one button. |

## (b) Lo que no se hizo y por qué

- **Teclado en los menús desplegables del Kit (flechas, Enter, letra para saltar)** y **flechas en `K.Buscador`/el buscador de Ajustes**: obligan a capturar teclas en un marco (`EnableKeyboard`/`SetPropagateKeyboardInput`). Es un riesgo para el combate y para la regla de 1.4.1 del ratón y el teclado. Mejor como cambio propio del Kit, con su prueba en el juego.
- **Confirmar «¡Copiado!» al hacer Ctrl+C** en los cuadros de copiar (Reporte, Temporada): no está confirmado que un EditBox de Forever reciba `OnKeyDown` con Ctrl+C. Primero hay que probarlo en el juego.
- **El buscador del motor (`W.SearchBox`)**, que hoy no borra con Esc ni dice nada en la X: vive en `motor/Alfa/Theme/Widgets.lua`, fuera de mi área (es del agente de optimización).
- Otras ideas para después: «[Invitar]» de Conexiones que avise si ya está en tu grupo o si no eres líder; un aviso cuando un desconocido pide «inv»; clic derecho en la barra de información para abrir sus ajustes; un mensaje al salir del modo Zen y al cerrar Acomodar por un combate; y avisar cuando `/alfa perfil` recibe un código desconocido.

## (c) Para CLAUDE.md

- **1.4.3 (uxa):**
  - Ventana de Alfa: `O.PestanaRecordada(key)` y `O.PestanaActual()`. La página y la pestaña se recuerdan por personaje en `CharState().ui.optionsPage`/`optionsTabs`; `O.Select(key)` sin pestaña abre la recordada.
  - Kit: `K.Desplegable` y `K.Tarjeta` compacta ponen solos el texto completo en `ConInfo` cuando se corta, sin pisar una ayuda propia (`alfaInfoCorte`).
  - Lya:
    - `/alfa lya <desconocida>` no alterna. Las palabras están en `Ce.PALABRAS`/`PALABRAS_MOSTRAR`/`PALABRAS_OCULTAR` y `Ce.ListaComandos()`.
    - `/alfa ayuda <texto>` llama a `AlfaLya.Buscar`.
    - `Gi.Buscador()`, `Co.Buscador()` y `V.QuitarFiltros()` (Historias).
  - Ficha: `Fi.RecordarVista`/`VistaRecordada` (`inicio.fichaVista`) y la ficha escucha `INICIO_JUGADO`.
  - Perfiles: `Pf.ANTES` («Antes de usar un perfil»).
  - Recorrido: `Rc.Empezar(yaEnHoy)` y `Rc.PaginaActual()`.
  - Comodidades: `Ch.ProbarSonido()`.
  - Prueba: `prueba_143_uxa.lua`.

## (d) Para probar en el juego

1. Ajustes > Comodidades > pestaña «Viajes», ir a Hoy y volver a Ajustes: abre en «Viajes». Después de /reload, Alfa abre en esa misma página y pestaña.
2. `/alfa lya histroias`: Lya no se va y dice qué palabras entiende. `/alfa ayuda reparar` abre su ayuda ya buscando.
3. «?» de una página > «Ver todas». En «Pregúntale a Lya», escribir «bolsas» y Enter.
4. `/alfa ficha`, pasar a «Tus personajes», cerrar y `/alfa ficha`: sigue en «Tus personajes». Escribir /played con la ficha abierta: el tiempo aparece solo.
5. Estilo y sonido > «Ver el recorrido»: empieza en Hoy.
6. Comodidades > Social (Tu chat) > «Escuchar» junto a «Sonido al llegarte uno».
7. Un desplegable en alemán o ruso con el texto cortado: al pasar el ratón se lee completo.
8. Usar un perfil y luego «Usar un perfil» > «Antes de usar un perfil»: todo vuelve como estaba.

## Resultado de la escena

```
-- prueba_143_uxa.lua (dist-uxa)
errores al entrar:	0
PRUEBA: 1.4.3 uxa, 26 pasos, 0 errores
errors: 0
```

Escenas viejas que siguen bien (51, todas con 0 errores):
- Núcleo y Lya: `prueba_143_nucleo`, `prueba_143_lya`, `prueba_131_nucleo` (tras ajustar A20), `prueba_129_nucleo`, `prueba_127_lya`, `prueba_128_lya`, `prueba_129_lya`, `prueba_130_lya`, `prueba_kit`, `prueba_nucleo`.
- Hoy y ficha: `prueba_142_ficha`, `prueba_142_portada`, `prueba_137_hoy`, `prueba_133_hoy`, `prueba_132_hoy`, `prueba_129_inicio`, `prueba_140_dia`, `prueba_140_diario`.
- Interfaz, ventana y ajustes: `prueba_140_interfaz`, `prueba_139_interfaz`, `prueba_130_interfaz`, `prueba_128_interfaz`, `prueba_132_ajustes`, `prueba_132_menu`, `prueba_136_ventana`, `prueba_140_ventana`, `prueba_140_control`, `prueba_140_pulido`, `prueba_140_bugs`.
- Comodidades, social y pantallas: `prueba_137_comodidades`, `prueba_142_social`, `prueba_140_pantallas`, `prueba_138_pantallas`.
- Avisos, entrada y ratón: `prueba_133_entrada`, `prueba_137_momentos`, `prueba_138_avisos`, `prueba_139_avisos`, `prueba_140_acomodar`, `prueba_141_mover`, `prueba_141_raton`.
- Personaje: `prueba_132_personaje`, `prueba_133_personaje`, `prueba_137c_personaje`.
- Revisiones y cierres: `prueba_140_revision`, `prueba_139_revision`, `prueba_138_revision`, `prueba_137_revision`, `prueba_137_cierre`, `prueba_138_cierre`, `prueba_131_varios`.
- Rutas: `prueba_143_rutas`, `prueba_142_rutas`.

Revisiones generales:
- `prueba_letras` y `prueba_botones` con `BANCO_PAGINAS=inicio,bienvenida,lya,comodidades,vista`: 0 descentrados; 263 botones probados, 0 con error y 17 «sin efecto», todos de antes (abren ventanas o mapas).
- `humo.py` sin errores y `sintaxis.py` bien.
- `revisar.py` y `globales.py` solo marcan errores de otras áreas: `Alfa_Mazmorras/MapaDentro.lua` («ic-listo» no existe) y `Alfa_Pesca/Diario.lua` (el global `ID`).

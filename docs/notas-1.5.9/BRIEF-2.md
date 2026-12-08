# 1.5.9, segunda vuelta: rutas, seguimiento, navegación y planes (07/12/2026, noche)

Toxic **instaló y jugó la 1.5.9** (dos sesiones, 45 min; el juego no guardó ni un error). Dijo, con sus palabras:
> «parece que ya, pero dos cosas: la primera, **mejora aún más la navegación y las rutas**; por otro lado **no quites lo de
> los planes, es importante ese apartado, solo mejóralo con datos más precisos** y **mejora de verdad mucho las rutas y
> seguimiento, lo noto bastante raro**; ayúdame a que sea de lo mejor. Aún no subas, solo haz esos cambios e instala.»

## Lo que vi en sus datos y en el banco (coordinador)
Está en Costasur, humano guerrero nivel 35, a pie (sin montura), 16 vuelos, guía `a/humano/4` (Vega de Tuercespina 30-40).
`tools/banco/analisis159b_toxic.lua` juega esa guía desde donde está (`TX_METAS`, `TX_GUIA`, `TX_NIVEL`, `TX_ALDIA=1`). Sale:
1. **La guía lo manda a volar sin motivo:** Costasur → Forjaz → Costasur, y en Forjaz ya no hay nada (esa misión ya la
   hizo). Un paso de «vuela» sigue vivo aunque su razón ya esté hecha. Dice «Vuela al punto marcado». En sus datos guardados
   están marcados esos vuelos: **los hizo**.
2. **La guía brinca de zona sin parar:** Arathi → Bosque del Ocaso → Bahía del Botín → Ventormenta (1 misión) →
   Tuercespina → Ventormenta (1 misión) → Pantano → Humedales → Arathi → Costasur… `docs/notas-1.5.9/estancias.py src a/humano/4`
   cuenta **78 estancias en zona en 10 niveles, 55 de ellas de 3 pasos o menos** (humano 1-60: 358 estancias, 210 chicas).
   Un jugador de verdad hace de 8 a 15 en esos 10 niveles.
3. **A nivel 35 le pide las misiones de nivel 30** del principio de la guía, en vez de seguir por donde está y con lo que le toca.
4. **Nombres de zona equivocados:** hay secciones «Forjaz» para puntos de Trabalomas/Alterac (p. ej. `0,-118,-337`).
5. **Planes** ya no está en el menú (en la 1.5.8 era su propia entrada; hoy es la pastilla «Lo que sigo» dentro de Misiones, y
   «Mis planes» con sus plantillas quedó plegado dentro de «Más para tus misiones»): por eso dice que se quitó.

## Reglas
Las de `CONTRATO.md` (menos es más; cada arreglo con prueba que falla antes; solo tus archivos; sin commits, sin instalar, sin
tocar la carpeta del juego, sin `dist/`; tu build es `ALFA_DIST=dist159b-<equipo>`; no corras `tools/prueba.py` completo; textos
en español + inglés + 7 idiomas en `textos/<loc>/Alfa_1.5.9b-<equipo>.json`, sin correr `textos.py generar`; CRLF como estaba;
nada de Polestar, de otros addons ni de webs). Además:
- **La franja del lobo de Inicio no se toca.** Tema y colores, igual.
- Lo que el jugador ve debe quedar **más simple**, no más lleno. Nada de ajustes nuevos salvo que sea indispensable.
- Sin datos personales de otros jugadores en ningún archivo. No leas ni copies la carpeta WTF del juego.
- Las escenas que miden ms fallan con la PC ocupada (`149_viaje`, `150_carga_entrada`, `158_buscador`, `156_datos`,
  `150_motor_guias`): córrelas solas antes de creerles.
- Si algo sale peor de lo que había, se deshace. Mídelo contra hoy (rama local `respaldo/1.5.9-instalada`) y dilo con números.
- Al terminar: `docs/notas-1.5.9/hecho2-<equipo>.md` (corto) y un reporte final de menos de 30 renglones: qué cambió para el
  jugador, números antes/después, qué probaste, qué **no** pudiste comprobar.

## Equipos (dueños de archivos)
| Equipo | Archivos |
|---|---|
| **rutas** | `tools/guias.py`, `tools/guias_caminos.*`, `tools/guias_resumen.json`, `src/Alfa_Guias*` (generados), `docs/notas-1.5.9/estancias.py`, pruebas de guías (`prueba_15*_guias`, `prueba_150_jugador`, `prueba_159b_rutas`) |
| **seguimiento** | `src/Alfa_Rutas/{Motor,MotorPasos,MotorFlecha,AlDia,Rastreador,Siguiente,Guias,Hora,Nivel}.lua`, `src/Alfa_Inicio/Portada.lua` solo si el texto de «Sigue tu guía» lo pide, `prueba_159b_seguimiento` |
| **navegacion** | `motor/Alfa/Viaje/*`, `motor/Alfa/Nav/*`, `src/Alfa_Mundo/{Trayecto,LineaJuego,Siguientes}.lua`, `src/Alfa_Viajes/*` + `tools/viajes.py`, `src/Alfa_Rutas/Viaje.lua`, `prueba_159b_navegacion` |
| **planes** | `src/Alfa_Rutas/{Planes,VistaPlanes,PaginaPlanes,EnCurso,Conseguir,VistaConseguir,Pagina}.lua`, `motor/Alfa/UI/Options.lua` (solo el menú), textos de esas páginas, `prueba_159b_planes` |

`src/Alfa_Rutas/Textos.lua` lo tocan seguimiento y planes: agrega tus líneas en un bloque propio al final de la tabla y nada más.

### Contrato entre rutas y seguimiento
- El formato (`docs/notas-1.5.0/formato-guias.md`) y los ids (`a/humano/4`) **no cambian**: quien va a media guía sigue.
- Una **estancia** = los pasos seguidos bajo una misma `Z<mapa>` (una o varias líneas `Z` con el mismo mapa). rutas las hace
  largas y completas (acabas la zona antes de irte); seguimiento las usa para elegir por dónde va cada jugador.
- Un paso que es **solo viaje** (`V`, `B`, `P0`, o un `I` que no enseña vuelo) nunca es la meta: es el camino a la siguiente meta de
  verdad. seguimiento lo hace no vivo (N.Viaje ya planea el vuelo, el barco y la piedra); rutas puede seguir escribiéndolo.

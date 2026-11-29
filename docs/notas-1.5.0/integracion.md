# 1.5.0, oleada 1: lista de integración (coordinador)

## Del paquete 4 (comodidades.md)
- Puente.lua: `ns.LogFullHold` → `AlfaComodidades.BitacoraLlena`.
- Puente.lua: botón de raros con `FuenteRaros("motor", ns.Rares.Nearby)` (hasta que haya raros propios).
- Opcional: envolver `Gear.TooltipLines` / `Gear.Bags.IsOn` y poner `AlfaBase.ComodidadesApagadas.equipo`.
- Lectores de datos del motor ya congelados: Lya/Muerte → `AlfaComodidades.ConsejoMuerte()`; Rutas/Vuelo → `AlfaComodidades.Vuelo()`; Rutas/ObjetoMision → `AlfaComodidades.Botones()`; GuideFrame (ponerla/descanso) → `Ponerla/NoEsta/Cerrar/Descanso`; Rares/Toast → publicar `M.Botones.Macro`.
- Sin reemplazo aún (quedan en el motor hasta la oleada 3): questLoot, bagGlow, bagSpace, stepInteract, guideNameTarget, levelUpSpells/oldRanks, ridingReminder, breathWarning, instanceTrack, tooltip/mapa/placas de la base de misiones; `Comodidades/Vuelo.lua` cuelga del marco del motor.
- Pedido al paquete 1: `paso.dialogo`, nombres de enemigos en objetivos, `AlfaGuia.Mantener`.
- R58 ahora aplica siempre (antes con `behavior.warnClosing`): anotar en el CHANGELOG.

## Del paquete 6 (social.md)
- `fabrica.py --aceptar` (lya.frecuencia muchos→importantes, `inicio.cercaRapidos`) y luego `textos.py generar`.
- Paquete 1: quitar `Rastreador.lua:70` (N.VistaPaso con la vista vieja), exportar `AlfaCerca.Lugar`, ofrecer `AlfaRuta.VerPasos`.
- Paquete 3 (mazmorras): `AlfaMazmorras.Lista()` → `{key, nombre, zona, min, max, tipo, jefes}`.
- Migración 7: si el historial de raros se mueve, cambiar solo `U.HistorialRaros`.
- O72 (Escritorio/Asistente a paquete a pedido) pasa a la 1.5.1: desmarcar en MEJORAS o hacerlo en la oleada 3.
- Pruebas 116–125 se pasan del tiempo con el banco de hoy (también con HEAD): revisar en el cierre.
- Cambio a contar en el CHANGELOG: «habilidades por aprender» sale tras ver al instructor una vez; Lya de fábrica «Lo importante».

## Del paquete 2 (ventana.md)
- `local L = ns.L` en Options.lua: ~370 textos del motor → claves propias en español con traducción propia antes de sacar Polestar del build (oleada 3).
- Bloques de compatibilidad en Options.lua y 10 archivos del motor: lista de llamadores en ventana.md; se van en la oleada 3.
- Welcome/WhatsNew/Lookup/Dungeons: enrutadores; salen del orden de carga en la oleada 3.
- Paquete 3: `AlfaMazmorras.Entregar(clave)`.
- Bienvenida: desplegable de letra en 3 escalones (`K.PonerNivelLetra`) y la fila `nucleo.escalaJunta`.
- Lya: seguir `K.NivelLetra()`. Hoy/Lya: abrir `N.VerAvisos("deentrada")` / `N.VerAvisos("sinver")`.
- Paquete 1 (GuideFrame/Picker): `N.Ventana.Abrir` en vez de `UI.ShowOptions`.
- prueba_letras: 9 textos con poco contraste (TarjetaBando sobre metal, Manada «TU BANDO», naranja Fogata, morado Mazmorras, nivel de Enciclopedia en alto contraste): arreglar en el agente de arreglos.
- fabrica.py: rutas nuevas `nucleo.letra`, `nucleo.escalaJunta`.
- En el juego: la ficha puede mostrar rama (`N.Equipo.Rama`); nota de traducciones con IA ahora también en de/fr.

## Del paquete 3 (datos.md)
- falla_antes: HEAD con el banco de hoy se cuelga a los 300 s (también prueba_146_podio, que pasa en HEAD). Arreglar el colgado y volver a correr falla_antes con prueba_150_datos_api/mazmorras/builds.
- `tools/empaquetar.py`: `DATOS_ARCHIVOS` sin `Mazmorras.lua`; el empaquetador y el instalador no conocen `Alfa_Datos_Objetos` ni `Alfa_Mazmorras_Consejos`.
- `fabrica.py --aceptar`: `enciclopedia.fichaBlanco`.
- Revisar `Alfa_Builds/LICENSE-Polestar.txt` (Builds ya no usa el motor) junto con legal.py (9 avisos de otros paquetes).
- Builds: guías curadas y abrir guía en pestaña necesitan AlfaGuia (paq. 1); `SPELL_CARDS`/`CLASS_CARD` siguen del motor de guías.
- O73 parcial (sin dividir Enciclopedia en stub + a pedido): queda para 1.5.1 o oleada 3.
- Datos: costos de instructor (`npc_trainer.spellcost`) para montar.
- En el juego: nombres de PNJ nunca vistos por `C_TooltipInfo.GetHyperlink` y que la cola de 8/s no cause desconexión.

## Del paquete 1 (guias.md)
- **Bloqueante para publicar:** sin `tools/guias.py` el rastreador no tiene guías de subir de nivel (solo Mis rutas, Cerrar mis misiones y oficios). La oleada 2 es obligatoria.
- 10 llamadas de Rutas leen las guías de oficios de Polestar como datos: pasarlas a `alfa-oficios`/formato propio en la oleada 2.
- GuideFrame/Picker: `N.Ventana.Abrir`; ~370 textos `ns.L` en Options.lua → claves propias (oleada 3).
- Flecha: mientras Polestar siga cargado, el punto de AlfaGuia tapa el del motor (se va en la oleada 3).
- `tools/prueba_requisitos.py` obsoleto: quitar de prueba.py.
- Banco: `bit.band` falso (siempre 0): arreglarlo en el banco.
- `textos.py generar` (59 textos nuevos de guías); fabrica: `rutas.guiaFlecha`.
- Margen de CPU de prueba_150_motor_guias (0,55 ms) justo: revisar con la máquina libre.
- Borrar `dist15-*` al cerrar.

## Del paquete 5 (mundo.md)
- Arrow.lua: ~500 líneas del núcleo del HUD siguen iguales a las de Polestar (hoja 3D, amortiguación, estilos, setMode, arrastre): reescribir de cero en la oleada 3 o mantener el crédito.
- Marcar en MEJORAS: R52–R56, C51, C54, C56, O60, O61, O63, C13, C14.
- `tools/mapa.py`; créditos (OpenMap solo Manada; pfQuest solo datos del motor); `tools/build.py` 163–183 sobran.
- `Rutas/Barcos.lua` → `N.Viaje.Horarios()`; `Comodidades/Botones.lua` → `ALFA_VIAJE_RUTA`.
- AlfaGuia: `{paso, meta}` a `V.Destino`, `OtroPunto(t, i)`, `Vista` con `goals` para la placa.
- Mundo pide `V.RedAPie(fn)`. Territorios: falta `tools/mapas.json` (sale de `/alfa mapas` en el juego).
- Comentarios de `Rutas/Oficios*.lua` nombran GatherLite; `Bienvenida/Pasos.lua` ofrece el terreno (ya no hace nada): quitar.
- Ascensores: solo si el juego da z; revisar en el juego.

## Cierre de la oleada 3 (lista para el agente de arreglos final)
- 140_revision2: `AlfaGuia.EmpiezaConVerbo` (C).
- Recolección y «Guíame» de la Enciclopedia / rutas de minería.
- 140_misiones: la elección de recompensa se corta a los 300 s.
- 150_motor_guias: 0,595 ms bajo carga (tope 0,55): medir con la máquina libre; no subir el tope sin medir.
- `Alfa_Mundo/PinesViaje.lua`: temporizador suelto.
- 140_dia: los marcos crecen ~147 por día (fuga real a buscar con BANCO_DIA_FUGAS=1).
- Alfa_Nucleo memoria 3602 KB contra 3600: revisar qué creció (¿textos en el núcleo en vez de los paquetes Alfa_Textos_*?).
- Borrar herramientas viejas de Polestar (paso 2 de D) y `sin_polestar.py --aceptar`; borrar dist15*/ y dist-sin-polestar/.
- En el juego: filas nuevas de Ajustes (raros, grupo), comandos /alfa de guía, «Buscar en todo Alfa», la piel Clásico, «Seleccionar» del raro.

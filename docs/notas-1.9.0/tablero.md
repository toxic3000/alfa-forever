# Tablero de pruebas de la 1.9.0

Se regenera solo con `python -I tools/cobertura.py` (y con cada `tools/prueba.py`). Una escena cuenta a un módulo cuando su archivo lo nombra: sirve para saber dónde hay poco, no para jurar que algo está probado.

## Escenas por módulo

| Módulo | Escenas | Ejemplo |
|---|---:|---|
| motor/Core | 0 (poco) | - |
| motor/Interfaz | 0 (poco) | - |
| motor/Media | 0 (poco) | - |
| motor/Quests | 0 (poco) | - |
| motor/Rares | 2 (poco) | prueba_150_ventana_d.lua |
| Alfa_Idioma | 6 | prueba_179_optimizacion_memoria.lua |
| Alfa_Vista | 8 | prueba_182_entrar_juntos.lua |
| Alfa_Senderos | 9 | prueba_172_pisos.lua |
| motor/Maps | 11 | prueba_150_ventana_d.lua |
| Alfa_Guias | 14 | prueba_182_carga_medida.lua |
| Alfa_Viajes | 16 | prueba_179_mapa_tiempo.lua |
| Alfa_Curacion | 35 | prueba_nucleo.lua |
| Alfa_Pesca | 37 | prueba_187_en_su_ventana.lua |
| Alfa_Combate | 38 | prueba_letras.lua |
| Alfa_Recoleccion | 38 | prueba_combate.lua |
| Alfa_Builds | 40 | prueba_nucleo.lua |
| motor/Nav | 54 | prueba_155_viajes.lua |
| Alfa_Comodidades | 59 | prueba_combate.lua |
| Alfa_Enciclopedia | 67 | prueba_rutas.lua |
| Alfa_Inicio | 72 | prueba_190_salto.lua |
| motor/Base | 74 | prueba_nucleo.lua |
| motor/UI | 78 | prueba_nucleo.lua |
| Alfa_Manada | 83 | prueba_insignias.lua |
| Alfa_Mazmorras | 87 | prueba_190_dia_largo.lua |
| Alfa_Comercio | 91 | prueba_combate.lua |
| Alfa_Mundo | 92 | prueba_190_daltonico.lua |
| Alfa_Bolsas | 93 | prueba_combate.lua |
| Alfa_Lya | 96 | prueba_letras.lua |
| Alfa_Bienvenida | 133 | prueba_rutas.lua |
| motor/Viaje | 148 | prueba_botones.lua |
| Alfa_Rutas | 183 | prueba_rutas.lua |
| Alfa_Datos | 239 | prueba_nucleo.lua |
| Alfa_Nucleo | 660 | prueba_rutas.lua |

Módulos con menos de 3 escenas: 5 de 33: motor/Core, motor/Interfaz, motor/Media, motor/Quests, motor/Rares.

## Errores por versión

Escenas = las `prueba_<versión>_*` del banco. Del juego = las que nacieron de un error que llegó al juego (`-- juego: Archivo.lua:línea`). En tu juego = errores y fallas atrapadas que guardó con esa versión (lo guardado en disco).

| Versión | Escenas | Del juego | En tu juego |
|---|---:|---:|---:|
| 1.2.7 | 3 | 0 | 0 |
| 1.2.8 | 5 | 0 | 0 |
| 1.2.9 | 7 | 0 | 0 |
| 1.3.0 | 7 | 0 | 0 |
| 1.3.1 | 6 | 0 | 0 |
| 1.3.2 | 7 | 0 | 0 |
| 1.3.3 | 5 | 0 | 0 |
| 1.3.4 | 1 | 0 | 0 |
| 1.3.5 | 3 | 0 | 0 |
| 1.3.6 | 2 | 0 | 0 |
| 1.3.7 | 24 | 0 | 0 |
| 1.3.8 | 11 | 0 | 0 |
| 1.3.9 | 11 | 0 | 0 |
| 1.4.0 | 21 | 0 | 0 |
| 1.4.1 | 5 | 0 | 0 |
| 1.4.2 | 8 | 0 | 0 |
| 1.4.3 | 12 | 0 | 0 |
| 1.4.4 | 3 | 0 | 0 |
| 1.4.5 | 6 | 0 | 0 |
| 1.4.6 | 6 | 0 | 0 |
| 1.4.7 | 12 | 0 | 0 |
| 1.4.8 | 16 | 0 | 0 |
| 1.4.9 | 12 | 0 | 0 |
| 1.5.0 | 68 | 0 | 0 |
| 1.5.1 | 6 | 0 | 0 |
| 1.5.2 | 2 | 0 | 0 |
| 1.5.3 | 2 | 0 | 0 |
| 1.5.4 | 2 | 0 | 0 |
| 1.5.5 | 12 | 0 | 0 |
| 1.5.6 | 9 | 0 | 0 |
| 1.5.7 | 10 | 0 | 0 |
| 1.5.8 | 14 | 0 | 0 |
| 1.5.9 | 33 | 0 | 0 |
| 1.6.0 | 1 | 0 | 0 |
| 1.6.1 | 3 | 0 | 0 |
| 1.6.2 | 3 | 0 | 0 |
| 1.7.0 | 37 | 0 | 0 |
| 1.7.1 | 15 | 0 | 0 |
| 1.7.2 | 34 | 0 | 0 |
| 1.7.3 | 5 | 0 | 0 |
| 1.7.4 | 1 | 0 | 0 |
| 1.7.5 | 1 | 0 | 0 |
| 1.7.6 | 1 | 0 | 0 |
| 1.7.7 | 36 | 0 | 0 |
| 1.7.8 | 35 | 2 | 0 |
| 1.7.9 | 76 | 0 | 0 |
| 1.8.0 | 7 | 0 | 0 |
| 1.8.1 | 12 | 0 | 0 |
| 1.8.2 | 27 | 0 | 0 |
| 1.8.3 | 23 | 0 | 0 |
| 1.8.4 | 14 | 0 | 0 |
| 1.8.5 | 16 | 0 | 0 |
| 1.8.6 | 10 | 0 | 0 |
| 1.8.7 | 14 | 0 | 0 |
| 1.8.8 | 11 | 0 | 0 |
| 1.8.9 | 9 | 0 | 0 |
| 1.9.0 | 15 | 0 | 0 |

## Archivos que ninguna escena nombra

Por el nombre del archivo (1.9.0). No quiere decir que nadie los corra (muchas páginas se arman al abrir la ventana), sino que ninguna escena los pide por su nombre: ahí hay que mirar primero.

37 archivos en 18 módulos.

- Alfa_Rutas: ForjasDatos.lua, MetasMapa.lua, OficiosJuntar.lua, VistaMisiones.lua, VistaParaTi.lua
- Alfa_Bienvenida: Confirmar145.lua, EscritorioFondo.lua, EscritorioPagina.lua, EscritorioPaneles.lua
- Alfa_Nucleo: AprendeBotin.lua, Firmas.lua, Limpia.lua, SondasJuego.lua
- Alfa_Pesca: Estadisticas.lua, VistaCocina.lua, VistaPescador.lua, VistaSesiones.lua
- Alfa_Lya: Contrato143.lua, LoreMas.lua, Saberes.lua
- Alfa_Comercio: ListaCuenta.lua, RecetasVerde.lua
- Alfa_Mazmorras: Cronometro.lua, Rotulos.lua
- Alfa_Mundo: Emergente.lua, PanelCapas.lua
- Alfa_Recoleccion: BaseIndice.lua, Deteccion.lua
- Alfa_Builds: Warrior.lua
- Alfa_Combate: Prioridades.lua
- Alfa_Comodidades: Peticiones.lua
- Alfa_Enciclopedia: OtrasFormas.lua
- Alfa_Inicio: AvisosMotor.lua
- motor/Base: Mensajes.lua
- motor/Maps: MinimapButton.lua
- motor/UI: Lanzador.lua
- motor/Viaje: LlegadasPie.lua

## Lo que nunca debe pasar

`tools/banco/nunca.lua`: 11 reglas que corren al final de CADA escena (ratón, guardado, avisos, textos sin armar, destino, ventanas, errores guardados, bloqueos, oro, colores sin cerrar). Los botones clicados los cuenta `prueba_botones.lua`.


# Tablero de pruebas de la 2.0.0

Se regenera solo con `python -I tools/cobertura.py` (y con cada `tools/prueba.py`). Una escena cuenta a un módulo cuando su archivo lo nombra: sirve para saber dónde hay poco, no para jurar que algo está probado.

## Escenas por módulo

| Módulo | Escenas | Ejemplo |
|---|---:|---|
| motor/Core | 0 (poco) | - |
| motor/Interfaz | 0 (poco) | - |
| motor/Media | 0 (poco) | - |
| motor/Quests | 1 (poco) | prueba_191_chat_misiones.lua |
| motor/Rares | 3 | prueba_191_raros_tarjeta.lua |
| Alfa_Idioma | 6 | prueba_179_optimizacion_memoria.lua |
| Alfa_Vista | 10 | prueba_191_hueco_cosas_vista.lua |
| Alfa_Senderos | 11 | prueba_191_entrar.lua |
| motor/Maps | 11 | prueba_150_ventana_d.lua |
| Alfa_Guias | 14 | prueba_182_carga_medida.lua |
| Alfa_Viajes | 16 | prueba_179_mapa_tiempo.lua |
| Alfa_Curacion | 36 | prueba_nucleo.lua |
| Alfa_Pesca | 42 | prueba_200_pesca_datos.lua |
| Alfa_Recoleccion | 47 | prueba_combate.lua |
| Alfa_Builds | 50 | prueba_nucleo.lua |
| motor/Nav | 54 | prueba_155_viajes.lua |
| Alfa_Combate | 58 | prueba_letras.lua |
| Alfa_Comodidades | 71 | prueba_combate.lua |
| Alfa_Enciclopedia | 75 | prueba_rutas.lua |
| motor/UI | 78 | prueba_nucleo.lua |
| motor/Base | 84 | prueba_nucleo.lua |
| Alfa_Manada | 86 | prueba_insignias.lua |
| Alfa_Inicio | 90 | prueba_200_vuelta.lua |
| Alfa_Lya | 103 | prueba_letras.lua |
| Alfa_Mundo | 105 | prueba_200_lecciones.lua |
| Alfa_Mazmorras | 106 | prueba_200_tras60.lua |
| Alfa_Comercio | 114 | prueba_combate.lua |
| Alfa_Bolsas | 115 | prueba_combate.lua |
| Alfa_Bienvenida | 141 | prueba_rutas.lua |
| motor/Viaje | 177 | prueba_botones.lua |
| Alfa_Rutas | 206 | prueba_rutas.lua |
| Alfa_Datos | 287 | prueba_nucleo.lua |
| Alfa_Nucleo | 761 | prueba_rutas.lua |

Módulos con menos de 3 escenas: 4 de 33: motor/Core, motor/Interfaz, motor/Media, motor/Quests.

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
| 1.9.1 | 70 | 0 | 0 |
| 1.9.2 | 1 | 0 | 0 |
| 1.9.3 | 2 | 0 | 0 |
| 1.9.4 | 10 | 0 | 0 |
| 1.9.5 | 10 | 0 | 0 |
| 1.9.6 | 8 | 0 | 0 |
| 1.9.7 | 10 | 0 | 0 |
| 1.9.8 | 11 | 0 | 0 |
| 1.9.9 | 13 | 0 | 0 |
| 2.0.0 | 24 | 0 | 0 |

## Archivos que ninguna escena nombra

Por el nombre del archivo (1.9.0). No quiere decir que nadie los corra (muchas páginas se arman al abrir la ventana), sino que ninguna escena los pide por su nombre: ahí hay que mirar primero.

10 archivos en 5 módulos.

- Alfa_Bienvenida: Confirmar145.lua, EscritorioFondo.lua, EscritorioPagina.lua, EscritorioPaneles.lua
- Alfa_Rutas: OficiosJuntar.lua, VistaMisiones.lua, VistaParaTi.lua
- Alfa_Comercio: Monton.lua
- Alfa_Inicio: AvisosMotor.lua
- motor/Viaje: Recuerda.lua

## Lo que nunca debe pasar

`tools/banco/nunca.lua`: 11 reglas que corren al final de CADA escena (ratón, guardado, avisos, textos sin armar, destino, ventanas, errores guardados, bloqueos, oro, colores sin cerrar). Los botones clicados los cuenta `prueba_botones.lua`.


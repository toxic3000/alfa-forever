# Tablero de pruebas de la 1.8.9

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
| Alfa_Builds | 39 | prueba_nucleo.lua |
| motor/Nav | 54 | prueba_155_viajes.lua |
| Alfa_Comodidades | 57 | prueba_combate.lua |
| Alfa_Enciclopedia | 66 | prueba_rutas.lua |
| Alfa_Inicio | 71 | prueba_189_inicio.lua |
| motor/Base | 72 | prueba_nucleo.lua |
| motor/UI | 76 | prueba_nucleo.lua |
| Alfa_Manada | 81 | prueba_insignias.lua |
| Alfa_Mazmorras | 86 | prueba_188_tiempo.lua |
| Alfa_Comercio | 89 | prueba_combate.lua |
| Alfa_Bolsas | 90 | prueba_combate.lua |
| Alfa_Mundo | 91 | prueba_186_ruta_lejos.lua |
| Alfa_Lya | 92 | prueba_letras.lua |
| Alfa_Bienvenida | 131 | prueba_rutas.lua |
| motor/Viaje | 147 | prueba_botones.lua |
| Alfa_Rutas | 182 | prueba_rutas.lua |
| Alfa_Datos | 239 | prueba_nucleo.lua |
| Alfa_Nucleo | 650 | prueba_rutas.lua |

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

## Lo que nunca debe pasar

`tools/banco/nunca.lua`: 10 reglas que corren al final de CADA escena (ratón, guardado, avisos, textos sin armar, destino, ventanas, errores guardados, bloqueos, oro). Los botones clicados los cuenta `prueba_botones.lua`.


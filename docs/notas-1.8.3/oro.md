# Frente «oro» (1.8.3): mejoras 16, 17, 18, 19, 20, 41, 42, 43

Todas hechas. Cada escena `tools/banco/prueba_183_*.lua` falla con HEAD (`falla_antes.py`) y pasa ahora.

| # | Qué | KPI de → a | Escena | Archivos |
|---|---|---|---|---|
| 16 | Medir el uso donde ocurre | módulos medidos fuera de su página: 0 → 5 de 5 (comercio, pesca, recolección, mazmorras, inicio) | `prueba_183_uso_fuera` | `Nucleo/Uso.lua` (`Us.Declarar/Fuera/Cobertura`), `Comercio/AlVender.lua`, `Pesca/Barra.lua`, `Recoleccion/Llevar.lua`, `Mazmorras/PinJefe.lua` |
| 17 | De dónde vino y a dónde se fue el oro | oro de la sesión explicado: 0 % → 100 % | `prueba_183_oro_partes` | `Nucleo/Oro.lua` (`O.Parte`, `O.Pista`), `Inicio/Sesion.lua` (`S.OroPartes`), `Inicio/Inicio.lua`, `Comercio/Semana.lua` |
| 18 | Juntar en el camino | ofrece solo lo que añade ≤ 60 s; el oro/hora real (0,2-0,9 → 1,5) solo se ve en el juego | `prueba_183_juntar_camino` | `Recoleccion/EnElCamino.lua` (nuevo, en el .toc), `Rutas/Rastreador.lua` (`Rs.AvisoJuntar`, dos inserciones chicas, fuera de mi lista) |
| 19 | El 40, como plan | horas con el plan ≤ la mitad: 84 h → 22,5 h (con ritmo y venta simulados) | `prueba_183_listo40` | `Rutas/Planes.lua` (`Pl.Listo40`, `Pl.TextoListo40`; el plan «montura» ahora es «Listo para el 40») |
| 20 | Cuánto vale cada enemigo | enemigos con botín que traen valor: 59 de 77 → 77 de 77 | `prueba_183_valor_enemigo` | `Nucleo/DatosBotin.lua` (`AD.PorMuerte` usa el precio de comerciante del catálogo de Alfa si el juego no trae el objeto) |
| 41 | Mis oficios, con su número | usos de las maneras de ganar: solo medible en el juego | `prueba_183_oficios_numero` | `Comercio/Puerta.lua` (`Pu.Numero`, `Pu.TarjetaNumero`), `Comercio/PaginaOficios.lua` |
| 42 | Lo que vendió, a cuánto | ventas comparadas: 0 → todas (4 de 4) | `prueba_183_ventas_a_cuanto` | `Comercio/Semana.lua` (campo `v`, `M.LineaDebajo`), `Comercio/Pagina.lua` |
| 43 | Entrenar al subir, lo primero | pedidos de orden: 0 → 1 por subida | `prueba_183_entrenar_orden` | `Inicio/Nivel.lua` (`Nv.Orden`, `N.OrdenAprender`) |

## Cómo se ve

- 16: nada visible salvo en «Lo que usas»: una línea «Lo que usas sin abrir su página: …»; los módulos usados desde su tarjeta ya no salen en «lo que nunca abriste».
- 17: en «Tu sesión» (ayuda al pasar el ratón), en el resumen al cerrar (si cabe en 200 letras) y en `/alfa sesion`: «Vino de: misiones X, botín Y. Se fue en: reparar Z.» Máximo 3 partes.
- 18: en la línea de sugerencia del recuadro: «+1 min: Filón de cobre» con botón «Sumar». Una sola línea; nada nuevo flotando.
- 19: el plan «Listo para el 40» (Planes): «Te faltan X y Y (la montura y tu instructor). El oro, en ≈ 84 h a tu ritmo. Con eso, en ≈ 22 h 30 min. Lo que más lo acelera: vender lo que no usas (50 o) y cazar (4 o por hora).» Sin ritmo medido no dice horas.
- 20: la línea «~N por muerte» del cuadro del enemigo (de la 1.7.0) ya existía; ahora la tienen todos los que sueltan algo con precio. «Hacer oro» ya usaba la misma cuenta (Rutas/Oro.lua).
- 41: una tarjeta arriba de Mis oficios: «Hoy tus oficios te dejarían ~4 o» con el botón de la mejor manera («Fabricar y ganar» o «Ver qué vender»). Sin nada que ganar no sale.
- 42: cada venta de «Tu semana en la subasta» dice «· Alfa decía ~X» y la tarjeta suma «2 ventas por debajo: ~80 p menos». Siempre «~», nunca «perdiste».
- 43: al subir, la tarjeta de nivel dice «Aprende primero: A, B. Después, cuando te alcance: C» (primero lo de tu barra, luego lo de mayor nivel, luego lo barato).

## Solo se ve en el juego

- 18: el oro por hora real, y que la oferta del camino no estorbe la ruta.
- 19: que el ritmo y el nombre de la mejor actividad salgan bien con datos de varios días de «Su hora» (SuHora.lua queda como estaba; excluye correo y subasta a propósito).
- 41: que se toque alguna manera (se cuenta en `N.Uso` como `puerta.numero`).
- 17: las partes de gasto (vuelo, entrenador, reparar) usan eventos del juego real; el banco las simula.

## Notas

- Sin ajustes ni mensajes nuevos (no hizo falta `ajustes_vivos`/`mensajes`). `indice_ajustes.py`, `trampas.py`, `--secretos` y `revisar.py` limpios.
- Arreglado un choque de nombre en `Inicio/Inicio.lua` (`partes` de la tarjeta de sesión, avisado por el coordinador): ahora `deDonde`. Corridas: `prueba_150_ventana`, `prueba_botones`, `prueba_171_uso`, `prueba_172_uso`, `indice_ajustes.py`, todo bien.
- `prueba_155_planes` (PL1/PL3 y PL4, origen del objeto 4603) falla ahora y pasa con HEAD: la causa es el dato nuevo de `src/Alfa_Datos_Objetos/Fuentes.lua` (objeto 4603 con un vendedor 6807), cambio del frente «compania», no de oro. Que lo revise quien tocó los datos.
- Textos: inglés en cada `Textos.lua` (bloque «1.8.3 (oro)»), 7 idiomas en `textos/<loc>/Alfa_1.8.3-oro.json`, `textos.py generar` y `aldia` en verde.

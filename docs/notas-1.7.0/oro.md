# Frente E, lo nuevo: E6–E11 (equipo oro, 10/12/2026)

E1–E5 están en `economia.md`. Aquí, lo que se ve: qué vendo, qué compro y dónde hago oro. Todo valor sale de
`AlfaComercio.Valor/ValorNeto` y todo oro de `N.Oro` (`tools/valor.py`: 0 fallas). Sin commit, sin instalar.

**H** = medido o visto en el banco. **I** = supuesto que falta ver en el juego.

## Antes → ahora

| | Antes | Ahora | KPI |
|---|---|---|---|
| E6 | ~3 clics para saber qué hacer con lo que llevas | «Mis oficios» abre con tres tarjetas: ¿Qué vendo?, ¿Qué compro?, ¿Dónde hago oro? | 0 clics para saberlo, 1 para verlo (H) |
| E7 | Nada al hablar con el comerciante | Una tarjeta con el reparto (comerciante, subasta, oficio) y «Vender lo del comerciante» | 1 tarjeta por visita como mucho (H) |
| E8 | El precio sugerido era el más bajo, aunque fuera uno suelto | Se salta 1–2 subastas sueltas muy baratas y lo dice; avisa si hay demasiadas a la venta | Vueltas sin venderse: se empieza a contar (sin base) |
| E9 | Tres pantallas (mi lista, ofertas, reventa) | Un solo bloque «¿Qué compro?», con «comprar o juntar» | 3 pantallas → 1 (H) |
| E10 | «Hacer oro» con el valor de los datos | Con los precios de tu reino, las 3 cosas que más dejan y reparto entre los 3 mejores lugares | ±30 % contra tu oro por hora (I: falta jugarlo) |
| E11 | No había | Vuelta de oro de 30 o 60 min, 2–4 paradas, con inicio y fin anotados | Estimado contra medido en `H.VueltasOro()` (últimas 20) |

## Cómo está hecho

- **E6** `Alfa_Comercio/Puerta.lua` (`Pu.Vendo/Compro/Oro/Tarjetas`), dibujado en `PaginaOficios.lua`. Reemplaza la barra
  «Hacer oro cerca de ti». Sin nada que vender o comprar, lo dice; nunca un cero.
- **E7** `Alfa_Comercio/AlVender.lua`. Sale 1,1 s después de abrir al comerciante o la subasta, con `N.AlLibre`. Nunca en
  combate, una vez por visita. Lo gris no se cuenta (ya lo vende Comodidades). En la subasta no hay botón de vender.
- **E8** `Vender.lua` (`Ve.PrecioPublicar`, `Ve.HayMucho`) y `Semana.lua` (`M.Devueltas(dias)`). Una subasta es «suelta» si
  cuesta menos del 70 % de la siguiente y no pasa del 25 % de lo que hay. Nunca dice «se vende rápido».
- **E9** `Comprar.lua` (`AlfaComercio.QueComprar`). «Comprar o juntar» mide el camino solo de las 6 cosas más caras que te
  faltan y lo recuerda 5 min.
- **E10** `Alfa_Rutas/Oro.lua` (`O.Valor/Repartir/Comparar`). Mira hasta 24 lugares para dar 6 seguros: nada de élites ni
  tierra enemiga.
- **E11** `Alfa_Rutas/Hacer.lua` (`H.ArmarRato/Rato/AnotarFin/Cierre`). Cierra en la subasta solo si el viaje cabe en el 25 %
  del tiempo; si no, con el comerciante. El «Parada 1 de N» del rastreador ya existía: `Rastreador.lua` no se tocó.

## Para quien integra

- **Ajuste nuevo:** `comercio.alVender` (de fábrica, sí). Falta `fabrica.py --aceptar`.
- **Textos:** 77 claves nuevas en `textos/<loc>/Alfa_1.7.0-oro.json` (7 idiomas) y su inglés al final de los `Textos.lua` de
  Comercio y Rutas. Falta `textos.py fuente` y `generar`. Murió «Hacer oro cerca de ti: %s» (sigue en
  `Alfa_1.5.9-menu.json`).
- Falta también `mapa.py` y `regresion.py` («Mis oficios» cambió a propósito).
- **Fuera de mis archivos, solo se agrega:** `Alfa_Bolsas/Sugerencias.lua` (`AlfaBolsas.ParaVender`), `Alfa_Rutas/CercaBuscar.lua`
  (`Cb.Find(tipo, linea, desde, ceder)`: dos parámetros opcionales, para armar el índice por partes),
  `Alfa_Rutas/Conseguir.lua` (`AlfaRuta.Juntar`), `Alfa_Recoleccion/Llevar.lua` (`Ll.Cercano/ParaOro/ValorDe`) y mi bloque al
  final de `Alfa_Rutas/Textos.lua` (ese bloque ya entró en el commit 572d277f, junto con el de grupos).

## Pruebas

Seis nuevas, 0 errores; las seis fallan con HEAD: `prueba_170_puerta`, `_vender_momento`, `_publicar`, `_comprar`,
`_hacer_oro`, `_vuelta_oro`. Las 42 escenas del área pasaron sin errores antes de los últimos
retoques; después de ellos se repitieron las 6 nuevas, 10 viejas (129, 132_cerca, 132_hoy, 142, 143, 147, 148_d, 150_o3c y
las dos 159_hacer) y `prueba_letras`. No se corrió `prueba.py` completo (le toca a quien integra).

`prueba_botones` con las 4 páginas del área: 1 falla, «el ratón tras clicar todos los botones». HEAD da la misma con esas
mismas páginas. `tools/botones.py` (todas las páginas): 0 nuevos.

**Idiomas** (en una copia aparte, con `generar`): `lenguas.py` con 4 escenas, 0 textos cortados. A ojo, la portada cabe en
deDE, frFR, ptBR, ruRU, koKR y zhCN. En ruso el segundo botón se salía de su tarjeta y se acortó.

Dos cosas de las herramientas que salieron al mirar (no se tocaron):

- `lenguas.py` no vio ese botón salido: no mide un botón contra el borde de su tarjeta.
- En el banco, `%d` y `%s` de Lua toman bytes de letras rusas, coreanas y chinas como números o espacios, y
  `Alfa_Nucleo/Uso.lua:71` parte la clave guardada. La escena se cae al guardar y `lenguas.py` no lo cuenta. **Arreglado por
  el coordinador**: rangos a mano y corte en letra entera (`prueba_170_usados`, 6 fallas con lo de antes).

**Costo en el banco:** reparto con 80 ranuras, 3 ms; las tres tarjetas, 2 ms; `Oro.Mejor`, 6 ms la primera vez. Armar la primera
vuelta junta 250-320 ms de trabajo, pero por pedazos. El más largo, medido con `tools/banco/analisis170_rato.lua`:
44-49 ms → **8 ms** (60 → 8 ms con Minería). Lo partió el coordinador en `CercaBuscar.lua`, `Llevar.lua` y
`AlfaDatos.Lugares(ref, ceder)`. Queda sin partir cargar la base de nodos (~24 ms, una vez): quien recolecta ya la trae
desde que entró.

**Capturas:** `tools/banco/shot-170-puerta.png` y `tools/banco/shot-170-comprar.png`.

## Riesgos (I)

- Lo que vuelve sin venderse se lee del asunto de la carta (`AUCTION_EXPIRED_MAIL_SUBJECT`). Si Forever no trae ese texto,
  no se cuenta nada; no falla.
- `O.MUERTES = 80` por hora es un estimado: el ±30 % se sabrá jugando.
- La tarjeta del comerciante puede tardar si hay otro aviso delante.

## Para probar en el juego (Toxic)

1. Abre «Mis oficios»: tres tarjetas, cada una con su cifra y su botón.
2. Habla con un comerciante con cosas en la bolsa: sale **una** tarjeta. El botón vende solo lo del comerciante. Al cerrar y
   volver a abrir, sale otra vez.
3. Abre la subasta: la tarjeta sale sin botón de vender.
4. Pon a la venta algo que tenga una subasta suelta muy barata: el precio sugerido la ignora y lo explica.
5. Recoge una carta de subasta vencida: en la semana dice «1 volvió sin venderse».
6. En «¿Dónde hago oro?», pide una vuelta de 30 min: rastreador con «Parada 1 de N», cierre con el comerciante o la
   subasta y, al final, lo que ganaste.

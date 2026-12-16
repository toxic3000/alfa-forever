# 1.7.9, paquete A: tu banda por rol (hecho)

El diseño: `banda-y-botin.md`. Aquí, lo que quedó.

## Qué cambia para el jugador

- **«Acomodo en banda»** en Mi personaje > Grupo y curación (antes «Banda compacta»): *Una columna por grupo*, *Compacto* o *Por rol: tanques, sanadores y daño*. Un clic, y solo cambia la banda: solo y en grupo siguen igual.
- **Ver con 40** enseña 40 marcos de ejemplo con ese acomodo, estando solo. Solo se ofrece fuera de una banda.
- Se llega también con «banda», «raid» o «cuadros» en el buscador («Ordenar tu banda por rol») y con `/alfa banda [rol | grupos | compacta | prueba]`.
- El ícono de rol ya no pisa el nombre. Quien no puso su rol: el tanque principal lleva el de tanque; cazador, pícaro, mago y brujo, el de daño, tenue («Daño (por su clase)» al pasar el ratón). Las otras cinco clases, ninguno: pueden hacer más de una cosa.
- Al cambiar de «abajo» a «la derecha» los marcos ya no se enciman.
- Si a alguien le cambian el rol y tu banda va por rol, se reacomoda (en pelea, al terminar).

## Dónde

| Archivo | Qué |
|---|---|
| `src/Alfa_Curacion/Marcos.lua` | `soltarAnclas`, `conRol`/`pintarRol`, `rolSinPoner`, `M.Reordenar`, `M.Medidas(m)`, `M.Prueba(40)`, `c.caido` |
| `src/Alfa_Curacion/Tamanos.lua` | `orden` por situación, `Tm.ACOMODOS`, `Tm.PonerAcomodo`, `Tm.Acomodo`, `Tm.DeBanda` |
| `src/Alfa_Curacion/Pagina.lua` | la fila, el aviso, la acción del buscador, `/alfa banda` |
| `src/Alfa_Curacion/Asistente.lua`, `Textos.lua`, `LEEME.md` | la prueba con 40, los textos, la documentación |
| `motor/Alfa/UI/Options.lua`, `BuscarAjustes.lua`, `IndiceFilas.lua` | «Grupo y curación», los sinónimos, el índice (generado) |
| `motor/Alfa/Interfaz/Textos.lua` | una línea: «Grupo y curación» en inglés (fuera de la columna del reparto; la pide el menú) |
| `textos/<7 idiomas>/Alfa_1.7.9-banda.json` | traducciones |

## Dos cosas que no estaban en el diseño

- **«Muerto» en un marco de 72 x 26** dejaba el nombre en «…» (así salía también antes, con «Banda compacta»). En marcos de menos de 100 de ancho y menos de 30 de alto va la calavera o el dibujo de sin conexión, y el nombre se lee entero.
- **La fila no está en `CONTROLES`**: un desplegable sin ajuste propio no se puede registrar ahí (la página entera dejaba de registrarse). La encuentra el índice, y la acción del buscador.

## Tras la revisión

- **Dos personajes:** los ajustes vivos son de la cuenta, y el «por rol» de la banda de uno le llegaba al otro. Ahora `N.Datos("curacion").base` guarda lo de fuera de la banda, y de ahí sale lo que a una situación le falta (`deSiempre` en `Tamanos.lua`): nunca de la banda.
- **Con el % prendido** en un marco chico (menos de 100 x 30): solo el número, sin el signo; nada con la vida llena; y mientras se ve el número, el ícono de rol le deja su lugar al nombre. De los 40 de ejemplo, 33 nombres no cabían; ahora, 4 (de siete letras o más). Con la vida secreta, el número sí sale: quien lo prendió lo quiere en la pelea.
- **El buscador** empieza arriba con cada búsqueda nueva (`psArriba` en `Options.lua`); repintar lo mismo no mueve la lista.
- **La prueba** (5, 20 o 40) esconde el dibujo de tus marcos de verdad; vuelven al quitarla o al empezar la pelea (`verReales`).
- **`/alfa banda`** deja la fila a la vista y la resalta.
- En Curación ya no se dice «la página Curación», sino «Grupo y curación» (4 textos, en los 7 idiomas).

## Pruebas (fallan con el código de antes)

`prueba_179_banda_anclas`, `_nombre`, `_acomodo` y `_roles`, con una cabecera de grupo simulada (`tools/banco/banda179.lua`).

## Falta (integración)

- `textos.py generar` (los textos viejos de «Banda compacta» se van ahí).
- La nota de la versión y el CHANGELOG.
- Tres textos de otros módulos aún dicen «la página Curación»: dos en `Alfa_Inicio/Clase.lua` (345 y 347) y uno en `Alfa_Rutas/Confirmar.lua` (160). Con `tools/renombrar_texto.py`.

## Qué ver en el juego

1. Solo: Mi personaje > Grupo y curación > Acomodo en banda > Por rol. En el aviso, «Ver con 40»: diez filas de 4, sin nada encimado.
2. En un grupo de 5: todo sigue como estaba.
3. En una banda: filas de 4 con tanques, sanadores y daño. Cambia a «Una columna por grupo» y de vuelta, sin /reload: nada se encima. **Esto es lo que más importa**: en el banco la cabecera es simulada.
4. Que el líder le cambie el rol a alguien: en un segundo pasa a su lugar; en pelea, al terminar.
5. Que se vea el dibujo de sin conexión (`Interface\CharacterFrame\Disconnect-Icon`) cuando alguien se sale; si sale un cuadro verde, esa textura no existe en Forever.
6. Con «porcentaje de vida» prendido y en plena pelea: el número sale y el nombre se lee.
7. En una mazmorra o banda, con los roles secretos: el ícono y el nombre no se tocan.

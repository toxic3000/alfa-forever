# 1.8.1, equipo de datos (puntos 7, 8, 9, 13 y 17)

Terminado el 17/12. Todo lo de abajo está en el código y sus pruebas pasan con el banco; nada está subido ni instalado.

## El contrato: `AlfaRuta.CadenaDeObjeto(item)`

Archivo: `src/Alfa_Rutas/CadenaObjeto.lua` (`M.CadenaObjeto.De`, en el `.toc` de Rutas después de `Previas.lua`).
Es la única cuenta de «qué misiones dan este objeto y qué cadena te falta». La ficha del objeto de la Enciclopedia
y la pestaña «Para ti» la leen; nadie la vuelve a calcular.

```
AlfaRuta.CadenaDeObjeto(item) -> r
r = { item, estado, opciones = { op, ... }, mejor = opciones[1] | nil, aprendido = true | nil }
  estado: "listo"
        | "espera"  los datos no están (pelea, o sin cargar): pregunta otra vez; no se guarda nada
        | "sin"     Alfa no sabe de ninguna misión que lo dé (lo de Forever que nadie ha visto)
op = { mision = qid (la que lo da), elegir = true | nil (a elegir), aprendido = true | nil (de Forever),
       puede = bool, razon = texto | nil (por qué no), motivo = el de Disp.Estado | nil,
       primera = qid | nil (la primera que te falta: «Seguir esta cadena» = AlfaRuta.Desbloquear(primera)
                             o, mejor, AlfaRuta.Desbloquear(op.mision), que arma el plan entero),
       faltan = n (las que te faltan, ella incluida), hechas = n, nivel = n | nil (el que pide, si es más que el tuyo),
       zona = uiMapID | nil (donde se toma la primera que te falta),
       pasos = { paso, ... } (las hechas primero, en orden, y la que lo da al final), nose = true | nil }
paso = { qid, nivel, min, zona, estado, faltaNivel = n | nil, razon = texto | nil, da = true | nil (la que lo da) }
  estado: "hecha" | "registro" (en tu registro) | "falta" | "nivel" (te falta nivel) | "no" (no la puedes hacer)
```

- **Orden de las opciones:** primero las que puedes hacer; luego la de menos misiones que te faltan, la de menos
  nivel que te falta, la fija antes que la de elegir y la de número menor.
- **Memoria:** una cuenta por objeto, hasta que algo cambie la respuesta: `Disp.version` (sube con cada
  `Disp.Limpiar`: misión tomada, entregada o quitada, subir de nivel, profesiones, reputación, datos al cargar),
  tu nivel o lo aprendido de Forever (`N.Aprende.recompensasVersion`). La tabla que devuelve es la misma mientras
  no cambie: no la modifiques. `M.CadenaObjeto.Medir()` dice cuántas cuentas de verdad y cuántas de memoria.
- **Nunca carga datos en combate:** en plena pelea, sin el catálogo de objetos cargado, responde `estado = "espera"`.
- **Ejemplo real** (prueba `prueba_181_datos_cadena.lua`, guerrero de la Alianza de nivel 36 en Arathi, con la 642
  hecha y la 691 en su registro), `AlfaRuta.CadenaDeObjeto(4975)`:

```
{ item = 4975, estado = "listo", mejor = opciones[1], opciones = {
  { mision = 697, elegir = true, puede = true, primera = 691, faltan = 6, hechas = 0, zona = 1417, pasos = {
    { qid = 691, estado = "registro", nivel = 36, min = 30, zona = 1417 },
    { qid = 693, estado = "falta", nivel = 39, min = 30, zona = 1417 },
    { qid = 694, estado = "falta", ... }, { qid = 695, ... }, { qid = 696, ... },
    { qid = 697, estado = "falta", nivel = 39, min = 30, zona = 1417, da = true } } } } }
```

  Al entregar la 691: `primera = 693`, `faltan = 5`, `hechas = 1` y el primer paso es `{ qid = 691, estado = "hecha" }`.
  Con nivel 26: el paso 693 sale `estado = "nivel", faltaNivel = 4`. El objeto 4546 (de la 847, con cadena de la
  Horda) sale `puede = false, razon = "Es de la otra facción"`, sin `primera`. El 7001 da dos opciones: la 1200
  (Alianza, se puede) y la 6561 (Horda, `puede = false` con su razón).

## Cambios en `Disponible.lua` (mínimos)

- `Disp.version`: sube con cada `Disp.Limpiar`.
- `Disp.Faltan(qid)` con `"no"` ahora también da `d.motivo` (el de `Disp.Estado`) y `d.bloquea` (la de la cadena que
  la cierra). Nada de lo de antes cambió.

## H (hechos, medidos en el banco)

**Punto 7: de un objeto a sus misiones.** La ficha del objeto en la Enciclopedia abre con «Cómo conseguirlo»
(`F.Cadena` en `src/Alfa_Enciclopedia/Fichas.lua`) cuando una misión lo da. Todo sale de
`AlfaRuta.CadenaDeObjeto(item)`; la ficha no recalcula nada.

- Cabecera: debajo del nombre, «Recompensa de misión · nivel N» (el nivel de la que lo da). Si `N.Equipo.EsMejora`
  da un porcentaje, la insignia «Mejora +N % para <tu rama>» en color de éxito va primero.
- Un renglón por misión, de la primera a la que lo da. Si hay más de 2 hechas, se juntan en «N misiones hechas antes»
  y se deja ver la última. Iconos: hecha = palomita (éxito), en tu registro = punto (acento), te falta = círculo
  tenue, te falta nivel = círculo y texto en aviso («te faltan 4 niveles»), no se puede = cruz (peligro) con su razón.
  La que lo da lleva a la derecha «100 %» (fija) o «a elegir».
- Abajo, «Seguir esta cadena» (primario, con su ayuda), solo si se puede. Con otra misión que también lo da, la línea
  tenue «Otra forma: N misiones en <Zona>» (o «· Es de la otra facción»), que cambia a esa cadena al clic y da la
  vuelta entre todas.
- Nada repetido: con la cadena ya no salen la sección «Recompensa de misión», las filas de misión, serie y bando de
  «Cómo se consigue» (la sección se va si se queda vacía; vendedores y botín se quedan) ni «Lo mejor para ti» si
  era esa misión.
- El modelo de sección de la ficha suma dos campos, que pinta `Ventana.lua` (`bloqueSeccion`): `boton = { texto,
  alClic, ayuda }` y `otra = { texto, alClic }`. Las filas suman `textoTono` (el color del texto de abajo).

**Punto 8: «Guíame» en una recompensa de misión.** La fila dice «Te faltan N misiones antes» y «Guíame» va a la
primera que te falta (`Lk.CadenaDe` en `Datos.lua`, `F.OpcionesGuiar/F.Guiar` en `Fichas.lua`), no a la que lo da.

**Punto 9: lo que dan las misiones de Forever.** `src/Alfa_Nucleo/Aprende.lua` aprende lo que da cada misión (`rw`
fijo y `ch` a elegir) de la ventana de la misión y de lo que te llega al entregarla, solo lo que las bases no dicen,
y se lo pasa a la manada (Red `1g|w|<qid>|<fijos>|<objeto>|...`, `src/Alfa_Manada/Aprende.lua`; hacen falta dos
lobos que digan lo mismo). `AlfaDatos.FuentesDe(item)` lo suma (`.aprendidas`), y la Enciclopedia mete esos objetos
en su catálogo aunque no estén en ningún paquete (el saco de dormir, 211527). `tools/aprende.py` lo junta
(`recompensas`, `elegir`) y `tools/datos.py` lo mete en los datos (`sumar_aprendido`). Sin `rw`/`ch` en lo guardado,
nada cambia.

**Punto 13: el dueño de cada zona.** `python -I tools/datos.py --bandos` lee `AreaTable` y `UiMap` del juego
instalado (casc, ~4 s) y escribe en `src/Alfa_Nucleo/DatosPropios.lua`, entre sus marcas, el dueño de cada zona
(A/H/D/S) y los pueblos neutrales (los vuelos marcados `N` en `Alfa_Viajes/Nodos.lua` cuya área no es de nadie).
Contrato:

```
AlfaDatos.BandoZona(zona)      -> "A" | "H" | nil, tipo   (igual que antes; tipo = "alianza"|"horda"|"disputada"|"santuario")
AlfaDatos.DuenoZona(zona)      -> "A" | "H" | "disputada" | "santuario" | nil (zona que el juego no conoce)
AlfaDatos.PueblosNeutrales(z)  -> { { area, c, wx, wy }, ... }  (ej. 1434: Bahía del Botín; 1446: Gadgetzan)
AlfaDatos.EsPuebloNeutral(area)-> bool
```

La pestaña «Para ti» ya lo usa (`Pt.Bando`, `ParaTi.lua`).

**Punto 17: misiones con varios que las dan.** `tools/datos.py` agrega el campo 11 del índice al revés (`zonaOtra`):
las otras zonas donde también se toma. `AlfaDatos.MisionesDeZona(mapa, true)` las suma sin repetir; sin `true`, todo
sigue igual. El minimapa (`src/Alfa_Mundo/MisionesColor.lua`) pide con `true`, así que la misión sale en cada zona
de quien la da.

## KPI (antes → después)

| Qué | Antes | Después |
|---|---|---|
| De un objeto a la cadena que te falta | solo «Recompensa de misión», sin cadena | la cadena entera, con su estado y un botón |
| «Guíame» en una recompensa con previas | a quien da la última misión | a la primera que te falta |
| Lo que dan las misiones de Forever | 0 (ningún paquete lo trae) | se aprende jugando y se comparte |
| Zonas con dueño | 17, escritas a mano | 50 del juego (Alianza 9, Horda 8, disputadas 32, santuario 1) |
| Pueblos neutrales conocidos | 0 | 11 |
| Misiones en el minimapa de todas las zonas de quien las da | solo la primera zona | 553 misiones más, en 26 zonas |
| Costo de la ficha con la cadena (banco, 0,12 ms por marco) | – | 2,4 ms (tope 25 ms por cuadro) |
| Idiomas | – | 16 571 de 16 571 en los 7 (`textos.py estado`) |

## Pruebas

Nuevas (`tools/banco/`), todas pasan con 0 errores y **todas fallan con HEAD** (`tools/falla_antes.py`):

- `prueba_181_datos_cadena.lua` (10 pasos): el contrato con hechas, registro, nivel, otra facción, memoria, pelea.
- `prueba_181_datos_aprende.lua` (8 pasos): aprender `rw`/`ch`, la Red `1g|w`, dos lobos, `FuentesDe(...).aprendidas`.
- `prueba_181_datos_bandos.lua` (3 pasos): las 17 de antes dan lo mismo, disputadas, santuario, pueblos.
- `prueba_181_datos_minimapa.lua` (3 pasos): la 109 sale en 1436 y en 1429, sin repetir, y el minimapa la pinta.
- `prueba_181_datos_ficha.lua` (6 pasos): la ficha, nada repetido, hechas juntas, nivel, otra forma, botón y costo.
- `tools/prueba_datos.py`: 0 fallas en 81 casos (suma `recompensas_aprendidas` y `bandos`).

Viejas corridas con este dist, 0 errores: 171_previas, 171_seguida, 159_bugs_desbloquear, 172_enciclopedia_nombres,
172_enciclopedia_sabe, 178_enciclopedia_fondo, 178_memoria_enciclopedia, 146_datos_juego, 146_datos_propios,
147_aprende, 150_datos_enciclopedia, 150_enciclopedia_abrir, 171_botin_zona, 172_botin_manada, 137b_enciclopedia,
138_enciclopedia (cambiada: la «100 %» ahora la dice la fila de la cadena), 142_ficha, 179_jefes_* (7),
150_ux_ficha, 170_ficha_criatura, 170_ficha_jefe, 140_mundo, 150_mundo, 172_paginas, 158_destinos, 151_mapa,
151_mapa_servicios, 172_forever, 150_indices_basura, 159_hacer_oro, 170_hacer_oro, 142_economia, 146_pesca,
180_fiesta, 180_cerrar_registro, 149_b_mundo, 156_recursos, 140_dia.
`prueba_171_enciclopedia` falla por la pestaña «Para ti» del otro equipo (espera «Mis misiones, Mazmorras,
Enciclopedia»), no por esto.

Fotos (`tools/banco/galeria181_cadena.lua`, `BANCO_FOTO_ESCALA=2`; nombres de misiones y objetos inventados para la
foto): `shot-181-cadena-cadena.png`, `shot-181-cadena-cadena-abajo.png`, `shot-181-cadena-nivel.png`,
`shot-181-cadena-otra.png`.

## I (interpretaciones y decisiones que conviene revisar)

- «Seguir esta cadena» llama `AlfaRuta.Desbloquear(op.mision)` (la que da el objeto), no la primera que falta: así
  el plan «Llegar a X» lleva la cadena entera y al terminar vuelves a lo de antes. Si falta solo ella, Desbloquear va
  directo a recogerla.
- La insignia «Mejora ...» sale solo si `N.Equipo.EsMejora` da porcentaje, y eso pide que te lo puedas poner hoy:
  con nivel de menos, no sale. En el banco no salió.
- Pueblos neutrales = vuelos `N` cuya área el juego no le da a nadie. Si Forever tiene uno sin vuelo, no sale.
- El juego dice que Claro de la Luna (1450) es disputada y Zephras (2521) santuario; `Z.DUENO_ALFA` en
  `src/Alfa_Mundo/Zonas.lua` (no es mío) dice lo contrario. `AD.DuenoZona` dice lo del juego.
- La cadena de una misión de Forever es tan buena como lo que Alfa sabe de sus previas (lo aprendido y las líneas
  de historia); si no las sabe, sale solo ella.

## Lo que Toxic mira en el juego

1. Abre una misión de Forever que dé algo (la del saco de dormir si la tiene a mano): al entregarla, busca el objeto
   en la Enciclopedia: debe salir con «Cómo conseguirlo».
2. Busca en la Enciclopedia un objeto de una cadena larga (el 4975, de la cadena de Arathi que acaba en la 697,
   para la Alianza): la cadena en orden, con lo hecho arriba y «Seguir esta cadena»; al clic, el recuadro y la flecha van a la primera.
3. En una recompensa de misión de otra ficha, «Guíame» lleva a la primera que te falta.
4. El minimapa en una zona donde una misión se toma de dos lugares: sale en las dos zonas.
5. «Para ti»: el dueño de cada zona y los pueblos neutrales (Bahía del Botín, Gadgetzan, Trinquete).

## Lo que no se hizo

- `/alfa confirmar` (`N.PorProbar`) no registra nada de esto: lo de arriba va en `pruebas-juego.md` si el
  coordinador lo quiere ahí.
- No se volvieron a correr `aprende.py` ni `datos.py` con lo guardado de Toxic: sin `rw`/`ch` guardados (aún no
  existían), no hay nada nuevo que sumar. Se corre cuando haya jugado esta versión.
- La cadena no se arma por partes: con tope de 12 renglones visibles costó 2,4 ms. Si alguna vez pasa de 25 ms,
  `F.Cadena` se puede partir con `N.EnPedazos`.

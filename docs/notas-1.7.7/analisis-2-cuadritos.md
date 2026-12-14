# Análisis 1.7.7, área 2: los cuadritos del grupo y de la banda

Pedido 3 de Toxic: «mejorar el tema de los colores, de cómo se ven los cuadritos cuando ya entras en grupo. Se siguen viendo muy parecidos todos. […] si tuvieras un grupo de 20 personas, se vería todo muy parecido. […] quiero que se vea diferente cada uno».

Este documento es solo análisis. No se cambió nada del repositorio ni del juego. Lo que se calculó o dibujó está en esta misma carpeta temporal (sección 10).

Notación: **H** = hecho comprobado (con su evidencia); **I** = interpretación; **S** = supuesto sin comprobar.
ΔE = diferencia de color CIEDE2000 (ΔE00). Como guía: menos de 2 casi no se nota; de 10 a 15 se distingue lado a lado; más de 20 son colores distintos.
Contraste = razón de contraste WCAG del nombre blanco contra la barra.

---

## 0. En corto

- Los «cuadritos» son los **marcos de Curación de Alfa** (`src/Alfa_Curacion/Marcos.lua`). Vienen prendidos de fábrica y esconden los de Blizzard. Toxic nunca tocó ningún ajuste de Curación: ve el aspecto de fábrica, «Por clase» con intensidad «Normal».
- Tiene **dos causas**, y las dos son de primeros principios:
  1. **Desde la 1.3.7 el color de clase se multiplica por 0.5** (`clase × 0.5 + 0.04`) para que «no chille». Eso apaga el croma a la mitad (C* medio de 49 a 28) y deja seis de nueve clases en tonos tierra: café, olivo, gris y malva. Entre clases distintas, el ΔE mínimo baja a **11.5** (Chamán–Brujo), con Cazador–Pícaro en 12.9 y Guerrero–Druida en 13.6.
  2. **El color depende solo de la clase.** Dos de la misma clase son idénticos (ΔE 0). Con 9 clases, una banda de 20 tiene **como mínimo 13 pares idénticos**, y una de 40, **como mínimo 70**: es aritmética, no depende de la composición. Los 20 del modo prueba de Alfa tienen justo 13.
- Ninguna intensidad lo arregla. «Vivo» separa un poco las clases (ΔE mín. 14.0), pero el nombre blanco baja a 1.8:1 sobre el sacerdote, y los de la misma clase siguen idénticos.
- **Recomendación: opción D, «Por clase, cada quien su tono».** La barra sigue en la familia de color de su clase, con una paleta afinada («clase nítida»). El segundo, tercero y cuarto de la misma clase toman otro tono de esa familia: más claro, más oscuro o con otro matiz. Para eso hay una tabla fija de 36 colores (4 por clase), con estas medidas:
  - ΔE mínimo de **11.9** entre los 36 y de **22.3** entre las 9 clases;
  - nombre blanco a **3.2:1** o más;
  - nada chillón: rojo − verde de 0.60 como máximo, contra el límite de 0.72 de la prueba actual;
  - nada cerca del rojo de «En peligro».

  Con los 20 del modo prueba pasa de 13 pares idénticos a **0**. En un grupo de 5 típico, el ΔE mínimo pasa de 12.9 a **23.9**. Sigue siendo el modo «Por clase», que Toxic pidió de fábrica en la 1.3.8, así que no hace falta un ajuste nuevo ni una migración.
- Ya hay maquetas para enseñarle antes de programar: `maqueta-grupo5.png`, `maqueta-banda20.png` y `maqueta-banda20-deutan.png` en esta carpeta. Llevan la rotulación «MAQUETA (no es el juego)».

---

## 1. Qué ve el jugador hoy en grupo y en banda (inciso a)

### 1.1 Los marcos que se ven

| # | Hecho | Evidencia |
|---|---|---|
| H1 | Los cuadritos son los marcos de Curación de Alfa: una cabecera segura (`SecureGroupHeaderTemplate`) que crea un botón `SecureActionButtonTemplate` por persona. En grupo es `AlfaCuracionGrupo`. En banda, con «un grupo por columna», son `AlfaCuracionBanda1..8`, cada una con su `groupFilter`. | `src/Alfa_Curacion/Marcos.lua:1242-1275` (`nuevaCabecera`, `"AlfaCuracionBanda" .. g`) |
| H2 | Vienen prendidos de fábrica para todos: `activo = true`, `ocultarBlizzard = true`, `porGrupos = true` y `colorClase = true`. | `Marcos.lua:44-76` (`M.AJUSTES`) |
| H3 | El modo de color de fábrica es `colorModo = "clase"` con `colorIntensidad = "normal"`. Las intensidades son `apagado {k=0.38, base=0.05}`, `normal {k=0.5, base=0.04}` y `vivo {k=0.72, base=0.03}`. | `src/Alfa_Curacion/Color.lua:23-35` |
| H4 | La barra se pinta con `clase × k + base`, opaca. El hueco (la parte vacía) va casi negro: `clase × 0.1 + 0.02`. | `Marcos.lua:558-563` (`pintarBarra`) |
| H5 | El 0.5 es a propósito, desde la 1.3.7: «el aspecto de fábrica, menos chillón. Antes la barra llenaba el marco con el color de la clase a todo color (bloques rosas, naranjas, amarillos)». | `Marcos.lua:284-291` |
| H6 | En la 1.3.8 Toxic pidió el color «por default por clases y la opción de personalizarlo». | `Color.lua:3-4` |
| H7 | En el modo por clase el nombre va en blanco, con contorno negro, a 12 px (rol `label` = medium 12). | `Color.lua:207`; `src/Alfa_Nucleo/Kit/Comun.lua:146-152` |
| H8 | Las piezas de cada marco son: fondo del estilo a 0.8; borde de 1 px; vida; curas entrantes en verde a 0.4; barra de recurso de 3 px; ícono de rol (solo si hay rol asignado); línea roja de amenaza de 2 px arriba; borde de perjuicio de 2 px; borde blanco de 1 px si es tu objetivo; ícono de tipo de perjuicio; punto de buffo; pulso de alerta. Con «En peligro» (bajo 35 %) se suman un borde rojo y un tinte. Fuera de alcance, opacidad 0.4. Muerto, fantasma o desconectado: barra gris y la palabra. | `Marcos.lua:317-441` (`M.CrearCuerpo`), `647-672` (`aspecto`), `920-929`; `src/Alfa_Curacion/Peligro.lua:38-47` |
| H9 | **No existe** en los marcos: ícono de clase, marca de banda (calavera, cruz…), número o letrero de grupo sobre las columnas, ni nada que distinga tu propio marco. `b.esJugador` existe, pero solo sirve para no atenuar tu marco por alcance. | `grep -rn "GetRaidTargetIndex\|RAID_TARGET_UPDATE\|CLASS_ICON\|Icons-Classes" src/Alfa_Curacion` no da nada; `Marcos.lua:922,934,1007-1013` |
| H10 | Tamaño de fábrica 84×32, 5 por columna, hacia abajo, con 3 px de espacio. Hay tamaños aparte para solo, grupo y banda, y una «banda compacta» de 72×26 que no viene puesta. | `Marcos.lua:44-76`, `87-111`; `src/Alfa_Curacion/Tamanos.lua:28,91-97` |
| H11 | En banda, el marco del grupo se esconde con un controlador de estado `[group:raid] hide; show`. | `Marcos.lua:1421` |
| H12 | Los de Blizzard se esconden fuera de combate: `PartyFrame`, `CompactRaidFrameContainer` y `CompactRaidFrameManager`. El administrador de banda se queda si eres líder o asistente. | `Marcos.lua:1733-1770` |
| H13 | Si detecta Grid2, VuhDo, HealBot o Cell, Alfa apaga sus marcos (`curacion.activo = false`). | `src/Alfa_Bienvenida/Diagnostico.lua:58-60` |
| H14 | Los 20 del modo prueba (`/alfa curacion prueba20`) repiten clase: 3 druidas, 3 magos, 2 de cada una de las otras siete. Son **13 pares de la misma clase**. | `Marcos.lua:1523-1534` (`EJEMPLOS`); `src/Alfa_Curacion/Pagina.lua:914-919` |

### 1.2 Lo que **no** son los cuadritos

- `src/Alfa_Manada/GrupoPanel.lua`: un panel de texto con una fila por cada miembro del grupo **que usa Alfa** (nombre, nivel, paso de la guía). Es solo de grupo y no tiene barras de vida (cabecera del archivo, líneas 1-11).
- `src/Alfa_Manada/Retrato.lua`: la insignia sobre tu retrato, el de tu objetivo y el de tu foco (líneas 1-8).

### 1.3 Lo que tiene Toxic (lectura de su partida guardada, sin escribir nada)

| # | Hecho | Evidencia |
|---|---|---|
| H15 | `AlfaDB.settings.curacion` no existe: nunca cambió un ajuste de Curación, así que ve todo de fábrica (por clase, normal, 84×32, Blizzard escondido). Tampoco tiene `nucleo` guardado: el modo daltónico está apagado. | `.venv/Scripts/python -I -X utf8 leer_curacion.py` y `leer_claves.py` (esta carpeta): las claves de `AlfaDB.settings` son alts, behavior, bienvenida, bolsas, combate, comodidades, gear, inicio, lya, manada, maps, mundo, nav, pantallas, party, pesca, qol, recoleccion, ruta, rutas, talents, ui |
| H16 | Su personaje tiene guardados tamaños para solo, grupo y banda, todos 84×32 (I: ya estuvo en grupo y en banda con los marcos de Alfa). | mismo comando: `curacion.tamanos` con `solo`, `grupo`, `banda` |
| H17 | Nunca abrió la página Curación («Del menú, sin abrir: … Curación…»). Tiene un solo personaje. La última partida guardada es de la 1.7.5 y no tiene errores ni bloqueos nuevos. | `python -I -X utf8 tools/leer_juego.py` (solo lectura) |
| H18 | Su estilo es «fogata» y el ajuste de Comodidades «Colores de clase en los marcos» (el retrato) está apagado. | `leer_ui.py` (esta carpeta): `ui.skin = fogata`, `comodidades.colores = False` |

---

## 2. Por qué se ven parecidos (inciso b): primeros principios

### 2.1 Los colores de clase de Forever, leídos del juego instalado

Se leyeron de `ChrClasses.db2` (FileDataID 1361031) con `tools/casc.py` en modo de solo lectura (`clases_juego.py`). Los campos 37 a 39 son el color en bytes. Hay exactamente 9 clases.

| Clase | RGB del juego | Barra hoy (Normal) | L* | C* | Nombre blanco | Barra en Vivo | Nombre en Vivo |
|---|---|---|---|---|---|---|---|
| Guerrero | 198,155,109 | `#6d5841` | 38.9 | 17.5 | 6.7:1 | `#967756` | 4.1:1 |
| Paladín | 244,140,186 | `#845067` | 40.7 | 25.5 | 6.3:1 | `#b76c8e` | 3.8:1 |
| Cazador | 170,211,114 | `#5f7443` | 46.0 | 29.5 | 5.2:1 | `#82a05a` | 3.0:1 |
| Pícaro | 255,244,104 | `#8a843e` | 54.3 | 38.8 | 3.8:1 | `#bfb753` | 2.1:1 |
| Sacerdote | 255,255,255 | `#8a8a8a` | 57.4 | 0 | 3.5:1 | `#bfbfbf` | **1.8:1** |
| Chamán | 0,112,221 | `#0a4279` | 27.7 | — | 10.1:1 | `#0858a7` | 7.1:1 |
| Mago | 63,199,235 | `#2a6e80` | 42.9 | — | 5.8:1 | `#3597b1` | 3.4:1 |
| Brujo | 135,136,238 | `#4e4e81` | 35.3 | — | 7.7:1 | `#696ab3` | 4.9:1 |
| Druida | 255,124,10 | `#8a480f` | 38.0 | 49.1 | 7.0:1 | `#bf610f` | 4.3:1 |

(S) `C_ClassColor.GetClassColor` y `RAID_CLASS_COLORS` devuelven estos valores. Así es en el código de Blizzard (`Blizzard_SharedXML/ClassColors.lua` llena `RAID_CLASS_COLORS[c]` con `C_ClassColor.GetClassColor(c)`), y el banco usa los mismos números (`tools/banco/prueba_137b_curacion.lua:114-118`). En el juego no se ha medido.

### 2.2 Qué tan distintas se ven las clases entre sí

| Intensidad | ΔE mín. | Mediana | Pares < 15 | Pares < 20 | Peores pares |
|---|---|---|---|---|---|
| Apagado (0.38) | 10.4 | 25.3 | 3 | 11 | — |
| **Normal (0.5, la de fábrica)** | **11.5** | 29.0 | **3** | 5 | Chamán–Brujo 11.5 · Cazador–Pícaro 12.9 · Guerrero–Druida 13.6 · Paladín–Brujo 19.0 · Chamán–Mago 19.8 |
| Vivo (0.72) | 14.0 | 34.5 | 2 | — | — |
| A todo color (Blizzard) | 16.3 | 40.2 | 0 | 3 | — |

Con daltonismo simulado (Machado 2009, severidad 1), en Normal hay pares con ΔE < 10 en las tres variantes. Protanopía: 4 pares, el más cercano Chamán–Brujo con 5.2. Deuteranopía: 4 pares, el más cercano Guerrero–Cazador con 6.4. Tritanopía: 3 pares, mínimo 8.0. Lo calcula `colores.py` en esta carpeta.

**I:** el «menos chillón» de la 1.3.7 bajó la mediana de 40 a 29 y el croma a la mitad. Es un efecto de segundo orden: se arregló «chillón» y salió «todos se parecen». Toxic lo nota aun en grupos de 5.

### 2.3 Los de la misma clase: la parte que ninguna intensidad arregla

Con el color en función de la clase, dos de la misma clase dan ΔE = 0, sea cual sea la intensidad. Por el principio del palomar, el mínimo de pares idénticos es este:

| Personas | Con 9 clases | Con 8 clases (S: si tu bando no tiene una, como en el clásico) |
|---|---|---|
| 5 | 0 | 0 |
| 10 | 1 | 2 |
| **20** | **13** | 16 |
| 25 | 23 | 27 |
| **40** | **70** | 80 |

Con composiciones de ejemplo (S, una banda típica de 20 y de 40), salen 17 y 91 pares idénticos.

Lo único que hoy distingue a dos de la misma clase:
- el nombre (12 px dentro de 84 px);
- cuánta vida tienen;
- el color del recurso (maná, furia o energía), que no sirve entre dos de la misma clase;
- el lugar en la rejilla;
- el ícono de rol, solo si el líder asignó roles.

### 2.4 Cuántos colores caben de verdad

- I: a simple vista se distinguen bien de 8 a 12 colores, no 40. Para que 20 a 40 personas se vean distintas, el color tiene que ir junto con el nombre y el lugar, y además los vecinos de la rejilla deben ser muy distintos.
- Un color por persona sorteado (por ejemplo, por nombre) choca casi seguro. Con 40 colores y 20 personas, la probabilidad de al menos un choque es de 99 % (problema del cumpleaños). El reparto tiene que mirar quién ya está.
- La luz y el texto se estorban. Una barra más clara baja el contraste del nombre blanco (Vivo: sacerdote a 1.8:1). La banda útil es **L\* 34–62**, con el nombre a 3:1 o más y el contorno negro ayudando (S: que el contorno compense hasta 3:1; en el juego no se ha medido).
- El tono (hue) puede decir la clase **o** la persona, no las dos. Las 9 clases ya ocupan toda la rueda: rosa, naranja, café, amarillo, verde, turquesa, azul, violeta y gris. Cualquier color «por persona» cae cerca de alguna clase y se puede leer como esa clase. La salida es usar la **luz y el croma dentro de la familia de la clase** para la persona y dejar el tono para la clase.

---

## 3. Lo que el juego deja y no deja (inciso c)

### 3.1 Datos secretos (documentación de la API, rama forever)

Todas las rutas de esta sección van bajo `referencia/wow-ui-source/Interface/AddOns/Blizzard_APIDocumentationGenerated/`.

| Dato | Regla | Evidencia | Para los marcos |
|---|---|---|---|
| Clase (`UnitClass`, `UnitClassBase`), GUID, nombre completo, rol asignado, raza, líder o asistente | `SecretWhenUnitIdentityRestricted`: secreto cuando la unidad **no** es jugador ni está en tu grupo o banda | `UnitDocumentation.lua:911, 1224, 1241, 1318`; `SecretPredicatesDocumentation.lua` | H: para tu grupo y tu banda **no** debería ser secreto. S: falta comprobarlo en mazmorra y en combate. El código ya se defiende: `Color.lua:144-163` pinta con la clase secreta usando `C_ClassColor.GetClassColor` y opacidad |
| Nombre (`UnitName`) | `SecretWhenUnitNameIdentityRestricted`: las mismas reglas que la identidad, salvo en JcJ con jugadores | `UnitDocumentation.lua:2489` | Igual que la clase. Si llegara secreto, no se puede usar como clave de tabla |
| `UnitIsUnit` | `SecretWhenUnitComparisonRestricted`: solo en mapas restringidos para addons | `UnitDocumentation.lua:2410` | Para tu marco y tu objetivo; ya hay respaldo con `SetAlphaFromBoolean` (`Marcos.lua:717-730`) |
| Vida, porcentaje, alcance | `SecretReturns = true` | `UnitDocumentation.lua:1506, 1526, 1700` | Ya se manejan (`SetValue` directo, curvas y `SetAlphaFromBoolean`) |
| Amenaza | `SecretWhenUnitThreatStateRestricted` | `UnitDocumentation.lua:3279` | Ya se maneja |
| **Marca de banda** (`GetRaidTargetIndex`) | `SecretReturns = true`, resultado que puede ser nil | `RaidMarkersDocumentation.lua:55-69` | Solo se puede dibujar con `SetSpriteSheetCell(secreto)`, como Blizzard (`TargetFrame.lua:680-695`). Blizzard la esconde con `if (index)`, pero su código no está manchado. S: cómo esconderla desde Alfa sin leer el secreto |
| Color de clase con clase secreta | `C_ClassColor.GetClassColor`: `SecretArguments = AllowedWhenTainted` | `ClassColorDocumentation.lua` | Es el respaldo de hoy |

### 3.2 En combate

| Se puede (aunque sea con un secreto) | No se puede en un marco protegido |
|---|---|
| `SetVertexColor`, `SetAlpha`, `SetAlphaFromBoolean`, `SetVertexColorFromBoolean` de texturas (`SimpleRegionAPIDocumentation.lua:123, 134, 191, 205`); `SetText` y `SetTextColor` (`SimpleFontStringAPIDocumentation.lua:664, 675`); `SetColorTexture` (`SimpleTextureBaseAPIDocumentation.lua:403`); `SetSpriteSheetCell` con secreto (`:565`) | `Show`, `Hide`, `SetShown` y `SetAlpha` del marco (`SimpleFrameAPIDocumentation.lua:1539, 687, 1484, 1134`); `SetPoint` (`SimpleScriptRegionResizingAPIDocumentation.lua:135`); `SetAttribute` y tamaño del botón o de la cabecera |

- **H:** Alfa ya repinta colores en combate. `M.RepintarColor` dice «se puede en combate: solo son colores» (`Color.lua:244-255`), y `pintarBarra` corre con cada `UNIT_*` (`Marcos.lua:1795-1811`). Cambiar **qué color** lleva cada barra no toca nada protegido.
- **H:** el reparto de unidades a botones lo hace la cabecera segura, también en combate. Alfa se entera con `OnAttributeChanged "unit"` → `asignar` (`Marcos.lua:1002-1023`). Ahí se puede calcular el tono: son búsquedas en una tabla.
- **H, regla de la casa:** nada que atrape clics y nada pesado en combate. Un letrero o una tira son texturas sin ratón, igual que las piezas de hoy.

---

## 4. Opciones para que cada cuadrito se vea distinto (inciso d)

Medidas comunes (`final_metricas.py`):
- Los 20 del modo prueba en su rejilla de 4 columnas de 5 tienen 190 pares y 31 vecinos.
- Las bandas de 20 y 40 son supuestas, con estas composiciones:
  - de 20: 3 guerreros, 4 sacerdotes, 2 paladines, 2 druidas, 3 magos, 2 brujos, 2 cazadores y 2 pícaros;
  - de 40: 8 guerreros, 7 sacerdotes, 4 paladines, 4 druidas, 6 magos, 4 brujos, 3 cazadores y 4 pícaros;
  - en ambas, mezcladas por grupo.

| Opción | Grupo de 5: ΔE mín. | Prueba 20: idénticos · ΔE<15 · vecinos<15 | Banda 20 (S): idénticos · ΔE mín. | Banda 40 (S): idénticos · ΔE<15 | Nombre mín. | ¿Mantiene la clase en la barra? |
|---|---|---|---|---|---|---|
| Hoy (Normal) | 12.9 | 13 · 27 · 6/31 | 17 · 0 | 91 · 135 | 3.5:1 | Sí |
| A. Solo «Vivo» de fábrica | 14.8 | 13 · 21 · 4/31 | 17 · 0 | 91 · 103 | **1.8:1** | Sí |
| B. Clase nítida + seña (tira de 4 px) | 23.9 | barras: 13 iguales (la tira las separa) | barras: 17 iguales | barras: 91 iguales | 3.2:1 | Sí |
| C. Cada quien su color (clase en el lomo) | 29.2 | **0** · 2 · 0/31 | **0** · 14.7 | **0** · 78 | 3.2:1 | **No** |
| **D. Por clase, cada quien su tono** | **23.9** | **0** · 13 · 2/31 | **0** · 11.9 | 9 (solo del 5.º de una clase en adelante) · 82 | 3.2:1 | **Sí** |

### A. Solo subir la intensidad de fábrica a «Vivo»

- **Qué es:** cambiar el valor de fábrica de `colorIntensidad`.
- **Legibilidad:** mala. El nombre blanco baja a 1.8:1 sobre el sacerdote y a 2.1:1 sobre el pícaro.
- **Costo:** una línea.
- **Riesgo:** bajo con los secretos. Vuelve el «chillón» que la 1.3.7 quitó, y no arregla a los de la misma clase.
- **Cómo enseñarlo:** `maqueta-grupo5.png`, panel «Hoy en Vivo».
- **Conclusión:** se descarta.

### B. Clase nítida + seña

- **Qué es:** la paleta por clase afinada (sección 6) y, solo cuando una clase se repite, una tira de 4 px a la izquierda con un color Okabe-Ito por cada miembro de esa clase. Okabe-Ito tiene un ΔE mínimo de 21.7 entre sus 8 colores y se aguanta con daltonismo (deuteranopía mín. 11.6). Alfa ya los usa en `Tokens.lua:169-182`.
- **Legibilidad:** la barra queda igual de legible; la tira no tapa el nombre si este se corre 2.5 px.
- **Costo:** S–M (una textura más y el reparto).
- **Riesgo:** bajo con los secretos (es una textura que solo cambia de color).
- **Contra:** en la maqueta (`maqueta-banda20.png`, panel B) se ve que **la tira es chica**: dos sacerdotes siguen viéndose grises iguales. I: Toxic diría que «se siguen viendo parecidos». Además, la tira compite con el borde de perjuicio y el de objetivo.

### C. Cada quien su color

- **Qué es:** un cuarto modo («persona»). Cada uno recibe un color de una paleta ordenada de 40, donde los primeros son los más separados: con 5 personas, ΔE mín. 29.2; con 12, 17.6; con 20, 14.7; con 40, 10.6. La clase pasa a un lomo de 4 px con su color de clase. El reparto es estable por nombre y mira quién ya está.
- **Paleta:** en `persona.json`. Los primeros 8 son `#8f972f #5b8fee #178581 #ae56a6 #835410 #236106 #953239 #4352aa`.
- **Legibilidad:** buena (≥ 3.2:1).
- **Costo:** M.
- **Riesgo, segundo orden:** **el tono deja de decir la clase.** Un guerrero en azul se lee como chamán o mago: todo jugador de WoW aprendió los colores de clase. Va contra lo que Toxic pidió en la 1.3.8 («por default por clases»). Con daltonismo es la peor: 102 pares con ΔE < 10 en 40.
- **Cómo enseñarlo:** panel C de `maqueta-banda20.png`.

### D. Por clase, cada quien su tono (la recomendada)

- **Qué es:**
  - El primero de cada clase lleva el color «clase nítido».
  - El 2.º, 3.º y 4.º de esa misma clase llevan otro tono de la misma familia, con otra luz u otro croma y el matiz dentro de una ventana de la clase (por ejemplo, Guerrero entre 64° y 88°).
  - Es una tabla fija de 9 × 4. La optimización buscó el ΔE mínimo más alto entre los 36 colores, sujeto a:
    - L* 34–62 y nombre ≥ 3:1;
    - rojo − verde < 0.68;
    - ΔE ≥ 16 contra los dos rojos de peligro (en la tabla final, 16.3 como mínimo);
    - ΔE ≥ 14 contra el gris de «Muerto».
  - Del 5.º de una clase en adelante, el tono se repite.
- **Legibilidad:** nombre ≥ 3.2:1 en todos los tonos. Hoy en Normal es 3.5:1 y en Vivo 1.8:1.
- **Costo:** M (tabla, reparto estable, «Así se ven», modo prueba, prueba de banco y textos).
- **Riesgo:** bajo con los secretos: si la clase o el nombre llegan secretos, se usa el camino de hoy (color de clase con opacidad), sin tonos. En combate solo cambian colores.
- **Riesgo de producto:** cambia el aspecto de todos los que están en «Por clase» (sección 5).
- **Cómo enseñarlo:** panel D de `maqueta-banda20.png` y `maqueta-grupo5.png`, más el bloque de la sección 8.

### E. Señas que no son color (se suman a cualquiera)

- **Letrero del grupo** («1»…«8») arriba de cada columna en banda.
- **Tu propio marco** marcado.
- **Marcas de banda** dentro del marco.

Ver los candidatos 4, 5 y 9. Ayudan a encontrar a alguien entre 20 o 40 sin depender solo del color.

### Cómo enseñárselo a Toxic ANTES de programarlo

1. **Ya está hecho:** maquetas PIL en esta carpeta.
   - Usan las mismas medidas que `Marcos.lua`: 84×32, 3 px de espacio, columnas de 5, barra de recurso de 3 px, hueco `×0.1 + 0.02`.
   - Usan las mismas piezas: borde de perjuicio, borde blanco de objetivo, borde y tinte de peligro bajo 35 %, «Muerto» y «Desconectado» en gris, y opacidad 0.4 fuera de alcance.
   - Usan la letra Inter de Alfa (`motor/Alfa/Media/Fonts/`), los colores del estilo «fogata» y el fondo nocturno (nunca verde liso).
   - Llevan escrito «MAQUETA (no es el juego)».
2. **Al implementar, antes de instalar**, una escena de galería `tools/banco/galeria177_marcos.lua`:
   - Sigue el patrón `escena(nombre, modo, extra)` de `tools/banco/prueba_138_curacion.lua:473-560`: marco sobre el degradado nocturno, botones `SecureActionButtonTemplate` con `Cu.PrepararBoton`, y `SNAP` en `SNAPSHOTS`.
   - Pone los colores reales de clase en `RAID_CLASS_COLORS`, como hace `prueba_137b_curacion.lua:114-118`, porque el banco los devuelve todos iguales.
   - Usa `M.Prueba(5)` y `M.Prueba(20)`.
   - `tools/banco/run.py:347` lo pasa a `tools/banco/shot-177-marcos-*.png`.
   - La corre la sesión principal con `tools/escena.py` en la fase de implementación, porque escribe en el repo.
3. **En el juego, antes de publicar:** `/alfa curacion prueba20` (`Pagina.lua:914-919`) y un grupo real. Lo visual se le enseña antes y él lo juega antes de publicar (notas de la 1.5.9).

---

## 5. Quien nunca tocó el color (inciso e)

- **H:** Alfa **no guarda** un valor igual al de fábrica (`motor/Alfa/Base/Ajustes.lua:130`: `if valor == buscar(fabrica, k) then valor = nil end`). Quien eligió «Por clase» a mano y quien nunca lo tocó quedan igual: con `nil`. Ninguna migración los puede separar.
- **H:** Toxic está en ese grupo (`settings.curacion` no existe, H15).
- **Con D no hace falta migración ni ajuste nuevo.** El modo sigue siendo `colorModo = "clase"` («Por clase»); solo cambia qué pinta ese modo. Toxic, y todos los que están por clase, lo ven al actualizar. Quien eligió «Un solo color» o «Según la vida» lo tiene guardado y no cambia.
- **Intensidad:** que «Apagado», «Normal» y «Vivo» muevan el **croma**, no la luz, para que el nombre no pierda contraste:

  | Intensidad | Croma | ΔE mín. entre los 36 | ΔE mín. entre clases | Nombre |
  |---|---|---|---|---|
  | Apagado | ×0.65 | 9.4 | 17.9 | 3.2:1 |
  | Normal | la tabla | 11.9 | 22.3 | 3.2:1 |
  | Vivo | ×1.2, recortado a rojo − verde ≤ 0.68 | 10.3 | 22.7 | 3.2:1 |

  Sin el recorte, ×1.25 llega a rojo − verde 0.72, que es el límite de `prueba_138_curacion.lua:519`; por eso ×1.2 con recorte. Quien guardó «apagado» o «vivo» conserva su elección y la ve con la paleta nueva.
- **Si Toxic quiere que alguien pueda volver al aspecto de antes:** el patrón ya existe. Es la migración 14 con «Déjalo como estaba» (`src/Alfa_Nucleo/Momentos.lua:1637-1662`, botón en `src/Alfa_Bienvenida/Pagina.lua:73-79`). Si se usa, el número que sigue es **15** (`N.Migracion(15, …)`, `src/Alfa_Nucleo/Nucleo.lua:1090`). Recomiendo **no** hacerlo (menos es más): el cambio arregla el aspecto de fábrica, y la nota de la versión (`Alfa_Bienvenida/Novedades.lua`) lo cuenta.
- Si se eligiera C (un modo nuevo de fábrica), sí cambiaría el significado del color para todos, y entonces la pregunta de la migración importa. Es otra razón para D.

---

## 6. Recomendación (inciso f): D, «Por clase, cada quien su tono»

**Por qué esta y no otra:**
- Es la única que cumple a la vez lo que Toxic pidió en la 1.3.8 («por default por clases») y en la 1.7.7 («que se vea diferente cada uno»).
- Con 20 deja 0 pares idénticos, contra 13 hoy.
- En un grupo de 5 casi duplica la separación entre clases (12.9 → 23.9).
- No agrega ajustes ni modos al menú.
- No toca nada protegido.

### 6.1 La paleta (Normal)

El 1.er tono es «clase nítida». Del 2.º al 4.º son para los que repiten clase, en ese orden: el 2.º es el más distinto del 1.º.

| Clase | 1.º | 2.º | 3.º | 4.º |
|---|---|---|---|---|
| Guerrero | `#6e5b42` | `#9a673c` | `#af8a5a` | `#857b68` |
| Paladín | `#b64470` | `#f1599b` | `#763d62` | `#a76f9a` |
| Cazador | `#238841` | `#275b0f` | `#45a177` | `#53a321` |
| Pícaro | `#a29125` | `#967103` | `#585107` | `#75760e` |
| Sacerdote | `#948f91` | `#66555a` | `#505d53` | `#616975` |
| Chamán | `#0b5095` | `#3597dd` | `#4872d9` | `#868ebf` |
| Mago | `#229fb0` | `#1b5768` | `#09797c` | `#5a8291` |
| Brujo | `#8964c3` | `#564685` | `#91289f` | `#d066dc` |
| Druida | `#d8782b` | `#7b4f3e` | `#833c02` | `#be4511` |

En Lua, lista para `Color.lua`:

```lua
M.TONOS = { -- 1.7.7: el 1.º es la clase; 2.º..4.º, los que repiten clase (L* 34-62, nombre >= 3.2:1)
	WARRIOR = { { 0.432, 0.358, 0.258 }, { 0.602, 0.403, 0.233 }, { 0.686, 0.542, 0.353 }, { 0.521, 0.482, 0.406 } },
	PALADIN = { { 0.713, 0.268, 0.440 }, { 0.944, 0.349, 0.606 }, { 0.461, 0.238, 0.384 }, { 0.654, 0.437, 0.603 } },
	HUNTER  = { { 0.136, 0.534, 0.254 }, { 0.152, 0.358, 0.059 }, { 0.269, 0.632, 0.468 }, { 0.326, 0.639, 0.128 } },
	ROGUE   = { { 0.634, 0.570, 0.144 }, { 0.590, 0.445, 0.013 }, { 0.346, 0.318, 0.028 }, { 0.458, 0.463, 0.055 } },
	PRIEST  = { { 0.581, 0.562, 0.567 }, { 0.402, 0.334, 0.352 }, { 0.315, 0.363, 0.325 }, { 0.380, 0.410, 0.459 } },
	SHAMAN  = { { 0.042, 0.315, 0.585 }, { 0.208, 0.592, 0.868 }, { 0.281, 0.448, 0.850 }, { 0.526, 0.556, 0.750 } },
	MAGE    = { { 0.133, 0.622, 0.690 }, { 0.106, 0.340, 0.407 }, { 0.035, 0.476, 0.487 }, { 0.352, 0.509, 0.569 } },
	WARLOCK = { { 0.536, 0.394, 0.763 }, { 0.337, 0.273, 0.521 }, { 0.569, 0.159, 0.624 }, { 0.815, 0.401, 0.863 } },
	DRUID   = { { 0.847, 0.471, 0.169 }, { 0.482, 0.310, 0.243 }, { 0.514, 0.235, 0.008 }, { 0.747, 0.269, 0.068 } },
}
```

Medidas de esta tabla:
- **ΔE mín. entre los 36:** 11.9. Los pares más cercanos son Druida 2–3 (11.9), Guerrero 1 con Druida 2 (11.9), Cazador 1–3 (12.0), Pícaro 1–2 (12.2) y Mago 1–4 (12.3).
- **ΔE entre los 9 primeros:** mínimo 22.3 (Chamán–Brujo). Hoy es 11.5.
- **Nombre blanco:** de 3.2:1 a 8.1:1.
- **Chillón:** rojo − verde de 0.60 como máximo.
- **Rojos de peligro:** ΔE de 16.3 o más contra `e86b5a` (`Tokens.lua:98`) y el borde de `Peligro.lua:40`.
- **Gris de «Muerto»:** ΔE de 14.4 o más.
- **Druida:** empieza en `#d8782b`, más cerca del naranja del juego. La primera vuelta («clase nítida», `#c15731`) quedaba a 12.0 del rojo de peligro; el druida de hoy está a 27.2.
- **Daltonismo:** algunos tonos se confunden. Mínimos: deuteranopía 1.2 (Guerrero 1 – Druida 2), protanopía 0.3 (Pícaro 2 – Pícaro 4), tritanopía 3.6. Por eso el candidato 8.

### 6.2 Reglas de diseño (para quien lo programe)

1. **Tono por persona, estable.**
   - Una tabla de la sesión `nombre → índice` dentro de su clase: el primero que llega toma el 1.º libre. Si alguien se va, su índice queda libre para el siguiente; nadie más cambia de tono.
   - Se guarda por personaje y se poda a las 24 h, para que un /reload no los revuelva.
   - I: otros jugadores con Alfa pueden ver otro reparto, porque el orden de llegada es distinto en cada cliente. Se dice en la nota de la versión.
2. **Del 5.º de una clase en adelante, el tono se repite** (índice 1 otra vez). En 40 eso deja 9 pares iguales en la banda supuesta, contra 91 hoy.
3. **Si la clase o el nombre llegan secretos** (`issecretvalue` primero; nunca de clave de tabla), se usa el camino de hoy (`Color.lua:144-163`), sin tonos.
4. **El hueco** se tiñe con el mismo tono: `×0.1 + 0.02`, como hoy.
5. **Muerto, fantasma y desconectado** siguen en gris (`Marcos.lua:647-672`). La tabla está a ΔE ≥ 14 de ese gris.
6. **El modo prueba** (`EJEMPLOS`, `pintarFalso` en `Marcos.lua:1563-1630`) y «Así se ven» (`Pagina.lua:556-637`) usan los mismos tonos. Así se ve el cambio sin grupo.
7. **Lo que no cambia:** «Un solo color», «Según la vida», «Tu color» y el selector.
8. **Una sola tabla** para todas las intensidades: la intensidad solo escala el croma (sección 5).

### 6.3 KPI

| KPI | Base (hoy) | Meta |
|---|---|---|
| Pares de marcos idénticos (ΔE < 1) en `prueba20` | 13 | **0** |
| ΔE mínimo en un grupo de 5 sin clases repetidas (guerrero, sacerdote, mago, pícaro, cazador) | 12.9 | **≥ 20** (la tabla da 23.9) |
| Vecinos en la rejilla con ΔE < 15 (`prueba20`) | 6 de 31 | **≤ 2 de 31** (la tabla da 2) |
| Contraste mínimo del nombre blanco, en todas las intensidades | 1.8:1 (Vivo) | **≥ 3.0:1** |
| Toxic en un grupo real: «¿se distingue cada uno?» | «se ven muy parecidos» | «sí» |

---

## 7. Candidatos de mejora

Todos se revisaron contra el código y **no existen hoy**. Los ordeno por valor.

### C1. Por clase, cada quien su tono

- **Para el jugador:** en grupo y en banda, cada compañero tiene su propio color. Los de la misma clase se distinguen sin perder el color de su clase.
- **Problema H:**
  - La barra es `clase × 0.5 + 0.04` (`Marcos.lua:558-563`).
  - Entre clases, ΔE mín. 11.5, con 3 pares bajo 15.
  - En `prueba20` hay 13 pares idénticos (`Marcos.lua:1523-1534`).
- **Problema I:** Toxic busca a alguien por color y no lo encuentra, y tiene que leer nombres de 12 px.
- **KPI:** pares idénticos en `prueba20`, de 13 a 0; ΔE mín. en un grupo de 5, de 12.9 a ≥ 20.
- **Archivos:**
  - `src/Alfa_Curacion/Color.lua`: `M.TONOS`, `porClase`, `M.ColorPara`, `M.ColorFalso`.
  - `src/Alfa_Curacion/Marcos.lua`: `asignar` → índice de tono; `pintarBarra` (hueco); `pintarFalso`.
  - `src/Alfa_Curacion/Pagina.lua`: el texto de ayuda de «Por clase».
  - `src/Alfa_Curacion/LEEME.md`.
  - Textos: `tools/renombrar_texto.py` y `textos.py generar`.
- **Esfuerzo:** M. **Riesgo:** medio (cambia el aspecto de todos los que están por clase).
- **Mapa ≠ Territorio:** la tabla y la maqueta son el mapa. El juego dibuja con su propia gamma, la línea de brillo de 0.07 y el contorno, en el monitor de Toxic. Se valida con `/alfa curacion prueba20` y un grupo real antes de publicar.
- **Primeros principios:** el tono dice la clase y la luz o el croma dentro de la familia dicen la persona. Con 4 tonos por clase, cualquier banda con hasta 4 de una clase queda a ΔE ≥ 11.9.
- **Segundo orden:** si el tono no es estable por persona, los colores que bailan confunden más que hoy. Del 5.º de una clase en adelante, el tono se repite. Otro cliente puede repartir distinto.
- **Inversión:** falla si un tono se lee como otra clase (pícaro oscuro contra cazador oscuro), si parece «En peligro» (se pidió ΔE ≥ 16 contra los rojos) o si chilla (rojo − verde ≤ 0.60).
- **Círculo de competencia:** sé la matemática del color y el código de pintado de Alfa. No sé cómo responde la clase de los compañeros en Forever dentro de mazmorras y en combate; la documentación dice que no es secreta, y se confirma con C7.

### C2. Intensidad por croma, no por luz

- **Para el jugador:** «Vivo» da más color sin que el nombre se borre.
- **Problema H:** en «Vivo» el nombre blanco queda a 1.8:1 sobre el sacerdote y a 2.1:1 sobre el pícaro (`colores.py`; `Color.lua:31-35`).
- **Problema I:** quien sube la intensidad para distinguir a los suyos deja de leer los nombres.
- **KPI:** contraste mínimo del nombre en Vivo, de 1.8:1 a ≥ 3.0:1.
- **Archivos:** `Color.lua` (`M.INTENSIDADES`, `porClase`).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** el contraste WCAG no cuenta el contorno negro del nombre. Se mira en la maqueta y en el juego.
- **Primeros principios:** el contraste depende de la luz (L*), no del croma. Si se mueve solo el croma, el contraste se queda.
- **Segundo orden:** quien eligió «vivo» lo verá un poco distinto: ahora con más color, no más claro.
- **Inversión:** con croma ×1.25 se llega a rojo − verde 0.72, el límite de «chillón». Se queda en ×1.2 con recorte a 0.68.
- **Círculo de competencia:** dentro (es cálculo de color).

### C3. «Así se ven» con un grupo de verdad

- **Para el jugador:** la vista previa de la página muestra 5 barras, dos de la misma clase, con el modo y la intensidad que elegiste.
- **Problema H:** hoy son «tres barras chicas» (`Pagina.lua:556`, `633`): guerrero, sacerdote y mago, sin clases repetidas.
- **Problema I:** la vista previa no enseña el problema (los repetidos) ni su arreglo.
- **KPI:** que la vista previa muestre un par de la misma clase, de 0 a 1.
- **Archivos:** `src/Alfa_Curacion/Pagina.lua` (`M.GrupoColor`, 613-637), `Color.lua` (`M.ColorPara`).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** Toxic no ha abierto Curación (H17). La vista previa solo ayuda a quien entra a la página.
- **Primeros principios:** la vista previa tiene que tener el caso difícil.
- **Segundo orden:** 5 barras ocupan más alto en la página. Hay que medirlo con `prueba_letras` y la regla de nada cortado.
- **Inversión:** que se salga de su caja en idiomas largos o en «letra grande».
- **Círculo de competencia:** dentro.

### C4. Tu propio marco se reconoce

- **Para el jugador:** te encuentras a ti mismo al instante entre 20 o 40.
- **Problema H:** `b.esJugador` existe, pero solo evita atenuarte por alcance (`Marcos.lua:922, 1007-1013`). No hay ninguna marca visual.
- **Problema I:** en banda, cuesta saber cuál cuadrito eres tú.
- **KPI:** segundos para señalar tu marco en `prueba20`, medidos con Toxic (base: S, sin medir; meta < 1 s). En el banco: tu marco tiene una pieza visible que los demás no.
- **Archivos:** `Marcos.lua` (`CrearCuerpo`, `asignar`).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** ya hay muchos bordes (objetivo, perjuicio, peligro y pulso). Agregar otro borde puede tapar la señal. Propuesta: un lomo de 3 px a la izquierda en el color de acento del estilo, solo en tu marco.
- **Primeros principios:** una sola pieza y un solo lugar.
- **Segundo orden:** compite con la tira de B si algún día se agrega.
- **Inversión:** confundirlo con un aviso. Se elige un color de acento, no de peligro.
- **Círculo de competencia:** dentro.

### C5. Número de grupo arriba de cada columna en banda

- **Para el jugador:** «1» … «8» chiquitos arriba de cada columna. Sabes en qué grupo está cada quien.
- **Problema H:**
  - Con `porGrupos`, cada grupo es una columna (`AlfaCuracionBanda1..8`, `Marcos.lua:1270`), pero no hay letrero.
  - `grep "Grupo %d"` no encuentra nada en `src/Alfa_Curacion`.
- **Problema I:** el líder dice «grupo 3, curen» y hay que contar columnas.
- **KPI:** columnas con letrero, de 0 de 8 a 8 de 8 (las que tienen gente).
- **Archivos:** `Marcos.lua` (`nuevaCabecera`, `crearCabecera`, `configurarGrupo`).
- **Esfuerzo:** S–M. **Riesgo:** bajo–medio.
- **Mapa ≠ Territorio:** el banco simula la cabecera segura, no su protección real.
- **Primeros principios:** el lugar es la seña más barata si se nombra.
- **Segundo orden:** con «crecer» hacia la derecha o con filas, el letrero cambia de lado.
- **Inversión:** los letreros de grupos vacíos se quedan visibles. Se apagan con opacidad (`SetAlpha` de una región, que se puede en combate), nunca con `Hide` del marco seguro.
- **Círculo de competencia:** sé de cabeceras seguras. No he visto en el juego cómo se ven 8 columnas de Forever.

### C6. Prueba de banco que falla hoy: `tools/banco/prueba_177_marcos_color.lua`

- **Para el jugador:** que no vuelva el «todos se ven iguales».
- **Problema H:** `prueba_138_curacion.lua:512-519` solo revisa que no chille. Nada revisa que se distingan.
- **Problema I:** una versión puede volver a apagar los colores sin que nadie lo note (pasó en la 1.3.7).
- **KPI:** la prueba falla con el código de hoy (13 pares idénticos) y pasa con C1.
- **Qué revisa:**
  - 0 pares con distancia < umbral en `M.Prueba(20)`. Se usa ΔE00, o una distancia OKLab en Lua con su umbral calibrado.
  - Nombre ≥ 3:1.
  - Rojo − verde < 0.72.
  - **Estabilidad:** si alguien sale o entra, los demás conservan su tono.
- **Archivos:** `tools/banco/prueba_177_marcos_color.lua` y la lista de `tools/prueba.py`.
- **Esfuerzo:** S–M. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** el banco devuelve los colores de clase iguales; hay que ponerlos como `prueba_137b` (114-118).
- **Primeros principios:** lo que no se mide vuelve.
- **Segundo orden:** atará los colores. Cambiarlos luego pide ajustar el umbral, no la tabla.
- **Inversión:** un umbral mal puesto falla por ruido. Se calibra con la tabla de esta carpeta (11.9).
- **Círculo de competencia:** dentro.

### C7. Confirmarlo en el juego (`/alfa confirmar`)

- **Para el jugador:** una línea en la lista de pruebas: «En un grupo, ¿cada quien se ve distinto?».
- **Problema H:**
  - Que la clase y el nombre de los compañeros no lleguen secretos en mazmorra ni en combate solo está en la documentación (`SecretPredicatesDocumentation.lua`).
  - `Color.lua:345-350` ya registra una prueba del selector, pero no de esto.
- **Problema I:** si llegan secretos, los tonos se apagan solos y Toxic no sabría por qué.
- **KPI:** veces que la clase o el nombre llegaron secretos dentro de un grupo, contadas en silencio (`N.PorProbar{callado = true}`): base desconocida; meta 0, o saberlo.
- **Archivos:** `Color.lua` o `Marcos.lua` (`N.PorProbar`/`N.Probado`).
- **Esfuerzo:** S. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** es justo para medir el territorio.
- **Primeros principios:** H/I, separar documentación de realidad.
- **Segundo orden:** una línea más en «confirmar» (tope de 5 visibles; esta puede ir `solo = true`).
- **Inversión:** que la sonda lea el secreto. `issecretvalue` primero, nunca `==`.
- **Círculo de competencia:** fuera hasta medirlo. Por eso la sonda.

### C8. Modo daltónico: la clase también como dibujo

- **Para el jugador:** con «Colores para daltonismo» prendido, un ícono de clase de 10 px junto al nombre.
- **Problema H:**
  - Con deuteranopía, `prueba20` tiene 33 pares con ΔE < 10 hoy y 15 con la tabla D.
  - `nucleo.daltonico` existe (`Tokens.lua:169-182, 687`), pero no toca la barra.
  - `CLASS_ICON_TCOORDS` y `Interface\WorldStateFrame\Icons-Classes` ya se usan en `src/Alfa_Mazmorras/Podio.lua:411-423`.
- **Problema I:** quien ve mal el rojo y el verde no separa clases por color.
- **KPI:** pares sin ninguna seña distinta para daltonismo en `prueba20`: de 15 a 0, con nombre e ícono.
- **Archivos:** `Marcos.lua` (`CrearCuerpo`, `ajustarCuerpo`), `Color.lua`.
- **Esfuerzo:** S–M. **Riesgo:** bajo.
- **Mapa ≠ Territorio:** la simulación de Machado no es una persona real.
- **Primeros principios:** si el color no alcanza, otra vía: la forma.
- **Segundo orden:** el ícono quita espacio al nombre (84 px); en marcos bajos (menos de 30 px), «Nombre 45 %» se aprieta.
- **Inversión:** el nombre se corta. Hay que medirlo con `prueba_letras`.
- **Círculo de competencia:** dentro.

### C9. Marcas de banda dentro del marco (solo si la sonda dice que se puede)

- **Para el jugador:** ves la calavera o la cruz en el cuadrito de quien la tiene.
- **Problema H:**
  - `GetRaidTargetIndex` tiene `SecretReturns = true` y un resultado que puede ser nil (`RaidMarkersDocumentation.lua:55-69`).
  - Blizzard la dibuja con `SetSpriteSheetCell(index, 4, 4)` y la esconde con `if (index)` (`TargetFrame.lua:680-695`), pero desde código no manchado.
  - Hoy no hay nada de esto en Curación (H9).
- **Problema I:** en banda, las marcas son una forma común de nombrar a alguien (S).
- **KPI:** marcas visibles en los marcos, de 0 a todas las que pone el líder.
- **Archivos:** `Marcos.lua` (pieza nueva y `RAID_TARGET_UPDATE`).
- **Esfuerzo:** M. **Riesgo:** **alto**.
- **Mapa ≠ Territorio:** no sé cómo esconder una marca nil secreta sin leerla.
- **Primeros principios:** sin leer el secreto, solo `SetSpriteSheetCell` y `SetAlpha*FromBoolean`.
- **Segundo orden:** un error aquí deja calaveras fantasma.
- **Inversión:** leer el secreto rompe la regla de la casa. Primero una sonda que lo intente en un marco de prueba fuera de combate.
- **Círculo de competencia:** **fuera.** No se promete sin la sonda.

---

## 8. Pruebas

| Qué | Dónde | Cómo |
|---|---|---|
| Que **falle hoy** y pase después: pares idénticos, separación mínima, nombre ≥ 3:1, nada chillón y tonos estables al entrar o salir alguien | banco | `tools/banco/prueba_177_marcos_color.lua` (C6), con los colores de clase reales como en `prueba_137b_curacion.lua:114-118` |
| Foto antes de instalar: grupo de 5, `prueba20` y una página de Curación | banco | `tools/banco/galeria177_marcos.lua` con el patrón `escena()` de `prueba_138_curacion.lua:473-560`, fondo nocturno, `SNAP`/`SNAPSHOTS` → `tools/banco/shot-177-*.png` (la corre la sesión principal, al implementar) |
| Nada cortado ni descentrado (vista previa de 5 barras, ícono de clase) | banco | `tools/banco/prueba_letras.lua` |
| Los botones de la página siguen haciendo algo | banco | `tools/banco/prueba_botones.lua` con `BANCO_PAGINAS=curacion` |
| Ver los 20 de prueba | juego | `/alfa curacion prueba20` y `prueba5` |
| Grupo y banda reales, y una mazmorra con pelea | juego | C7 en `/alfa confirmar`: que los tonos no se apaguen (clase y nombre no secretos) y que nada cambie de color a media pelea salvo quien entra |

---

## 9. Supuestos y dudas

### Supuestos (S)

- S1: dentro del juego, `C_ClassColor.GetClassColor` y `RAID_CLASS_COLORS` dan los colores de `ChrClasses.db2`.
- S2: la clase y el nombre de los compañeros de grupo o banda no llegan secretos en mazmorras ni en combate (dice la documentación; en el juego no se ha visto).
- S3: el contorno negro del nombre lo hace legible a 3:1; no se ha medido en el juego.
- S4: las composiciones de banda de 20 y 40 son ejemplos, no datos de Forever.
- S5: cada bando de Forever tiene las 9 clases. Si fueran 8, los mínimos suben a 16 pares en 20 y 80 en 40.
- S6: las maquetas se parecen a cómo dibuja el juego. No sustituyen la escena del banco ni el juego.

### Dudas para Toxic

1. En la 1.3.8 pediste «por default por clases». ¿Te gusta D, donde los de la misma clase llevan otro tono de su color, o prefieres C, donde cada quien tiene su color y la clase va en una orilla? Ver `maqueta-banda20.png`.
2. ¿Quieres que el cambio llegue a todos los que están «Por clase» (recomendado, sin migración), o que haya un botón «Déjalo como estaba» como en la 1.5.9?
3. ¿Te sirve que tu propio cuadrito tenga una orilla del color del estilo (C4), y el número del grupo arriba de cada columna en banda (C5)?
4. Cuando juegas en banda, ¿el líder usa marcas (calavera, cruz…) y te gustaría verlas en los cuadritos (C9)? Es lo más arriesgado, porque el juego las da en secreto.

---

## 10. Lo que se usó en esta carpeta (todo de solo lectura sobre el juego y el repo)

| Archivo | Para qué |
|---|---|
| `leer_curacion.py`, `leer_claves.py`, `leer_ui.py` | leer `AlfaDB` con lupa, sin escribir |
| `clases_juego.py` | leer `ChrClasses.db2` del juego instalado con `tools/casc.py` |
| `colores.py` | ΔE00, L\*C\*h, contraste WCAG, daltonismo (Machado 2009) |
| `paletas.py`, `persona.py` | paleta de C y medidas por banda |
| `nitida.py`, `nitida2.py`, `nitida3.py` (→ `nitida3.json`) | «clase nítida» (el 1.er tono) |
| `familias.py`, `tonos.py`, `tonos_b.py`, `druida.py` (→ `tonos4_final.json`; el druida corregido en `tonos4_final2.json`, la que vale) | la tabla de 4 tonos por clase (D) |
| `final_metricas.py` | la tabla comparativa de la sección 4 |
| `maqueta.py` → `maqueta-grupo5.png`, `maqueta-banda20.png`, `maqueta-banda20-deutan.png` | las maquetas para enseñarle a Toxic |

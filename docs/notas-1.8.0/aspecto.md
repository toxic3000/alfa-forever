# 1.8.0 · El aspecto: la Lya nueva, el globo con colita y la flecha en dardo

Lo que eligió Toxic el 16/12 (`opciones/B.png`, `opciones.md`): Lya en **ilustración lisa (B)**, el
**globo con colita** hacia ella y la flecha de fábrica en **dardo con huella**. Misma loba: negra,
pañoleta verde #8be04e con su rombo, ojos ámbar.

## Lo que cambió

| | Antes (1.7.9) | Ahora |
|---|---|---|
| Dibujo de Lya | pixel art de 60 × 54, filtro NEAREST | ilustración lisa de 120 × 108 (el doble de detalle), filtro LINEAR |
| Tamaños del deslizador (48 a 96, de 4 en 4) con pixeles disparejos | 12 de 13 | **0 de 13** |
| Tamaño en pantalla a 48 / 64 / 96 / 128 | 45×41 / 60×54 / 90×81 / 120×108 | el mismo |
| Poses | 10 | **14** (+ feliz, triste, comer, olfatear) |
| Cuadros en la hoja | 39 | **53** |
| Hojas de Lya en memoria (TGA 32 bits) | 2 × 1 MiB = 2 MiB | 2 × 4 MiB = **8 MiB** |
| En el zip | ~21 KiB | ~294 KiB |
| Globo | caja sin colita | colita del lado de Lya, se voltea con ella |
| Flecha de fábrica (Alfa y Clásico WoW) | cabeza de lobo | **dardo con huella** (2 × 64 KiB, ~5 KiB en el zip) |

Ningún guardián limita el peso de las texturas (`tools/texturas.py` solo revisa que existan);
`tools/empaquetar.py` avisará (solo aviso) que `Alfa_Lya` creció más de 25 %. Si pesa, el plan
(PLAN-1.8.0, «Decidido» 5) deja pasarlas a BLP DXT5 (~2 MiB las dos) en otra versión.

### Lya

- `tools/lya_hd.py --juego [carpeta]` escribe las hojas del juego: `src/Alfa_Lya/Media/lya-cuerpo.tga`
  y `lya-cuerpo-borde.tga` (1024 × 1024; cuadros de 120 × 108 cada 128 texeles, 8 por fila: el margen
  vacío evita que el filtro lineal tome al vecino) y la colita. Se niega si ORDEN no cuadra con
  `Lya.lua` o si un cuadro toca su orilla. Con carpeta deja `lya-juego-hoja.png` para revisar.
  Las 39 poses de antes salen de la geometría de `tools/lya_cuerpo.py` (las de espaldas y de frente,
  el galope con su polvo, las «z», el aullido, la salchicha, las rayitas, todo en trazos lisos);
  las nuevas: `feliz1-3` (la cola arriba que se menea, la lengua), `triste1-2` y su parpadeo
  (sentada, orejas caídas, una lágrima), `comer1-4` (la salchicha del suelo: la ve, la muerde,
  la mastica, se relame) y `olfatear1-3` (la nariz al suelo con soplidos), con `agachada()`.
- `tools/lya_cuerpo.py` ya no escribe en `src/` (es la geometría y la hoja de muestra del pixel art).
- `src/Alfa_Lya/Lya.lua`: `CW, CH, PASO, HOJA_W, HOJA_H, COLS = 120, 108, 128, 1024, 1024, 8`, ORDEN con
  los 14 cuadros nuevos al final, POSES `feliz`, `triste` (con parpadeo), `comer` (una vez),
  `olfatear`; `CARAS` feliz → `feliz`, triste → `triste`; tras una pose de una vez (o el brinco)
  queda la de su cara; comiendo no brinca. `DIBUJO_W/H` siguen en 60 × 54: el tamaño en pantalla
  no cambió en ningún valor de `lya.tamano`.
- `src/Alfa_Lya/Voz.lua` (`Vz.POSE_ACCION`): «mueve la cola» y «a toda velocidad» → `feliz`,
  «olfatea el suelo» → `olfatear`, «la devora en un segundo» → `comer`.
- Herramientas que recortaban el cuadro viejo de 60 × 54: `tools/galeria.py` (`lya_sprite`),
  `tools/manual.py` (`pose_lya`) y `tools/lya_marco.py` (la hoja de muestra).

### El globo con colita

`construirGlobo` crea `g.Colita` (BORDER 7, el relleno, del color `panel`) y `g.ColitaBorde`
(ARTWORK 1, la orilla, `lineaFuerte`), texturas `lya-colita*.tga` de 64 × 32 que se pintan a
32 × 16 px y suben 1 px sobre el borde de abajo (tapan la línea de la caja donde nace).
`UI.Acomodar` elige el lado: la esquina del globo que queda junto a Lya (`BOTTOMLEFT` → colita a
la izquierda, apuntando abajo a la izquierda; `BOTTOMRIGHT` → a la derecha, volteada con
`SetTexCoord`). Con el globo debajo de ella o en Clásico WoW (otro marco), sin colita. Son
texturas: no toman el ratón; el globo sigue con `SetMouseClickEnabled(false)`.
`UI.Colita()` (para el banco) dice el lado.

### La flecha en dardo

- `tools/flecha_dardo.py [carpeta]` escribe `motor/Alfa/Media/Nav/dardo-lya.tga` (lo que se tiñe:
  el dardo facetado y su halo) y `dardo-lya-huella.tga` (lo fijo: la huella negra y el contorno),
  128 × 128, con la forma y el acabado B de `tools/lya_hd.py`.
- `motor/Alfa/Nav/Arrow.lua`, lo mínimo (sin `local` nuevo de archivo): dos piezas `dardoLya` y
  `dardoLyaHuella`, el estilo `dardo` en `GIRAN`, `DE_CAMINO` y `ESTILOS`, `PIEL.estilo` alfa y
  classic → `"dardo"`, `PIEL.conHuella = { lobo, dardo }` (la huella del aro y su latido al
  llegar), el tinte en `tenir` (verde de lejos, color de llegada al acercarse, como el lobo) y
  `Arrow.lyaDart`/`lyaDartPaw`.
- Ajustes > Apariencia > Flecha: «La del aspecto», **«Dardo con huella»**, **«Cabeza de lobo»**
  (antes «Lobo»), «3D», «Plana». Inglés en `TextosAjustes.lua`; los 7 idiomas en
  `textos/<loc>/Alfa_1.8.0-aspecto.json`.

## Cómo se probó

- Prueba nueva `tools/banco/prueba_180_lya_aspecto.lua` (8 pasos): hojas de 1024 × 1024 de 32 bits;
  los 53 cuadros de ORDEN dentro de la hoja, no vacíos y con la orilla y el margen limpios; las 14
  poses andando con un reloj de animación de mentira (43 cuadros distintos, todos de 120 × 108
  enteros); tamaño en pantalla a 48/64/96/128 igual que antes y 0 de 13 tamaños disparejos; la
  colita a la izquierda y volteada a la derecha, sin colita en Clásico; las acciones del cuerpo
  con las poses nuevas (comer sin brincar); la flecha de fábrica en dardo (sus piezas, giradas,
  teñidas de lejos y de cerca, la huella sin teñir, se va al llegar) y la cabeza de lobo elegible;
  el ratón libre. **Falla con HEAD** (`falla_antes.py`: pasos 1, 2, 2b, 3, 4 y 5).
- `prueba_180_lya_voz.lua`, paso 6, ahora pide triste → `triste` y feliz → `feliz` (falla con HEAD).
- Sin errores: `prueba_127/128/129/130/143_lya`, `prueba_180_lya_voz`, `prueba_150_o3b_flecha`,
  `prueba_153_desuello`, `prueba_131_rutas`, `prueba_letras`, `prueba_botones` (lya y appearance;
  los 2 «SIN EFECTO» son del mapa, de antes), `revisar.py`, `humo.py`, `texturas.py`,
  `trampas.py`, `legal.py`, `globales.py`, `ajustes_vivos.py`, `latidos.py`, `claves.py`.
- Banco: `mock.lua` guarda el filtro de `SetTexture` en `_filtro`.
- Fotos: `tools/banco/galeria180_aspecto.lua` (`BANCO_FOTO_ESCALA=2`): `shot-180-lya-poses`,
  `shot-180-lya-globo`, `shot-180-lya-globo-derecha`, `shot-180-flecha-lejos`,
  `shot-180-flecha-cerca` (el banco no gira texturas: la flecha sale con la punta arriba).

## Para el coordinador (al juntar)

- `textos.py generar` (dos textos nuevos), `mapa.py` (archivos nuevos), `regresion.py --aceptar`
  si sus fotos incluyen a Lya o la flecha. `fabrica.py` avisa 1 ruta nueva que no es de este frente.
- Lo que Toxic mira en el juego: que Lya se vea lisa (sin pixeles disparejos) a 48, 64 y 96; que
  el tamaño sea el mismo que antes; que la colita salga del lado de Lya y se voltee al llevarla a
  la otra mitad de la pantalla; dar una salchicha (*la devora*: come sin brincar); la flecha verde
  con la huella y turquesa al llegar; elegir «Cabeza de lobo» y volver.

## Pendiente (no entra en esta versión)

- Bostezo y rascarse (pedido: no en esta versión); siguen con `estirarse` y `sentada`.
- Olfatear el aire (la nariz arriba): sigue con `atenta`; «mueve la cola despacito» sigue `sentada`.
- Idea: `Animo.lua` podría usar `feliz` en «contenta» y `triste` en «preocupada».
- Si las hojas pesan: BLP DXT5.

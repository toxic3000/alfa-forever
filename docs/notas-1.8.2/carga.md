# 1.8.2, frente 1: entrar y jugar sin esperas (mejoras 1, 2, 3, 4, 5 y 34)

Lo medido en el juego sale de `tools/leer_juego.py` sobre lo guardado de Toxic (solo lectura, sin nombres), del 17 al
19/12/2026. Lo del banco, de las escenas de abajo con `BANCO_FIEL=1` (reloj de verdad). Cada escena falla con la 1.8.1
(`tools/falla_antes.py --ver`) y pasa con esto.

## 1. La carga, medida de verdad · hecha

- **Qué:** todo paquete a pedido pasa por `N.CargarPaquete` (`motor/Alfa/Base/Ciclo.lua`, `B.CargarPaquete`): mide
  su `LoadAddOn` y, antes de entrar, aparta lo que se esperó al juego (`B.medidas.espera`, `esperaA`). Jugando, cada
  carga va a `N.Tarea` (`T.Carga`, hasta 24). `/alfa rendimiento` dice «antes de entrar, esperando al juego (no cuenta
  como carga)» y «paquetes que cargó jugando». `leer_juego.py` marca las entradas viejas «con la espera dentro» y
  calcula lo que cuesta cada archivo (ajuste lineal por addon).
- **KPI:** paquetes con su costo propio medidos 4 de 9 → 9 de 9 (banco). «Guias_Alianza_2 6906 ms» era la espera
  dentro: su número de verdad (< 100 ms) **solo se ve en el juego**, en la siguiente entrada con la 1.8.2.
- **Hallazgo:** al entrar en frío el juego tarda **unos 6,0 ms por archivo** que abre, casi sin importar lo que pese
  (R² 0,99 en 3 entradas); con /reload, 0,9 ms. Lo instalado abre 718 archivos al entrar: ~4,3 s solo por abrirlos.
- **Archivos:** `motor/Alfa/Base/Ciclo.lua`, `src/Alfa_Nucleo/Reloj.lua`, `Medidas.lua`, `DatosPropios.lua`,
  `DatosBotin.lua`, `src/Alfa_Rutas/Motor.lua`, `src/Alfa_Mazmorras/Datos.lua`, `src/Alfa_Recoleccion/Nodos.lua`,
  `motor/Alfa/Interfaz/Textos.lua`, `motor/Alfa/Viaje/Datos.lua`, `tools/leer_juego.py`; textos en
  `src/Alfa_Nucleo/Textos.lua` y `textos/<idioma>/Alfa_1.8.2-carga.json`.
- **Escena:** `prueba_182_carga_medida.lua`.

## 2. Alfa entra más ligero · hecha (en las herramientas; se confirma en el juego)

- **Qué:** como el costo es por archivo, `tools/juntar.py` junta los archivos de código de cada addon (3 o más) en uno
  solo, `Juntos.lua`, **solo en lo que va al juego**: `instalar.py` y `empaquetar.py` copian desde una copia juntada; el
  código fuente y `dist/` no cambian. Cada archivo de adentro corre con su nombre de siempre
  (`@Interface/AddOns/<addon>/<archivo>`), así que los errores, `/alfa errores` y las medidas dicen el mismo archivo y
  renglón; un archivo que truena no tumba a los demás. `ALFA_SIN_JUNTAR=1` instala como antes.
- **KPI:** archivos abiertos al entrar 717 → 21 (banco, `BANCO_JUNTADO=1`); en total 817 → 69 archivos de código. Con
  6 ms por archivo, la entrada en frío 4,3 s → ~0,2 s de abrir archivos más lo que tarde en compilar (lo mismo que
  antes). La meta (4,3 → 3,0 s o menos) **solo se ve en el juego**: `leer_juego.py`, «Cada archivo cuesta…».
- **Riesgos que vigilar:** (a) al cargar, la memoria sube unos MB un momento (el texto juntado y el código) hasta que el
  juego recoge la basura; (b) CurseForge podría ver raro un `loadstring` (el código va legible); (c) en el banco, lo que
  cuenta por archivo (`FUENTES_CARGADAS`, `PERFIL_CARGA`) solo sirve sin juntar.
- **Archivos:** `tools/juntar.py` (nuevo), `tools/instalar.py`, `tools/empaquetar.py`, `tools/banco/run.py`
  (`BANCO_JUNTADO`).
- **Escena:** `prueba_182_entrar_juntos.lua` (sin su cabecera abre 717 archivos y falla).

## 3. El primer cuadro al entrar · hecha

- **Qué:** las sugerencias de las bolsas (`Alfa_Bolsas/Sugerencias.lua`) y el aviso del espacio
  (`Alfa_Comodidades/EspacioBolsas.lua`) se revisan por partes (`N.EnPedazos`, 8 ms por cuadro, una a la vez): un
  respiro por bolsa y por grupo, y el primer puntaje del equipo de cada revisión en su propio cuadro. `M.Luego`
  (Bolsas.lua) es una llamada de cola: el tirón ya no sale como «temporizador Bolsas/Bolsas.lua:437» sino con quien lo
  pidió.
- **KPI (modelo del banco, 5 bolsas, 78 objetos, 66 ms de preguntas como en el juego):** el cuadro con lo de las bolsas
  37,5 ms (1.8.1, en un cuadro) → 13,4 ms al entrar (6 cuadros) y 9,5 ms al cambiar algo. En el juego eran 118 ms
  (`comodidades.bolsas`) y 35 ms (Bolsas.lua:437): **la cifra real, en el juego.**
- **Archivos:** `src/Alfa_Bolsas/Sugerencias.lua`, `src/Alfa_Bolsas/Bolsas.lua`, `src/Alfa_Comodidades/EspacioBolsas.lua`.
- **Escena:** `prueba_182_bolsas_entrar.lua`.

## 4. Fondo sin tirones · hecha

- **A, «hacer:armar» (10,1 ms en el juego):** `Alfa_Rutas/Tareas.lua` ya no supone que el siguiente trozo será como el
  último: cuenta con el más largo que ha visto (hasta la mitad del tope; lo de pedazos de antes pesa la mitad) más 1 ms
  de margen. Banco, doce trozos cortos y uno de 4 ms, tope 8: **11,2 → 6,6 ms**. La vuelta real de «¿Qué quieres
  hacer?» en el banco: el pedazo más largo 16,4 → 8,1 ms.
- **B, `mazmorras.nombresEntrar` (54-57 ms en el juego):** `Alfa_Mazmorras/Nombres.lua` repasa a los jefes sin nombre
  por partes (`Nm.AlSalirPorPartes`, 6 ms por cuadro, un respiro por jefe, empieza en el cuadro siguiente); si entras a
  pelear o a una mazmorra, lo que falte espera a la siguiente pantalla de carga. Banco, 36 jefes con el costo del
  juego: **56,0 → 6,2 ms** por cuadro (meta 25).
- **C, el catálogo de objetos (44 ms la primera vez en el juego):** `B.CargarPaquete`, dentro de un trabajo por partes
  (una página que se arma), deja el paquete solo en su cuadro: lo de antes y lo de después van en otros. Junto con la
  mejora 2 (3 archivos → 1). Banco, juntado: **17,8 → 11,8 ms** (meta 16); sin juntar, el catálogo solo eran ~24 ms.
- **Archivos:** `src/Alfa_Rutas/Tareas.lua`, `src/Alfa_Mazmorras/Nombres.lua`, `motor/Alfa/Base/Ciclo.lua`.
- **Escena:** `prueba_182_fondo.lua` (A, B y C).

## 5. La memoria que no sube · no se hizo (lo medido dice que el plan partía de algo que no pasa)

- **Precios viejos:** la poda de 30 días ya existe (`PODAR_DIAS = 30` en `Alfa_Comercio/Precios.lua`, desde la 1.2.0).
  De los 4000 precios de Toxic **ninguno pasa de 7,2 días** (la mitad, de menos de 8 horas): son el tope
  (`TOPE_OBJETOS = 4000`) lleno por las búsquedas completas en la subasta, y `M.Recortar` ya guarda primero lo de tus
  bolsas y oficios. Comercio pesa 285 KB: precios 171, recetario 44, recetas 16, sondas 9. Bajar a 150 KB obliga a
  borrar precios de hoy, justo lo que el plan pide no hacer (Inv). Opciones para Toxic: tope de 2000 (~86 KB menos) o
  guardar la fecha más corta en cada precio (~24 KB menos).
- **El Núcleo:** un día de juego del banco repetido 7 veces (`prueba_140_dia` con la memoria viva tras recoger la
  basura): 126,2 MB el primer día y luego +0,9, +0,13, +0,07, +0,05, +0,05, +0,05 MB. No hay fuga: lo que sube es lo
  que se arma una vez (las páginas que abres se hacen con el Kit, que vive en el Núcleo; los datos que se leen, con
  tope desde la 1.5.0). En el juego, 7,9 → 15-22 MB vivos al salir. Bajarlo a 10 MB pediría deshacer páginas ya
  armadas (el juego no suelta marcos).

## 34. Lo guardado, más liviano · hecha en parte

- **La copia de la limpieza:** ya se borraba sola a los **14 días** (desde la 1.5.6), no 30; se queda en 14 (lleva
  nombres de otros jugadores y pesa en cada carga). Nuevo: un aviso, **una vez**, en sus últimos 3 días, con el día y un
  botón «Regresarlos» (y `/alfa limpieza volver`), solo si guarda algo que «volver» regresa. La copia de Toxic (177 KB,
  de la 1.7.7, del 14/12) solo guarda lo de las mudanzas de Lya y de la manada, que «volver» no regresa: se va callada
  el **28/12**, como ya estaba.
- **Las historias de Lya:** solo las de los últimos 30 días (la última vez que viste la misión), también al entrar sin
  tomar misiones nuevas. Hoy Toxic no tiene ninguna de más de 19 días: no baja nada ahora; el tope de letras de la
  1.7.9 ya lo detiene en ~74 KB.
- **KPI:** 777 KB → ~600 KB cuando se vaya la copia el 28/12. Llegar a 450 necesita los 150 KB de comercio (mejora 5).
- **Archivos:** `src/Alfa_Comodidades/Limpieza.lua` (`Li.HayQueVolver`, `Li.AvisarAntes`), `src/Alfa_Lya/Historias.lua`
  (`H.DIAS`, `H.Podar`); textos en `src/Alfa_Comodidades/Textos.lua` y `textos/<idioma>/Alfa_1.8.2-carga.json`.
- **Escena:** `prueba_182_guardado.lua`.

## Lo que solo se ve en el juego

1. La entrada en frío (mejora 2): `leer_juego.py`, «Cada archivo cuesta…» y lo que tarda la entrada. Si algo sale raro,
   `ALFA_SIN_JUNTAR=1` al instalar lo deja como antes.
2. El número real de cada paquete, sin la espera (mejora 1): «Guias_Alianza_2».
3. El primer cuadro al entrar (`comodidades.bolsas`) y el fondo más largo («hacer:armar»), en «tironesE» y «fondo».
4. Abrir por primera vez «Para ti» o la Enciclopedia: el cuadro del catálogo.

## Apuntado para después (no entra sin el visto bueno de Toxic)

- Tras `BAG_UPDATE_DELAYED` otros cuatro revisan todas las bolsas por su cuenta (Candado, Abrir, Comodidades/Empieza y el
  puntaje del equipo, `Builds/Puntaje.lua`, del frente 3): 24,7 ms en el modelo, sumados. Una sola lectura serviría.
- En el banco, `N.EnPedazos` corre su primer pedazo al momento y el segundo puede caer en el mismo cuadro (el
  temporizador de 0 s corre ahí). Ver en el juego si pasa; si sí, empezar en el cuadro siguiente.
- Comercio: el tope de precios y la fecha corta (mejora 5); el recetario guardado (44 KB) frente a lo que ya traen los
  datos de Alfa.

# 1.7.2, tanda 4: menos ruido, oro y limpieza (coordinador: 36, 37, 38, 39, 40, 44 y 45)

Los otros puntos: `tanda-4-oro.md` (42, 43 y 46) y `tanda-4-herramientas.md` (47 a 50). El 41 (esconder ajustes tras
«Más») **no se hizo**: necesita el sí de Toxic.

## 36. «Lo que me perdí» guarda solo lo que todavía sirve

- **Medido** en 17 sesiones reales (`respaldos/WTF-*.zip`, 181 avisos): casi todo lo guardado ya no decía nada útil al
  leerlo («Estás descansando» ×6, «Guardé tu guía», «Lo que te tumbó» de hace horas, la misma misión tres veces).
- Cada aviso dice hasta cuándo sirve (`K.Aviso{ sirve = … }`, `N.ConVida`):
  - `false`: no se guarda (el descanso, «Guardé tu guía», una meta de pesca ya cumplida);
  - un número: segundos (la caída 10 min, un raro 10 min, un barco 2 min, el resumen de mazmorra 1 día);
  - `"clave"`: mientras lo diga `N.SirveSi(clave, fn(dato))`: se va sola cuando lo arreglas (bolsas llenas, equipo gastado,
    misiones listas, nivel nuevo, sin comida);
  - nada: una hora.
- El mismo aviso (clave y dato) es un renglón. Se repasa al abrir la lista y cada minuto (nunca más seguido de 5 s).

## 37. Tu dinero, primero

«Se vendieron N de tus subastas» lleva `primero = true` y el total: suma las ventas de varias visitas
(`N.DatosPersonaje("comercio").porCobrar`) y se quita al abrir el buzón.

Pruebas: `prueba_172_perdidos.lua` (21 líneas de falla con la 1.7.2 tanda 2).

## 38 y 39. Páginas vacías y botones sin nombre

- Vacíos sin salida: **15 → 0** (`tools/botones.py`). Los que no necesitan botón lo dicen (`sinSalida = true`, con su razón:
  una buena noticia, o la salida es la lista de al lado). Los demás llevan a llenarla: abrir tus oficios (clic seguro en el
  botón del juego, `K.AbrirJuego("oficios")` → `ProfessionMicroButton`), pescar, buscar misiones, marcar donde estás, tu ruta
  de recolección.
- La Enciclopedia decía «No encontramos nada» un momento antes de tener la lista: ahora dice que se está preparando.
- Botones sin nombre: **3 → 0**: la ✕ de las ventanas y los deslizadores dicen qué son; la flecha de una barra de
  desplazamiento y el modelo de tu ficha («Arrastra para girar» está escrito abajo) se marcan `alfaObvio`.

## 44. Avisos que ya nadie mandaba

- **19 → 0** (`tools/mensajes.py`, lista aceptada vacía). Tres eran fallas de verdad desde la 1.5.0 y se conectaron a los de
  ahora:
  - la placa de llegada de la flecha no subía de «4 de 6» a «5 de 6» si lo que juntabas no daba experiencia
    (`ALFA_GUIA_AVANCE`; `prueba_129_rutas`);
  - Mazmorras y tu ficha de clase no se enteraban de que tu equipo o tus pesos cambiaron (`ALFA_EQUIPO`);
  - la ruta corta para juntar no se rehacía al cambiar de paso (`ALFA_GUIA_PASO`).
- Fuera el reloj de arena de la flecha (solo salía con uno de esos avisos).

## 45. Ajustes sin valor de fábrica y reloj repetido

- **8 y 1 → 0** (`tools/claves.py`). Los 8 guardan dónde pusiste algo o tu orden: no tienen valor de fábrica, pero ahora lo
  dicen (`N.AjusteLibre("nav", "arrowPos", …)`) y **«Restablecer todos los ajustes» también los regresa** (antes la flecha,
  Lya, los avisos y el orden de Inicio se quedaban donde estaban). `prueba_172_limpieza.lua`.
- `bolsas.letras` es una sola función (`B.LetrasLuego`).

## Dos detalles vistos en avisos reales

- «Vamos a entregar … con **Quien recibe la misión**» → «con quien la recibe».
- «**Objeto 16110** a 1 66 c/u»: el aviso de lo barato de tu lista espera hasta 3 s a que el juego diga el nombre.

## 40. Textos más cortos

- Textos de más de 200 letras en el código: **78 → 15** (14 son pasos de `/alfa confirmar` y uno es el aviso de marcas).
  Se acortaron 63: los 46 que ve el jugador y los 17 pasos de prueba más largos.
- Los que piden permiso para compartir (mapa de la manada, hermandad, canal oculto) conservan cada dato: qué se comparte,
  por dónde va, quién podría leerlo y qué nunca se manda.
- Cambio en el código, el inglés y los 7 idiomas a la vez con `tools/renombrar_texto.py --lista`.

## La configuración inicial vuelve sola una vez (12/12, con el sí de Toxic)

- A quien no la tocaba le volvía tras cada pelea: **13 veces en 10 minutos → 2** (al entrar y una vez más).
- Si otra pelea la esconde, queda guardada en su paso, un renglón del chat dice cómo seguirla y espera a que abras Alfa. Abrirla tú
  empieza la cuenta otra vez. Si la cierras, no vuelve. Al entrar al juego sí sale mientras falte (sigue siendo obligatoria).
- `Asistente.lua` (`ui.reabrir` = "vuelve" o "basta", `ui.volvio`) y `M.AlCerrar(guardada)`. Prueba `prueba_172_configura.lua`.

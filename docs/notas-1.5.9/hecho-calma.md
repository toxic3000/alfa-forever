# Lo hecho por «calma» (1.5.9)

## Qué cambió

1. **El aullido vuelve a sonar.** Estaba mudo desde la 1.4.7. El banco ya distingue un sonido del juego de un archivo.
2. **El lobo recibe en cada entrada** (no en `/reload`), cuando ya se quitó la pantalla de carga; un clic lo salta. Lya corre y
   saluda después de él.
3. **Lo guardado al entrar ya no gotea.** Te espera en «Mientras entrabas» y con un clic en Lya. Se respetan «Cuando la llame» y
   «Tranquilo».
4. **Menos mensajes.** Alfa viene en Tranquilo: lo que no urge, uno cada 10 minutos; lo demás, a la campanita (nada se borra).
   Al actualizar también, para todos, una sola vez y con un solo mensaje: «Alfa ahora habla menos», con «Déjalo como estaba»,
   que regresa todo exacto (migración 14). La misma hora de la retrospectiva con los ajustes de Toxic: de 47 a 7 (uno es ese
   mensaje); en una cuenta nueva, 2 que saltan y 2 en el chat.
5. **«Se quedó atrás»** viene apagado.
6. **Lo de tu nivel primero** (una sola regla, `AlfaDatos.Alto`): hasta 2 niveles arriba de ti, sin élites, afuera de mazmorras y
   fuera de la tierra del otro bando; si no hay y lo puedes pescar, se pesca; si no, la criatura de menos nivel. La usan
   «Guíame», la Enciclopedia, la lista de compras y Pesca; en Recolección, las zonas de tu nivel van antes. De 58 materiales con una
   criatura de su nivel, la 1.5.8 mandaba a Toxic a 12 equivocados (Carne misteriosa, nivel 54); ahora a ninguno.
7. **«Ojo antes de salir»**: al abrir una guía, «Guíame», «Llévame» o un plan, si el destino o el camino no es de tu nivel o es del
   otro bando. Aparte del rastreador, una vez por ruta, con «Buscar otra» e «Ir de todos modos». La flecha no espera. Contrato:
   `AlfaRuta.Riesgo` / `AlfaRuta.AvisarRiesgo` (Peligro.lua). Ajuste de siempre: `rutas.peligroCamino`.
8. **«¿Cuánto ruido?»** es el único control a la vista; lo demás, con «Más».

## Qué quedó fuera

- **Las recetas de Cocina por nivel (9):** no salía chico. La guía todavía manda a Toxic a Tanaris con Cocina en 225, pero ahora lo
  avisa al abrirla. «Buscar otra» en una guía de oficio dice la verdad: a tu nivel no hay otra.
- «Guíame» todavía puede escoger un raro de tu nivel (quizá no esté ahí). Ya pasaba; no es de peligro.

## Cómo se probó

`prueba_159_calma_lobo`, `_mensajes`, `_nivel` y `_peligro`: las cuatro en 0 errores, y las cuatro fallan con el
código de la 1.5.8. Además, 183 escenas viejas que tocan estas áreas, cuentas viejas, botones de Estilo y sonido, y letras.
Escenas viejas puestas al día con lo nuevo: 133_manada, 137_anuncios, 137_momentos, 138_avisos, 143_manada, 149_c, 150_social y
156_ruido. **Nada de esto se ha visto en el juego.**

## Qué debe ver Toxic

1. Entra: se quita la pantalla, sale el lobo y **aúlla**; luego corre Lya y te saluda. Con `/reload`, nada.
2. La primera vez, un solo mensaje: «Alfa ahora habla menos». Juega media hora y dinos si todavía es mucho.
3. Abre la guía de Cocina: «Tanaris es nivel 42–50 y eres 35», una sola vez. «Llévame» a Los Humedales: nada.
4. Al Pantano de las Penas sí avisa: es de tu nivel, pero se llega por el Paso de la Muerte (54–60).

## CHANGELOG

- **El lobo te recibe cada vez que entras**, y su aullido vuelve a sonar. / **The wolf greets you every time you log in**, and its howl
  is back.
- **Alfa habla menos:** lo que no urge te espera sin saltar. Si te gustaba como antes, un clic en «Déjalo como estaba». / **Alfa talks
  less:** what isn't urgent waits for you quietly. Liked it before? One click on "Leave it as it was".
- **Primero lo de tu nivel**, y si el camino es peligroso te lo dice antes de salir. / **Your level first**, and if the way is dangerous
  it tells you before you go.

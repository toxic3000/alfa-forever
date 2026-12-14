# 1.7.7 · Lo que Toxic mira en el juego

En orden, de lo que más importa a lo que menos. Si algo no pasa así, basta con decir qué hacías y qué viste.
Al final, `/alfa confirmar` junta lo que Alfa ya pudo medir solo.

## Antes de empezar (una vez)
- `/console taintLog 1` y `/reload`. Al terminar todo: `/console taintLog 0`.

## 1. El recuadro y sus botones
1. Con una misión que pida usar un objeto, **cierra el recuadro con la ×**: el botón del objeto se va con él.
   Si tienes tecla puesta para ese botón, úsala: el objeto se usa aunque no se vea.
2. Ábrelo otra vez: el botón vuelve a la línea «Ahora».
3. **Entra a una mazmorra** con el recuadro cerrado: sale la lista de misiones del juego. Afuera no sale.
4. Dentro de la mazmorra, con el recuadro abierto y «En combate: Ocultar», **empieza una pelea**: los botones se quedan a media luz y la lista del juego **no**
   aparece en plena pelea. Al terminar, todo vuelve solo.
5. Menú «⋯» del recuadro: «Ahora no» con el objeto que empieza una misión; su brillo se calma a los 10 s.
6. **Una misión en cadena:** entrega la que seguías. El recuadro dice «La historia sigue: …»; al tomar la
   siguiente, la sigue sola y no se abre ninguna ventana.

## 2. La pestaña «Grupo» (lo más delicado)
1. Entra a un grupo: sale una vez «¿Te abro una pestaña solo para tu grupo?». Dale «Ábrela».
2. **/cast y macros:** en la pestaña «Grupo», escribe un `/cast` de un hechizo tuyo, y usa una macro, **fuera y dentro
   de una pelea**. Todo debe funcionar igual que en General, sin «Alfa se ha bloqueado…».
   Haz lo mismo **en General** después de abrir y de quitar la pestaña (Alfa toca cuál caja abre Intro).
3. Con otra pestaña a la vista, que alguien del grupo escriba: sale un número sobre «Grupo».
4. Escribe `/alfa help` en la pestaña «Grupo»: la respuesta sale ahí, no en General.
5. Clic derecho en una pestaña → «Alfa: nueva pestaña ›» → «Déjalo como estaba»: las de Alfa se van y General
   sigue igual.
6. Con `taintLog` prendido, revisa `Logs/taint.log`: no debe nombrar a Alfa.

## 3. Cuadritos del grupo
1. En un grupo con **dos de la misma clase**, cada uno lleva un tono distinto; tú, el primero de tu clase.
2. En la página de Curación, «Ver con 20»: una banda entera, nadie igual a su vecino.

## 4. Comunicación y grupo
1. **«Pedírsela»** a alguien que **no** usa Alfa: tu clic escribe en el grupo «¿Me compartes [misión]?».
2. **Terminaron juntos** con desconocidos: unos 2 min después de entregar la última misión en común sale
   «Gracias y salir». Pruébalo una vez.
3. Pasa el ratón por alguien con quien ya cazaste: «Cazaron juntos hace …».

## 5. Armar tu personaje
1. **Guerrero:** aprende un golpe nuevo con el instructor estando en una actitud. Si no quedó en tu barra, Alfa te
   ofrece ponerlo; acepta y míralo en la barra de esa actitud.
2. Cuando «Ponte esto» te ofrezca una pieza, dale **«Esta no»**: no vuelve y pasa a la siguiente.
3. Sube de nivel con algo en tus bolsas que ya te puedas poner: la tarjeta lo dice.

## 6. Las barras de acción
1. Juega un rato normal (con peleas y cambiando de actitud). Si una barra «se bugea», escribe `/alfa errores`:
   dice en qué página quedó y cuál esperaba.
2. `/alfa confirmar` → «Tus barras de acción»: debe decir que están bien después de unos 20 cambios.
3. Si vuelve a pasar: juega otro rato con **«Ocultar el seguimiento del juego» apagado** (Comodidades) y dime si
   sigue pasando.
4. Dentro de una mazmorra con el recuadro cerrado vuelve la lista del juego (Alfa la enseña y la esconde al salir):
   juega ahí una o dos peleas y mira que las barras de la derecha y la principal sigan en su lugar.

## Para cerrar
- `/alfa confirmar`: los cuatro puntos de la 1.7.7 (los botones con tu recuadro, tu pestaña de grupo, cada quien su
  tono y «Pedírsela»).
- Sal del juego normal (o `/reload`) para que se guarde lo medido.

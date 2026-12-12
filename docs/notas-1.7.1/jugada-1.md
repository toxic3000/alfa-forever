# 1.7.1 — lo que pidió Toxic tras jugarla (11/12/2026)

La 1.7.1 se instaló a las 20:00 y Toxic jugó con un compañero. Cuatro cosas, todas con prueba que falla con lo instalado
(`002aa63b`) y pasa con el arreglo. Medido en el banco; **en el juego, falta que él lo vea**.

| Pedido | Qué pasaba | Prueba | Antes → ahora (errores) |
|---|---|---|---|
| Al elegir una misión cambiaba la flecha y no el recuadro | Elegir solo ponía un destino; nadie le decía al recuadro | `prueba_171_seguida.lua` | 15 → 0 |
| Clic en la flecha: al más cercano, y seleccionarlo | El clic iba al «siguiente lugar» de una lista, sin mirar la distancia, y no seleccionaba | `prueba_171_flecha_clic.lua` | 17 → 0 |
| Misión del grupo que no se puede tomar: cuáles faltan, plan y cuenta | Alfa ofrecía «Pedírselas» con misiones que el juego iba a negar, y no decía cuáles faltaban | `prueba_171_previas.lua` | 25 → 0 |
| El mapa y las bolsas en combate | Ver abajo | `prueba_171_pelea.lua` | 13 → 0 |

## La misión que eliges (`Alfa_Rutas/Seguida.lua`)

- Una guía especial de dos pasos (lo que pide y su entrega): recuadro, flecha, mapa y `/reload` son los de siempre.
- Es de paso: una a la vez, no ocupa lugar entre tus guías y al entregarla, abandonarla o dejar de seguirla vuelve lo de antes.
- `AlSubir.lua` la trata como «sin guía» si no hay otra debajo; `Se.Antes(id)` da la de abajo.

## El clic en la flecha (`MotorFlecha.lua`, `Arrow.lua`, `Alfa_Comodidades/BlancoFlecha.lua`)

- `G.HayOtroPunto` / `alMasCercano`: primer clic, el más cercano de lo que falta; los demás, el que sigue sin repetir.
- Seleccionar a alguien solo lo puede hacer un botón seguro: `AlfaFlechaBlanco` va encima de la flecha sin dibujarse y le pasa
  todo lo del ratón. Sale solo si hay a quién seleccionar cerca (150 yd un enemigo, 60 yd alguien que habla).
- **Límite del juego:** en combate ese botón no se puede mover ni cambiar, así que se quita: ahí el clic solo mueve la flecha.
  Y `/targetexact` selecciona a quien el juego tenga a la vista con ese nombre: es por nombre, no por distancia exacta.

## El plan de las previas (`Alfa_Rutas/Previas.lua`)

- Cuatro entradas: el mensaje del juego cuando no te deja tomarla, la sugerencia del recuadro, «Lo que lleva tu grupo» en Mis
  misiones y «Lo que pide antes» en la ficha de la misión.
- `D.Faltan(qid)` (Disponible.lua) dice `ya | faltan | nivel | no | nose` y la cadena en orden, con las previas de sus previas. El
  nivel que haga falta entra como meta donde toca.
- El plan y su guía son un renglón: el recuadro dice el nombre del plan y «1 de 3 metas»; cada misión sale una vez.
- El mensaje del juego trae el título, no el número. Se busca en lo que lleva el grupo (Alfa), luego en lo que el juego sabe de
  esas personas (`C_QuestLog.IsUnitOnQuest`) y al final en la Enciclopedia.
- **El mensaje, visto en la tabla de textos de Forever** (`GlobalStrings`, leída con `casc.py`): `ERR_QUEST_PUSH_PREREQUISITE_TO_RECIPIENT_S`
  es «%s no pudo compartir la misión "%s". Primero debes completar todas las misiones requeridas.» **Sin verificar:** por dónde lo
  manda (chat del sistema o línea de errores); Alfa oye los dos. Si no llegara, quedan las otras tres entradas.
- Las misiones propias de Forever sin cadena conocida salen como `nose`: ahí no se arma plan.

## El mapa y las bolsas en combate

- **Mapa, lo que se veía:** en pelea Alfa no pedía ningún mosaico del terreno, así que el mapa quedaba en la pintura del
  continente, borrosa y con parches. Ahora los pide de 12 en 12 por cuadro (`POR_CUADRO_PELEA`, Lienzo.lua).
- **Mapa y ventanas, lo que se sentía:** una ventana armada por primera vez en pelea se quedaba con todas las teclas, porque ahí el
  juego bloquea `SetPropagateKeyboardInput`. Ahora toma el teclado hasta que la pelea termina (`K.Teclado`, Ventanas.lua).
- **Bolsas:** Alfa las trataba como protegidas y posponía casi todo hasta el final de la pelea. La plantilla de las casillas del
  juego no es protegida: se lo pregunta al juego con la primera casilla (`B.Protegidas`) y, si algún día lo fuera, en pelea
  quedan las del juego. Las casillas se crean antes de la
  primera pelea, al seleccionar a un enemigo: hacerlo al entrar pesaba 2.6 MB y lo detuvo `prueba_150_carga_entrada`.

## Qué mirar en el juego

1. En Misiones elige una: el recuadro cambia a ella; al completarla dice que la entregues; al entregarla vuelve tu guía.
2. En la zona de matar, clic en la flecha: va al más cercano y lo selecciona.
3. Con alguien del grupo que lleve una que no puedas tomar: «Hacer lo que falta» y el plan con su cuenta.
4. En pelea: abre el mapa, camina con él abierto, abre las bolsas y saquea.

## Lo que encontró la revisión completa antes de instalar

La primera corrida salió «con problemas» por lo de hoy; con esto quedó en «todo bien» (675 s), que es lo que se instaló a las 21:58:

- Las casillas de las bolsas se creaban al entrar (+2.6 MB, `prueba_150_carga_entrada`, `prueba_143_nucleo`) → al seleccionar al
  primer enemigo.
- `BlancoFlecha.lua` preguntaba por el paso en el cuadro de la entrada (`prueba_171_primera_entrada`) → 2 s después; y miraba
  quién está cerca dos veces por segundo aunque estuvieras lejos (+1 MB) → de lejos espera lo que tardarías en llegar.
- Una variable `A` en ese archivo contaba como uso del motor de antes (`sin_polestar.py`) → se llama `Fl`.

El registro de errores del juego de Toxic: nada nuevo en la 1.7.1; un bloqueo del 10/12 (1.6.1),
`AlfaKitDialogo:SetPropagateKeyboardInput()`, que es la causa de las teclas trabadas.

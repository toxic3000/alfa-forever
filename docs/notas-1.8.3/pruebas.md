# 1.8.3, frente «pruebas» (mejoras 48, 49 y 50) y cierre

## 48. Lo que nunca debe pasar, en todas las escenas: hecho
- `tools/banco/nunca.lua`: 10 reglas que corren al final de CADA escena (`PRUEBA_FIN` llama `NUNCA_FIN`): ratón (el barrido de `raton.lua`), guardado (`N.RevisarGuardado`), aviso importante sin botón ni «dónde» (`K.AvisosSinQueHacer`), avisos vivos de más, texto sin armar («%d», «nil», «table: 0x»), destino sin lugar, escala rota, fallas de Lua guardadas (`N.Errores`), bloqueos del juego y oro roto.
- Se apaga una regla en una escena que lo hace a propósito, con su razón: `-- banco: BANCO_NUNCA=aviso` (o `todas`) en su cabecera. Lo hacen las escenas que arman avisos o errores de mentira (159_calma_mensajes, 178_sin_freno, 182_entrar_juntos, 183_ruido_avisos, 1511_planes y 170_avance).
- KPI: reglas en todas las escenas 0 → 10. Salió a la vista, de verdad: el aviso «Ya puedes aprender a montar» no decía dónde verlo (ahora dice «Tu instructor de equitación») y la clave de «avisos que aprenden» quedaba con una «é» cortada, que rompía el volcado de lo guardado en 6 escenas (arreglado, ver abajo). Quedan 8 avisos importantes viejos sin botón ni «dónde» (lista `AVISOS_VIEJOS` en `nunca.lua`: Te atacan, Tienes algo por abrir, Compra una casilla del banco, Misión de escolta, Misión con tiempo, Eso ya lo tienes guardado, Saca del banco, Qué recompensa te conviene, Llévame a…): la regla falla con uno NUEVO.
- Escena: `prueba_183_nunca.lua` (le pone delante, a propósito, cada cosa; sin `NUNCA_REVISAR` falla).

## 49. Los errores escondidos, a la vista: hecho (casi todo ya estaba)
- Lo que el plan decía («no se guardan») ya no era cierto en `Buscador.lua`: `B.Error(err)` los guarda. Se agregó la fase («Buscador (fase): …») para que `/alfa errores` y `leer_juego.py` digan en qué iba.
- `tools/trampas.py`: cuarta cuenta, «escondidos»: un `x.ultimoError = …` sin `B.Error`/`N.Error`/`N.Intentar` a ocho líneas (marca 0, `prueba.py` falla si sube). KPI: 0 → 0 (ya estaba en 0; ahora lo vigila una herramienta). Sin escena propia: el camino que truena dentro de una búsqueda no se puede provocar desde el banco sin tocar el código.

## 50. El tablero de pruebas: hecho
- `tools/cobertura.py` (+ línea `TABLERO` en `prueba.py`, informativa): escribe `docs/notas-<versión>/tablero.md` con escenas por módulo (cuenta por nombre del módulo en la escena), escenas por versión, cuántas nacieron de un error del juego y cuántos errores guardó tu juego con esa versión. Autoprueba: `python -I tools/cobertura.py --prueba`.
- Botones clicados: los sigue contando `prueba_botones.lua` (1 100 por corrida); aquí solo se nombra.

## Pruebas viejas que esperaban lo de antes (el cambio fue a propósito)
- 129_nucleo (Revisar Alfa va plegado en «Más ajustes», mejora 24), 142_rutas (el menú de la flecha trae lo demás en «Más ›», 22), 148_c_mundo y 151_mapa («Tus marcadores» y «Seguirme» viven en el menú «Más» del mapa, 23), 170_plan (el plan «Mi primera montura» ahora es «Listo para el 40», 19), 159_calma_nivel (el pescadero 6807 vende la serviola: «vende» vale), 143_nucleo (Alfa_Rutas 2001 KB: techo de 2000 a 2100), 172_relojes (233 temporizadores al entrar: tope de 230 a 240), 156_forever (su misión de prueba 88756 ya es una misión real aprendida: ahora 99756).
- Raíz de seis fallas del volcado de lo guardado: la clave de `kit.aprendidos` (`tipoAviso`, `Momentos.lua`) quedaba con UTF-8 roto; ahora solo ASCII.
- 159_calma_mensajes: las líneas de `N.PorVer` (mejora 47) sumaban 2 al chat de la hora; ahora solo salen si ya abriste `/alfa confirmar` alguna vez (`d.abierto`).
- Serie 1.5.0 escenario 7 (solo, sin hermandad): sin hermandad el vacío de la manada dice «necesitas una hermandad» (texto nuevo, 7 idiomas).
- `tools/botones.json`: la flecha de la barra de desplazamiento de «Estilo y sonido» no hace nada cuando la página ya cabe.

## Macros (mejora 30): números comprobados
- Los 69 hechizos de `Macros.lua` se cotejaron con `spell_template` de VMaNGOS (`fuentes/vmangos`): el nombre y la familia (clase) coinciden en todos. Corregidos: 0. Eso comprueba que el número es el hechizo y la clase correctos en Classic; si Forever deja crear macros y si conoce cada hechizo solo se sabe en el juego (la macro que el juego no reconoce no se ofrece).

## Solo se ve en el juego
- Que la línea de `/alfa confirmar` salga solo tras abrir la lista; que «Ya puedes aprender a montar» muestre su «dónde»; el vacío de la manada sin hermandad.

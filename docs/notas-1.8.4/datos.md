# 1.8.4, frente «datos» (sin tirones, segunda vuelta)

Medido en el banco (el juego real da cifras mayores). Cada mejora tiene su escena `prueba_184_*.lua`, que falla con el código de antes (`falla_antes.py`).

## Hecho (7)

| # | Qué | KPI (de a) | Escena |
|---|---|---|---|
| 1 | Guía de un oficio al abrir su pestaña: lo vivo por zona (`Conseguir.CalentarRitmo`, `OficiosCrear.CalentarUnidad`) se calcula por pedazos, fuera de pcall | trozo sin ceder 24-28 ms a 0 (juego: 85-119 ms) | prueba_184_oficio |
| 2 | Enciclopedia > Objetos: `EtiquetasSiSe(...) or Etiquetas(...)` armaba todo en el acto | resúmenes de golpe 52 a 0; primer cuadro 35 a 14,5 ms | prueba_184_enciclopedia |
| 3 | Enciclopedia > Personajes: PNJ armados con tanda de 6 ms por cuadro (`V.TANDA_PNJ`) | PNJ de golpe: todos a 5 como mucho, 4 por cuadro | prueba_184_enciclopedia |
| 4 | `/alfa rendimiento`: cada parte de Alfa (hasta 12) con lo que creció desde que entraste (`N.Medidas.PorAddon`) | de 6 partes sin cambio a 12 con diferencia | prueba_184_memoria |
| 5 | `/alfa rendimiento` dice cuánta memoria era basura y cuánto usa ya limpia | de «Listo» a «soltó 21,3 MB… ahora usa X» | prueba_184_memoria |
| 6 | Quién pidió cada paquete cargado jugando (`B.medidas.pidio`, `cargasQuien`, resumen de sesión «(lo pidió …)») | de nada a archivo:línea | prueba_184_memoria |
| 7 | Listas de los filtros de Objetos (tipo, subtipo, ranura) armadas una vez por catálogo | 3 preguntas repetidas 2,85 ms a 0,6 ms; sin recorrer 17 700 objetos | prueba_184_enciclopedia |

## No se hizo, y por qué
- Alfa_Datos_Botin (36 ms al cargar): ya va en su propio cuadro desde 1.8.2; partirlo en paquetes toca empaquetado, legal y pruebas; no es barato.
- Paquetes cargados que nunca se abren: en el banco los del primer minuto sí se usan (Viajes, Guías, Datos, Senderos); `pidio` (mejora 6) dirá en el juego cuáles sobran.
- 21,3 MB de basura al salir: es el ritmo del recolector; el banco no da asignaciones fiables por línea. Ahora al menos se mide (mejora 5).
- BotinZona cuadro 2 (17-18 ms, `Valor.lua`/`Precios.lua`), `Abrir pnj 11520` (36 ms), `Abrir objeto 2589` (31 ms): candidatos para la siguiente; el costo es construcción de la ficha y cálculo de valor por objeto.

## Hallazgo ajeno (frente «momentos»)
`Medidas.lua` hace `collectgarbage("collect")` en el primer PLAYER_ENTERING_WORLD que no es el inicial (54 ms en banco): probable origen de los «PEW #25 157/56/44 ms» del juego.

## Solo se ve en el juego
Los ms reales de Encantamiento y Objetos; qué paquetes se cargan sin abrirlos (`/alfa rendimiento` tras jugar, línea de la sesión); cuánta basura suelta `/alfa rendimiento` en una sesión larga.

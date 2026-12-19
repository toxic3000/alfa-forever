# 1.8.2, frente visual (mejoras 6, 9, 11, 35 y 37)

Escenas: `tools/banco/prueba_182_{parati_recuadro,tecla_paso,puedo_con,cuenta_hoy,boton_curar}.lua`. Las cinco fallan con HEAD (`tools/falla_antes.py`) y pasan ahora.

## 6. «Para ti» donde ya miras
- `ParaTi.lua`: `Pt.Mejores(n)` (las primeras de cada filtro, sin repetir: es la MISMA lista de la pestaña), `Pt.Resumen`, `Pt.IrDe`, `Pt.Titulo` (movido de VistaParaTi).
- `Rastreador.lua`: `Rs.SinPasoCerca` (sin paso vivo, guía terminada o viaje de más de `Rs.PASO_LEJOS` = 10 min) y `Rs.AvisoParaTi`: una sola línea «Para ti: <título> · niveles · minutos» con «Ir» (cambia lo que sigues, como en la pestaña). Va al final de la cascada: reemplaza la sugerencia, no se suma.
- Mis misiones (`Pagina.lua`): sección «Para ti» con las tres primeras y «Ver todo».
- Límite: al terminar la guía, el aviso de «siguiente guía» ocupa el lugar; «Para ti» sale solo si ese aviso no hay. Si cierras una sugerencia con la X y no hay paso cerca, «Para ti» toma su lugar (por eso `prueba_170_recuadro` pone `Rs.PASO_LEJOS = 1e9`).
- El ícono es `ic-descubrir` (la ★ puede faltar en la letra del juego).

## 9. Una tecla para el paso
- `Botones.lua`: `Bt.OfertaTecla/PonerTecla/RespondioTecla`, teclas candidatas `Bt.TECLAS_LIBRES` (solo las que `GetBindingAction` dice vacías). Una vez; se calla con «Usar esa», «Otra» o la X (`teclaPasoRespuesta`, de la cuenta). No sale si ya hay tecla en un botón del paso, ni en pelea. «Usar esa» pone `SetBinding` + `SaveBindings` con `N.FueraDeCombate`. «Otra» abre `AlfaBienvenida.Teclas`.
- `Rs.AvisoTecla` en `Rastreador.lua`.

## 11. ¿Puedo con esto?
- No hay posición del enemigo en el juego (`UnitPosition` solo del grupo). «Cerca de él» = cercanía EN PANTALLA de las placas de nombre de enemigos (`C_NamePlate`), dentro de `Pc.RADIO` (0,18 de la altura de pantalla) de la placa del objetivo. La línea lo dice así; no habla de yardas.
- `src/Alfa_Combate/PuedoCon.lua`: pesos por nivel (1 + 0,25 por nivel de diferencia, élite ×2, calavera +10), aguante `Pc.AGUANTE` (2,2, más con grupo). Línea «Va solo» (gris) o «Cerca de él: 3 (nivel 36-38) · peligroso» (rojo). Nunca dice «fácil». Fuera de pelea, ajuste `combate.puedoCon` (prendido; en Combate). Un enemigo con nivel secreto cuenta sin nivel; con «puede atacarse» secreto no se cuenta; ambos se anotan en la sonda (`puedoCon.secretos`). Va primero en `B.ORDEN_GLOBO`.
- Solo el juego dirá si 0,18 y 2,2 son buenos números; ajustar `Pc.RADIO` y `Pc.AGUANTE`. Unidades detrás del objetivo en la misma línea de vista inflan la cuenta.

## 35. «Cómo voy» en Inicio
- `Portada.lua`: `Po.Vamos()` (hasta `Po.MAX_VAMOS` = 3) y `armarVamos`, debajo de `P.saludo` (la franja del lobo no se toca). Descansado (de `Subir.Datos`), montura (de `Montura.Renglon`, con `Mo.Corto` para una línea) y entrenador (de `Rec.Entrenar`, «Llévame» → `Rec.IrA("class")`). La montura salió de `Po.Urgentes` (nada repetido). Filas de 20 px; con las tres a la vez la portada puede bajar unos píxeles.
- `prueba_179_interfaz_portada` leída de `Po.Vamos`.

## 37. Botón para curarte
- `Comida.lua`: `Co.MejorCurar()` (poción mejor que puedes usar, antes que venda; sin piedras de salud) a partir de la misma cuenta `Co.Contar` (un solo escaneo). `AlfaInicio.MejorCurar`.
- `Botones.lua`: `AlfaHealButton` (`orden[5]`, ajuste `qol.healButton`), atributos solo fuera de pelea (`ponerObjeto` en `N.FueraDeCombate`), oculto si no llevas nada; tecla `CLICK AlfaHealButton:LeftButton` (Bindings.xml, Teclas.lua, `ATAJOS_FIJOS`, atajos del paso).

## Textos y herramientas
`textos/<7 idiomas>/Alfa_1.8.2-visual.json` + `textos.py generar`. `fabrica.py --aceptar` (nuevos `qol.healButton`, `combate.puedoCon`), `indice_ajustes.py`.

## Solo se ve en el juego
Radio y aguante de «¿Puedo con esto?», que `GetBindingAction` responda como el banco, el ancho de cinco botones en el recuadro, el botón de curar usado en pelea con su tecla.

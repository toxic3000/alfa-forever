# 1.4.8 — integración de los siete paquetes

Lo que falló en `tools/prueba.py` con todo junto y cómo quedó. Regla: primero
se busca un error de verdad; una prueba solo se cambia si lo nuevo es correcto
y ella revisaba un detalle de cómo se hacía (y aquí se dice por qué).

## 1. `prueba_138_candado` pasos 3-4: se vendía lo que tiene candado — ERROR DE VERDAD

La venta sola pasó del motor a `Alfa_Comodidades` (`Mercader.lua`, `Ca.Protegido`).
El candado de Bolsas (`Candado.lua`) solo envolvía `A.QoL.Marks.Protected` (la regla
del motor), así que la venta propia de Alfa vendía la garra gris con candado.
Arreglo: `Candado.lua` se registra con `AlfaComodidades.Proteger("candado", ...)`
(`Cd.ProtegerEnComodidades`). Alfa_Comodidades carga después de Bolsas: si aún
no existe, se registra en su `ADDON_LOADED` y, por si acaso, en `PLAYER_LOGIN`.
La prueba no se tocó.

## 2. `prueba_143_comercio` paso 51: «Vender y reparar» — prueba vieja + un error de verdad

Lo que debe pasar (comentarios de `Grises.lua` y la 1.4.3): con la venta/reparación
solas apagadas (`qol.sellJunk`, `qol.autoRepair`) Grises ofrece el botón y nada pasa
sin tu clic; prendidas, Alfa lo hace solo y Grises no ofrece nada.
- La prueba «apagaba» la venta sola tapando `A.QoL.On` del motor. Desde la 1.4.8
  quien vende es Alfa y Grises pregunta a `AlfaComodidades.On` (el mismo ajuste):
  tapar el motor ya no apaga nada. **Prueba cambiada:** ahora apaga los ajustes de
  verdad (`A.Set("qol.sellJunk"/"qol.autoRepair", false)` y luego `nil`), que vale
  para el motor y para Alfa. Lo que revisa (oferta, nada sin clic, resumen, nada
  ofrecido con la venta sola prendida) es igual.
- **Error de verdad que salió:** `AlfaComodidades.BasuraEn` era
  `Me and Me.Basura(...)`: el `and` deja solo el primer valor (la trampa de la 1.4.3)
  y el precio llegaba `nil`. Ahora devuelve los tres valores (`Calidad.lua`).
- `Grises.lua` usa ahora la regla propia (`AlfaComodidades.BasuraEn`, la misma de la
  venta sola: candado, marcas, misiones, guía) y el motor solo sin Alfa_Comodidades.

## 3. `prueba_137_mundo` paso 186 (botín del grupo) — prueba por puentear

`Mazmorras/BotinGrupo.lua` pregunta «¿dentro de una instancia?» con
`N.Cliente.EnInstancia` (correcto). La prueba solo tapaba `A.Compat.IsInInstance`.
Puente 1.4.8: también tapa `AlfaNucleo.Cliente.EnInstancia`. El módulo no cambió.

## 4. `prueba_137c_personaje` paso 6: «sin mejoras salió la píldora de mejora» — prueba vieja

Bolsas ahora pide las flechas de mejora a `N.Equipo.Flecha` (Alfa_Builds/Puntaje.lua).
En el banco el Gear del motor nunca cargó (`A.Gear` es nil), así que antes nada era
mejora. `N.Equipo` sí funciona: la «Espada del oso» de la bolsa llena tu mano vacía
(`LlenaHueco`: `vacia`, `ahora`, 0 puntos), igual que haría el `FillsEmptySlot` del
motor. Lo nuevo es correcto. **Prueba cambiada:** la escena es la de «sin mejoras»,
así que tapa `AlfaNucleo.Equipo.Flecha` (nada es mejora) durante el paso y lo
devuelve al final; lo demás del paso (con `alfaMejoras = 1` salen las dos píldoras) igual.

## 5. `galeria142` (esMX y esES): no salía «¡Lista para entregar!» — galería por puentear

`Rutas/ListaAviso.lua` lee el diario con `N.Cliente` (`MisionesDelDiario`,
`ListaParaEntregar`, `TituloMision` en `Base.lua`). La galería solo tapaba el
`Compat` del motor. Puente 1.4.8: tapa también esos nombres de `AlfaNucleo.Cliente`
con las mismas respuestas.

## Lo demás de `prueba.py`

- RESTRINGIDAS: tres usos nuevos, revisados y anotados en `tools/restringidas.json`:
  `motor/Alfa/Base/Cliente.lua` `C_Map.OpenWorldMap` (`Cl.AbrirMapa`: nunca en combate
  ni con mando, en pcall, desde botones) y los dos `SetPropagateKeyboardInput` del
  asistente en `Kit/Plantillas.lua` (solo fuera de combate).
- MAPA: `docs/MAPA.md` atrasado; `python -I tools/mapa.py` lo reescribió.

## Medidas

- `sin_polestar.py --contar`: 5286 (igual que lo aceptado).
- `fabrica.py`: 926 rutas, 0 cambiadas.

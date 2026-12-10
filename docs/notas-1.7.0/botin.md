# Frente D: el botín de cada criatura (10/12/2026)

Pedido: «muéstrame un cerdo y dime: este cerdo puede soltar estos ítems con porcentajes y todas las
posibilidades». Plan: `docs/PLAN-1.7.0.md`, filas D1-D4.

## Qué quedó

| Pieza | Dónde | Qué hace |
|---|---|---|
| Armador | `tools/botin.py` | Arma `src/Alfa_Datos_Botin/` desde VMaNGOS (y CMaNGOS para lo que VMaNGOS no trae). Reusa las cuentas de `tools/datos.py` (grupos, referencias, `veces`), sin volver a correr `datos.py` |
| Guardián | `tools/botin.py --revisar` (línea BOTIN de `prueba.py`) | Forma de cada línea, ids en orden, % entre 0 y 100, cuántos 1-255, mínimo 4 000 criaturas, `.toc`, licencias, el formato que lee `DatosBotin.lua` y, con las bases en disco, que el paquete esté al día |
| Paquete | `src/Alfa_Datos_Botin/` (LoadOnDemand) | `Botin.lua` (643 KB), `.toc`, `LEEME.md` y las tres licencias |
| Lector | `src/Alfa_Nucleo/DatosBotin.lua` | `AD.CargarBotin`, `AD.ConBotin(clave, fn)`, `AD.BotinListo`, `AD.MotivoBotin`, `AD.ActivarBotin`, `AD.SueltaDe(npc)`, `AD.SueltaConLoVisto(npc)`, `AD.PctBotin(o)` |
| Base | `src/Alfa_Nucleo/DatosPropios.lua` | `AD.EsquemaDe`, `AD.HayTipo`, `AD.Linea`, `AD.PAQUETE_DE` (para que `AD.Ids`/`AD.Cuantos` carguen el paquete de su tipo) y los `esquema_*` de paquetes nuevos |
| Aprendido | `src/Alfa_Nucleo/Aprende.lua` (`Ap.AlBotin`) | El botín se cuenta también dentro de mazmorras y en combate; el lugar y la piel, solo fuera de las dos. Una ventana con algo secreto no cuenta nada |

Registrado en `tools/empaquetar.py` (`A_PEDIDO`), `tools/legal.py` (avisos y `TERCEROS`; huellas
anotadas), `CREDITOS.md` (lo escribe `legal.py --creditos`), `Diagnostico.lua` (`DATOS_PROPIOS`) y
`serie150_rendimiento.lua` (no carga al entrar).

Rehacerlo: `python -I tools/botin.py` (unos 11 s, con las bases de `tools/fuentes.py` en disco) y luego
`python -I tools/legal.py --huellas` (la huella de `Botin.lua` va en `tools/huellas.json`). Si cambia lo
que se lee, sube `ESQUEMA_BOTIN` en `tools/botin.py` y `AD.ESQUEMA_BOTIN` en `DatosBotin.lua` juntos.

## El formato (esquema 1)

Una línea por criatura: `id<TAB>objetos;cuántos;del mundo;oro;desuello;robo`.

- **objetos**: `id,%` de 1 % para arriba, los de misión (% negativo) y los raros propios (verdes o
  mejores que sueltan 40 criaturas o menos, desde 0,05 %). De más probable a menos, hasta 40.
- **cuántos**: `id,mín,máx` solo de los que dejan más de uno.
- **del mundo**: `calidad,%,nivel mín,nivel máx`: lo que sueltan casi todas (referencias de más de 20
  objetos u objetos de más de 40 criaturas), sumado por calidad. El % es «cuántos por cada 100 muertes».
- **oro**: `mín,máx` en cobre. **desuello** y **robo**: `id,%`.

## Medidas

| Qué | Antes | Ahora |
|---|---|---|
| Criaturas con su botín completo | 253 jefes | **4 611** (4 373 de VMaNGOS + 238 de CMaNGOS) |
| Objetos listados | — | 39 234 |
| Con oro / con piel / con robo | — | 3 126 / 943 / 1 562 |
| Texto del paquete | — | 643 KB |
| Cargarlo (banco) | — | 4 ms, 642 KB que se quedan |
| Leer una criatura (banco) | — | 0,03 ms |
| VMaNGOS y CMaNGOS coinciden (±25 %) | sin medir | 91 % (27 122 de 29 807 objetos de 1 % o más) |
| Grupos de la base que pasan de 100 % | sin medir | 28 en VMaNGOS (se usan como vienen) |

Ejemplo, el Jabalí colmillo de piedra (113): carne 75,8 %, colmillo 27,3 %, crin 18,1 %; de todo el
mundo, grises 1,4 % (nivel 1-10) y verdes 1,2 % (7-15); piel: cuero 60,7 %, cuero ligero 39,3 %.

## Decisiones

- **Una herramienta aparte**, no `datos.py`: correr `datos.py` entero vuelve a escribir los 10 MB de
  `Alfa_Datos`, y ese riesgo no hacía falta para un paquete nuevo.
- **No se suelta a los 300 s** (D4 decía que sí): en memoria pesa 642 KB y leerlo otra vez cuesta más
  que tenerlo. El tope que se revisa es 1,5 MB.
- **Lo aprendido también en combate** (D3 decía «fuera de combate»): son unas 40 escrituras en una
  tabla, no se manda nada a la Red (`b` no va en `ACEPTA` de `Alfa_Manada/Aprende.lua`) y lo secreto
  corta la ventana entera. En las mazmorras casi siempre se saquea con la pelea encima.
- **Los % son de servidores de la comunidad**: quien los enseñe debe decir «aprox.» y, al lado, lo que
  viste tú (`AD.SueltaConLoVisto`; tu % manda con 10 cuerpos o más, como `Ap.BOTIN_SEGURO`).

## Pruebas

- `tools/banco/prueba_170_botin_datos.lua` (9 pasos): falla con HEAD (`tools/falla_antes.py`); el paso
  D3 falla con el `Aprende.lua` de antes (4 errores).
- `tools/banco/prueba_147_aprende.lua`: la regla nueva (botín sí dentro de una instancia; lugar, no).

## Lo que sigue (no se hizo aquí)

- **M7/M8 (interfaz):** la ficha de una criatura, su cuadro y `/alfa botin` leen `AD.SueltaConLoVisto`
  con `AD.ConBotin`. La Enciclopedia sigue con `AD.LoQueSuelta` (la lista al revés) para sus índices:
  pasarla al paquete nuevo es parte de M7.
- **E10 («Hacer oro»):** sumar el botín completo al precio de la subasta.
- **Lo aprendido de Forever en el paquete:** `tools/aprende.py` podría pasar el botín aprendido de las
  criaturas ≥ 200000 a `tools/botin.py`, como ya hace con misiones y PNJ.

# Los tipos de la Red de La Jauría

Lo arma `python -I tools/red.py` desde el código (no se edita a mano). Cada mensaje de la Red
(`src/Alfa_Manada/Red.lua`, prefijo `AlfaManada`) es `1<letra>|...`. Una letra nueva: elige una
libre de abajo, regístrala con `AlfaManada.Red.Escuchar(letra, fn, libre)` (o `M.Red.Oyentes[letra]`
dentro de La Jauría) y vuelve a correr esta herramienta. `tools/prueba.py` falla si una letra se repite.

(Sin números de línea a propósito: así el documento solo cambia cuando cambia una letra.)

| Letra | Archivo | Cómo |
|---|---|---|
| `A` | `src/Alfa_Manada/Llamado.lua` | oyente |
| `a` | `src/Alfa_Manada/Mentor.lua` | oyente |
| `B` | `src/Alfa_Manada/Llamado.lua` | oyente |
| `b` | `src/Alfa_Manada/Tablon.lua` | oyente |
| `C` | `src/Alfa_Manada/Cita.lua` | oyente |
| `D` | `src/Alfa_Manada/Cita.lua` | oyente |
| `E` | `src/Alfa_Manada/Logros.lua` | oyente |
| `e` | `src/Alfa_Manada/Encargos.lua` | oyente, libre |
| `F` | `src/Alfa_Manada/Logros.lua` | oyente |
| `f` | `src/Alfa_Comercio/RecetasManada.lua` | Escuchar |
| `G` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `g` | `src/Alfa_Manada/Aprende.lua` | oyente, libre |
| `H` | `src/Alfa_Manada/Red.lua` | propio de la Red |
| `h` | `src/Alfa_Manada/Ficha.lua` | oyente |
| `i` | `src/Alfa_Manada/Botin.lua` | oyente |
| `J` | `src/Alfa_Manada/Red.lua` | propio de la Red |
| `K` | `src/Alfa_Manada/Red.lua` | propio de la Red |
| `k` | `src/Alfa_Manada/Censo.lua` | Escuchar |
| `L` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `M` | `src/Alfa_Manada/Juntos.lua` | oyente |
| `m` | `src/Alfa_Manada/Buscador.lua` | oyente |
| `N` | `src/Alfa_Manada/Notas.lua` | oyente |
| `n` | `src/Alfa_Manada/Buscador.lua` | oyente |
| `O` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `P` | `src/Alfa_Manada/Red.lua` | propio de la Red |
| `p` | `src/Alfa_Pesca/Jauria.lua` | Escuchar |
| `Q` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `R` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `r` | `src/Alfa_Manada/Compartir.lua` | oyente |
| `S` | `src/Alfa_Manada/Logros.lua` | oyente |
| `T` | `src/Alfa_Manada/Reloj.lua` | oyente |
| `t` | `src/Alfa_Mundo/Horarios.lua` | Escuchar |
| `U` | `src/Alfa_Manada/QuienTiene.lua` | oyente |
| `V` | `src/Alfa_Manada/Guaridas.lua` | oyente |
| `v` | `src/Alfa_Manada/Viajes.lua` | oyente, libre |
| `W` | `src/Alfa_Manada/QuienTiene.lua` | oyente |
| `X` | `src/Alfa_Manada/Red.lua` | propio de la Red |
| `Y` | `src/Alfa_Lya/EnGrupo.lua` | Escuchar |
| `z` | `src/Alfa_Manada/Ignorados.lua` | oyente, libre |

**Libres (12):** `I` `Z` `c` `d` `j` `l` `o` `s` `u` `w` `x` `y`

**Reservadas (sin oyente a propósito, no se usan):** `q` (tools/banco/prueba_140_social.lua: el «tipo que no se conoce» (debe seguir sin oyente))

Notas: `1Y` es de Lya (`src/Alfa_Lya/EnGrupo.lua`, por susurro). Los mensajes de grupo de Rutas
(`3S/3W/3P`, `Alfa_Rutas/RutaGrupo.lua`) y los de Lya en el grupo van por otro prefijo y no cuentan aquí.

`1g` (Alfa aprende Forever, `src/Alfa_Manada/Aprende.lua`) lleva un subtipo: `1g|<subtipo>|...`.
Los de hoy: `b` `c` `e` `j` `k` `m` `o` `p` `q` `v` `w` `z`. Desde la 1.5.7, `e` es la entrada de una mazmorra
de Forever: `1g|e|<mapa>|<plano>|<x>|<y>` (la comparte quien la vio desde fuera, nunca desde dentro).

"""La tabla de mosaicos del terreno del mapa de Alfa (src/Alfa_Mundo/TerrenoDatos.lua).

El estilo «terreno» del mapa de Alfa (de fábrica, como en la 1.4.6) dibuja los mosaicos del
minimapa del propio cliente, por su fileID. Qué mosaico (columna, fila de la rejilla de 64 x 64)
tiene cada continente y su fileID viene de TerrainWorldMap v2.4.0, de Dramacydal (MIT,
src/Alfa_Mundo/LICENSE-TerrainWorldMap.txt): su archivo Data_Forever/mapdata_tiles_continents.lua,
tablas Twm_TileFileID["Kalimdor"] y ["Azeroth"] (generadas por su scripts/parse_wdt.js desde los
WDT del cliente 1.60.1). Solo se guardan números; las imágenes son las del cliente.

Uso (desde la raíz):
  python -I tools/terreno.py                       revisa TerrenoDatos.lua (de fábrica)
  python -I tools/terreno.py --desde <archivo>     lo escribe de nuevo desde ese archivo de
                                                    TerrainWorldMap (para otra versión del cliente)

Formato propio (el de la 1.4.6): M.TERRENO[uiMapID] = { col, fila, n, fileID, ... }, de cuatro
en cuatro: n mosaicos seguidos de la columna col desde la fila fila, con fileID consecutivos
(mapCC_FF = col CC, fila FF). 1414 = Kalimdor, 1415 = Reinos del Este (Azeroth en el cliente).
El mapa 2991 de TerrainWorldMap no se incluye (no está en el mapa del mundo 947).

La revisión: cada continente con sus mosaicos (988 y 736 en el cliente 1.60.1), ninguno repetido
ni fuera de la rejilla, y el archivo igual, byte por byte, a lo que escribe este programa con sus
mismos datos (así una edición a mano se nota). Después de escribirlo: python -I tools/legal.py --huellas.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DATOS = RAIZ / "src" / "Alfa_Mundo" / "TerrenoDatos.lua"
CONTINENTES = [(1414, "Kalimdor", "Kalimdor"), (1415, "Azeroth", "Reinos del Este")]
ESPERADOS = {1414: 988, 1415: 736}   # cliente 1.60.1
POR_LINEA = 6

CABECERA = (
    "-- Alfa - Mundo: qué mosaicos del minimapa tiene cada continente (datos).\n"
    "-- GENERADO desde TerrainWorldMap (MIT, Dramacydal; LICENSE-TerrainWorldMap.txt),\n"
    "-- Data_Forever/mapdata_tiles_continents.lua (Twm_TileFileID), pasado a un\n"
    "-- formato propio y compacto (ver VENDOR.md). No se edita a mano.\n"
    "--\n"
    "-- M.TERRENO[uiMapID del continente] = { col, fila, n, fileID, ... }: de cuatro\n"
    "-- en cuatro, una racha de n mosaicos de la columna col desde la fila fila,\n"
    "-- cuyos fileID siguen de uno en uno (mapCC_FF = col CC, fila FF).\n"
    "local _, M = ...\n"
    "\n"
    "M.TERRENO = {\n"
)


def rachas(mosaicos: dict) -> list:
    """{(col, fila): fileID} -> [(col, fila, n, fileID), ...] en orden de columna y fila."""
    out = []
    for col, fila in sorted(mosaicos):
        fid = mosaicos[(col, fila)]
        if out:
            c, f, n, f0 = out[-1]
            if c == col and f + n == fila and f0 + n == fid:
                out[-1] = (c, f, n + 1, f0)
                continue
        out.append((col, fila, 1, fid))
    return out


def escribir_lua(tablas: dict) -> str:
    texto = CABECERA
    for cont, _, nombre in CONTINENTES:
        mos = tablas.get(cont) or {}
        rs = rachas(mos)
        texto += f"\t[{cont}] = {{ -- {nombre}: {len(mos)} mosaicos\n"
        for i in range(0, len(rs), POR_LINEA):
            texto += "\t\t" + " ".join(f"{c},{f},{n},{fid}," for c, f, n, fid in rs[i:i + POR_LINEA]) + "\n"
        texto += "\t},\n"
    return texto + "}\n"


def leer_lua(texto: str) -> dict:
    """TerrenoDatos.lua -> {cont: {(col, fila): fileID}}"""
    out = {}
    for m in re.finditer(r"\[(\d+)\]\s*=\s*\{[^\n]*\n(.*?)\n\t\}", texto, re.S):
        cont = int(m.group(1))
        nums = [int(x) for x in re.findall(r"\d+", m.group(2))]
        if len(nums) % 4:
            raise ValueError(f"el continente {cont} no viene de cuatro en cuatro")
        mos = {}
        for i in range(0, len(nums), 4):
            col, fila, n, fid = nums[i:i + 4]
            for j in range(n):
                if (col, fila + j) in mos:
                    raise ValueError(f"el mosaico {col}_{fila + j} de {cont} está dos veces")
                mos[(col, fila + j)] = fid + j
        out[cont] = mos
    return out


def _bloque(texto: str, clave: str):
    """El cuerpo de la tabla `clave` (["Kalimdor"] = { ... }), contando llaves."""
    m = re.search(r'\[\s*"' + re.escape(clave) + r'"\s*\]\s*=\s*\{', texto)
    if not m:
        return None
    i, nivel = m.end(), 1
    while i < len(texto) and nivel:
        nivel += {"{": 1, "}": -1}.get(texto[i], 0)
        i += 1
    return texto[m.end():i - 1]


def leer_twm(ruta: pathlib.Path) -> dict:
    """mapdata_tiles_continents.lua de TerrainWorldMap -> {cont: {(col, fila): fileID}}.
    Acepta las llaves como "mapCC_FF", "CC_FF" o [CC][FF] (lo que la tabla nombre col_fila)."""
    texto = ruta.read_text(encoding="utf-8", errors="replace")
    out = {}
    for cont, clave, _ in CONTINENTES:
        cuerpo = _bloque(texto, clave)
        if cuerpo is None:
            raise ValueError(f"no encontré Twm_TileFileID[\"{clave}\"] en {ruta}")
        mos = {}
        for m in re.finditer(r'(?:map)?(\d{1,2})_(\d{1,2})"?\s*\]?\s*=\s*(\d+)', cuerpo):
            mos[(int(m.group(1)), int(m.group(2)))] = int(m.group(3))
        if not mos:
            for m in re.finditer(r"\[\s*(\d{1,2})\s*\]\s*=\s*\{([^{}]*)\}", cuerpo):
                for f in re.finditer(r"\[\s*(\d{1,2})\s*\]\s*=\s*(\d+)", m.group(2)):
                    mos[(int(m.group(1)), int(f.group(1)))] = int(f.group(2))
        out[cont] = mos
    return out


def revisar(tablas: dict, texto: str) -> list:
    malos = []
    for cont, _, nombre in CONTINENTES:
        mos = tablas.get(cont)
        if not mos:
            malos.append(f"falta {nombre} ({cont})")
            continue
        if len(mos) != ESPERADOS[cont]:
            malos.append(f"{nombre}: {len(mos)} mosaicos (el cliente 1.60.1 tiene {ESPERADOS[cont]})")
        fuera = [k for k in mos if not (0 <= k[0] < 64 and 0 <= k[1] < 64)]
        if fuera:
            malos.append(f"{nombre}: {len(fuera)} mosaicos fuera de la rejilla de 64 x 64")
        if any(v <= 0 for v in mos.values()):
            malos.append(f"{nombre}: un fileID que no es positivo")
    if texto is not None and texto.replace("\r\n", "\n") != escribir_lua(tablas):
        malos.append("TerrenoDatos.lua no es lo que escribe tools/terreno.py con sus datos (¿se editó a mano?)")
    return malos


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--desde" in sys.argv:
        i = sys.argv.index("--desde")
        if i + 1 >= len(sys.argv):
            print("uso: python -I tools/terreno.py --desde <mapdata_tiles_continents.lua>")
            return 2
        tablas = leer_twm(pathlib.Path(sys.argv[i + 1]))
        malos = revisar(tablas, None)
        for m in malos:
            print("TERRENO", m)
        if any("falta" in m for m in malos):
            return 1
        DATOS.write_bytes(escribir_lua(tablas).encode("utf-8"))
        print(f"TERRENO: {DATOS.relative_to(RAIZ)} escrito ({', '.join(f'{c}: {len(tablas[c])}' for c, _, _ in CONTINENTES)}); "
              "corre python -I tools/legal.py --huellas")
        return 0
    if not DATOS.exists():
        print(f"TERRENO: falta {DATOS.relative_to(RAIZ)}")
        return 1
    texto = DATOS.read_bytes().decode("utf-8")
    try:
        tablas = leer_lua(texto)
    except ValueError as e:
        print("TERRENO", e)
        return 1
    malos = revisar(tablas, texto)
    for m in malos:
        print("TERRENO", m)
    print(f"TERRENO: {sum(len(t) for t in tablas.values())} mosaicos en {len(tablas)} continentes; {len(malos)} problemas")
    return 1 if malos else 0


if __name__ == "__main__":
    sys.exit(main())

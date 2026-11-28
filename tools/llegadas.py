"""En qué versión llegó cada ajuste (1.4.3, mejora 99): python -I tools/llegadas.py

1. Corre tools/banco/llegadas.lua (con ALFA_DIST, después de tools/build.py)
   para saber todos los ajustes de fábrica de ahora.
2. Para cada versión publicada desde la 1.3.1 (sus etiquetas vX.Y.Z), mira si
   el código de esa versión (src/, motor/ y tools/parches.py) ya nombraba
   todas las partes del ajuste después de la primera («viajeCompacto» de
   «nav.viajeCompacto»). La primera versión que las nombra es la suya; lo que
   ya estaba en la 1.3.0 no se anota (es de antes), y lo que ninguna nombraba
   llegó en la versión de ahora (tools/alfa.json).
3. Escribe src/Alfa_Nucleo/Llegadas.lua (N.LLEGADAS), que lee N.LlegoEn.

Se corre al cerrar cada versión (antes de empaquetar), como tools/mapa.py.
Polestar (upstream/) no cambia desde antes de la 1.3.0: sus palabras cuentan
como de antes. Solo lee git (git ls-tree / git cat-file): no cambia nada del repositorio.
"""
import json
import os
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
DESDE = (1, 3, 0)
SALIDA = RAIZ / "src" / "Alfa_Nucleo" / "Llegadas.lua"
TOKEN = re.compile(rb"[A-Za-z_][A-Za-z0-9_]*")


def git(*args, entrada=None) -> bytes:
    return subprocess.run(["git", *args], cwd=RAIZ, input=entrada, capture_output=True, check=True).stdout


def etiquetas() -> list:
    out = []
    for t in git("tag").decode().split():
        m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", t)
        if m:
            v = tuple(int(x) for x in m.groups())
            if v >= DESDE:
                out.append((v, t))
    return sorted(out)


def cuenta(ruta: str) -> bool:
    return (ruta.startswith(("src/", "motor/")) and ruta.endswith(".lua") and "/Idiomas/" not in ruta
            and not ruta.endswith("/Llegadas.lua")) or ruta == "tools/parches.py"


def palabras_de(tag: str, cache: dict) -> set:
    blobs = []
    for linea in git("ls-tree", "-r", tag).decode("utf-8", "replace").splitlines():
        meta, ruta = linea.split("\t", 1)
        partes = meta.split()
        if partes[1] == "blob" and cuenta(ruta):
            blobs.append(partes[2])
    faltan = [b for b in blobs if b not in cache]
    if faltan:
        crudo = git("cat-file", "--batch", entrada=("\n".join(faltan) + "\n").encode())
        i = 0
        while i < len(crudo):
            fin = crudo.index(b"\n", i)
            sha, _, tam = crudo[i:fin].split()
            tam = int(tam)
            cache[sha.decode()] = set(TOKEN.findall(crudo[fin + 1:fin + 1 + tam]))
            i = fin + 1 + tam + 1
    todas = set()
    for b in blobs:
        todas |= cache[b]
    return todas


def palabras_ahora() -> set:
    todas = set()
    for base in ("src", "motor"):
        for p in (RAIZ / base).rglob("*.lua"):
            if "Idiomas" not in p.parts and p.name != "Llegadas.lua":
                todas |= set(TOKEN.findall(p.read_bytes()))
    todas |= set(TOKEN.findall((RAIZ / "tools" / "parches.py").read_bytes()))
    return todas


def ajustes_de_ahora() -> list:
    import prueba
    salida, cortado = prueba.correr("llegadas.lua")
    if cortado:
        raise SystemExit("la escena se cortó: " + cortado)
    out = []
    for l in salida:
        if l.startswith("AJUSTE "):
            _, ruta, tipo = l.split()
            out.append((ruta, tipo))
    if not out:
        raise SystemExit("la escena no dio ajustes:\n" + "\n".join(salida[-20:]))
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ahora_v = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))["version"]
    ajustes = ajustes_de_ahora()
    cache = {}
    tags = etiquetas()
    conjuntos = [(f"{v[0]}.{v[1]}.{v[2]}", palabras_de(t, cache)) for v, t in tags]
    conjuntos.append((ahora_v, palabras_ahora()))
    # Polestar (upstream/) es el mismo desde antes de la 1.3.0 (tools/alfa.json):
    # lo que ya traía cuenta como de antes.
    viejas = set()
    for p in (RAIZ / "upstream").rglob("*.lua"):
        viejas |= set(TOKEN.findall(p.read_bytes()))
    conjuntos[0] = (conjuntos[0][0], conjuntos[0][1] | viejas)
    conjuntos[-1] = (conjuntos[-1][0], conjuntos[-1][1] | viejas)
    por_version = {}
    for ruta, tipo in sorted(ajustes):
        # Una parte que el código de ahora no nombra entera se arma al correr
        # («"limpia" .. nombre», «manada_grupo»): cuenta por sus pedazos.
        partes = []
        for p in ruta.split(".")[1:] or [ruta]:
            if p.encode() in conjuntos[-1][1]:
                partes.append(p.encode())
            else:
                for x in re.split(r"_|(?<=[a-z])(?=[A-Z])", p):
                    if x:
                        partes.append(x.encode())
        llego = None
        for i, (ver, palabras) in enumerate(conjuntos):
            if all(p in palabras for p in partes):
                llego = None if i == 0 else ver
                break
        else:
            llego = ahora_v
        if llego:
            por_version.setdefault(llego, []).append(ruta)
    lineas = [
        "-- Alfa - Núcleo: en qué versión llegó cada ajuste (1.4.3, mejora 99).",
        "-- toxic3000 / La Jauría. GPL-3.0.",
        "--",
        "-- GENERADO por tools/llegadas.py: no se edita a mano (se vuelve a correr al",
        "-- cerrar cada versión). Lo que ya estaba en la 1.3.0 no sale aquí. Lo lee",
        "-- N.LlegoEn(ruta) (Seguro.lua): Ajustes dice «Llegó en la 1.4.2» y",
        "-- /alfa seguro sabe qué es lo nuevo de la última versión.",
        "",
        "local _, N = ...",
        "N.LLEGADAS = {",
    ]
    def clave(v):
        return tuple(int(x) for x in v.split("."))
    total = 0
    for ver in sorted(por_version, key=clave):
        rutas = sorted(por_version[ver])
        total += len(rutas)
        lineas.append(f'\t["{ver}"] = {{')
        for r in rutas:
            lineas.append(f'\t\t"{r}",')
        lineas.append("\t},")
    lineas.append("}")
    SALIDA.write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(ajustes)} ajustes; {total} llegaron después de la 1.3.0 -> {SALIDA.relative_to(RAIZ)}")
    for ver in sorted(por_version, key=clave):
        print(f"  {ver}: {len(por_version[ver])}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

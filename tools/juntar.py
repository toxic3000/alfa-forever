"""Los archivos de cada addon de Alfa, juntos en uno solo para el juego (1.8.2, mejora 2).

Lo que midió el juego de Toxic (tools/leer_juego.py, 19/12/2026): al entrar en frío, cada archivo que el juego abre
cuesta unos 6 ms, pese lo que pese (R² 0,99 en sus tres entradas con la 1.8.1: 734 archivos, 4,3 s; Alfa_Datos, con
2,8 MB en 10 archivos, tardó 62 ms y Alfa_Rutas, con 2,1 MB en 103, 614 ms). Con /reload, menos de 1 ms por archivo.
La carga va por CUÁNTOS archivos, no por lo que pesan: aquí cada addon pasa a un solo archivo, «Juntos.lua».

Cada archivo de antes va dentro tal cual (su código de src/ o motor/, legible) y se lee con su nombre de siempre
(loadstring con «@Interface/AddOns/<addon>/<ruta>»): un error, /alfa errores, las medidas y los tirones dicen el
archivo y la línea de siempre. El orden es el del .toc (con lo que incluyen sus .xml). Un error al leer un archivo
lo avisa el juego y los demás siguen, como antes.

Qué se junta: cada carpeta con un .toc que carga MINIMO archivos o más, cuyos .xml solo traen <Script>/<Include>.
Lo demás (texturas, Bindings.xml, licencias) se copia igual. dist/ no cambia: lo que se junta es una copia, la que
va al juego (tools/instalar.py) y al zip (tools/empaquetar.py). El banco corre con dist/ como siempre; con
BANCO_JUNTADO=1, con la copia junta (tools/banco/prueba_182_entrar_juntos.lua).

Uso:
  python -I tools/juntar.py [destino]    junta ALFA_DIST (o dist/) en destino (de fábrica, %TEMP%/alfa_juntos)
  python -I tools/juntar.py --contar     solo cuenta los archivos que el juego abre al entrar, antes y después
Sin juntar (para comparar en el juego): ALFA_SIN_JUNTAR=1 en instalar.py o empaquetar.py.
"""
from __future__ import annotations

import os
import pathlib
import re
import shutil
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
ARCHIVO = "Juntos.lua"
MINIMO = 3  # (juntar 1 o 2 archivos no ahorra nada que se note)
_SOLO_CODIGO = re.compile(r"<\?xml[^>]*\?>|<!--.*?-->|<\s*/?\s*(?:Ui|Script|Include)\b[^>]*>", re.I | re.S)
_INCLUYE = re.compile(r'<(?:Script|Include)\s+file="([^"]+)"')


def toc_de(carpeta: pathlib.Path) -> pathlib.Path | None:
    tocs = sorted(carpeta.glob("*.toc"))
    for t in tocs:
        if t.stem == carpeta.name:
            return t
    return tocs[0] if tocs else None


def _lineas_toc(toc: pathlib.Path) -> list[str]:
    return toc.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n").split("\n")


def leer_toc(carpeta: pathlib.Path) -> dict | None:
    """Lo que el juego abre para cargar ese addon, en orden:
    {"lua": [archivos de código], "xml": [los .xml del .toc y los que incluyen], "otros": [lo demás que lista el .toc],
     "juntable": sus .xml solo traen código}. None si no tiene .toc."""
    toc = toc_de(carpeta)
    if not toc:
        return None
    r = {"toc": toc, "lua": [], "xml": [], "otros": [], "juntable": True}

    def de_xml(xml: pathlib.Path):
        r["xml"].append(xml)
        try:
            texto = xml.read_text(encoding="utf-8", errors="replace")
        except OSError:
            r["juntable"] = False
            return
        if _SOLO_CODIGO.sub("", texto).strip():
            r["juntable"] = False  # (trae marcos o plantillas: ese addon no se junta)
        for rel in _INCLUYE.findall(re.sub(r"<!--.*?-->", "", texto, flags=re.S)):
            p = xml.parent / rel.replace("\\", "/")
            de_xml(p) if p.suffix.lower() == ".xml" else r["lua"].append(p)

    for linea in _lineas_toc(toc):
        l = linea.strip()
        if not l or l.startswith("#"):
            continue
        p = carpeta / l.replace("\\", "/")
        sufijo = p.suffix.lower()
        if sufijo == ".xml":
            de_xml(p)
        elif sufijo == ".lua":
            r["lua"].append(p)
        else:
            r["otros"].append(p)
            r["juntable"] = False
    return r


def abiertos(carpeta: pathlib.Path) -> int:
    """Los archivos que el juego abre para cargar ese addon (los de su .toc y lo que incluyen sus .xml)."""
    r = leer_toc(carpeta)
    return len(r["lua"]) + len(r["xml"]) + len(r["otros"]) if r else 0


def _corchete(codigo: str) -> str:
    n = 1
    while ("]" + "=" * n + "]") in codigo:
        n += 1
    return "=" * n


def junto(carpeta: pathlib.Path, lista: list[pathlib.Path]) -> str:
    """El texto de Juntos.lua de esa carpeta."""
    nombre = carpeta.name
    partes = [
        f"-- Alfa: los {len(lista)} archivos de {nombre}, juntos en uno (tools/juntar.py, 1.8.2). GPL-3.0.\n"
        "-- Al entrar, el juego tarda unos 6 ms por cada archivo que abre; así abre uno solo. Cada parte es el código de\n"
        "-- siempre (src/ y motor/ en github.com/toxic3000/alfa-forever) y se lee con su nombre de siempre: los errores\n"
        "-- dicen el archivo y la línea de siempre. Si una parte falla, el juego lo avisa y las demás siguen.\n",
        "local nombre, espacio = ...\n",
        "local leer, manejador, xpcall = loadstring, geterrorhandler, xpcall\n",
        "local function correr(ruta, codigo)\n"
        "\tlocal f, err = leer(codigo, \"@Interface/AddOns/\" .. ruta)\n"
        "\tif not f then manejador()(err) return end\n"
        "\txpcall(function() return f(nombre, espacio) end, manejador())\n"
        "end\n",
    ]
    for p in lista:
        b = p.read_bytes()
        if b[:3] == b"\xef\xbb\xbf":
            b = b[3:]
        codigo = b.decode("utf-8", errors="surrogateescape").replace("\r\n", "\n")
        if not codigo.endswith("\n"):
            codigo += "\n"
        ruta = nombre + "/" + p.relative_to(carpeta).as_posix()
        eq = _corchete(codigo)
        # (el salto de línea tras «[==[» Lua lo salta: la línea 1 sigue siendo la 1)
        partes.append(f"correr(\"{ruta}\", [{eq}[\n{codigo}]{eq}])\n")
    return "".join(partes)


def _toc_junto(toc: pathlib.Path) -> str:
    out, puesto = [], False
    for linea in _lineas_toc(toc):
        l = linea.strip()
        if l and not l.startswith("#"):
            if not puesto:
                out.append(ARCHIVO)
                puesto = True
            continue
        out.append(linea)
    return "\n".join(out)


def _copiar(origen: pathlib.Path, destino: pathlib.Path):
    destino.parent.mkdir(parents=True, exist_ok=True)
    try:
        os.link(origen, destino)  # (mismo disco: sin copiar los bytes)
    except OSError:
        shutil.copy2(origen, destino)


def juntar(origen: pathlib.Path, destino: pathlib.Path) -> dict:
    """Copia origen (un dist/) en destino con cada addon juntado. -> {addon: (archivos antes, archivos después)}"""
    origen, destino = pathlib.Path(origen), pathlib.Path(destino)
    if destino.exists():
        shutil.rmtree(destino)
    destino.mkdir(parents=True)
    cuenta = {}
    for c in sorted(origen.iterdir()):
        if c.is_file():
            _copiar(c, destino / c.name)
            continue
        r = leer_toc(c)
        si = (r is not None and r["juntable"] and len(r["lua"]) >= MINIMO
              and all(p.is_file() for p in r["lua"] + r["xml"]))
        dentro = {p.resolve() for p in (r["lua"] + r["xml"] + [r["toc"]])} if si else set()
        for f in sorted(c.rglob("*")):
            if f.is_file() and f.resolve() not in dentro:
                _copiar(f, destino / f.relative_to(origen))
        if si:
            d = destino / c.name
            d.mkdir(parents=True, exist_ok=True)
            (d / ARCHIVO).write_bytes(junto(c, r["lua"]).encode("utf-8", errors="surrogateescape"))
            (d / r["toc"].name).write_bytes(_toc_junto(r["toc"]).encode("utf-8"))
        if r is not None:
            antes = len(r["lua"]) + len(r["xml"]) + len(r["otros"])
            cuenta[c.name] = (antes, 1 if si else antes)
    return cuenta


def para_el_juego(dist: pathlib.Path) -> tuple[pathlib.Path, dict]:
    """La carpeta que va al juego: la copia junta en una carpeta temporal (o dist tal cual con ALFA_SIN_JUNTAR=1).
    -> (carpeta, cuenta de juntar; {} sin juntar). Quien la pide la borra con shutil.rmtree al terminar si no es dist."""
    if os.environ.get("ALFA_SIN_JUNTAR") not in (None, "", "0"):
        return dist, {}
    destino = pathlib.Path(tempfile.mkdtemp(prefix="alfa_juntos_"))
    return destino, juntar(dist, destino)


def _dist() -> pathlib.Path:
    d = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
    return d if d.is_absolute() else RAIZ / d


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    dist = _dist()
    if not (dist / "Alfa").is_dir():
        print(f"Falta {dist}: corre tools/build.py")
        return 1
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--contar" in sys.argv:
        carpetas = [c for c in sorted(dist.iterdir()) if c.is_dir() and toc_de(c)]
        al_entrar = [c for c in carpetas if "LoadOnDemand: 1" not in toc_de(c).read_text(encoding="utf-8", errors="replace")]
        print(f"{dist.name}/: al entrar, {sum(abiertos(c) for c in al_entrar)} archivos de código en {len(al_entrar)} addons "
              f"(con los de a pedido, {sum(abiertos(c) for c in carpetas)} en {len(carpetas)}); juntos, uno por addon")
        return 0
    destino = pathlib.Path(args[0]) if args else pathlib.Path(tempfile.gettempdir()) / "alfa_juntos"
    cuenta = juntar(dist, destino)
    antes = sum(a for a, _ in cuenta.values())
    despues = sum(d for _, d in cuenta.values())
    print(f"OK {destino}: {len(cuenta)} addons; archivos de código {antes} -> {despues}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

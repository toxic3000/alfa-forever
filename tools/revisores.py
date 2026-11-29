"""Hojas para que gente nativa revise las traducciones de Alfa (1.4.3, mejora 84).

Uso (desde la raíz):
  .venv/Scripts/python -I tools/revisores.py exportar [deDE,ruRU] [--solo Alfa_1.4.2] [--faltan] [--carpeta docs/revisores] [--nombre 1.4]
        escribe textos/revision/<lengua>.csv, una hoja por lengua (se abre con
        Excel, Google Sheets o LibreOffice). --solo deja los textos de los
        archivos textos/<lengua>/<nombre>*.json (lo de una versión); --faltan,
        solo los que aún no tienen traducción. --carpeta escribe las hojas en otra
        carpeta (1.4.5: docs/revisores, las que se reparten en el Discord) y
        --nombre les agrega un apellido (deDE-1.4.csv).
  .venv/Scripts/python -I tools/revisores.py importar deDE hoja.csv
        lee la columna «corrección» de una hoja ya revisada y la guarda en
        textos/deDE/zzz_Revisada.json (se lee al final y gana sobre los demás).
        Revisa los huecos (%s, %d, |c...|r, \\n) igual que tools/textos.py: una
        corrección que los cambia no entra y se dice cuál.

Columnas de la hoja: id, español (la clave), inglés, traducción de ahora,
estado (lista / falta / huecos distintos), dónde sale (módulo y archivo:línea
del código), corrección (la llena quien revisa; vacía = está bien) y nota.
El proceso completo está en docs/IDIOMAS.md («Revisión por gente nativa»).
"""
import csv
import json
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import textos  # noqa: E402

SALIDA = RAIZ / "textos" / "revision"
REVISADA = "zzz_Revisada.json"
COLUMNAS = ["id", "español", "inglés", "traducción de ahora", "estado", "dónde sale", "corrección", "nota"]
_LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def _des(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


def lugares() -> dict:
    """{texto en español: "Alfa_X/Archivo.lua:123"}: el primer lugar del código donde sale."""
    out = {}
    for base in ("src", "motor"):
        for ruta in sorted((RAIZ / base).rglob("*.lua")):
            if ruta.name.startswith("Textos") or ruta.parent.name == "Idiomas":
                continue
            rel = ruta.relative_to(RAIZ).as_posix()
            for n, linea in enumerate(ruta.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                if "--" in linea and linea.lstrip().startswith("--"):
                    continue
                for m in _LITERAL.finditer(linea):
                    out.setdefault(_des(m.group(1)), f"{rel}:{n}")
    return out


def exportar(lenguas: list, solo: str | None, faltan: bool, carpeta: pathlib.Path | None = None,
             apellido: str = "") -> int:
    fuente = textos.pares()
    donde = lugares()
    salida = carpeta or SALIDA
    salida.mkdir(parents=True, exist_ok=True)
    for loc in lenguas:
        buenas, malas, _ = textos.revisar(loc, fuente)
        malas = dict(malas)
        actuales = textos.traducciones(loc)
        claves = sorted(fuente)
        if solo:
            elegidas = set()
            for f in sorted((textos.TEXTOS / loc).glob(solo + "*.json")):
                elegidas |= set(json.loads(f.read_text(encoding="utf-8")))
            claves = [k for k in claves if k in elegidas]
        filas = []
        for i, es in enumerate(claves, 1):
            if es in buenas:
                estado, tx = "lista", buenas[es]
            elif es in malas:
                estado, tx = "huecos distintos" if malas[es].startswith("huecos") else "falta", str(actuales.get(es, ""))
            else:
                estado, tx = "falta", ""
            if faltan and estado == "lista":
                continue
            filas.append([i, es, fuente[es]["en"], tx, estado,
                          f"{fuente[es]['origen']} ({donde[es]})" if es in donde else fuente[es]["origen"], "", ""])
        destino = salida / (f"{loc}-{apellido}.csv" if apellido else f"{loc}.csv")
        tmp = destino.with_suffix(".csv.tmp")
        # utf-8 con BOM: Excel lo abre con los acentos y el cirílico bien.
        with open(tmp, "w", encoding="utf-8-sig", newline="") as f:
            w = csv.writer(f)
            w.writerow(COLUMNAS)
            w.writerows(filas)
        os.replace(tmp, destino)
        listas = sum(1 for x in filas if x[4] == "lista")
        print(f"{loc}: {len(filas)} textos en {destino.relative_to(RAIZ)} ({listas} con traducción, {len(filas) - listas} por hacer)")
    return 0


def importar(loc: str, hoja: pathlib.Path) -> int:
    fuente = textos.pares()
    with open(hoja, encoding="utf-8-sig", newline="") as f:
        filas = list(csv.DictReader(f))
    nuevas, rechazadas = {}, []
    for fila in filas:
        es, corr = fila.get("español") or "", (fila.get("corrección") or "").strip()
        if not corr:
            continue
        if es not in fuente:
            rechazadas.append((es, "ese texto ya no existe en Alfa"))
        elif textos.huecos(corr) != textos.huecos(es):
            rechazadas.append((es, f"huecos {textos.huecos(corr)} != {textos.huecos(es)}"))
        else:
            nuevas[es] = corr
    destino = textos.TEXTOS / loc / REVISADA
    previas = json.loads(destino.read_text(encoding="utf-8")) if destino.exists() else {}
    previas.update(nuevas)
    tmp = destino.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(dict(sorted(previas.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    os.replace(tmp, destino)
    print(f"{loc}: {len(nuevas)} correcciones guardadas en {destino.relative_to(RAIZ)}; {len(rechazadas)} no entraron")
    for es, por in rechazadas[:20]:
        print(f"    - {por}: {es[:70]!r}")
    print("Luego: tools/textos.py estado y tools/textos.py generar (y probarla en el juego con Alfa en esa lengua).")
    return 1 if rechazadas else 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    if not args or args[0] not in ("exportar", "importar"):
        print(__doc__)
        return 2
    if args[0] == "importar":
        if len(args) < 3 or args[1] not in textos.IDIOMAS:
            print(__doc__)
            return 2
        return importar(args[1], pathlib.Path(args[2]))
    solo = None
    if "--solo" in args:
        i = args.index("--solo")
        solo = args[i + 1]
        del args[i:i + 2]
    carpeta, apellido = None, ""
    if "--carpeta" in args:
        i = args.index("--carpeta")
        carpeta = RAIZ / args[i + 1]
        del args[i:i + 2]
    if "--nombre" in args:
        i = args.index("--nombre")
        apellido = args[i + 1]
        del args[i:i + 2]
    faltan = "--faltan" in args
    lenguas = [a for a in args[1:] if not a.startswith("--")]
    lenguas = [x for x in (lenguas[0].split(",") if lenguas else textos.IDIOMAS) if x]
    for loc in lenguas:
        if loc not in textos.IDIOMAS:
            print(f"No conozco la lengua {loc} (son: {', '.join(textos.IDIOMAS)})")
            return 2
    return exportar(lenguas, solo, faltan, carpeta, apellido)


if __name__ == "__main__":
    sys.exit(main())

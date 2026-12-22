"""Qué mejoró y qué empeoró entre la versión publicada y la de ahora (1.9.1, mejora 44).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/antes_despues.py                 contra la última etiqueta publicada (git tag v*)
  python -I tools/antes_despues.py --ref v1.8.9    contra otra
  python -I tools/antes_despues.py --autoprueba    las cuentas, con salidas inventadas

Arma la versión de antes en una carpeta temporal (como tools/falla_antes.py: no toca la tuya) y corre las MISMAS medidas, con las
escenas de ahora, en las dos: a la vez, para que la PC ocupada les pese igual. Escribe docs/notas-<versión>/antes-despues.md.
Los ms se miden REPITE veces y vale la menor (lo demás es ruido de la PC); un cambio menor al margen de su medida es «igual».
No falla nunca por un número peor: lo dice arriba, para mirarlo antes de publicar.
"""
from __future__ import annotations

import concurrent.futures as cf
import json
import pathlib
import re
import subprocess
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import falla_antes  # noqa: E402
import prueba  # noqa: E402

REPITE = 3
NUM = r"([\d.]+)"
# (qué, unidad, escena, entorno, patrón, margen en % para decir que cambió). Siempre: menos es mejor.
MEDIDAS = [
    ("Memoria tras una hora de juego", "MB", "prueba_191_cuatro_horas.lua", {"BANCO_HORAS": "1"}, r"hora 1: " + NUM + " MB", 2),
    ("El cuadro más largo al entrar (PC lenta)", "ms", "prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, r"^entrar: " + NUM + " ms", 10),
    ("Abrir Alfa y mirar Hoy (PC lenta)", "ms", "prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, r"^LENTO abrir Alfa.*?el más largo " + NUM + " ms", 10),
    ("Hablar con un comerciante (PC lenta)", "ms", "prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, r"^LENTO hablar con un comerciante.*?el más largo " + NUM + " ms", 10),
    ("Bolsas casi llenas (PC lenta)", "ms", "prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, r"^LENTO bolsas casi llenas \(siguientes\).*?el más largo " + NUM + " ms", 10),
    ("Empezar y acabar una pelea (PC lenta)", "ms", "prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, r"^LENTO empezar y acabar.*?el más largo " + NUM + " ms", 10),
    ("Destinos sin camino, Reinos del Este (de 100)", "", "prueba_186_destinos_azar.lua", {"BANCO_DESTINOS": "100"},
     r"Reinos del Este.*?, " + NUM + " sin camino de verdad", 0),
    ("Destinos sin camino, Kalimdor (de 100)", "", "prueba_186_destinos_azar.lua", {"BANCO_DESTINOS": "100"},
     r"Kalimdor.*?, " + NUM + " sin camino de verdad", 0),
]
PAGINA = re.compile(r"^  (\w+)\s+" + NUM + r" ms \(tope")


def leer(salida: list[str], patron: str) -> float | None:
    for l in salida:
        m = re.search(patron, l)
        if m:
            return float(m.group(1))
    return None


def paginas(salida: list[str]) -> dict[str, float]:
    return {m.group(1): float(m.group(2)) for m in map(PAGINA.match, salida) if m}


def juicio(antes: float | None, ahora: float | None, margen: float) -> str:
    if antes is None or ahora is None:
        return "sin dato"
    if abs(ahora - antes) <= abs(antes) * margen / 100:
        return "igual"
    return "mejor" if ahora < antes else "peor"


def medir(dist: pathlib.Path, pool) -> dict:
    """Lanza todo en `pool`; -> {(escena, entorno): [futuros]}"""
    pedidos = {(e, json.dumps(env)) for _, _, e, env, _, _ in MEDIDAS} | {("prueba_184_paginas.lua", "{}")}
    return {k: [pool.submit(prueba.correr, k[0], json.loads(k[1]), None, dist)
                for _ in range(REPITE if "184" in k[0] else 1)] for k in sorted(pedidos)}


def menor(futuros: dict, escena: str, env: dict, patron: str) -> float | None:
    v = [leer(f.result()[0], patron) for f in futuros[(escena, json.dumps(env))]]
    v = [x for x in v if x is not None]
    return min(v) if v else None


def peso(dist: pathlib.Path) -> float:
    return sum(p.stat().st_size for p in dist.rglob("*") if p.is_file()) / 1024 / 1024


def num(v: float | None) -> str:
    return "-" if v is None else f"{v:.1f}".rstrip("0").rstrip(".")


def informe(ref: str, version: str, filas: list) -> str:
    cuenta = {k: sum(1 for f in filas if f[5] == k) for k in ("mejor", "igual", "peor", "sin dato")}
    L = [f"# Antes y después: {ref} contra la {version}", "",
         f"**{cuenta['mejor']} mejor, {cuenta['igual']} igual, {cuenta['peor']} peor**"
         + (f", {cuenta['sin dato']} sin dato" if cuenta["sin dato"] else "") + ".", "",
         "Lo escribe `tools/antes_despues.py`: las mismas medidas en las dos versiones, en el banco de pruebas (no en el juego). "
         "En todas, menos es mejor.", ""]
    for titulo, cual in (("Empeoró (mirar antes de publicar)", "peor"), ("Mejoró", "mejor"), ("Igual", "igual"), ("Sin dato", "sin dato")):
        sel = [f for f in filas if f[5] == cual]
        if sel:
            L += [f"## {titulo}", "", f"| Medida | {ref} | {version} | Cambio |", "|---|---:|---:|---:|"]
            for q, u, a, b, _, _ in sel:
                cambio = f"{(b - a) / a * 100:+.0f} %" if a and b is not None else "-"
                L.append(f"| {q} | {num(a)} {u} | {num(b)} {u} | {cambio} |")
            L.append("")
    return "\n".join(L)


def autoprueba() -> int:
    malas = []
    if juicio(100, 95, 10) != "igual" or juicio(100, 80, 10) != "mejor" or juicio(100, 120, 10) != "peor" or juicio(None, 1, 5) != "sin dato":
        malas.append("el juicio")
    if juicio(4, 0, 0) != "mejor" or juicio(0, 0, 0) != "igual":
        malas.append("el juicio con ceros")
    if leer(["entrar: 116 ms (X)"], MEDIDAS[1][4]) != 116 or paginas(["  rutas     48.1 ms (tope 40)"]) != {"rutas": 48.1}:
        malas.append("la lectura")
    t = informe("v1", "2", [("A", "ms", 10.0, 5.0, 10, "mejor"), ("B", "ms", 5.0, 9.0, 10, "peor"), ("C", "", None, 1.0, 0, "sin dato")])
    if "1 mejor, 0 igual, 1 peor" not in t or "| A | 10 ms | 5 ms | -50 % |" not in t or t.index("| B |") > t.index("| A |"):
        malas.append("el informe")
    print("AUTOPRUEBA:", "bien" if not malas else "MAL: " + ", ".join(malas))
    return 1 if malas else 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    a = sys.argv[1:]
    if "--autoprueba" in a:
        return autoprueba()
    ref = a[a.index("--ref") + 1] if "--ref" in a else subprocess.run(
        ["git", "describe", "--tags", "--abbrev=0", "--match", "v*"], cwd=RAIZ, capture_output=True, text=True).stdout.strip()
    version = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))["version"]
    if not ref or not (prueba.DIST / "Alfa").is_dir():
        print("Falta la etiqueta o el build (tools/build.py)")
        return 1
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_antes_"))
    try:
        viejo, salida = falla_antes.construir(ref, carpeta)
        if not viejo:
            print(salida[-2000:])
            return 1
        with cf.ThreadPoolExecutor(prueba.hilos()) as pool:
            fa, fb = medir(viejo, pool), medir(prueba.DIST, pool)
            filas = [(q, u, *(lambda x, y: (x, y, m, juicio(x, y, m)))(menor(fa, e, env, p), menor(fb, e, env, p)))
                     for q, u, e, env, p, m in MEDIDAS]
            pa, pb = ({}, {})
            for d, f in ((pa, fa), (pb, fb)):
                for r in f[("prueba_184_paginas.lua", "{}")]:
                    for k, v in paginas(r.result()[0]).items():
                        d[k] = min(v, d.get(k, v))
        for k in sorted(set(pa) | set(pb)):
            filas.append((f"Abrir la página «{k}» (PC lenta)", "ms", pa.get(k), pb.get(k), 15, juicio(pa.get(k), pb.get(k), 15)))
        x, y = peso(viejo), peso(prueba.DIST)
        filas.append(("Lo que pesa Alfa en el disco", "MB", x, y, 1, juicio(x, y, 1)))
    finally:
        falla_antes.limpiar(carpeta)
    texto = informe(ref, version, filas)
    ruta = RAIZ / "docs" / f"notas-{version}" / "antes-despues.md"
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(texto, encoding="utf-8", newline="\n")
    print(texto)
    return 0


if __name__ == "__main__":
    sys.exit(main())

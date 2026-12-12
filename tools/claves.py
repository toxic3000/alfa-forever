"""Claves de Alfa que se pisan o que no existen (1.4.8, R71). Las corre tools/prueba.py.

Uso:
  python -I tools/claves.py             lista lo que encuentra (termina con 1 si hay algo nuevo)
  python -I tools/claves.py --aceptar   guarda lo de hoy en tools/claves.json

Tres cosas que ya dieron sustos y el juego no avisa:
  * un ajuste que se lee o se guarda (N.Get("id", "clave"), N.Ajuste("id.clave"),
    N.Set, N.PonerAjuste, A.Get/A.Set) sin valor de fábrica (RegisterDefaults /
    N.Fabrica / `ajustes` de N.Modulo): lee nil, y un `== false` nunca se cumple.
    El que a propósito no trae nada (dónde pusiste algo) lo dice: N.AjusteLibre.
    La lista de fábrica es tools/banco/referencia/fabrica.json (tools/fabrica.py).
  * una clave del reloj (N.Cada, N.Una, N.UnaSiNo, N.Antirrebote, N.Ticker) con el
    mismo nombre en dos archivos: la segunda reemplaza a la primera sin decir nada.
  * un número de migración (N.Migracion(n, ...)) repetido: el segundo truena al cargar.
Solo cuentan los nombres escritos tal cual en el código (no los armados con `..`).
Lo que ya estaba (tools/claves.json) no falla; algo nuevo, sí. Lo que es a
propósito lleva `-- claves: ok` en la misma línea.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
BASES = ("src", "motor/Alfa")
FABRICA = RAIZ / "tools" / "banco" / "referencia" / "fabrica.json"
ACEPTADAS = RAIZ / "tools" / "claves.json"
OK = "claves: ok"

GET2 = re.compile(r"\bN\.(?:Get|Set)\(\s*\"(\w+)\"\s*,\s*\"(\w+)\"\s*[,)]")
GET1 = re.compile(r"\b(?:N\.Ajuste|N\.PonerAjuste|N\.AjusteDeFabrica|A\.Get|A\.Set|AlfaNucleo\.Ajuste)\(\s*\"([\w.]+)\"\s*[,)]")
RELOJ = re.compile(r"\bN\.(?:Cada|Una|UnaSiNo|Antirrebote|Ticker)\(\s*\"([^\"]+)\"")
VACIO = re.compile(r"\b(?:N|B|AlfaBase|AlfaNucleo)\.AjusteLibre\(\s*\"(\w+)\"((?:\s*,\s*\"\w+\")+)\s*\)")
MIGRA = re.compile(r"\bN\.Migracion\(\s*(\d+)\s*,")
TIPOS = ("ajuste sin fábrica", "reloj repetida", "migración repetida")


def archivos():
    for base in BASES:
        for p in sorted((RAIZ / base).rglob("*.lua")):
            if "Idiomas" in p.parts:
                continue
            yield p


def lineas(p: pathlib.Path):
    for n, l in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        s = l.lstrip()
        if s.startswith("--") or OK in l:
            continue
        # (sin el comentario del final de la línea)
        yield n, l.split(" --", 1)[0]


def fabrica() -> set:
    if not FABRICA.exists():
        return set()
    return set(json.loads(FABRICA.read_text(encoding="utf-8")))


def con_fabrica(ruta: str, rutas: set, prefijos: set) -> bool:
    return ruta in rutas or ruta in prefijos


def revisar() -> dict:
    """-> {tipo: {clave: ["archivo:línea", ...]}}"""
    rutas = fabrica()
    prefijos = set()
    # 1.7.2 (45): los que de fábrica no guardan nada lo dicen (N.AjusteLibre): «Restablecer todo» también los regresa.
    for p in archivos():
        for _, l in lineas(p):
            for seccion, resto in VACIO.findall(l):
                rutas |= {f"{seccion}.{c}" for c in re.findall(r"\w+", resto)}
    for r in rutas:
        partes = r.split(".")
        for i in range(1, len(partes)):
            prefijos.add(".".join(partes[:i]))
    out = {t: {} for t in TIPOS}
    reloj, migra = {}, {}
    for p in archivos():
        rel = p.relative_to(RAIZ).as_posix()
        for n, l in lineas(p):
            donde = f"{rel}:{n}"
            vistos = [a + "." + b for a, b in GET2.findall(l)] + GET1.findall(l)
            for ruta in vistos:
                if ruta.endswith("."):  # (armada con «..»: no se sabe cuál)
                    continue
                if rutas and not con_fabrica(ruta, rutas, prefijos):
                    out["ajuste sin fábrica"].setdefault(ruta, []).append(donde)
            for k in RELOJ.findall(l):
                reloj.setdefault(k, {}).setdefault(rel, n)
            for k in MIGRA.findall(l):
                migra.setdefault(k, []).append(donde)
    for k, por in reloj.items():
        if len(por) > 1:
            out["reloj repetida"][k] = [f"{a}:{n}" for a, n in sorted(por.items())]
    for k, donde in migra.items():
        if len(donde) > 1:
            out["migración repetida"][k] = donde
    return out


def aceptadas() -> dict:
    if not ACEPTADAS.exists():
        return {t: [] for t in TIPOS}
    d = json.loads(ACEPTADAS.read_text(encoding="utf-8"))
    return {t: list(d.get(t) or []) for t in TIPOS}


def nuevas(h: dict | None = None) -> tuple[list, int]:
    """-> (lo nuevo frente a tools/claves.json, en texto; cuántas aceptadas siguen). Para tools/prueba.py."""
    h = revisar() if h is None else h
    acept = aceptadas()
    out, viejas = [], 0
    for t in TIPOS:
        ya = set(acept.get(t, ()))
        for k in sorted(h[t]):
            if k in ya:
                viejas += 1
            else:
                out.append(f"{t}: {k} ({', '.join(h[t][k][:3])})")
    return out, viejas


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    h = revisar()
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Claves que ya estaban (tools/claves.py --aceptar): se arreglan con calma; una nueva hace fallar tools/prueba.py."}
        d.update({t: sorted(h[t]) for t in TIPOS})
        ACEPTADAS.write_bytes((json.dumps(d, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
        print(f"CLAVES: {sum(len(v) for v in h.values())} aceptadas en {ACEPTADAS.relative_to(RAIZ).as_posix()}")
        return 0
    for t in TIPOS:
        for k in sorted(h[t]):
            print(f"{t}: {k}  ({', '.join(h[t][k][:4])})")
    nuevas_, viejas = nuevas(h)
    print(f"CLAVES: {sum(len(v) for v in h.values())} en total, {len(nuevas_)} nuevas ({viejas} aceptadas)")
    return 1 if nuevas_ else 0


if __name__ == "__main__":
    sys.exit(main())

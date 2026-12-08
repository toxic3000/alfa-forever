"""Mensajes que se oyen y nadie emite (1.5.9, equipo bugs).

Las partes de Alfa se hablan por mensajes (`N.Escuchar("X", fn)` y `N.Emitir("X")`). Al cambiar el motor,
varios dejaron de emitirse y quien los oía se quedó callado sin un solo error: el recordatorio del
instructor (TRAIN_DUE), el aviso de misiones de clase, «Salir de la zona» y el grifo (ROUTE_CHANGED)...
Esto junta los que se oyen y los que se emiten; uno que se oye y nadie manda hace fallar tools/prueba.py.

    python -I tools/mensajes.py             lista los que nadie emite (sale con 1 si hay uno nuevo)
    python -I tools/mensajes.py --aceptar   anota los de hoy en tools/mensajes.json

Uno que sí llega de una forma rara: «-- mensaje: llega (razón)» en la línea del Escuchar.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import ajustes_vivos  # noqa: E402 (con -I, tools/ no está en la ruta)

ACEPTADOS = RAIZ / "tools" / "mensajes.json"
OK = "mensaje: llega"

# Quién oye: N.Escuchar("X", ...), y los oyentes armados con una lista:
#   for _, msg in ipairs({ "A", "B" }) do N.Escuchar(msg, ...) end
OYE = re.compile(r"\b(?:Escuchar|ns\.On|A\.On|N\.On)\(\s*\"([A-Z][A-Z_0-9]+)\"")
OYE_LISTA = re.compile(r"\bin\s+ipairs\(\s*\{([^{}]*)\}\s*\)\s*do(?:(?!\bend\b).){0,200}?\bEscuchar\(\s*\w+\s*,", re.S)
# Quién emite: N.Emitir("X"), pcall(N.Emitir, "X"), N.Emitir(si and "X" or "Y"), emitir("X"), y el
# M.Avisar("X") de los módulos con su propio M.Escuchar (Bolsas, Rutas).
EMITE = re.compile(r"\b(?:[Ee]mitir|Avisar|ns\.Fire|A\.Fire|N\.Fire)\b\s*(?:,|\()([^\n]*)")
TEXTO = re.compile(r"\"([A-Z][A-Z_0-9]+)\"")


def juntar(raiz: pathlib.Path):
    """-> (oyen {msg: ["archivo:línea"]}, emiten {msg})"""
    oyen, emiten = {}, set()
    for rel, t in ajustes_vivos.archivos(raiz):
        lineas = t.split("\n")
        # (los que llegan de una forma rara llevan su razón en un comentario, y `t` viene sin comentarios)
        crudo = (raiz / rel).read_text(encoding="utf-8", errors="replace").split("\n")
        for m in OYE.finditer(t):
            n = t.count("\n", 0, m.start()) + 1
            if OK in crudo[n - 1]:
                continue
            oyen.setdefault(m.group(1), []).append(f"{rel}:{n}")
        for m in OYE_LISTA.finditer(t):
            n = t.count("\n", 0, m.start()) + 1
            for msg in TEXTO.findall(m.group(1)):
                oyen.setdefault(msg, []).append(f"{rel}:{n}")
        for l in lineas:
            for m in EMITE.finditer(l):
                emiten.update(TEXTO.findall(m.group(1)))
    return oyen, emiten


def revisar(raiz: pathlib.Path = RAIZ) -> dict:
    """-> {mensaje: ["archivo:línea" de quien lo oye]} de los que nadie emite."""
    oyen, emiten = juntar(raiz)
    return {m: d for m, d in oyen.items() if m not in emiten}


def aceptados() -> set:
    """-> {(mensaje, archivo)}: otro archivo que empiece a oír uno de esos también falla."""
    if not ACEPTADOS.exists():
        return set()
    d = json.loads(ACEPTADOS.read_text(encoding="utf-8")).get("mensajes") or {}
    return {(m, a) for m, archivos in d.items() for a in archivos}


def nuevas(h: dict | None = None) -> tuple[list, int]:
    """-> (los nuevos, en texto; cuántos aceptados siguen). Para tools/prueba.py."""
    h = revisar() if h is None else h
    ya = aceptados()
    out, viejos = [], 0
    for m in sorted(h):
        otros = [d for d in h[m] if (m, d.rsplit(":", 1)[0]) not in ya]
        if otros:
            out.append(f"nadie emite «{m}» (lo oye {', '.join(otros[:3])})")
        else:
            viejos += 1
    return out, viejos


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    raiz = RAIZ
    if "--raiz" in sys.argv:  # (otra copia del código, para compararla)
        raiz = pathlib.Path(sys.argv[sys.argv.index("--raiz") + 1])
    h = revisar(raiz)
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Mensajes que se oyen y nadie emite y que ya estaban, con quién los oye (tools/mensajes.py --aceptar): son del motor de antes. Uno nuevo hace fallar tools/prueba.py.",
             "mensajes": {m: sorted({x.rsplit(":", 1)[0] for x in h[m]}) for m in sorted(h)}}
        ACEPTADOS.write_bytes((json.dumps(d, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
        print(f"MENSAJES: {len(h)} aceptados en {ACEPTADOS.relative_to(RAIZ).as_posix()}")
        return 0
    for m in sorted(h):
        print(f"{m}  ({', '.join(h[m][:4])})")
    n, viejos = nuevas(h)
    oyen, emiten = juntar(raiz)
    print(f"MENSAJES: {len(oyen)} que se oyen, {len(h)} sin quien los emita: {len(n)} nuevos ({viejos} aceptados)")
    return 1 if n else 0


if __name__ == "__main__":
    sys.exit(main())

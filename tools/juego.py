"""Eventos y funciones del juego que usa Alfa, contra referencia/ (1.4.8, R72). Las corre tools/prueba.py.

Uso:
  python -I tools/juego.py             lista lo que no está en referencia/ (termina con 1 si hay algo nuevo)
  python -I tools/juego.py --aceptar   guarda lo de hoy en tools/juego.json

Un evento mal escrito (RegisterEvent("QUEST_ACEPTED")) en el juego no da error:
simplemente nunca llega. Una función de C_ que no existe en WoW Forever truena
la primera vez que alguien la usa (y a veces solo en un rincón). Esto junta lo
que el juego trae en referencia/wow-ui-source (el código de la interfaz de WoW, rama «forever» de Gethe/wow-ui-source):
  * eventos: los `LiteralName` de Blizzard_APIDocumentationGenerated y los que
    registra la propia interfaz del juego (RegisterEvent("X") en su código);
  * funciones C_*: las de cada `Namespace` de la documentación y las que la
    interfaz del juego define en Lua (`function C_X.Y(` o `C_X.Y =`);
y revisa cada evento que registra src/ (RegisterEvent, RegisterUnitEvent,
N.Evento, N.QuitarEvento, N.DeUnidad, N.Juntar) y cada `C_X.Y` que llama.
Lo que el juego da y la referencia no trae (algo solo de Forever, algo que se
pregunta antes con `if C_X and C_X.Y`) va en tools/juego.json: no falla. Algo
nuevo sí. Lo que es a propósito lleva `-- juego: ok` en la misma línea.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
REF = RAIZ / "referencia" / "wow-ui-source" / "Interface"
DOCS = REF / "AddOns" / "Blizzard_APIDocumentationGenerated"
ACEPTADAS = RAIZ / "tools" / "juego.json"
OK = "juego: ok"
TIPOS = ("evento", "función")

EVENTO = re.compile(r"\b(?:RegisterEvent|RegisterUnitEvent|UnregisterEvent|N\.Evento|N\.QuitarEvento|N\.DeUnidad|N\.Juntar)"
                    r"\(\s*(?:[\w.]+\s*,\s*)?\"([A-Z][A-Z0-9_]+)\"")
FUNCION = re.compile(r"\b(C_\w+)\.([A-Z]\w*)\b")


def conocidos() -> tuple[set, set]:
    """-> (eventos, funciones "C_X.Y") de referencia/."""
    eventos, funciones = set(), set()
    if not REF.is_dir():
        return eventos, funciones
    for doc in sorted(DOCS.glob("*.lua")):
        t = doc.read_text(encoding="utf-8", errors="replace")
        eventos |= set(re.findall(r'LiteralName\s*=\s*"([A-Z0-9_]+)"', t))
        m = re.search(r'^\s*Namespace\s*=\s*"(C_\w+)"', t, re.M)
        if m:
            f = re.search(r"^\s*Functions\s*=\s*\n?\s*\{", t, re.M)
            if f:
                fin = re.search(r"^\s*(Events|Tables)\s*=", t[f.end():], re.M)
                bloque = t[f.end(): f.end() + fin.start()] if fin else t[f.end():]
                for n in re.findall(r'Name\s*=\s*"(\w+)",\s*\n\s*Type\s*=\s*"Function"', bloque):
                    funciones.add(f"{m.group(1)}.{n}")
    for p in REF.rglob("*.lua"):
        t = p.read_text(encoding="utf-8", errors="replace")
        eventos |= set(re.findall(r'RegisterEvent\(\s*"([A-Z0-9_]+)"', t))
        eventos |= set(re.findall(r'RegisterUnitEvent\(\s*"([A-Z0-9_]+)"', t))
        funciones |= {f"{a}.{b}" for a, b in re.findall(r"\bfunction\s+(C_\w+)\.(\w+)\s*\(", t)}
        funciones |= {f"{a}.{b}" for a, b in re.findall(r"^\s*(C_\w+)\.(\w+)\s*=", t, re.M)}
    return eventos, funciones


def revisar() -> dict:
    """-> {"evento": {nombre: ["archivo:línea", ...]}, "función": {...}} de lo que no está en referencia/."""
    out = {t: {} for t in TIPOS}
    eventos, funciones = conocidos()
    if not eventos:
        return out
    for p in sorted((RAIZ / "src").rglob("*.lua")):
        if "Idiomas" in p.parts:
            continue
        rel = p.relative_to(RAIZ).as_posix()
        for n, l in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if l.lstrip().startswith("--") or OK in l:
                continue
            codigo = l.split(" --", 1)[0]
            for ev in EVENTO.findall(codigo):
                if ev not in eventos:
                    out["evento"].setdefault(ev, []).append(f"{rel}:{n}")
            for a, b in FUNCION.findall(codigo):
                nombre = f"{a}.{b}"
                if nombre not in funciones:
                    out["función"].setdefault(nombre, []).append(f"{rel}:{n}")
    return out


def aceptadas() -> dict:
    if not ACEPTADAS.exists():
        return {t: [] for t in TIPOS}
    d = json.loads(ACEPTADAS.read_text(encoding="utf-8"))
    return {t: list(d.get(t) or []) for t in TIPOS}


def nuevas(h: dict | None = None) -> tuple[list, int]:
    """-> (lo nuevo frente a tools/juego.json; cuántas aceptadas siguen). Para tools/prueba.py."""
    h = revisar() if h is None else h
    acept = aceptadas()
    out, viejas = [], 0
    for t in TIPOS:
        ya = set(acept.get(t, ()))
        for k in sorted(h[t]):
            if k in ya:
                viejas += 1
            else:
                out.append(f"{t} que no está en referencia/: {k} ({', '.join(h[t][k][:3])})")
    return out, viejas


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if not REF.is_dir():
        print("JUEGO: falta referencia/wow-ui-source (el código de la interfaz de WoW, rama «forever»)")
        return 0
    h = revisar()
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Eventos y funciones que la referencia no trae y el juego sí (tools/juego.py --aceptar). "
                       "Uno nuevo hace fallar tools/prueba.py: revisa que exista en Forever (o pregúntalo antes con if) y acéptalo."}
        d.update({t: sorted(h[t]) for t in TIPOS})
        ACEPTADAS.write_bytes((json.dumps(d, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
        print(f"JUEGO: {sum(len(v) for v in h.values())} aceptadas en {ACEPTADAS.relative_to(RAIZ).as_posix()}")
        return 0
    for t in TIPOS:
        for k in sorted(h[t]):
            print(f"{t}: {k}  ({', '.join(h[t][k][:4])})")
    nuevas_, viejas = nuevas(h)
    print(f"JUEGO: {sum(len(v) for v in h.values())} sin referencia, {len(nuevas_)} nuevas ({viejas} aceptadas)")
    return 1 if nuevas_ else 0


if __name__ == "__main__":
    sys.exit(main())

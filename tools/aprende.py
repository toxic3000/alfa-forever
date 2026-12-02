"""Junta lo que Alfa aprendió de Forever en el juego y lo pasa a fuentes/datos/aprendido.json (1.4.7).

Uso (con el juego cerrado o después de un /reload):
  .venv/Scripts/python -I tools/aprende.py                 lee el WTF (todas las cuentas)
  .venv/Scripts/python -I tools/aprende.py archivo.lua     lee ese SavedVariables (o varios)
  .venv/Scripts/python -I tools/aprende.py --ver           solo dice cuánto hay, sin escribir

Lee AlfaNucleoDB.aprende de cada Alfa_Nucleo.lua (Alfa_Nucleo/Aprende.lua) con
lupa, sin bibliotecas de Lua (el archivo solo arma tablas), y lo suma:
  - misiones: lo que viste tú (f = 1) o lo que dijeron dos lobos (f = 2);
    si dos cuentas dicen distinto, gana lo que viste tú y luego lo más nuevo;
  - pnj y objetos_mundo: los lugares, juntando los que están a menos de 30 yd;
  - botin: veces que se abrió cada fuente y cuántas salió cada objeto (se suman);
  - roles: los papeles de cada PNJ (vende, instructor, banquero, vuelo, posadero).
Nunca nombres: ni de jugadores (lo aprendido no los guarda, y lo que espera a
otro lobo, «j», no se lee) ni de PNJ (cada quien los ve en su idioma; AlfaDatos
saca los nombres del juego, nunca del paquete).

Formato (lo lee tools/datos.py al armar el paquete; docs/notas-1.4.7/e.md):
  { "version": 1,
    "misiones": { "<qid>": { "inicio": [ref], "fin": [ref], "nivel": n, "xp": n,
                             "dinero": n, "antes": [qid], "conObjeto": [item],
                             "objetivos": [tipo, id, cuantos, ...] } },
    "pnj": { "<id>": [[c, x, y], ...] },
    "objetos_mundo": { "<id>": [[c, x, y], ...] },
    "botin": { "<ref>": { "veces": n, "objetos": { "<item>": n } } },
    "roles": { "<id>": ["vende", ...] },
    "criaturas": { "<id>": { "tipo": n, "nivel": [min, max], "rango": n, "desollable": 1 } },
    "vende": { "<id>": [objeto, ...] } }
ref: PNJ > 0, objeto del mundo < 0 (como AlfaDatos). c, x, y: el lugar al mundo
como lo da el juego (C_Map.GetWorldPosFromMapPos: c = el mapa del servidor,
x, y enteros), el mismo sistema que AlfaDatos.Mundo. Campos que no se saben no
salen. objetivos: id 0 = no se sabe qué PNJ u objeto (Forever no lo dice).

1.5.3 (Subir Desuello): «criaturas» sale de los campos ct, l1, l2, rk y ds de cada
PNJ aprendido (tipo de criatura del juego, niveles vistos, rango 0-4 y si se
desolló). Un SavedVariables de antes (sin esos campos) se lee igual, y un
aprendido.json sin «criaturas» sigue sirviendo a tools/datos.py.

1.5.4 (desollables de verdad): «desollable»: 1 sale solo de un ds = 1 (lo desollaste tú, o
lo dijeron dos lobos); una bestia que solo se vio va sin «desollable» y tools/datos.py la
marca «por confirmar» (campo 10 = 2), nunca como desollable.

1.5.5 (H2, lo que vende cada comerciante): «vende» sale del campo ve de cada PNJ aprendido
(los ids de objeto que se le vieron vender en Forever y las bases no traen; se juntan las
cuentas). tools/datos.py lo suma a «vende» y a las fuentes de cada objeto.

1.5.5 (no se desuella): «desollable»: 0 sale de un ds = 0 (el juego dijo que ese cuerpo no se
desuella, en dos cuerpos distintos, o dos lobos) si ninguna cuenta la desolló; tools/datos.py
la deja con campo 10 = 0 (sale de la caza).
"""
from __future__ import annotations

import json
import math
import pathlib
import sys

import lupa.lua51 as lua51

RAIZ = pathlib.Path(__file__).resolve().parent.parent
WTF = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\WTF")
SALIDA = RAIZ / "fuentes" / "datos" / "aprendido.json"
JUNTOS = 30
ROLES = {"v": "vende", "i": "instructor", "b": "banquero", "g": "vuelo", "p": "posadero"}


def a_python(v):
    if lua51.lua_type(v) == "table":
        claves = list(v.keys())
        if claves and all(isinstance(k, int) for k in claves) and sorted(claves) == list(range(1, len(claves) + 1)):
            return [a_python(v[k]) for k in claves]
        return {k: a_python(v[k]) for k in claves}
    return v


def leer(archivo: pathlib.Path):
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    lua.execute("for k in pairs(_G) do if k ~= '_G' then _G[k] = nil end end")
    lua.execute(archivo.read_text(encoding="utf-8", errors="replace"))
    g = lua.globals()["AlfaNucleoDB"]
    if g is None or g["aprende"] is None:
        return None
    a = g["aprende"]
    # Solo lo que se usa: nada de «j» (las firmas de quien lo dijo).
    return {k: a_python(a[k]) for k in ("m", "p", "o", "b") if a[k] is not None}


def entero(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return None
    if isinstance(v, float) and (math.isnan(v) or math.isinf(v)):
        return None
    return int(v)


def tabla(v):
    """Una tabla de Lua con claves numéricas (lupa da dict o list)."""
    if isinstance(v, dict):
        return v
    if isinstance(v, list):
        return {i + 1: x for i, x in enumerate(v)}
    return {}


def puntos(v) -> list:
    out = []
    t = tabla(v)
    for p in (v if isinstance(v, list) else [t[k] for k in sorted(k for k in t if isinstance(k, int))]):
        if isinstance(p, list) and len(p) >= 3 and all(entero(x) is not None for x in p[:3]):
            out.append([entero(p[0]), entero(p[1]), entero(p[2])])
    return out


def juntar(lista: list, nuevos: list):
    for c, x, y in nuevos:
        if not any(p[0] == c and math.hypot(p[1] - x, p[2] - y) <= JUNTOS for p in lista):
            lista.append([c, x, y])


def criatura(todo: dict, id_: int, r: dict):
    """1.5.3: tipo, niveles, rango y desollable de un PNJ aprendido (se juntan las cuentas:
    niveles de la más baja a la más alta, desollable si alguien lo desolló; tipo y rango,
    lo que viste tú, f = 1, antes que lo de la manada)."""
    ct, l1, l2, rk, ds = (entero(r.get(k)) for k in ("ct", "l1", "l2", "rk", "ds"))
    ct = ct if ct and 1 <= ct <= 15 else None
    l1 = l1 if l1 and 1 <= l1 <= 100 else None
    l2 = l2 if l2 and 1 <= l2 <= 100 else l1
    rk = rk if rk is not None and 0 <= rk <= 4 else None
    if not (ct or l1 or ds in (0, 1)):
        return
    c = todo.setdefault(id_, {})
    propio = entero(r.get("f")) == 1
    if ct and (propio or "tipo" not in c):
        c["tipo"] = ct
    if rk is not None and (propio or "rango" not in c):
        c["rango"] = rk
    if l1:
        a, b = c.get("nivel", [l1, l2 or l1])
        c["nivel"] = [min(a, l1), max(b, l2 or l1)]
    if ds == 1:
        c["desollable"] = 1
    elif ds == 0 and c.get("desollable") != 1:
        # 1.5.5: a alguien no se le dejó desollar (el error del juego en dos cuerpos, o dos
        # lobos); si otra cuenta sí la desolló, gana el 1.
        c["desollable"] = 0


def sumar(todo: dict, a: dict):
    for qid, m in tabla(a.get("m")).items():
        qid = entero(qid)
        if not qid or not isinstance(m, dict) or entero(m.get("f")) not in (1, 2):
            continue
        viejo = todo["misiones"].get(qid)
        prioridad = (1 if entero(m.get("f")) == 1 else 0, entero(m.get("t")) or 0)
        if viejo and viejo["_p"] >= prioridad:
            # Lo que ya hay manda; solo se llenan los huecos.
            for k in ("d", "r", "n", "x", "o", "a", "i", "ob"):
                if viejo["_m"].get(k) is None and m.get(k) is not None:
                    viejo["_m"][k] = m[k]
            continue
        nuevo = dict(m)
        if viejo:
            for k, v in viejo["_m"].items():
                nuevo.setdefault(k, v)
        todo["misiones"][qid] = {"_p": prioridad, "_m": nuevo}
    for k, destino in (("p", "pnj"), ("o", "objetos_mundo")):
        for id_, r in tabla(a.get(k)).items():
            id_ = entero(id_)
            if not id_ or not isinstance(r, (dict, list)):
                continue
            juntar(todo[destino].setdefault(id_, []), puntos(r))
            if k == "p" and isinstance(r, dict) and isinstance(r.get("ro"), str):
                roles = todo["roles"].setdefault(id_, set())
                roles.update(ROLES[l] for l in r["ro"] if l in ROLES)
            if k == "p" and isinstance(r, dict) and r.get("ve") is not None:
                # 1.5.5 (H2): lo que se le vio vender (ids de objeto; se juntan las cuentas)
                ve = r["ve"] if isinstance(r["ve"], list) else [x for _, x in sorted(tabla(r["ve"]).items())]
                ids = {i for i in (entero(x) for x in ve) if i and i > 0}
                if ids:
                    todo["vende"].setdefault(id_, set()).update(ids)
            if k == "p" and isinstance(r, dict):
                criatura(todo["criaturas"], id_, r)
    for ref, b in tabla(a.get("b")).items():
        ref = entero(ref)
        if not ref or not isinstance(b, dict):
            continue
        t = todo["botin"].setdefault(ref, {"veces": 0, "objetos": {}})
        t["veces"] += entero(b.get("k")) or 0
        for item, n in b.items():
            item, n = entero(item), entero(n)
            if item and n and item > 0:
                t["objetos"][item] = t["objetos"].get(item, 0) + n


def salida(todo: dict) -> dict:
    misiones = {}
    for qid in sorted(todo["misiones"]):
        m = todo["misiones"][qid]["_m"]
        r = {}
        for k, campo in (("d", "inicio"), ("r", "fin"), ("a", "antes"), ("i", "conObjeto")):
            v = entero(m.get(k))
            if v:
                r[campo] = [v]
        for k, campo in (("n", "nivel"), ("x", "xp"), ("o", "dinero")):
            v = entero(m.get(k))
            if v is not None:
                r[campo] = v
        ob = m.get("ob")
        ob = ob if isinstance(ob, list) else [x for _, x in sorted(tabla(ob).items())]
        ob = [entero(x) for x in ob]
        if ob and len(ob) % 3 == 0 and all(x is not None for x in ob):
            r["objetivos"] = ob
        if r:
            misiones[str(qid)] = r
    return {
        "version": 1,
        "misiones": misiones,
        "pnj": {str(k): todo["pnj"][k] for k in sorted(todo["pnj"]) if todo["pnj"][k]},
        "objetos_mundo": {str(k): todo["objetos_mundo"][k] for k in sorted(todo["objetos_mundo"]) if todo["objetos_mundo"][k]},
        "botin": {str(k): {"veces": v["veces"], "objetos": {str(i): n for i, n in sorted(v["objetos"].items())}}
                  for k, v in sorted(todo["botin"].items()) if v["veces"] > 0},
        "roles": {str(k): sorted(v) for k, v in sorted(todo["roles"].items()) if v},
        "criaturas": {str(k): todo["criaturas"][k] for k in sorted(todo["criaturas"]) if todo["criaturas"][k]},
        "vende": {str(k): sorted(v) for k, v in sorted(todo["vende"].items()) if v},
    }


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ver = "--ver" in sys.argv
    archivos = [pathlib.Path(a) for a in args] or sorted(WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua"))
    todo = {"misiones": {}, "pnj": {}, "objetos_mundo": {}, "botin": {}, "roles": {}, "criaturas": {}, "vende": {}}
    leidos = 0
    for a in archivos:
        try:
            d = leer(a)
        except Exception as e:  # un archivo roto no corta a los demás
            print(f"No pude leer {a}: {e}")
            continue
        if d:
            leidos += 1
            sumar(todo, d)
    if not leidos:
        print("Todavía no hay nada aprendido: juega un rato con Alfa 1.4.7 y sal del juego (o /reload).")
        return 1
    datos = salida(todo)
    print(f"Leídas {leidos} cuentas: {len(datos['misiones'])} misiones, {len(datos['pnj'])} PNJ, "
          f"{len(datos['objetos_mundo'])} objetos del mundo, botín de {len(datos['botin'])}, papeles de {len(datos['roles'])}, "
          f"criaturas {len(datos['criaturas'])}, comerciantes {len(datos['vende'])}.")
    if ver:
        return 0
    SALIDA.parent.mkdir(parents=True, exist_ok=True)
    SALIDA.write_bytes((json.dumps(datos, ensure_ascii=False, separators=(",", ":"), sort_keys=False) + "\n").encode("utf-8"))
    print(f"Escrito {SALIDA.relative_to(RAIZ).as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

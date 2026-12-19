"""Junta lo que Alfa aprendió de Forever en el juego y lo suma a tools/aprendido.json (1.4.7).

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
                             "objetivos": [tipo, id, cuantos, ...],
                             "recompensas": [objeto, ...], "elegir": [objeto, ...] } },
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

1.5.6 (F1, misiones del registro): cada misión puede traer «zonas»: { "<k>": [[c, x, y], ...] },
dónde se cumple su objetivo k (1, 2...; "0" = la zona donde el mapa del juego pone sus
objetivos), al mundo como los PNJ (c = mapa del servidor, x, y enteros; Alfa los toma con un
radio de 60 yd). Y «objetivos» ya puede traer el id de un objetivo de Forever (el PNJ que cayó o
el objeto que recibiste al avanzarlo; 0 = todavía no se sabe). Para tools/guias.py: un objetivo
con id 0 y con «zonas»[k] tiene lugar (la flecha va ahí); docs/notas-1.5.6/forever.md.

1.5.6 (F4, mazmorras de Forever): de AlfaNucleoDB.mazmorras (Alfa_Mazmorras/Aprender.lua):
  "mazmorras": { "<mapa de la instancia>": { "clave": "the-hall-of-thanes", "total": n,
      "final": encuentro, "jefes": [ { "encuentro": n, "npc": n, "orden": n,
      "lugar": [plano, x, y] (0-1 en el plano de la mazmorra), "nivel": [mín, máx] }, ... ] } }
  "encuentros": { "<encuentro>": npc }   el PNJ que cierra cada encuentro (mazmorras.jefesNpc)
y lo que soltó cada jefe de esas mazmorras (mazmorras.vistos) se suma a «botin» como el de
cualquier PNJ. Nunca nombres (ni el del jefe: cada quien lo ve en su idioma).

1.5.7 (H5, entradas de las mazmorras de Forever): cada mazmorra de «mazmorras» puede traer
  "entrada": [plano, x, y]   el mapa de la zona (uiMapID) y el punto (0-100) por donde se entra,
de aprendidas[clave].entrada (la que viste tú manda sobre la que dijo la manada, f = 2); una
mazmorra con entrada y sin jefes también sale. tools/datos.py la lleva a la línea de la mazmorra.

1.7.2 (25-27):
  * El archivo vive en tools/aprendido.json y va en git (antes, fuentes/datos/aprendido.json: fuera de git, así
    que nunca llegó a ningún paquete). Se SUMA a lo que ya había (juntar_con): borrar tu SavedVariables o leer
    otra cuenta no pierde nada. El botín no se suma dos veces: de cada fuente queda la cuenta que más abrió.
  * Cada misión trae «bando»: 1 Alianza, 2 Horda (los dos: no sale). Es m.fa y, en lo guardado antes de la
    1.7.2, la facción de tus personajes (AlfaNucleoDB.inicio.ficha) si todos son de la misma.
  * No salen: lo que llama un jugador (tótems y mascotas, tipos 11 y 12; y lo de Forever que crece con su
    dueño: más de CRECE niveles entre el más bajo y el más alto), ni el corcho de pescar (CORCHO).
  * El botín que sumó tu hermandad (aprende.bm) no se lee: aquí solo va lo que viste tú.

1.7.9 (mejora 44, los jefes que marcas en el plano):
  .venv/Scripts/python -I tools/aprende.py --marcas            enseña lo que cambiaría, sin escribir
  .venv/Scripts/python -I tools/aprende.py --marcas --aplicar  lo escribe en src/Alfa_Mazmorras/LugaresForever.lua
Lee AlfaNucleoDB.mazmorras.jefesPuestos (los jefes que moviste con Mayús + arrastrar en el plano:
[instancia][encuentro] = { x, y } en yardas de la instancia) y entradaMundo (dónde apareciste al
entrar, si el juego lo dio). Solo números y solo de las mazmorras de Forever (FOREVER). Si dos
cuentas marcan el mismo jefe, el punto medio. Escribe una línea marca(instancia, encuentro, x, y)
por jefe entre «-- MARCAS» y «-- FIN MARCAS» (lo de antes en ese bloque se reemplaza); lo demás del
archivo no se toca. Se revisa a mano (git diff) antes de subirlo: una marca de ahí sirve a todos.
"""
from __future__ import annotations

import json
import math
import pathlib
import sys

import lupa.lua51 as lua51

RAIZ = pathlib.Path(__file__).resolve().parent.parent
WTF = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\WTF")
SALIDA = RAIZ / "tools" / "aprendido.json"
JUNTOS = 30
CORCHO = 35591            # 1.7.2: el corcho de pescar (lo lanza quien pesca: no es de ningún lugar)
INVOCADOS = (11, 12)      # tipos de criatura del juego: tótem y mascota de compañía
PNJ_FOREVER = 200000
CRECE = 4                 # un PNJ de Forever con más niveles de diferencia que esto es el de un jugador
BANDOS = {"Alliance": 1, "Horde": 2, "Alianza": 1, "Horda": 2}
ROLES = {"v": "vende", "i": "instructor", "b": "banquero", "g": "vuelo", "p": "posadero"}
LUGARES_FOREVER = RAIZ / "src" / "Alfa_Mazmorras" / "LugaresForever.lua"
MARCAS_INICIO, MARCAS_FIN = "-- MARCAS (tools/aprende.py --marcas --aplicar)", "-- FIN MARCAS"
TOPE_YARDAS = 5000        # 1.7.9 (44): un punto más lejos que esto del centro de la instancia no es un lugar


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
    if g is None:
        return None
    a = g["aprende"]
    z = g["mazmorras"]
    if a is None and z is None:
        return None
    # Solo lo que se usa: nada de «j» (las firmas de quien lo dijo).
    out = {k: a_python(a[k]) for k in ("m", "p", "o", "b") if a[k] is not None} if a is not None else {}
    # 1.7.2 (25): el bando de tus personajes, si todos son del mismo (nada más se lee de la ficha)
    i = g["inicio"]
    ficha = a_python(i["ficha"]) if i is not None and i["ficha"] is not None else {}
    bandos = {BANDOS.get(f.get("faccion")) for f in tabla(ficha).values() if isinstance(f, dict)}
    out["bando"] = bandos.pop() if len(bandos) == 1 else None
    # 1.5.6 (F4): lo que se aprendió de las mazmorras (sin nombres: n/loc de cada jefe no se leen).
    if z is not None:
        out["mazmorras"] = {k: a_python(z[k]) for k in ("aprendidas", "vistos", "jefesNpc") if z[k] is not None}
        # 1.7.9 (44): los jefes que pusiste en el plano y dónde apareciste (solo números: marcas())
        out["marcas"] = {k: a_python(z[k]) for k in ("jefesPuestos", "entradaMundo") if z[k] is not None}
    return out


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


def lista_ob(v) -> list:
    v = v if isinstance(v, list) else [x for _, x in sorted(tabla(v).items())]
    return [entero(x) for x in v]


def llenar_ids(destino: dict, otro: dict):
    """1.5.6 (F1): un objetivo con id 0 toma el id que otra cuenta sí aprendió (mismo tipo)."""
    a, b = lista_ob(destino.get("ob")), lista_ob(otro.get("ob"))
    if not a or len(a) != len(b) or len(a) % 3 or any(x is None for x in a + b):
        return
    cambio = False
    for i in range(0, len(a), 3):
        if a[i] == b[i] and not a[i + 1] and b[i + 1]:
            a[i + 1], cambio = b[i + 1], True
    if cambio:
        destino["ob"] = a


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


# Las mazmorras de Alfa (Alfa_Mazmorras/Datos.lua, CLAVES): clave -> mapa de la instancia
# (lo aprendido trae su «mapa» desde la 1.5.6; esto es para lo guardado antes).
CLAVES = {
    "ragefire-chasm": 389, "wailing-caverns": 43, "deadmines": 36, "shadowfang-keep": 33,
    "blackfathom-deeps": 48, "stormwind-stockade": 34, "gnomeregan": 90, "razorfen-kraul": 47,
    "scarlet-monastery": 189, "razorfen-downs": 129, "uldaman": 70, "zulfarrak": 209,
    "maraudon": 349, "sunken-temple": 109, "blackrock-depths": 230, "blackrock-spire": 229,
    "dire-maul": 429, "scholomance": 289, "stratholme": 329, "molten-core": 409,
    "onyxias-lair": 249, "blackwing-lair": 469, "zulgurub": 309, "ruins-of-ahnqiraj": 509,
    "ahnqiraj-temple": 531, "naxxramas": 533,
    "city-of-dalaran": 2959, "excavation-site-wetlands": 2998, "ruins-of-lordaeron": 2999, "the-hall-of-thanes": 3065,
}


def zonas(m) -> dict:
    """1.5.6 (F1): m.zo -> { k: [[c, x, y], ...] } (k = el objetivo; 0 = la zona del mapa del juego)."""
    out = {}
    for k, l in tabla(m.get("zo") if isinstance(m, dict) else None).items():
        k = entero(k)
        pts = puntos(l)
        if k is not None and 0 <= k <= 8 and pts:
            out[k] = pts
    return out


def sumar_zonas(destino: dict, m: dict):
    for k, pts in zonas(m).items():
        juntar(destino.setdefault(k, []), pts)


def sumar_mazmorras(todo: dict, z: dict):
    """1.5.6 (F4): los jefes de las mazmorras de Forever (mazmorras.aprendidas), el PNJ de cada
    encuentro (jefesNpc) y lo que soltó cada jefe de esas mazmorras (vistos -> «botin»)."""
    jefes_npc = set()
    for clave, a in tabla(z.get("aprendidas")).items():
        if not isinstance(a, dict):
            continue
        mapa = entero(a.get("mapa")) or CLAVES.get(clave)
        if not mapa:
            continue
        t = todo["mazmorras"].setdefault(mapa, {"clave": clave, "jefes": {}})
        total, final = entero(a.get("total")), entero(a.get("final"))
        if total and 1 <= total <= 40 and total >= (t.get("total") or 0):
            # (la cuenta que vio más jefes en una vuelta dice cuántos son y cuál cierra)
            t["total"] = total
            if final:
                t["final"] = final
        elif final and "final" not in t:
            t["final"] = final
        # 1.5.7 (H5): la entrada (la que viste tú manda sobre la de la manada)
        e = a.get("entrada")
        if isinstance(e, dict):
            ui, ex, ey = entero(e.get("m")), e.get("x"), e.get("y")
            propia = entero(e.get("f")) in (None, 1)
            if ui and isinstance(ex, (int, float)) and isinstance(ey, (int, float)) and 0 <= ex <= 100 and 0 <= ey <= 100:
                if "entrada" not in t or (propia and not t.get("_entrada_propia")):
                    t["entrada"], t["_entrada_propia"] = [ui, round(float(ex), 1), round(float(ey), 1)], propia
        for enc, j in tabla(a.get("jefes")).items():
            enc = entero(enc)
            if not enc or enc <= 0 or not isinstance(j, dict):
                continue
            r = t["jefes"].setdefault(enc, {"encuentro": enc})
            propio = entero(j.get("f")) in (None, 1)
            npc = entero(j.get("npc"))
            if npc and npc > 0:
                jefes_npc.add(npc)
                if "npc" not in r or (propio and not r.get("_npc_propio")):
                    r["npc"], r["_npc_propio"] = npc, propio
            orden = entero(j.get("orden"))
            if orden and 1 <= orden <= 40:
                # (el orden del diario del juego manda; si no, el más bajo que alguien vio)
                if j.get("od") or ("orden" not in r) or (not r.get("_od") and orden < r["orden"]):
                    r["orden"], r["_od"] = orden, bool(j.get("od")) or r.get("_od", False)
            ui, x, y = entero(j.get("ui")), j.get("x"), j.get("y")
            if ui and isinstance(x, (int, float)) and isinstance(y, (int, float)) and 0 <= x <= 1 and 0 <= y <= 1 and "lugar" not in r:
                r["lugar"] = [ui, round(float(x), 3), round(float(y), 3)]
            l1, l2 = entero(j.get("l1")), entero(j.get("l2"))
            if l1 and 1 <= l1 <= 63:
                a_, b_ = r.get("nivel", [l1, l2 or l1])
                r["nivel"] = [min(a_, l1), max(b_, l2 or l1)]
    for enc, npc in tabla(z.get("jefesNpc")).items():
        enc, npc = entero(enc), entero(npc)
        if enc and npc and enc > 0 and npc > 0:
            todo["encuentros"].setdefault(enc, npc)
    # Lo que soltó cada jefe aprendido (vistos: k = veces que se abrió, [objeto] = veces que salió).
    for npc, b in tabla(z.get("vistos")).items():
        npc = entero(npc)
        if not npc or npc not in jefes_npc or not isinstance(b, dict):
            continue
        t = todo["botin"].setdefault(npc, {"veces": 0, "objetos": {}})
        t["veces"] += entero(b.get("k")) or 0
        for item, n in b.items():
            item, n = entero(item), entero(n)
            if item and n and item > 0:
                t["objetos"][item] = t["objetos"].get(item, 0) + n


def invocado(id_: int, r) -> bool:
    """1.7.2 (25): ¿lo llama un jugador? (un tótem, una mascota, o uno de Forever que crece con su dueño)"""
    if not isinstance(r, dict):
        return False
    if entero(r.get("ct")) in INVOCADOS and not r.get("ro"):
        return True
    l1, l2 = entero(r.get("l1")), entero(r.get("l2"))
    return id_ >= PNJ_FOREVER and bool(l1 and l2) and l2 - l1 > CRECE


def todo_vacio() -> dict:
    """1.8.3 (28): el cuaderno vacío donde se suma todo (una sola lista de claves: tools/leer_juego.py la usaba copiada y
    le faltó «recompensas» cuando se agregó: KeyError al comparar lo aprendido)."""
    return {k: {} for k in ("misiones", "pnj", "objetos_mundo", "botin", "roles", "criaturas", "vende", "zonas",
                            "mazmorras", "encuentros", "bandos", "recompensas")}


def sumar(todo: dict, a: dict):
    if isinstance(a.get("mazmorras"), dict):
        sumar_mazmorras(todo, a["mazmorras"])
    for qid, m in tabla(a.get("m")).items():
        qid = entero(qid)
        if not qid or not isinstance(m, dict) or entero(m.get("f")) not in (1, 2):
            continue
        # 1.7.2 (25): el bando (varias cuentas de bandos distintos: de los dos)
        fa = entero(m.get("fa")) or a.get("bando") or 0
        todo["bandos"][qid] = todo["bandos"].get(qid, 0) | fa
        # 1.5.6 (F1): los lugares de los objetivos se juntan de todas las cuentas.
        sumar_zonas(todo["zonas"].setdefault(qid, {}), m)
        # 1.8.1 (punto 9): lo que da (rw fijo, ch a elegir; solo lo que las bases no dicen), de todas las cuentas
        for k in ("rw", "ch"):
            ids = {i for i in lista_ob(m.get(k)) if i and i > 0}
            if ids:
                todo["recompensas"].setdefault(qid, {}).setdefault(k, set()).update(ids)
        viejo = todo["misiones"].get(qid)
        prioridad = (1 if entero(m.get("f")) == 1 else 0, entero(m.get("t")) or 0)
        if viejo and viejo["_p"] >= prioridad:
            # Lo que ya hay manda; solo se llenan los huecos.
            for k in ("d", "r", "n", "x", "o", "a", "i", "ob"):
                if viejo["_m"].get(k) is None and m.get(k) is not None:
                    viejo["_m"][k] = m[k]
            llenar_ids(viejo["_m"], m)
            continue
        nuevo = dict(m)
        if viejo:
            for k, v in viejo["_m"].items():
                nuevo.setdefault(k, v)
            llenar_ids(nuevo, viejo["_m"])
        todo["misiones"][qid] = {"_p": prioridad, "_m": nuevo}
    for k, destino in (("p", "pnj"), ("o", "objetos_mundo")):
        for id_, r in tabla(a.get(k)).items():
            id_ = entero(id_)
            if not id_ or not isinstance(r, (dict, list)) or (k == "o" and id_ == CORCHO) or (k == "p" and invocado(id_, r)):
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
        if not ref or not isinstance(b, dict) or ref == -CORCHO:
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
        if todo["bandos"].get(qid) in (1, 2) and r:
            r["bando"] = todo["bandos"][qid]
        z = todo["zonas"].get(qid) or {}
        if z:
            r["zonas"] = {str(k): z[k] for k in sorted(z)}
        w = todo["recompensas"].get(qid) or {}
        for k, campo in (("rw", "recompensas"), ("ch", "elegir")):
            if w.get(k):
                r[campo] = sorted(w[k])
        if r:
            misiones[str(qid)] = r
    # 1.7.2 (26): una de nivel más bajo que «la de antes» no es su continuación (las da el mismo personaje)
    for r in misiones.values():
        antes = misiones.get(str((r.get("antes") or [0])[0]))
        if antes and antes.get("nivel") and r.get("nivel") and antes["nivel"] > r["nivel"]:
            del r["antes"]
    mazmorras = {}
    for mapa in sorted(todo["mazmorras"]):
        t = todo["mazmorras"][mapa]
        jefes = []
        for enc in sorted(t["jefes"], key=lambda e: (t["jefes"][e].get("orden", 99), e)):
            j = {k: v for k, v in t["jefes"][enc].items() if not k.startswith("_")}
            jefes.append(j)
        if not jefes and not t.get("entrada"):
            continue
        x = {"clave": t["clave"], "jefes": jefes}
        for k in ("total", "final", "entrada"):
            if t.get(k):
                x[k] = t[k]
        mazmorras[str(mapa)] = x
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
        "mazmorras": mazmorras,
        "encuentros": {str(k): v for k, v in sorted(todo["encuentros"].items())},
    }


CONTRADICHAS: list = []  # 1.8.3 (28): los campos que lo nuevo contradijo (se cuentan al escribir)


def juntar_con(viejo: dict, nuevo: dict) -> dict:
    """1.7.2 (25): lo nuevo encima de lo que ya había en tools/aprendido.json. En una misión manda lo nuevo y lo
    que hoy no se sabe se queda como estaba; los lugares se juntan; del botín queda la cuenta que más abrió."""
    out = {"version": 1}
    def por_id(clave, unir):
        a, b = viejo.get(clave) or {}, nuevo.get(clave) or {}
        ids = sorted(set(a) | set(b), key=int)
        out[clave] = {i: unir(a[i], b[i]) if i in a and i in b else (b[i] if i in b else a[i]) for i in ids}
    def lugares(a, b):
        l = [list(p) for p in a]
        juntar(l, b)
        return l
    def mision(a, b):
        r = {**a, **b}
        # 1.8.3 (28): un dato mal aprendido no entra. Si lo nuevo contradice lo que ya estaba (quién la da, quién la recibe,
        # el nivel), se queda lo de antes y se dice: un juego que cambia de opinión una vez no vale más que lo ya visto.
        for campo in ("inicio", "fin", "nivel"):
            if a.get(campo) and b.get(campo) and a[campo] != b[campo]:
                r[campo] = a[campo]
                CONTRADICHAS.append(campo)
        if a.get("bando") != b.get("bando"):  # (las dos facciones la tienen, o antes no se sabía)
            r.pop("bando", None)
            if not (a.get("bando") and b.get("bando")) and (a.get("inicio") == b.get("inicio")):
                r["bando"] = a.get("bando") or b.get("bando")
        if a.get("zonas") and b.get("zonas"):
            r["zonas"] = {k: lugares(a["zonas"].get(k, []), b["zonas"].get(k, [])) for k in sorted(set(a["zonas"]) | set(b["zonas"]))}
        return r
    def bicho(a, b):
        r = {**a, **b}
        if a.get("nivel") and b.get("nivel"):
            r["nivel"] = [min(a["nivel"][0], b["nivel"][0]), max(a["nivel"][1], b["nivel"][1])]
        if 1 in (a.get("desollable"), b.get("desollable")):
            r["desollable"] = 1
        return r
    por_id("misiones", mision)
    por_id("pnj", lugares)
    por_id("objetos_mundo", lugares)
    por_id("botin", lambda a, b: b if b["veces"] >= a["veces"] else a)
    por_id("roles", lambda a, b: sorted(set(a) | set(b)))
    por_id("criaturas", bicho)
    por_id("vende", lambda a, b: sorted(set(a) | set(b)))
    por_id("mazmorras", lambda a, b: b if len(b.get("jefes", ())) >= len(a.get("jefes", ())) else {**b, **a})
    por_id("encuentros", lambda a, b: b)
    return out


def forever() -> set:
    """1.7.9 (44): las mazmorras de Forever (las clásicas ya traen sus lugares de las bases libres)."""
    return {m for m in CLAVES.values() if m >= 2000}


def numero(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)) or math.isnan(v) or math.isinf(v):
        return None
    return float(v)


def marcas(lista: list) -> dict:
    """1.7.9 (44): de cada cuenta, los jefes puestos y la entrada -> {inst: {enc | "entrada": (x, y)}}
    (si varias cuentas marcan lo mismo, el punto medio). Solo números y solo mazmorras de Forever."""
    juntas: dict = {}
    fv = forever()
    for d in lista:
        m = tabla((d or {}).get("marcas"))
        for inst, jefes in tabla(m.get("jefesPuestos")).items():
            inst = entero(inst) if not isinstance(inst, str) else (int(inst) if inst.isdigit() else None)
            if inst not in fv:
                continue
            for enc, p in tabla(jefes).items():
                enc = entero(enc) if not isinstance(enc, str) else (int(enc) if enc.isdigit() else None)
                if not enc or enc <= 0 or not isinstance(p, dict):
                    continue
                x, y = numero(p.get("x")), numero(p.get("y"))
                if x is None or y is None or abs(x) > TOPE_YARDAS or abs(y) > TOPE_YARDAS:
                    continue
                juntas.setdefault(inst, {}).setdefault(enc, []).append((x, y))
        for inst, e in tabla(m.get("entradaMundo")).items():
            inst = entero(inst) if not isinstance(inst, str) else (int(inst) if inst.isdigit() else None)
            if inst not in fv or not isinstance(e, dict):
                continue
            x, y = numero(e.get("x")), numero(e.get("y"))
            if x is not None and y is not None and abs(x) <= TOPE_YARDAS and abs(y) <= TOPE_YARDAS:
                juntas.setdefault(inst, {}).setdefault("entrada", []).append((x, y))
    out: dict = {}
    for inst, t in juntas.items():
        for k, pts in t.items():
            out.setdefault(inst, {})[k] = (round(sum(p[0] for p in pts) / len(pts), 1), round(sum(p[1] for p in pts) / len(pts), 1))
    return out


def lugares_de_hoy(texto: str) -> dict:
    """Lo que LugaresForever.lua ya dice (para enseñar qué cambia): {inst: {enc | "entrada": (x, y)}}."""
    import re
    out: dict = {}
    inst = None
    for linea in texto.split("\n"):
        m = re.match(r"\s*\[(\d+)\]\s*=\s*\{\s*$", linea)
        if m and int(m.group(1)) >= 2000:
            inst = int(m.group(1))
            continue
        m = re.match(r"\s*entrada\s*=\s*\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}", linea)
        if m and inst:
            out.setdefault(inst, {})["entrada"] = (float(m.group(1)), float(m.group(2)))
            continue
        m = re.match(r"\s*\[(\d+)\]\s*=\s*\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}", linea)
        if m and inst:
            out.setdefault(inst, {})[int(m.group(1))] = (float(m.group(2)), float(m.group(3)))
            continue
        m = re.match(r"\s*marca\((\d+),\s*(\d+|\"entrada\"),\s*(-?[\d.]+),\s*(-?[\d.]+)\)", linea)
        if m:
            k = m.group(2)
            out.setdefault(int(m.group(1)), {})["entrada" if k.startswith('"') else int(k)] = (float(m.group(3)), float(m.group(4)))
    return out


def con_marcas(texto: str, nuevas: dict) -> str:
    """El texto de LugaresForever.lua con el bloque de marcas reemplazado (lo demás, igual)."""
    if MARCAS_INICIO not in texto or MARCAS_FIN not in texto:
        raise SystemExit(f"{LUGARES_FOREVER.name} no tiene el bloque «{MARCAS_INICIO}» … «{MARCAS_FIN}»")
    a = texto.index(MARCAS_INICIO) + len(MARCAS_INICIO)
    b = texto.index(MARCAS_FIN)
    lineas = []
    for inst in sorted(nuevas):
        for k in sorted(nuevas[inst], key=lambda k: (k != "entrada", k if k != "entrada" else 0)):
            x, y = nuevas[inst][k]
            clave = '"entrada"' if k == "entrada" else str(k)
            lineas.append(f"marca({inst}, {clave}, {x:g}, {y:g})")
    return texto[:a] + "\n" + "".join(l + "\n" for l in lineas) + texto[b:]


def main_marcas(archivos: list, aplicar: bool) -> int:
    """1.7.9 (44): tus marcas del plano -> LugaresForever.lua (con revisión a mano)."""
    lista = []
    for a in archivos:
        try:
            d = leer(a)
        except Exception as e:  # un archivo roto no corta a los demás
            print(f"No pude leer {a}: {e}")
            continue
        if d:
            lista.append(d)
    nuevas = marcas(lista)
    if not nuevas:
        print("No hay jefes marcados en el plano de una mazmorra de Forever (Mayús + arrastrar un jefe, y sal del juego).")
        return 1
    texto = LUGARES_FOREVER.read_bytes().decode("utf-8")
    hoy = lugares_de_hoy(texto)
    cambios = 0
    for inst in sorted(nuevas):
        print(f"Mazmorra {inst}:")
        for k, (x, y) in sorted(nuevas[inst].items(), key=lambda kv: str(kv[0])):
            antes = hoy.get(inst, {}).get(k)
            if antes and math.hypot(antes[0] - x, antes[1] - y) < 0.5:
                print(f"  {k}: ({x:g}, {y:g}) igual que antes")
                continue
            cambios += 1
            if antes:
                print(f"  {k}: ({antes[0]:g}, {antes[1]:g}) -> ({x:g}, {y:g}), {math.hypot(antes[0] - x, antes[1] - y):.0f} yd")
            else:
                print(f"  {k}: nuevo en ({x:g}, {y:g})")
    print(f"{sum(len(t) for t in nuevas.values())} marcas de {len(nuevas)} mazmorras de Forever; {cambios} cambian.")
    if not aplicar:
        print("Para escribirlas: --marcas --aplicar (y revisa el git diff antes de subirlo).")
        return 0
    # (las del bloque de antes que ya no marcaste se quedan: se suman a las nuevas)
    viejas = {}
    a = texto.find(MARCAS_INICIO)
    if a >= 0:
        viejas = lugares_de_hoy(texto[a:texto.find(MARCAS_FIN)])
    for inst, t in nuevas.items():
        viejas.setdefault(inst, {}).update(t)
    nuevo = con_marcas(texto, viejas)
    if nuevo != texto:
        LUGARES_FOREVER.write_bytes(nuevo.encode("utf-8"))
        print(f"Escrito {LUGARES_FOREVER.relative_to(RAIZ).as_posix()}: revisa el git diff antes de subirlo.")
    else:
        print("Nada que escribir.")
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ver = "--ver" in sys.argv
    archivos = [pathlib.Path(a) for a in args] or sorted(WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua"))
    if "--marcas" in sys.argv:
        return main_marcas(archivos, "--aplicar" in sys.argv)
    todo = todo_vacio()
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
          f"criaturas {len(datos['criaturas'])}, comerciantes {len(datos['vende'])}, "
          f"misiones con lugar de objetivos {sum(1 for m in datos['misiones'].values() if m.get('zonas'))}, "
          f"mazmorras {len(datos['mazmorras'])} ({sum(len(m['jefes']) for m in datos['mazmorras'].values())} jefes), "
          f"encuentros {len(datos['encuentros'])}.")
    if ver:
        return 0
    if SALIDA.exists():
        datos = juntar_con(json.loads(SALIDA.read_text(encoding="utf-8")), datos)
    # (un registro por línea: en git se ve qué se aprendió)
    partes = []
    for k, v in datos.items():
        if isinstance(v, dict) and v:
            partes.append(f'"{k}": {{\n' + ",\n".join(f'"{i}":' + json.dumps(x, ensure_ascii=False, separators=(",", ":")) for i, x in v.items()) + "\n}")
        else:
            partes.append(f'"{k}": ' + json.dumps(v))
    SALIDA.write_bytes(("{\n" + ",\n".join(partes) + "\n}\n").encode("utf-8"))
    if CONTRADICHAS:
        print(f"AVISO: {len(CONTRADICHAS)} datos nuevos contradecían lo ya aprendido ({', '.join(sorted(set(CONTRADICHAS)))}): se quedó lo de antes.")
    print(f"Escrito {SALIDA.relative_to(RAIZ).as_posix()}: " + ", ".join(f"{k} {len(v)}" for k, v in datos.items() if isinstance(v, dict)))
    return 0


if __name__ == "__main__":
    sys.exit(main())

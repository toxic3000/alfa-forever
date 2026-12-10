"""Alfa 1.7.0 (D1, D2): el botín de toda criatura, en su propio paquete a pedido (Alfa_Datos_Botin).

Uso (desde la raíz):
  python -I tools/botin.py              arma src/Alfa_Datos_Botin desde fuentes/<base>/mundo.sqlite
                                        (python -I tools/fuentes.py las baja; no van en git)
  python -I tools/botin.py --revisar    revisa el paquete armado (lo corre tools/prueba.py): formato, %
                                        entre 0 y 100, ids en orden, cuántas criaturas, .toc y licencias; con
                                        las bases en disco, además, que esté al día con este armador

Antes (hasta la 1.6.x) Alfa tenía el botín completo solo de 253 jefes (Alfa_Datos/Botin.lua) y, para las
demás criaturas, una lista al revés hecha desde «quién suelta cada objeto» con tope de 15 por objeto
(AD.LoQueSuelta, incompleta a propósito). Las bases libres traen 4 164 criaturas con su tabla.

Lo que va, por criatura (una línea «id<TAB>campos», campos por «;», listas por «,»; ids en orden):
  1 objetos     id,%,...  de 1 % para arriba, los de misión (% negativo) y los raros propios (verdes o
                mejores que sueltan POCOS o menos, desde RARO %); de más probable a menos; hasta TOPE
  2 cuántos     id,mín,máx,...  solo los que dejan más de uno
  3 del mundo   calidad,%,nivel mín,nivel máx,...  lo que sueltan casi todas las criaturas de su nivel
                (referencias de más de GRANDE objetos u objetos que sueltan más de POCOS), sumado por calidad
                («un verde al azar de nivel 20-25»); el % es la suma (cuántos por cada 100 muertes)
  4 oro         mín,máx (cobre)
  5 desuello    id,%,...  (desde MIN_PIEL %)
  6 robo        id,%,...  (desde MIN_ROBO %)
Los % son los de las bases (servidores hechos por la comunidad, no de Blizzard): en el juego se dicen
«aprox.» y al lado va lo que viste tú (Alfa_Nucleo/Aprende.lua).

Las cuentas son las de tools/datos.py (grupos, referencias que se tiran `maxcount` veces, el mejor % por
objeto), más referencias dentro de referencias (hasta HONDO). Solo números: los nombres los da el juego.
"""
from __future__ import annotations

import pathlib
import re
import sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import datos as DT  # noqa: E402

PAQUETE = DT.RAIZ / "src" / "Alfa_Datos_Botin"
ARCHIVO = "Botin.lua"
ESQUEMA_BOTIN = 1   # súbelo cuando cambie lo que lee Alfa_Nucleo/DatosBotin.lua (y su BOT.ESQUEMA)
MIN_PCT = 1.0       # lo que se lista: de 1 % para arriba (o de misión)
RARO_PCT = 0.05     # y los raros propios desde 0,05 %
POCOS = 40          # un objeto que sueltan POCOS criaturas o menos no es «de todo el mundo»
GRANDE = 20         # una referencia de más de GRANDE objetos es botín «de todo el mundo»
TOPE = 40           # objetos listados por criatura
TOPE_ROBO = 20
MIN_PIEL = 0.5
MIN_ROBO = 1.0
MIN_MUNDO = 0.1     # una calidad del mundo que suma menos que esto no va
HONDO = 3           # referencias dentro de referencias
MINIMO = 4000       # criaturas: menos que esto es un paquete roto (las bases traen 4 164 con tabla)
LICENCIAS = (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
             ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md"))

TOC = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Botín
## Notes: Lo que suelta cada criatura, con su probabilidad, su oro, su piel y lo que se le puede robar. Se carga al pedirlo, nunca en combate.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa_Nucleo
## LoadOnDemand: 1
## Category: Alfa

Botin.lua
"""
LEEME = """# Alfa_Datos_Botin

El botín de cada criatura (1.7.0): todo lo que suelta con su probabilidad, cuántos deja, lo que
cae de todo el mundo (sumado por calidad), su oro, su piel y lo que se le puede robar. Lo arma
`python -I tools/botin.py` desde las dos bases libres de abajo; no se edita a mano. Va aparte
porque solo lo piden la ficha de una criatura, su cuadro y «Hacer oro»: quien no los usa no lo carga.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números (ids, porcentajes, cantidades, niveles, cobre). Ningún texto de Blizzard: los nombres
los da el juego. Los porcentajes vienen de servidores hechos por la comunidad, no de Blizzard: Alfa
los enseña como aproximados. World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas
bases están afiliadas a Blizzard.
"""
CABECERA = ("-- Alfa - Botín de cada criatura: armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y\n"
            "-- CMaNGOS Classic-DB (GPL-3.0); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el juego.\n"
            "-- Una línea por criatura: id<TAB>objetos;cuántos;del mundo;oro;desuello;robo (ver tools/botin.py).\n"
            "local D = AlfaDatos if not (D and D.Agregar) then return end\n")


def tablas(c, tabla) -> dict:
    t = defaultdict(list)
    for r in DT.filas(c, tabla):
        t[r["entry"]].append(r)
    return t


def recorrer(filas_, ref, factor=1.0, n=1, hondo=0, grande=False, cuenta=None, arriba=True):
    """(objeto, % por muerte, fila, de misión, de una referencia grande) de un pedazo de tabla.
    Como tools/datos.py (probabilidades_botin): los grupos (_probabilidades), una referencia se tira
    `maxcount` veces (1-(1-p)^n) y su fila vale `chance or 100`. De misión, solo lo directo de arriba.
    `cuenta`, si viene: {"hondas": referencias que se quedaron sin abrir por HONDO}."""
    for r, ch in DT._probabilidades(filas_):
        m = r.get("mincountorref") or 0
        if m < 0:
            sub = ref.get(-m)
            if not sub:
                continue
            if hondo >= HONDO:
                if cuenta is not None:
                    cuenta["hondas"] = cuenta.get("hondas", 0) + 1
                continue
            p_fila = DT.veces(ch or 100, n) if n > 1 else (ch or 100)
            yield from recorrer(sub, ref, factor * p_fila / 100, r.get("maxcount") or 1, hondo + 1,
                                grande or len(sub) > GRANDE, cuenta, False)
        else:
            p = DT.veces(ch, n) if n > 1 else ch
            quest = arriba and (r.get("chanceorquestchance") or 0) < 0
            yield r["item"], factor * p, r, quest, grande


def grupos_pasados(filas_) -> int:
    """Grupos cuyos % fijos suman más de 100 (un error de la base: se cuentan en la nota)."""
    g = defaultdict(float)
    for r in filas_:
        if r.get("groupid"):
            g[r["groupid"]] += abs(r.get("chanceorquestchance") or 0)
    return sum(1 for v in g.values() if v > 100.0001)


def nivel_de(it, item) -> int:
    r = it.get(item) or {}
    n = int(DT._c(r, "required_level", "requiredlevel") or 0)
    return n if n > 0 else int(DT._c(r, "item_level", "itemlevel") or 0)


def calidad_de(it, item) -> int:
    return int(DT._c(it.get(item) or {}, "quality") or 0)


def armar_base(c) -> tuple[dict, dict]:
    """{npc: registro} de una base y sus cuentas."""
    ct = DT.plantillas(c, "creature_template")
    it = DT.plantillas(c, "item_template")
    loot, ref = tablas(c, "creature_loot_template"), tablas(c, "reference_loot_template")
    piel, robo = tablas(c, "skinning_loot_template"), tablas(c, "pickpocketing_loot_template")
    cuenta = {"grupos_pasados": sum(grupos_pasados(rs) for rs in loot.values())}
    # Cuántas tablas sueltan cada objeto directo (para «de todo el mundo»).
    sueltan = defaultdict(int)
    for rs in loot.values():
        for i in {r["item"] for r in rs if (r.get("mincountorref") or 0) >= 0}:
            sueltan[i] += 1
    out = {}
    for e, r in ct.items():
        lid = int(DT._c(r, "loot_id", "lootid") or 0)
        sid = int(DT._c(r, "skinning_loot_id", "skinninglootid") or 0)
        pid = int(DT._c(r, "pickpocket_loot_id", "pickpocketlootid") or 0)
        oro = (int(DT._c(r, "gold_min", "minlootgold") or 0), int(DT._c(r, "gold_max", "maxlootgold") or 0))
        reg = {"objetos": [], "cuantos": [], "mundo": [], "oro": oro if oro[1] > 0 else None, "piel": [], "robo": []}
        if lid in loot:
            mejor = {}
            for item, p, fila, quest, grande in recorrer(loot[lid], ref, cuenta=cuenta):
                if p <= 0:
                    continue
                v = mejor.get(item)
                if not v or p > v[0]:
                    mejor[item] = (p, quest, fila, grande)
            mundo = {}
            for item, (p, quest, fila, grande) in mejor.items():
                q = calidad_de(it, item)
                comun = grande or sueltan.get(item, 0) > POCOS
                if quest or p >= MIN_PCT or (not comun and q >= 2 and p >= RARO_PCT):
                    reg["objetos"].append((item, -p if quest else p))
                    a, b = DT._cuantos(fila) if not grande else (1, 1)
                    if b > 1:
                        reg["cuantos"].append((item, a, b))
                elif comun:
                    w = mundo.setdefault(q, [0.0, None, None])
                    w[0] += p
                    n = nivel_de(it, item)
                    if n > 0:
                        w[1] = n if w[1] is None else min(w[1], n)
                        w[2] = n if w[2] is None else max(w[2], n)
            reg["objetos"].sort(key=lambda x: (-abs(x[1]), x[0]))  # (como botin_de de tools/datos.py)
            reg["objetos"] = reg["objetos"][:TOPE]
            listados = {i for i, _ in reg["objetos"]}
            reg["cuantos"] = sorted(x for x in reg["cuantos"] if x[0] in listados)
            reg["mundo"] = [(q, min(100.0, w[0]), w[1] or 0, w[2] or 0) for q, w in sorted(mundo.items()) if w[0] >= MIN_MUNDO]
        if sid in piel:
            m = {}
            for item, p, _f, _q, _g in recorrer(piel[sid], ref):
                m[item] = max(p, m.get(item, 0))
            reg["piel"] = sorted(((i, p) for i, p in m.items() if p >= MIN_PIEL), key=lambda x: (-x[1], x[0]))
        if pid in robo:
            m = {}
            for item, p, _f, _q, _g in recorrer(robo[pid], ref):
                m[item] = max(p, m.get(item, 0))
            reg["robo"] = sorted(((i, p) for i, p in m.items() if p >= MIN_ROBO), key=lambda x: (-x[1], x[0]))[:TOPE_ROBO]
        if reg["objetos"] or reg["mundo"] or reg["oro"] or reg["piel"] or reg["robo"]:
            out[e] = reg
    return out, cuenta


def pct(p: float) -> str:
    a = abs(p)
    a = round(a, 2) if a < 1 else round(a, 1)
    if a == 0:
        a = 0.01
    s = f"{a:g}"
    return "-" + s if p < 0 else s


def linea(e: int, reg: dict) -> str:
    def lst(xs):
        return ",".join(str(x) for x in xs)
    campos = [
        lst(v for i, p in reg["objetos"] for v in (i, pct(p))),
        lst(v for t in reg["cuantos"] for v in t),
        lst(v for q, p, a, b in reg["mundo"] for v in (q, pct(p), a, b)),
        lst(reg["oro"]) if reg["oro"] else "",
        lst(v for i, p in reg["piel"] for v in (i, pct(p))),
        lst(v for i, p in reg["robo"] for v in (i, pct(p))),
    ]
    return f"{e}\t" + ";".join(campos).rstrip(";")


def texto_paquete(d: dict) -> str:
    cuerpo = "\n".join(linea(e, d[e]) for e in sorted(d) if isinstance(e, int) and e > 0)
    return (CABECERA + f'D.Agregar("esquema_botin", "{ESQUEMA_BOTIN}")\n'
            + 'D.Agregar("suelta", [[\n' + cuerpo + "\n]])\n")


def armar() -> tuple[dict, dict] | None:
    v, cm = DT.abrir("vmangos"), DT.abrir("cmangos")
    if not v and not cm:
        return None
    d, cuenta = {}, {}
    if v:
        d, cv = armar_base(v)
        cuenta = {"vmangos": len(d), **{k + "_v": n for k, n in cv.items()}}
    if cm:
        dc, cc = armar_base(cm)
        nuevos = {e: r for e, r in dc.items() if e not in d}
        d.update(nuevos)
        cuenta.update({"cmangos": len(nuevos), **{k + "_c": n for k, n in cc.items()}})
        cuenta["_dc"] = dc
    return d, cuenta


def concordancia(d: dict, dc: dict) -> tuple[int, int]:
    """(pares parecidos, pares comparados): objetos de 1 % o más en las dos bases, con a lo más 25 % de
    diferencia relativa entre sus %."""
    bien = total = 0
    for e, r in d.items():
        o = dc.get(e)
        if not o:
            continue
        b = {i: abs(p) for i, p in o["objetos"]}
        for i, p in r["objetos"]:
            p = abs(p)
            if p >= 1 and b.get(i, 0) >= 1:
                total += 1
                if abs(p - b[i]) <= 0.25 * max(p, b[i]):
                    bien += 1
    return bien, total


def escribir() -> int:
    r = armar()
    if r is None:
        print("Faltan las bases: corre antes  python -I tools/fuentes.py")
        return 1
    d, cuenta = r
    dc = cuenta.pop("_dc", {})
    PAQUETE.mkdir(parents=True, exist_ok=True)
    DT.escribir(PAQUETE / ARCHIVO, texto_paquete(d))
    DT.escribir(PAQUETE / "Alfa_Datos_Botin.toc", TOC)
    DT.escribir(PAQUETE / "LEEME.md", LEEME)
    for base, archivo, nombre in LICENCIAS:
        origen = DT.FUENTES / base / archivo
        if origen.exists():
            (PAQUETE / nombre).write_bytes(origen.read_bytes())
    tam = (PAQUETE / ARCHIVO).stat().st_size
    n_obj = sum(len(x["objetos"]) for x in d.values())
    print(f"BOTIN: {len(d)} criaturas ({cuenta.get('vmangos', 0)} de VMaNGOS, {cuenta.get('cmangos', 0)} de CMaNGOS), "
          f"{n_obj} objetos listados, {sum(1 for x in d.values() if x['oro'])} con oro, "
          f"{sum(1 for x in d.values() if x['piel'])} con piel, {sum(1 for x in d.values() if x['robo'])} con robo; "
          f"{tam // 1024} KB")
    print("BOTIN: grupos que pasan de 100 % en la base (error de la base, se usan como vienen):",
          cuenta.get("grupos_pasados_v", 0), "VMaNGOS,", cuenta.get("grupos_pasados_c", 0), "CMaNGOS;",
          "referencias sin abrir por hondas:", cuenta.get("hondas_v", 0) + cuenta.get("hondas_c", 0))
    if dc:
        b, t = concordancia(d, dc)
        print(f"BOTIN: VMaNGOS y CMaNGOS coinciden (±25 %) en {b} de {t} objetos de 1 % o más"
              + (f" ({100 * b / t:.0f} %)" if t else ""))
    return 0


# ---------------------------------------------------------------------------
# --revisar (D2): lo corre tools/prueba.py
# ---------------------------------------------------------------------------
LINEA = re.compile(r"^(\d+)\t(.*)$")


def _numeros(s: str) -> list | None:
    if s == "":
        return []
    try:
        return [float(x) for x in s.split(",")]
    except ValueError:
        return None


def revisar_texto(texto: str) -> tuple[list, int]:
    """(problemas, criaturas) del texto de Botin.lua."""
    problemas = []
    m = re.search(r'D\.Agregar\("esquema_botin", "(\d+)"\)', texto)
    if not m:
        problemas.append("Botin.lua sin su línea de esquema")
    elif int(m.group(1)) != ESQUEMA_BOTIN:
        problemas.append(f"Botin.lua dice esquema {m.group(1)}; tools/botin.py arma el {ESQUEMA_BOTIN}")
    b = re.search(r'D\.Agregar\("suelta", \[\[\n(.*?)\n\]\]\)', texto, re.S)
    if not b:
        return problemas + ['Botin.lua sin su bloque «suelta»'], 0
    antes, n, malas = 0, 0, []
    for k, l in enumerate(b.group(1).split("\n"), 1):
        mm = LINEA.match(l)
        if not mm:
            malas.append(f"línea {k}: forma rara")
            continue
        e = int(mm.group(1))
        if e <= antes:
            malas.append(f"línea {k}: id {e} fuera de orden")
        antes = e
        n += 1
        c = (mm.group(2).split(";") + [""] * 6)[:6]
        if len(mm.group(2).split(";")) > 6:
            malas.append(f"{e}: más de 6 campos")
        v = [_numeros(x) for x in c]
        if any(x is None for x in v):
            malas.append(f"{e}: un número que no es número")
            continue
        obj, cua, mun, oro, piel, rob = v
        for nombre, xs, paso in (("objetos", obj, 2), ("cuántos", cua, 3), ("del mundo", mun, 4), ("desuello", piel, 2),
                                 ("robo", rob, 2)):
            if len(xs) % paso:
                malas.append(f"{e}: {nombre} incompleto")
        for nombre, xs in (("objetos", obj), ("desuello", piel), ("robo", rob)):
            for i in range(0, len(xs) - 1, 2):
                if xs[i] <= 0 or xs[i] != int(xs[i]):
                    malas.append(f"{e}: {nombre} con un id raro ({xs[i]:g})")
                if not 0 < abs(xs[i + 1]) <= 100:
                    malas.append(f"{e}: {nombre} con {xs[i + 1]:g} % (fuera de 0-100)")
                if nombre != "objetos" and xs[i + 1] < 0:
                    malas.append(f"{e}: {nombre} con un % de misión")
        for i in range(0, len(cua) - 2, 3):
            if not 1 <= cua[i + 1] <= cua[i + 2] <= 255:
                malas.append(f"{e}: cuántos {cua[i + 1]:g}-{cua[i + 2]:g} del {cua[i]:g}")
        for i in range(0, len(mun) - 3, 4):
            q, p, a, z = mun[i:i + 4]
            if not (0 <= q <= 6 and 0 < p <= 100 and 0 <= a <= z <= 70):
                malas.append(f"{e}: del mundo raro ({q:g},{p:g},{a:g},{z:g})")
        if oro and not (len(oro) == 2 and 0 <= oro[0] <= oro[1]):
            malas.append(f"{e}: oro raro ({c[3]})")
        if not (obj or mun or oro or piel or rob):
            malas.append(f"{e}: línea vacía")
    if malas:
        problemas.append(f"Botin.lua: {len(malas)} líneas mal (" + "; ".join(malas[:5]) + (" …" if len(malas) > 5 else "") + ")")
    if n < MINIMO:
        problemas.append(f"Botin.lua con {n} criaturas (mínimo {MINIMO})")
    return problemas, n


def revisar(carpeta: pathlib.Path = PAQUETE) -> int:
    problemas = []
    toc = carpeta / "Alfa_Datos_Botin.toc"
    if not toc.exists():
        print(f"BOTIN: falta {toc.relative_to(DT.RAIZ) if toc.is_relative_to(DT.RAIZ) else toc}")
        return 1
    t = toc.read_text(encoding="utf-8")
    for need in ("## LoadOnDemand: 1", "## Dependencies: Alfa_Nucleo", "## Interface: 16001", ARCHIVO):
        if need not in t:
            problemas.append(f"el .toc no trae «{need}»")
    for _b, _a, nombre in LICENCIAS:
        if not (carpeta / nombre).exists():
            problemas.append(f"falta la licencia {nombre}")
    if not (carpeta / "LEEME.md").exists():
        problemas.append("falta LEEME.md")
    lector = DT.RAIZ / "src" / "Alfa_Nucleo" / "DatosBotin.lua"
    m = re.search(r"AD\.ESQUEMA_BOTIN\s*=\s*(\d+)", lector.read_text(encoding="utf-8")) if lector.exists() else None
    if not m or int(m.group(1)) != ESQUEMA_BOTIN:
        problemas.append(f"Alfa_Nucleo/DatosBotin.lua lee el formato {m and m.group(1)}; tools/botin.py arma el {ESQUEMA_BOTIN}")
    archivo = carpeta / ARCHIVO
    n = 0
    if not archivo.exists():
        problemas.append(f"falta {ARCHIVO}")
    else:
        texto = archivo.read_bytes().decode("utf-8")
        p, n = revisar_texto(texto)
        problemas += p
        # Con las bases en disco: ¿está al día con este armador? (otro armado da otro texto)
        if DT.abrir("vmangos") or DT.abrir("cmangos"):
            r = armar()
            if r is not None:
                d, cuenta = r
                cuenta.pop("_dc", None)
                if texto_paquete(d) != texto:
                    problemas.append("Botin.lua no está al día: corre  python -I tools/botin.py")
    if problemas:
        for x in problemas:
            print("BOTIN:", x)
        print(f"BOTIN: {len(problemas)} problemas")
        return 1
    print(f"BOTIN: bien ({n} criaturas)")
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if "--revisar" in sys.argv:
        return revisar()
    return escribir()


if __name__ == "__main__":
    sys.exit(main())

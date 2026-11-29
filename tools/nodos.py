"""Arma la base de nodos propia de Recolección (1.4.7) desde VMaNGOS y CMaNGOS.

Uso (desde la raíz; antes: python -I tools/fuentes.py):
  python -I tools/nodos.py              arma src/Alfa_Recoleccion/BaseAlfa.lua y la comparación
  python -I tools/nodos.py --sin-comparar  solo arma

Sale:
  src/Alfa_Recoleccion/BaseAlfa.lua   la base de Alfa (compacta: cada zona un texto «x,y,...»)
  docs/notas-1.4.7/nodos.md           cuánto de la base vieja (GatherLite) cubre la nueva

De dónde sale cada cosa:
  - La lista de recursos (RECURSOS, abajo) la escribió Alfa a mano, con lo que se sabe
    del juego: el id del objeto de cada filón, hierba, cofre o banco de peces y el
    nivel de oficio que pide. Nada de un sitio web ni de otro addon.
  - Los lugares: las tablas `gameobject` (con `gameobject_spawn_entry` de CMaNGOS para
    los puntos de id 0, que el servidor llena con uno de varios recursos) y
    `pool_gameobject` (solo para contar cuántos van «uno de estos») de VMaNGOS
    (GPL-2.0 o posterior; lo de la 1.12) y CMaNGOS Classic-DB (GPL-3.0). Primero
    VMaNGOS; de CMaNGOS solo los puntos que no estén ya a menos de JUNTAR yardas.
  - Las variantes de un recurso (el mismo filón con otro id) se encuentran en
    `gameobject_template`: mismo tipo (3 = recurso o cofre, 25 = banco de peces), la
    misma cerradura (data0) y el mismo botín (data1). Los cofres no se expanden (la
    cerradura de cofre la comparten barriles y cajas).
  - Del mundo al mapa con las mismas cuentas de tools/datos.py (`marcos`, `a_mapa`).

Regla (docs/LEGAL.md): solo números (ids y lugares). Ningún nombre ni texto de Blizzard
(los nombres los pone el juego y el catálogo de Alfa).
"""
from __future__ import annotations

import math
import pathlib
import re
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import datos  # noqa: E402  (las bases, los marcos y del mundo al mapa)

SALIDA = RAIZ / "src" / "Alfa_Recoleccion" / "BaseAlfa.lua"
NOTAS = RAIZ / "docs" / "notas-1.4.7" / "nodos.md"
BASE_VIEJA = RAIZ / "src" / "Alfa_Recoleccion" / "Base.lua"
CATALOGO = RAIZ / "src" / "Alfa_Recoleccion" / "Catalogo.lua"
JUNTAR = 5.0       # yardas: dos puntos más cerca que esto (del mismo recurso) son uno
CUBRE = 40.0       # yardas: un punto viejo está cubierto si hay uno nuevo del mismo recurso así de cerca
META = 95.0        # % de cobertura para dejar la base vieja (1.5.0)

# ---------------------------------------------------------------------------
# La lista de Alfa: (clave del catálogo, tipo, nivel de oficio, ids del juego).
# La clave es la de Alfa_Recoleccion/Catalogo.lua (ahí están los nombres en cada
# idioma y los colores de nivel); un id que el catálogo no tenga se le suma a su
# recurso al cargar (Nodos.lua).
# ---------------------------------------------------------------------------
MIN, HIE, TES, PES = "mineria", "hierbas", "tesoros", "pesca"
RECURSOS = [
    # Minería
    ("copper_vein", MIN, 1, [1731, 2055, 3763]),
    ("tin_vein", MIN, 65, [1732, 2054, 3764]),
    ("incendicite_mineral_vein", MIN, 65, [1610]),
    ("silver_vein", MIN, 75, [1733, 73940]),
    ("lesser_bloodstone_deposit", MIN, 75, [2653]),
    ("iron_deposit", MIN, 125, [1735]),
    ("indurium_mineral_vein", MIN, 150, [19903]),
    ("gold_vein", MIN, 155, [1734, 73941]),
    ("mithril_deposit", MIN, 175, [2040, 123310]),
    ("truesilver_deposit", MIN, 230, [2047, 123309]),
    ("dark_iron_deposit", MIN, 230, [165658]),
    ("small_thorium_vein", MIN, 245, [324, 123848]),
    ("hakkari_thorium_vein", MIN, 250, [180215]),
    ("rich_thorium_vein", MIN, 275, [175404, 177388]),
    ("small_obsidian_chunk", MIN, 305, [181068]),
    ("large_obsidian_chunk", MIN, 305, [181069]),
    # Hierbas
    ("peacebloom", HIE, 1, [1618]),
    ("silverleaf", HIE, 1, [1617]),
    ("earthroot", HIE, 15, [1619]),
    ("mageroyal", HIE, 50, [1620]),
    ("briarthorn", HIE, 70, [1621]),
    ("stranglekelp", HIE, 85, [2045]),
    ("bruiseweed", HIE, 100, [1622]),
    ("wild_steelbloom", HIE, 115, [1623]),
    ("grave_moss", HIE, 120, [1628]),
    ("kingsblood", HIE, 125, [1624]),
    ("liferoot", HIE, 150, [2041]),
    ("fadeleaf", HIE, 160, [2042]),
    ("goldthorn", HIE, 170, [2046]),
    ("khadgars_whisker", HIE, 185, [2043]),
    ("wintersbite", HIE, 195, [2044]),
    ("firebloom", HIE, 205, [2866]),
    ("purple_lotus", HIE, 210, [142140]),
    ("arthas_tears", HIE, 220, [142141]),
    ("sungrass", HIE, 230, [142142]),
    ("blindweed", HIE, 235, [142143]),
    ("ghost_mushroom", HIE, 245, [142144]),
    ("gromsblood", HIE, 250, [142145]),
    ("golden_sansam", HIE, 260, [176583]),
    ("dreamfoil", HIE, 270, [176584]),
    ("mountain_silversage", HIE, 280, [176586]),
    ("plaguebloom", HIE, 285, [176587]),
    ("icecap", HIE, 290, [176588]),
    ("black_lotus", HIE, 300, [176589]),
    # Tesoros (sin nivel de oficio: los abre cualquiera o con Abrir cerraduras)
    ("battered_chest", TES, 0, [2843, 2849, 106318, 106319]),
    ("solid_chest", TES, 0, [2850, 4149, 153453, 153454]),
    ("large_battered_chest", TES, 0, [75293]),
    ("large_solid_chest", TES, 0, [74448, 75298, 75299, 75300, 153464]),
    ("large_mithril_bound_chest", TES, 0, [131978]),
    ("alliance_strongbox", TES, 0, [3714]),
    ("battered_footlocker", TES, 0, [179486, 179488, 179490]),
    ("waterlogged_footlocker", TES, 0, [179487, 179489, 179491]),
    ("dented_footlocker", TES, 0, [179492, 179494, 179496]),
    ("mossy_footlocker", TES, 0, [179493, 179495, 179497]),
    ("scarlet_footlocker", TES, 0, [179498]),
    ("giant_clam", TES, 0, [2744]),
    ("ungoro_dirt_pile", TES, 0, [157936]),
    # Bancos de peces (nivel: el de pescar en esas aguas; el catálogo trae el suyo)
    ("fish_pool_debris", PES, 1, [180655]),
    ("fish_pool_sagefish", PES, 1, [180656]),
    ("fish_pool_wreckage", PES, 1, [180685, 180751, 180901]),
    ("fish_pool_oily_blackmouth", PES, 1, [180750, 180682, 180900]),
]
TIPOS_JUEGO = {MIN: 3, HIE: 3, TES: 3, PES: 25}


# ---------------------------------------------------------------------------
# Leer las bases
# ---------------------------------------------------------------------------

def tablas(c) -> set:
    return {x[0] for x in c.execute("select name from sqlite_master where type = 'table'")}


def variantes(gt: dict) -> tuple[dict, list]:
    """id del juego -> clave; con las variantes (mismo tipo, cerradura y botín). Y avisos."""
    por_firma = defaultdict(list)
    for e, r in gt.items():
        if r.get("type") in (3, 25):
            por_firma[(r["type"], r.get("data0") or 0, r.get("data1") or 0)].append(e)
    clave_de, avisos = {}, []
    for clave, tipo, _, ids in RECURSOS:
        for i in ids:
            r = gt.get(i)
            if not r:
                avisos.append(f"{i} ({clave}) no está en la base")
                continue
            if r.get("type") != TIPOS_JUEGO[tipo]:
                avisos.append(f"{i} ({clave}) es de tipo {r.get('type')}, no {TIPOS_JUEGO[tipo]}")
                continue
            clave_de.setdefault(i, clave)
            if tipo == TES:
                continue
            for e in por_firma[(r["type"], r.get("data0") or 0, r.get("data1") or 0)]:
                clave_de.setdefault(e, clave)
    return clave_de, avisos


def lugares(c, ids: set) -> tuple[dict, int, int]:
    """id -> [(mapa, x, y)] de una base; también cuántos puntos van en un grupo «uno de estos»
    (pool_gameobject) y cuántos de id 0 se resolvieron con gameobject_spawn_entry."""
    out = defaultdict(list)
    en_grupo = set()
    if "pool_gameobject" in tablas(c):
        en_grupo = {r["guid"] for r in datos.filas(c, "pool_gameobject")}
    por_guid = defaultdict(list)
    if "gameobject_spawn_entry" in tablas(c):
        for r in datos.filas(c, "gameobject_spawn_entry"):
            por_guid[r["guid"]].append(r["entry"])
    agrupados = resueltos = 0
    for r in datos.filas(c, "gameobject"):
        i = r.get("id") or 0
        cuales = [i] if i > 0 else por_guid.get(r["guid"], [])
        cuales = [e for e in cuales if e in ids]
        if not cuales:
            continue
        if i <= 0:
            resueltos += 1
        if r["guid"] in en_grupo:
            agrupados += 1
        for e in cuales:
            out[e].append((r["map"], float(r["position_x"]), float(r["position_y"])))
    return out, agrupados, resueltos


def juntar(a: dict, b: dict) -> tuple[dict, int]:
    """Los puntos de `a` (VMaNGOS) más los de `b` (CMaNGOS) que no estén ya a menos de JUNTAR yd."""
    nuevos = 0
    for e, pts in b.items():
        ya = a.setdefault(e, [])
        for m, x, y in pts:
            if not any(m == m2 and math.hypot(x - x2, y - y2) < JUNTAR for m2, x2, y2 in ya):
                ya.append((m, x, y))
                nuevos += 1
    return a, nuevos


def al_mapa(fr: dict, puntos: dict) -> tuple[dict, int]:
    """id -> {uiMapID: [x, y, ...]} de 0 a 1 (3 decimales, sin repetidos). Y cuántos quedaron fuera."""
    out, fuera = {}, 0
    for e, pts in puntos.items():
        por_mapa = defaultdict(list)
        vistos = set()
        for m, x, y in pts:
            p = datos.a_mapa(fr, m, x, y)
            if not p:
                fuera += 1
                continue
            ui, px, py = p
            k = (ui, round(px / 100, 3), round(py / 100, 3))
            if k in vistos:
                continue
            vistos.add(k)
            por_mapa[ui] += [k[1], k[2]]
        if por_mapa:
            out[e] = dict(por_mapa)
    return out, fuera


# ---------------------------------------------------------------------------
# Escribir BaseAlfa.lua
# ---------------------------------------------------------------------------

def num(v: float) -> str:
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return s if s not in ("-0", "") else "0"


def escribir(base: dict, clave_de: dict) -> int:
    L = ["-- Alfa - Recolección: la base de nodos propia de Alfa (1.4.7).",
         "--",
         "-- Armada por tools/nodos.py; no se edita a mano. Los lugares salen de dos bases",
         "-- libres de servidores: VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB",
         "-- (GPL-3.0); sus licencias van al lado (LICENSE-VMaNGOS.txt, LICENSE-CMaNGOS.md,",
         "-- COPYRIGHT-CMaNGOS.md). La lista de recursos (qué id es qué filón, hierba,",
         "-- cofre o banco y su nivel) la escribió Alfa. Solo números: los nombres los da",
         "-- el juego y el catálogo de Alfa.",
         "--",
         "--   M.BASE_ALFA[id][uiMapID] = \"x,y,x,y,...\" (de 0 a 1 en el mapa de la zona)",
         "--   M.RECURSO_ALFA[id] = clave del catálogo (Catalogo.lua)",
         "--   M.NIVEL_ALFA[clave] = nivel de oficio que pide",
         "local _, M = ...",
         "M.RECURSO_ALFA = {"]
    for e in sorted(base):
        L.append(f'\t[{e}] = "{clave_de[e]}",')
    L.append("}")
    L.append("M.NIVEL_ALFA = {")
    for clave, _, nivel, _ in RECURSOS:
        L.append(f"\t{clave} = {nivel},")
    L.append("}")
    L.append("M.BASE_ALFA = {")
    total = 0
    for e in sorted(base):
        L.append(f"\t[{e}] = {{")
        for ui in sorted(base[e]):
            v = base[e][ui]
            total += len(v) // 2
            L.append(f'\t\t[{ui}] = "' + ",".join(num(x) for x in v) + '",')
        L.append("\t},")
    L.append("}")
    SALIDA.write_bytes(("\n".join(L) + "\n").encode("utf-8"))
    # Las licencias de las dos bases viajan al lado (como en Alfa_Datos).
    for base, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                  ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = datos.FUENTES / base / archivo
        if origen.exists():
            (SALIDA.parent / nombre).write_bytes(origen.read_bytes())
    return total


# ---------------------------------------------------------------------------
# Comparar con la base vieja (GatherLite)
# ---------------------------------------------------------------------------

def leer_vieja() -> dict:
    """id -> {uiMapID: [x, y, ...]} de Base.lua (formato Lua, sin compactar)."""
    out, cur = {}, None
    texto = BASE_VIEJA.read_text(encoding="utf-8")
    for m in re.finditer(r"^    \[(\d+)\] = \{|^        \[(\d+)\] = \{([^}]*)\}", texto, re.M):
        if m.group(1):
            cur = out.setdefault(int(m.group(1)), {})
        elif cur is not None:
            cur[int(m.group(2))] = [float(x) for x in re.findall(r"-?[0-9.]+", m.group(3))]
    return out


def catalogo() -> dict:
    """id -> clave, del catálogo de Alfa (para saber de qué recurso es cada id viejo)."""
    out = {}
    for m in re.finditer(r'R\("(\w+)", "(\w+)", \{([^}]*)\}', CATALOGO.read_text(encoding="utf-8")):
        for i in re.findall(r"\d+", m.group(3)):
            out.setdefault(int(i), (m.group(2), m.group(1)))
    return out


def comparar(nueva: dict, clave_de: dict, fr: dict, mundo: dict) -> tuple[str, float]:
    """Cobertura de la base vieja. Se mide en el mundo (el mismo recurso a <= CUBRE yd en el
    mismo continente), así no cuenta en contra un punto que la nueva puso en la zona de al lado
    (sin la rejilla de /alfa mapas, un punto del borde va a la zona más chica que lo contiene).
    Aparte, cuántos caen además en la misma zona."""
    vieja, cat = leer_vieja(), catalogo()
    tipo_de = {clave: tipo for clave, tipo, _, _ in RECURSOS}
    celda = CUBRE
    rej = defaultdict(list)  # (clave, continente, cx, cy) -> [(x, y)]
    for e, pts in mundo.items():
        for m, x, y in pts:
            rej[(clave_de[e], m, int(x // celda), int(y // celda))].append((x, y))
    zona_nueva = defaultdict(list)  # (clave, uiMap) -> [(x, y)] de 0 a 1
    for e, por in nueva.items():
        for ui, v in por.items():
            zona_nueva[(clave_de[e], ui)] += list(zip(v[0::2], v[1::2]))

    def cerca_mundo(clave, c, x, y):
        cx, cy = int(x // celda), int(y // celda)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for a, b in rej.get((clave, c, cx + dx, cy + dy), ()):
                    if math.hypot(x - a, y - b) <= CUBRE:
                        return True
        return False

    por_tipo = defaultdict(lambda: [0, 0])
    por_zona = defaultdict(lambda: [0, 0, 0])
    faltan = defaultdict(lambda: [0, 0])
    total = cubiertos = misma_zona = sin_marco = sin_clave = 0
    for e, por in vieja.items():
        c = cat.get(e)
        if not c:
            sin_clave += sum(len(v) // 2 for v in por.values())
            continue
        clave = c[0]
        tipo_de.setdefault(clave, c[1])
        for ui, v in por.items():
            f = fr.get(ui)
            ancho = (f["left"] - f["right"]) if f else 0
            alto = (f["top"] - f["bottom"]) if f else 0
            propios = zona_nueva.get((clave, ui), ())
            for x, y in zip(v[0::2], v[1::2]):
                total += 1
                ok = False
                if f and ancho > 0 and alto > 0:
                    ok = cerca_mundo(clave, int(f["c"]), f["top"] - y * alto, f["left"] - x * ancho)
                    if ok and any(math.hypot((x - a) * ancho, (y - b) * alto) <= CUBRE for a, b in propios):
                        misma_zona += 1
                else:
                    sin_marco += 1
                cubiertos += ok
                por_tipo[tipo_de.get(clave, "?")][0] += 1
                por_tipo[tipo_de.get(clave, "?")][1] += ok
                por_zona[ui][0] += 1
                por_zona[ui][1] += ok
                faltan[(clave, ui)][0] += 1
                faltan[(clave, ui)][1] += ok
    pct = 100 * cubiertos / total if total else 0.0
    L = [f"- Puntos de la base vieja: {total} (más {sin_clave} de ids que el catálogo no conoce); "
         f"{sin_marco} en zonas sin marco conocido (no se pueden medir: cuentan como no cubiertos).",
         f"- Cubiertos por la nueva (el mismo recurso a <= {CUBRE:.0f} yd en el mundo): **{cubiertos} ({pct:.1f} %)**. "
         f"Meta para dejar la vieja: {META:.0f} %.",
         f"- De esos, en la misma zona del mapa: {misma_zona} ({100 * misma_zona / max(1, total):.1f} %). "
         "La diferencia son puntos que la nueva puso en la zona vecina (se arregla con la rejilla de `/alfa mapas`).",
         "",
         "| Tipo | Puntos viejos | Cubiertos |", "|---|---:|---:|"]
    for t, (a, b) in sorted(por_tipo.items()):
        L.append(f"| {t} | {a} | {b} ({100 * b / a:.1f} %) |" if a else f"| {t} | 0 | — |")
    L += ["", "Zonas (uiMapID) de menos a más cubiertas:", "", "| Zona | Puntos viejos | Cubiertos |", "|---|---:|---:|"]
    for ui, (a, b, _) in sorted(por_zona.items(), key=lambda x: (x[1][1] / max(1, x[1][0]), x[0])):
        L.append(f"| {ui} | {a} | {b} ({100 * b / a:.1f} %) |")
    peores = sorted(((a - b, k[0], k[1], a) for k, (a, b) in faltan.items() if a - b >= 20), reverse=True)
    if peores:
        L += ["", "Lo que más falta (recurso en zona, con 20 o más puntos sin cubrir):", "",
              "| Recurso | Zona | Puntos viejos | Sin cubrir |", "|---|---|---:|---:|"]
        for falta, clave, ui, a in peores[:40]:
            L.append(f"| {clave} | {ui} | {a} | {falta} |")
    return "\n".join(L), pct


# ---------------------------------------------------------------------------

def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    v, cm = datos.abrir("vmangos"), datos.abrir("cmangos")
    if not v and not cm:
        print("Faltan las bases: corre antes  python -I tools/fuentes.py")
        return 1
    clave_de, avisos = {}, []
    resumen = []
    puntos = {}
    for nombre, c in (("VMaNGOS", v), ("CMaNGOS", cm)):
        if not c:
            continue
        gt = datos.plantillas(c, "gameobject_template")
        cd, av = variantes(gt)
        avisos += [f"{nombre}: {a}" for a in av]
        for e, k in cd.items():
            clave_de.setdefault(e, k)
        pts, agrupados, resueltos = lugares(c, set(cd))
        n = sum(len(p) for p in pts.values())
        if not puntos:
            puntos, extra = dict(pts), n
        else:
            puntos, extra = juntar(puntos, pts)
        resumen.append(f"| {nombre} | {len(cd)} | {n} | {extra} | {agrupados} | {resueltos} |")
    fr = datos.marcos()
    base, fuera = al_mapa(fr, puntos)
    total = escribir(base, clave_de)
    print(f"NODOS: {len(base)} ids, {total} puntos -> {SALIDA.relative_to(RAIZ).as_posix()} ({SALIDA.stat().st_size // 1024} KB); fuera de mapa {fuera}")
    for a in avisos:
        print("AVISO:", a)
    if "--sin-comparar" in sys.argv:
        return 0
    texto, pct = comparar(base, clave_de, fr, puntos)
    origen = "tools/mapas.json (medidos por Alfa)" if (RAIZ / "tools" / "mapas.json").exists() else \
        "los marcos de mapa de Polestar (provisional, hasta medirlos con /alfa mapas)"
    cuerpo = ("# Nodos propios contra la base vieja (1.4.7)\n\n"
              "Lo escribe `python -I tools/nodos.py`; no se edita a mano.\n\n"
              f"Base nueva: `src/Alfa_Recoleccion/BaseAlfa.lua`, {len(base)} ids, {total} puntos, "
              f"{len(RECURSOS)} recursos en la lista de Alfa. Del mundo al mapa con {origen}; "
              f"{fuera} puntos quedaron fuera de todo mapa conocido (mazmorras o zonas sin marco).\n\n"
              "| Base | Ids (con variantes) | Puntos | Añadidos | En grupo «uno de estos» | De id 0 (spawn_entry) |\n"
              "|---|---:|---:|---:|---:|---:|\n" + "\n".join(resumen) + "\n\n"
              "## Cobertura de la base vieja (GatherLite)\n\n" + texto + "\n\n"
              + ("Avisos de la lista:\n\n" + "\n".join(f"- {a}" for a in avisos) + "\n" if avisos else ""))
    NOTAS.parent.mkdir(parents=True, exist_ok=True)
    NOTAS.write_bytes(cuerpo.encode("utf-8"))
    print(f"COBERTURA: {pct:.1f} % (meta {META:.0f} %) -> {NOTAS.relative_to(RAIZ).as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

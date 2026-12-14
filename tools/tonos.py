"""Los tonos de los cuadritos de Curación (1.7.7, frente G). Solo Python, sin librerías.

Cada clase tiene 4 tonos de su color; el 1.º es el de siempre. La tabla vive en
src/Alfa_Curacion/Tonos.lua (entre «-- TONOS:» y «-- /TONOS»), una por intensidad
(apagado/normal/vivo: la intensidad mueve el croma con la luz fija) y otra aparte
para el modo de daltonismo (nucleo.daltonico).

  python -I tools/tonos.py --revisar            revisa la tabla con las reglas R1-R9 (falla con 1)
  python -I tools/tonos.py --escribir A.json [--daltonico B.json]
                                                escribe la tabla (A y B: {"WARRIOR": [[r,g,b] x4], ...}
                                                en la intensidad normal) y la revisa
  python -I tools/tonos.py --medir              las medidas (KPI) de la tabla de hoy

Reglas (docs/PLAN-1.7.7.md, frente G; las de daltonismo se fijaron antes de buscar la tabla):
  R1  nombre blanco a 3,0:1 o más (Normal) y 2,9:1 (Apagado y Vivo)
  R2  nada chillón: máx − mín de los canales <= 0,68
  R3  lejos de los rojos de peligro (dE00 >= 16) y del relleno de peligro (>= 14)
  R4  fuera de la franja roja (croma > 25 con matiz entre 15° y 48°) y nada de rojo sólido
      (rojo > 0,55 con verde y azul < 0,3: lo que prueba_138_curacion llama «rojo sólido»)
  R5  lejos del gris de Muerto/Desconectado (>= 14)
  R6  no tapa los bordes de perjuicio, normales y de daltonismo (>= 13)
  R7  daltonismo entre los 36 tonos: <= 15 % de los grupos de 5 con un par < 5 (deutan,
      protan y tritan; tú guerrero + 4 con la mezcla de tus compañeros), en Normal, la de fábrica.
      Con la vista normal: 0 % en las tres intensidades (sin contar 5+ de una clase, que repiten tono).
  R8  cada tono más cerca de SU clase de hoy (clase × k + base, la misma intensidad) que de
      cualquier otra: con 3 de margen en Normal (en Apagado y Vivo, sin margen)
  R9  el 1.er tono a dE00 <= 10 del color de hoy (Normal)
La tabla de daltonismo pide R1-R6, R7 con 5 % y R8 sin margen (ahí manda separar).
"""
import itertools
import json
import math
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
LUA = RAIZ / "src" / "Alfa_Curacion" / "Tonos.lua"

ORDEN = ["WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID"]
CLASES = {  # ChrClasses.db2 del juego instalado (uint8 / 255)
    "WARRIOR": (198, 155, 109), "PALADIN": (244, 140, 186), "HUNTER": (170, 211, 114),
    "ROGUE": (255, 244, 104), "PRIEST": (255, 255, 255), "SHAMAN": (0, 112, 221),
    "MAGE": (63, 199, 235), "WARLOCK": (135, 136, 238), "DRUID": (255, 124, 10),
}
CLASES = {k: tuple(v / 255 for v in c) for k, c in CLASES.items()}
# k, base: el color de hoy (Color.lua M.INTENSIDADES); s: el croma de los tonos.
INTENSIDADES = {"apagado": (0.38, 0.05, 0.65), "normal": (0.5, 0.04, 1.0), "vivo": (0.72, 0.03, 1.2)}
MEZCLA = {"PALADIN": 10, "HUNTER": 13, "SHAMAN": 8, "ROGUE": 8, "DRUID": 7, "PRIEST": 7, "WARLOCK": 6, "WARRIOR": 5, "MAGE": 4}
CHILLON = 0.68
ROJOS = [(0xe8 / 255, 0x6b / 255, 0x5a / 255), (1, 0.32, 0.26), (1, 0.24, 0.2)]
RELLENO = (0xe0 / 255, 0x5a / 255, 0x4f / 255)
GRIS = tuple(v * 0.5 + 0.04 for v in (0.36, 0.37, 0.4))
PERJUICIOS = [(0.2, 0.6, 1), (0.6, 0, 1), (0.6, 0.4, 0), (0, 0.6, 0),
              (0x56 / 255, 0xb4 / 255, 0xe9 / 255), (0xcc / 255, 0x79 / 255, 0xa7 / 255), (0xe6 / 255, 0x9f / 255, 0),
              (0, 0x9e / 255, 0x73 / 255)]
CVD = {  # Machado, Oliveira y Fernandes 2009, severidad 1 (RGB lineal)
    "deutan": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "protan": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "tritan": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


# ---------------------------------------------------------------- color
def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def gam(c):
    c = max(0.0, min(1.0, c))
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def luz(rgb):
    r, g, b = (lin(x) for x in rgb)
    return 0.2126729 * r + 0.7151522 * g + 0.0721750 * b


def lab(rgb):
    r, g, b = (lin(x) for x in rgb)
    X = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
    Y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
    Z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > (6 / 29) ** 3 else t / (3 * (6 / 29) ** 2) + 4 / 29
    fx, fy, fz = f(X), f(Y), f(Z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def de(l1, l2):
    """CIEDE2000 entre dos Lab."""
    L1, a1, b1 = l1
    L2, a2, b2 = l2
    C1, C2 = math.hypot(a1, b1), math.hypot(a2, b2)
    Cm = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7)))
    a1p, a2p = (1 + G) * a1, (1 + G) * a2
    C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p = math.degrees(math.atan2(b1, a1p)) % 360
    h2p = math.degrees(math.atan2(b2, a2p)) % 360
    dLp, dCp = L2 - L1, C2p - C1p
    if C1p * C2p == 0:
        dhp = 0
    elif abs(h2p - h1p) <= 180:
        dhp = h2p - h1p
    elif h2p - h1p > 180:
        dhp = h2p - h1p - 360
    else:
        dhp = h2p - h1p + 360
    dHp = 2 * math.sqrt(C1p * C2p) * math.sin(math.radians(dhp / 2))
    Lpm, Cpm = (L1 + L2) / 2, (C1p + C2p) / 2
    if C1p * C2p == 0:
        hpm = h1p + h2p
    elif abs(h1p - h2p) <= 180:
        hpm = (h1p + h2p) / 2
    elif h1p + h2p < 360:
        hpm = (h1p + h2p + 360) / 2
    else:
        hpm = (h1p + h2p - 360) / 2
    T = (1 - 0.17 * math.cos(math.radians(hpm - 30)) + 0.24 * math.cos(math.radians(2 * hpm))
         + 0.32 * math.cos(math.radians(3 * hpm + 6)) - 0.20 * math.cos(math.radians(4 * hpm - 63)))
    dth = 30 * math.exp(-((hpm - 275) / 25) ** 2)
    RC = 2 * math.sqrt(Cpm ** 7 / (Cpm ** 7 + 25 ** 7))
    SL = 1 + (0.015 * (Lpm - 50) ** 2) / math.sqrt(20 + (Lpm - 50) ** 2)
    SC, SH = 1 + 0.045 * Cpm, 1 + 0.015 * Cpm * T
    RT = -math.sin(math.radians(2 * dth)) * RC
    return math.sqrt((dLp / SL) ** 2 + (dCp / SC) ** 2 + (dHp / SH) ** 2 + RT * (dCp / SC) * (dHp / SH))


def contraste_blanco(rgb):
    return 1.05 / (luz(rgb) + 0.05)


def simular(rgb, tipo):
    m = CVD[tipo]
    li = [lin(x) for x in rgb]
    return tuple(gam(sum(m[i][j] * li[j] for j in range(3))) for i in range(3))


def croma(rgb, s, tope=CHILLON):
    """Mueve el croma en luz lineal hacia el gris de su misma luz (la luz y el contraste del nombre
    quedan); si se pasa de «chillón», baja s hasta caber."""
    y = luz(rgb)
    li = [lin(x) for x in rgb]

    def con(v):
        return tuple(gam(y + (l - y) * v) for l in li)
    out = con(s)
    if s <= 1 or max(out) - min(out) <= tope:
        return out
    lo, hi = 1.0, s
    for _ in range(40):
        m = (lo + hi) / 2
        r = con(m)
        if max(r) - min(r) <= tope:
            lo = m
        else:
            hi = m
    return con(lo)


def hoy(clase, inten):
    k, b, _ = INTENSIDADES[inten]
    return tuple(v * k + b for v in CLASES[clase])


def hexa(rgb):
    return "#%02x%02x%02x" % tuple(int(round(max(0, min(1, c)) * 255)) for c in rgb)


# ---------------------------------------------------------------- la tabla en Tonos.lua
BLOQUE = re.compile(r"-- TONOS:[^\n]*\n(.*?)-- /TONOS", re.S)


def a_lua(nombre, tablas):
    if tablas is None:
        return "%s = nil\n" % nombre
    out = ["%s = {\n" % nombre]
    for inten in ("apagado", "normal", "vivo"):
        out.append("\t%s = {\n" % inten)
        for c in ORDEN:
            out.append("\t\t%s = { %s },\n" % (c, ", ".join("{ %.3f, %.3f, %.3f }" % tuple(x) for x in tablas[inten][c])))
        out.append("\t},\n")
    out.append("}\n")
    return "".join(out)


def de_lua(texto, nombre):
    m = re.search(r"%s = (nil|\{.*?\n\})\n" % re.escape(nombre), texto, re.S)
    if not m or m.group(1) == "nil":
        return None
    cuerpo = m.group(1)
    out = {}
    for inten in ("apagado", "normal", "vivo"):
        mi = re.search(r"\t%s = \{\n(.*?)\n\t\}," % inten, cuerpo, re.S)
        if not mi:
            raise SystemExit("tonos.py: falta la intensidad %s en %s" % (inten, nombre))
        out[inten] = {}
        for linea in mi.group(1).splitlines():
            mc = re.match(r"\s*([A-Z]+) = \{ (.*) \},\s*$", linea)
            if mc:
                nums = [float(x) for x in re.findall(r"-?\d+\.\d+", mc.group(2))]
                out[inten][mc.group(1)] = [tuple(nums[i:i + 3]) for i in range(0, len(nums), 3)]
    return out


def leer():
    texto = LUA.read_bytes().decode("utf-8")
    m = BLOQUE.search(texto)
    if not m:
        raise SystemExit("tonos.py: no encuentro el bloque «-- TONOS:» en %s" % LUA)
    return de_lua(m.group(1), "M.TONOS"), de_lua(m.group(1), "M.TONOS_DALTONICO")


def por_intensidad(normal):
    out = {}
    for inten, (_, _, s) in INTENSIDADES.items():
        out[inten] = {c: [tuple(round(v, 3) for v in (croma(x, s) if s != 1 else x)) for x in normal[c]] for c in ORDEN}
    return out


def escribir(normal, dalt):
    bloque = a_lua("M.TONOS", por_intensidad(normal)) + a_lua("M.TONOS_DALTONICO", por_intensidad(dalt) if dalt else None)
    texto = LUA.read_bytes().decode("utf-8")
    m = BLOQUE.search(texto)
    cab = texto[m.start():texto.index("\n", m.start()) + 1]
    nuevo = texto[:m.start()] + cab + bloque + "-- /TONOS" + texto[m.end():]
    LUA.write_bytes(nuevo.encode("utf-8"))


# ---------------------------------------------------------------- reglas
def grupos():
    """Tú (guerrero, 1.er tono) + 4 al azar con la mezcla de tus compañeros: (probabilidad, [(clase, i)])."""
    tot = sum(MEZCLA.values())
    out = []
    for comb in itertools.combinations_with_replacement(ORDEN, 4):
        cuenta = {}
        for c in comb:
            cuenta[c] = cuenta.get(c, 0) + 1
        perm = math.factorial(4)
        for v in cuenta.values():
            perm //= math.factorial(v)
        pr = perm
        for c, v in cuenta.items():
            pr *= (MEZCLA[c] / tot) ** v
        grupo, visto = [("WARRIOR", 0)], {"WARRIOR": 1}
        for c in comb:
            k = visto.get(c, 0)
            visto[c] = k + 1
            grupo.append((c, k % 4))
        out.append((pr, grupo))
    return out


GRUPOS = grupos()


def prob_par(tabla, vista, umbral=5.0):
    """Probabilidad de que un grupo de 5 tenga dos cuadritos casi iguales. No cuenta los que repiten el
    mismo tono (5 o más de una clase: así se acordó) ni sale de los 36 tonos."""
    L = {(c, i): lab(tabla[c][i] if vista == "normal" else simular(tabla[c][i], vista)) for c in ORDEN for i in range(4)}
    cache = {}

    def d(a, b):
        k = (a, b) if a <= b else (b, a)
        if k not in cache:
            cache[k] = de(L[a], L[b]) if a != b else 0.0
        return cache[k]
    p = 0.0
    for pr, g in GRUPOS:
        if any(a != b and d(a, b) < umbral for a, b in itertools.combinations(g, 2)):
            p += pr
    todos = list(L)
    minimo = min((de(L[a], L[b]), a, b) for a, b in itertools.combinations(todos, 2))
    return p, minimo


def revisar(tablas, nombre, dalt=False):
    fallas, medidas = [], []
    for inten, tabla in tablas.items():
        normal = inten == "normal"
        for c in ORDEN:
            if len(tabla.get(c, [])) != 4:
                fallas.append("%s %s: no tiene 4 tonos" % (nombre, c))
                continue
            for i, x in enumerate(tabla[c]):
                q = "%s %s %s %d %s" % (nombre, inten, c, i + 1, hexa(x))
                lx = lab(x)
                cb = contraste_blanco(x)
                if cb < (3.0 if normal else 2.9):
                    fallas.append("R1 %s: el nombre blanco queda a %.2f:1" % (q, cb))
                if max(x) - min(x) > CHILLON + 1e-3:
                    fallas.append("R2 %s: chillón (%.3f)" % (q, max(x) - min(x)))
                dr = min(de(lx, lab(r)) for r in ROJOS)
                if dr < 16 or de(lx, lab(RELLENO)) < 14:
                    fallas.append("R3 %s: cerca de un rojo de peligro (%.1f)" % (q, dr))
                C, h = math.hypot(lx[1], lx[2]), math.degrees(math.atan2(lx[2], lx[1])) % 360
                if (C > 25 and 15 <= h <= 48) or (x[0] > 0.55 and x[1] < 0.3 and x[2] < 0.3):
                    fallas.append("R4 %s: en la franja roja (o rojo sólido)" % q)
                if de(lx, lab(GRIS)) < 14:
                    fallas.append("R5 %s: cerca del gris de Muerto (%.1f)" % (q, de(lx, lab(GRIS))))
                dp = min(de(lx, lab(p)) for p in PERJUICIOS)
                if dp < 13:
                    fallas.append("R6 %s: tapa un borde de perjuicio (%.1f)" % (q, dp))
                propia = de(lx, lab(hoy(c, inten)))
                otra = min((de(lx, lab(hoy(o, inten))), o) for o in ORDEN if o != c)
                margen = 0.0 if (dalt or not normal) else 3.0
                if propia + margen > otra[0]:
                    fallas.append("R8 %s: a su clase de hoy %.1f, a %s %.1f (margen %g)" % (q, propia, otra[1], otra[0], margen))
                if normal and i == 0 and not dalt and propia > 10:
                    fallas.append("R9 %s: el 1.º queda a %.1f del color de hoy" % (q, propia))
        tope = 0.05 if dalt else 0.15
        for vista in ("normal", "deutan", "protan", "tritan"):
            p, m = prob_par(tabla, vista)
            medidas.append("%s %-7s %-6s grupos de 5 con un par < 5: %5.1f %%  (par mínimo de los 36: %.1f, %s %d - %s %d)" % (
                nombre, inten, vista, 100 * p, m[0], m[1][0], m[1][1] + 1, m[2][0], m[2][1] + 1))
            if vista == "normal" and p > 0:
                fallas.append("R7 %s normal: %.1f %% de los grupos de 5 tienen dos cuadritos casi iguales" % (nombre, inten, 100 * p))
            if normal and vista != "normal" and p > tope:
                fallas.append("R7 %s %s: %.1f %% de los grupos de 5 con un par < 5 (meta <= %d %%)" % (nombre, vista, 100 * p, round(100 * tope)))
    return fallas, medidas


def medir(tablas):
    """Los KPI del frente G con la tabla."""
    t = tablas["normal"]
    out = []
    hoy_t = {c: [hoy(c, "normal")] * 4 for c in ORDEN}
    for nombre, tt in (("hoy", hoy_t), ("tonos", t)):
        p, _ = prob_par(tt, "normal")
        out.append("%-5s grupos de 5 con dos casi iguales (dE00 < 5): %.1f %%" % (nombre, 100 * p))
    # prueba20 (Marcos.lua EJEMPLOS)
    ej = ["PRIEST", "WARRIOR", "DRUID", "MAGE", "ROGUE", "HUNTER", "WARLOCK", "SHAMAN", "PALADIN", "MAGE",
          "ROGUE", "WARLOCK", "DRUID", "WARRIOR", "PALADIN", "SHAMAN", "HUNTER", "DRUID", "PRIEST", "MAGE"]
    for nombre, tt in (("hoy", hoy_t), ("tonos", t)):
        visto, cols = {}, []
        for c in ej:
            k = visto.get(c, 0)
            visto[c] = k + 1
            cols.append(lab(tt[c][k % 4]))
        ds = [de(a, b) for a, b in itertools.combinations(cols, 2)]
        out.append("%-5s prueba20: pares < 5: %d de %d; par mínimo %.1f" % (nombre, sum(1 for d in ds if d < 5), len(ds), min(ds)))
    for inten in ("apagado", "normal", "vivo"):
        cb = min(contraste_blanco(x) for c in ORDEN for x in tablas[inten][c])
        out.append("nombre blanco, contraste mínimo (%s): %.2f:1" % (inten, cb))
    out.append("1.er tono contra el color de hoy: " + ", ".join(
        "%s %.1f" % (c[:4], de(lab(t[c][0]), lab(hoy(c, "normal")))) for c in ORDEN))
    return out


def main():
    a = sys.argv[1:]
    if not a or a[0] not in ("--revisar", "--escribir", "--medir"):
        print(__doc__)
        return 2
    if a[0] == "--escribir":
        normal = {c: [tuple(x) for x in v] for c, v in json.load(open(a[1], encoding="utf-8")).items()}
        dalt = None
        if "--daltonico" in a:
            dalt = {c: [tuple(x) for x in v] for c, v in json.load(open(a[a.index("--daltonico") + 1], encoding="utf-8")).items()}
        escribir(normal, dalt)
        print("tonos.py: tabla escrita en %s" % LUA.relative_to(RAIZ))
    tonos, dalt = leer()
    if tonos is None:
        print("TONOS: sin tabla en Tonos.lua")
        return 1
    if a[0] == "--medir":
        for linea in medir(tonos):
            print(linea)
    fallas, medidas = revisar(tonos, "tonos")
    if dalt is not None:
        f2, m2 = revisar(dalt, "daltonismo", True)
        fallas += f2
        medidas += m2
    else:
        fallas.append("falta la tabla aparte para el modo de daltonismo (M.TONOS_DALTONICO)")
    if a[0] != "--revisar" or "-v" in a:
        for m in medidas:
            print(m)
    for f in fallas:
        print("FALLA " + f)
    print("TONOS: %s (%d reglas rotas)" % ("todo bien" if not fallas else "MAL", len(fallas)))
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())

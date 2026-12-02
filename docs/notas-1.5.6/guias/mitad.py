"""Empezar una guía a la mitad: un jugador que subió por su cuenta (hizo una parte p de las
misiones de las guías anteriores de su raza) abre la guía de su nivel. ¿Cuántos pasos se le
atoran (piden previas que no hizo, o entregar algo que nunca tomó) y tiene que omitir a mano?"""
import json
import pathlib
import random
import re
import sys

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
D = json.loads((RAIZ / "fuentes/datos/alfa_datos.json").read_text(encoding="utf-8"))
MQ = {int(k): v for k, v in D["misiones"].items()}
textos = {}
for f in sorted(RAIZ.glob("src/Alfa_Guias_*/Pasos*.lua")):
    for m in re.finditer(r'G\.Registrar\(\{ id = "([^"]+)".*?pasos = \[\[\n(.*?)\n\]\] \}\)', f.read_text(encoding="utf-8"), re.S):
        textos[m.group(1)] = m.group(2)
TOK = re.compile(r"^([AHEIVBPTCS])(-?\d*)(.*)$")


def pasos(gid):
    out = []
    for l in textos[gid].splitlines():
        if not l or l.startswith("Z") or l.startswith("--"):
            continue
        objs = []
        for t in l.split(" "):
            m = TOK.match(t)
            if not m:
                continue
            tipo, num, mods = m.group(1), m.group(2), m.group(3)
            opc = "?" in mods or re.search(r"k\d+", mods) is not None  # (de clase: para un guerrero casi todas na)
            objs.append((tipo, int(num) if num.lstrip("-").isdigit() else 0, opc))
        out.append(objs)
    return out


def puede(q, hechas, registro):
    m = MQ.get(q) or {}
    for a in m.get("antes") or []:
        if a > 0 and a not in hechas:
            return False
        if a < 0 and -a not in hechas and -a not in registro:
            return False
    for g in m.get("antes_una") or []:
        if not any(a in hechas for a in g):
            return False
    return True


def historia(ids, p, semilla):
    """Las misiones que hizo por su cuenta: de las guías anteriores, cada una con prob. p si pudo tomarla."""
    rnd = random.Random(semilla)
    hechas = set()
    for gid in ids:
        for objs in pasos(gid):
            for tipo, q, opc in objs:
                if tipo == "A" and not opc and q not in hechas and puede(q, hechas, set()) and rnd.random() < p:
                    hechas.add(q)
    return hechas


def jugar(gid, hechas0, nivel):
    """Recorre la guía haciendo todo lo que se puede; cuenta los pasos que se atoran."""
    hechas, registro = set(hechas0), set()
    atorados, hechos_solos, vivos = 0, 0, 0
    primeros = []
    for n, objs in enumerate(pasos(gid), 1):
        req = [(t, q) for t, q, opc in objs if not opc and t in ("A", "H", "E")]
        if not req:
            continue
        # ya hecho por su historia (el motor lo salta solo: misión entregada o en el registro)
        if all((t == "A" and (q in hechas or q in registro)) or (t in ("H", "E") and q in hechas) for t, q in req):
            hechos_solos += 1
            continue
        vivos += 1
        malo = None
        for t, q in req:
            if t == "A":
                if q in hechas or q in registro:
                    continue
                m = MQ.get(q) or {}
                if not puede(q, hechas, registro):
                    malo = malo or f"A{q} sin previas"
                    continue
                if False:
                    malo = malo or f"A{q} pide nivel {m.get('min')}"
                    continue
                registro.add(q)
            elif t == "H":
                if q not in registro and q not in hechas:
                    malo = malo or f"H{q} sin tomarla"
            elif t == "E":
                if q in registro:
                    registro.discard(q)
                    hechas.add(q)
                elif q not in hechas:
                    malo = malo or f"E{q} sin tomarla"
        if malo:
            atorados += 1
            if len(primeros) < 4:
                primeros.append(f"paso {n}: {malo}")
    return vivos, atorados, hechos_solos, primeros


CASOS = [
    ("humano", ["a/humano/1", "a/humano/2", "a/humano/3"], "a/humano/4", 35),
    ("humano", ["a/humano/1", "a/humano/2"], "a/humano/3", 22),
    ("humano", ["a/humano/1", "a/humano/2", "a/humano/3", "a/humano/4"], "a/humano/5", 45),
    ("orco", ["h/orco/1", "h/orco/2"], "h/orco/3", 22),
    ("orco", ["h/orco/1", "h/orco/2", "h/orco/3", "h/orco/4"], "h/orco/5", 42),
    ("elfo", ["a/elfo/1", "a/elfo/2"], "a/elfo/3", 22),
]
print("caso | guía | p (parte de lo anterior que hizo) | pasos con algo que hacer | se atoran (omitir a mano) | ya hechos solos | primeros atorados")
for raza, antes, gid, nivel in CASOS:
    for p in (1.0, 0.7, 0.4, 0.0):
        tot = [0, 0, 0]
        ej = None
        for s in range(5):
            h = historia(antes, p, s)
            v, a, hs, pr = jugar(gid, h, nivel)
            tot[0] += v
            tot[1] += a
            tot[2] += hs
            ej = ej or pr
        print(f"{raza} {nivel} | {gid} | {p:.1f} | {tot[0] / 5:.0f} | {tot[1] / 5:.0f} ({100 * tot[1] / max(1, tot[0]):.0f} %) | {tot[2] / 5:.0f} | {'; '.join(ej)}")

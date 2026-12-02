"""1.5.6 (equipo guías): mide las guías GENERADAS (los paquetes src/Alfa_Guias*, o los de otra
carpeta) con los datos de hoy, igual para el antes y el después.

Uso: python -I docs/notas-1.5.6/guias/medir156.py [carpeta con Alfa_Guias*]   (de fábrica, src/)

Por cadena (una por raza): pasos, misiones, pasos imposibles (misión de un suceso del calendario,
quien la da o la recibe solo aparece en uno, o 0 de experiencia sin abrir otra de la ruta) por
tramo de nivel, entregas sin paso de hacer, cruces de continente y el nivel del primero, pasos
«Llega a nivel» y cuántos traen lugar, la zona del título de la primera guía y los minutos que
dice el catálogo (si los trae)."""
import pathlib
import re
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
CARPETA = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ / "src"
CIUDADES = {1453, 1455, 1457, 1454, 1456, 1458}


def leer(carpeta):
    cat = (carpeta / "Alfa_Guias" / "Catalogo.lua").read_text(encoding="utf-8")
    filas = {}
    for m in re.finditer(r'\{ "([^"]+)", "([^"]+)", "([AH])", "([^"]+)", nil, (\d+), (\d+), (\w+), "nivel", (nil|"[^"]*")([^}]*)\}', cat):
        extra = [x.strip() for x in m.group(9).split(",") if x.strip()]
        filas[m.group(1)] = {"raza": m.group(4), "desde": int(m.group(5)), "zona": None if m.group(7) == "nil" else int(m.group(7)),
                             "sig": None if m.group(8) == "nil" else m.group(8).strip('"'),
                             "min": int(extra[0]) if extra and extra[0].isdigit() else None}
    textos = {}
    for f in sorted(carpeta.glob("Alfa_Guias_*/Pasos*.lua")):
        for m in re.finditer(r'G\.Registrar\(\{ id = "([^"]+)".*?pasos = \[\[\n(.*?)\n\]\]', f.read_text(encoding="utf-8"), re.S):
            textos[m.group(1)] = m.group(2)
    return filas, textos


def main():
    w = G.Mundo()
    filas, textos = leer(CARPETA)
    razas = {r: (rid, fac) for rid, r, fac, _ in G.RAZAS}
    planes = {}
    primeras = [g for g, f in filas.items() if g not in {x["sig"] for x in filas.values()}]
    abre = defaultdict(set)
    for q, m in w.q.items():
        for a in list(m.get("antes") or ()) + [b for g in m.get("antes_una") or () for b in g]:
            abre[abs(a)].add(q)
    print("cadena | pasos | misiones | imposibles <20 / 20-59 / 60 | ejemplos | entregas sin hacer | cruces | 1.er cruce | "
          "«Llega a nivel» (con lugar) | zona del título de la 1.ª | min del catálogo")
    for g0 in sorted(primeras):
        f0 = filas[g0]
        r1 = f0["raza"].split(",")[0]
        rid, fac = razas.get(r1, (None, g0[0].upper()))
        if (r1, fac) not in planes:
            ini = next((s[4] for s in G.SKYBORNE if s[2] == fac), None) if rid is None else None
            planes[r1, fac] = G.Plan(w, rid, r1, fac, ini)
        plan = planes[r1, fac]
        nivel, X = 1, 0.0
        imp = [0, 0, 0]
        ej, cruces, primer, subir, con_lugar, pasos = [], 0, None, 0, 0, 0
        aceptadas, hechas, entregadas = set(), set(), set()
        en_cadena = set()
        g, ids = g0, []
        while g:
            ids.append(g)
            for linea in textos.get(g, "").splitlines():
                for tok in linea.split():
                    m = re.match(r"^A(\d+)", tok)
                    if m:
                        en_cadena.add(int(m.group(1)))
            g = filas[g]["sig"]
        minutos = sum(filas[x]["min"] or 0 for x in ids)
        for g in ids:
            for linea in textos.get(g, "").splitlines():
                if not linea or linea.startswith("Z") or linea.startswith("--"):
                    continue
                pasos += 1
                for tok in linea.split():
                    m = G.OBJ.match(tok)
                    if not m:
                        continue
                    letra, num, resto = m.group(1), m.group(2), m.group(3)
                    if re.search(r"k\d+", resto):
                        continue
                    if letra in "AHE" and num:
                        q = int(num)
                        mq = w.q.get(q) or {}
                        if letra == "A":
                            aceptadas.add(q)
                            malo = None
                            if q in w.q_suceso:
                                malo = "suceso"
                            elif mq.get("inicio") and all(r in w.suceso or r in w.fiesta for r in mq["inicio"]):
                                malo = "suceso (quien la da)"
                            elif mq.get("fin") and all(r in w.suceso or r in w.fiesta for r in mq["fin"]):
                                malo = "suceso (quien la recibe)"
                            elif (mq.get("xp") or 0) <= 0 and q < G.FOREVER_Q and not (abre[q] & en_cadena):
                                malo = "0 xp"
                            if malo:
                                imp[0 if nivel < 20 else (1 if nivel < 60 else 2)] += 1
                                if len(ej) < 4:
                                    ej.append(f"{q}@{nivel}:{malo}")
                        elif letra == "H":
                            hechas.add(q)
                            mi = plan.misiones.get(q)
                            pm = re.match(r"\.([\d,]+)", resto)
                            partes = {int(x) for x in pm.group(1).split(",")} if pm else None
                            for kk, nv, cuantas in (mi.muertes if mi else ()):
                                if partes is None or kk in partes:
                                    X += cuantas * G.xp_muerte(nivel, nv) * G.MARGEN
                        else:
                            entregadas.add(q)
                            X += (mq.get("xp") or 0) * G.factor_mision(nivel, mq.get("nivel")) * G.MARGEN
                    elif letra == "B":
                        cruces += 1
                        if primer is None:
                            primer = nivel
                    elif letra == "S":
                        subir += 1
                        if "=" in resto:
                            con_lugar += 1
                        while nivel < int(num):
                            X = 0
                            nivel += 1
                    while nivel < 60 and X >= w.xp_nivel[nivel]:
                        X -= w.xp_nivel[nivel]
                        nivel += 1
        sin_hacer = []
        for q in sorted(entregadas):
            mq = w.q.get(q) or {}
            obs = mq.get("objetivos") or []
            pide = any(obs[i + 1] not in (mq.get("entrega_obj") or ()) for i in range(0, len(obs) - 2, 3))
            if pide and q not in hechas:
                sin_hacer.append(q)
        z = f0["zona"]
        print(f"{g0} ({f0['raza']}) | {pasos} | {len(aceptadas)} | {imp[0]} / {imp[1]} / {imp[2]} | {', '.join(ej)} | "
              f"{len(sin_hacer)} {sin_hacer[:4]} | {cruces} | {primer} | {subir} ({con_lugar}) | {z} | {minutos or '-'}")


if __name__ == "__main__":
    main()

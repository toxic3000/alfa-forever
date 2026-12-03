"""(Equipo 9, 1.5.7, D1; docs/notas-1.5.7/guias.md) Cuenta, en las guías generadas de una carpeta src/, los pasos que pasan de una zona a otra sin grifo,
barco ni piedra entre ellos (por pares de zonas), con los segundos que les da el plan.
Uso: python -I d1_zonas.py <carpeta src> "1437:1426,1455;1420,1458:1434"
(Los Humedales <-> Dun Morogh/Forjaz; Tirisfal/Entrañas <-> Tuercespina)"""
import pathlib
import re
import sys
from collections import defaultdict

src = pathlib.Path(sys.argv[1])
pares = [(set(map(int, a.split(","))), set(map(int, b.split(",")))) for a, b in (x.split(":") for x in sys.argv[2].split(";"))] if len(sys.argv) > 2 else []
cat = (src / "Alfa_Guias" / "Catalogo.lua").read_text(encoding="utf-8")
filas = {m.group(1): m.group(2) for m in re.finditer(r'\{ "([^"]+)", "[^"]+", "[AH]", "[^"]+", nil, \d+, \d+, \w+, "nivel", (nil|"[^"]*")', cat)}
textos = {}
for f in sorted(src.glob("Alfa_Guias_*/Pasos*.lua")):
    for m in re.finditer(r'G\.Registrar\(\{ id = "([^"]+)"(.*?)pasos = \[\[\n(.*?)\n\]\] \}\)', f.read_text(encoding="utf-8"), re.S):
        s = re.search(r'segundos = "([\d,]*)"', m.group(2))
        textos[m.group(1)] = (m.group(3), [int(x) for x in s.group(1).split(",") if x])
siguen = {v.strip('"') for v in filas.values() if v != "nil"}
for ini in sorted(k for k in filas if k not in siguen):
    gid, zona, salto = ini, None, False
    cuenta = defaultdict(list)
    while gid:
        texto, seg = textos[gid]
        k = 0
        for linea in texto.splitlines():
            mz = re.match(r"^Z(\d+) (\d+)", linea)
            if mz:
                nz = int(mz.group(1))
                if zona is not None and not salto:
                    cuenta[(zona, nz)].append((gid, k, mz.group(2), seg[k] if k < len(seg) else None))
                zona, salto = nz, False
                continue
            toks = linea.split()
            if any(t[0] in "VBP" for t in toks):
                salto = True
            elif toks:
                salto = False
            k += 1
        v = filas[gid]
        gid = None if v == "nil" else v.strip('"')
    out = []
    for a, b in pares:
        n = sum(len(v) for (z1, z2), v in cuenta.items() if (z1 in a and z2 in b) or (z1 in b and z2 in a))
        ss = [x[3] for (z1, z2), v in cuenta.items() if (z1 in a and z2 in b) or (z1 in b and z2 in a) for x in v]
        out.append(f"{sorted(a)}<->{sorted(b)}: {n} {ss}")
    print(ini, " | ".join(out))

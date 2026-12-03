"""Lee los bloques D.Agregar("tipo", [[...]]) de src/Alfa_Datos/*.lua -> {tipo: {id: texto}}."""
import pathlib, re
RAIZ = pathlib.Path(__file__).resolve().parents[3]

def bloques(carpeta="src/Alfa_Datos"):
    out = {}
    for f in sorted((RAIZ / carpeta).glob("*.lua")):
        s = f.read_text(encoding="utf-8")
        for m in re.finditer(r'D\.Agregar\("([a-z_]+)", \[\[\n(.*?)\n\]\]\)', s, re.S):
            t = out.setdefault(m.group(1), {})
            for l in m.group(2).split("\n"):
                if "\t" in l:
                    k, v = l.split("\t", 1)
                    t[k] = v
    return out

def lugares(texto):
    """'c,x,y,r[,z[,zona]]|...' -> [(c, x, y, r, z, zona)] con la zona heredada como en el juego."""
    out, zona = [], None
    for parte in texto.split("|"):
        p = parte.split(",")
        if len(p) < 4 or p[0] == "":
            continue
        c, x, y = int(p[0]), int(p[1]), int(p[2])
        r = int(p[3]) if p[3] else 0
        z = int(p[4]) if len(p) > 4 and p[4] != "" else None
        if len(p) > 5 and p[5] != "":
            zona = int(p[5]) or None
        out.append((c, x, y, r, z, zona))
    return out

"""¿Cuánto se parece cada archivo de Alfa a uno de Polestar? (1.5.0, oleada 3)

Uso (desde la raíz):
  python -I tools/parecido.py                    todo motor/ y src/ contra upstream/ (tabla)
  python -I tools/parecido.py motor/Alfa/UI/Options.lua [...]   solo esos (y sus tramos iguales)
  python -I tools/parecido.py --revisar          para tools/prueba.py: falla si un archivo que
                                                 viaja (el build de ALFA_DIST o dist/) tiene un
                                                 tramo igual de 8 líneas o más con Polestar
  python -I tools/parecido.py --tramos N         enseña los tramos iguales de N líneas o más

Sin upstream/ (ya no se baja Polestar) no hay con qué comparar: lo dice y sale bien.

Cómo compara (por texto, sin entender Lua): cada línea se «normaliza» (sin
comentarios, sin espacios, con Polestar -> Alfa como el viejo armado), y se
dejan fuera las líneas triviales (end, else, }, return, local x = x...), que
salen en cualquier programa. Por cada archivo nuestro y cada archivo de
Polestar dice:
  %      cuántas de nuestras líneas (no triviales) están tal cual en el de Polestar
  tramo  la racha más larga de líneas seguidas iguales (en ese orden)
  fn     cuántas funciones tienen el cuerpo igual (3 líneas no triviales o más)
De cada archivo nuestro se enseña el de Polestar que más se le parece.
"""
import collections
import hashlib
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import renombrar  # noqa: E402

UPSTREAM = RAIZ / "upstream"
NUESTRO = [RAIZ / "motor", RAIZ / "src"]
TOPE = 8          # --revisar: un tramo igual de esto o más es falla
REAL = 5          # «parecido de verdad»: tramo de 5 o más, o una función igual
FRECUENTE = 40    # una línea que sale en más de estos archivos de Polestar no cuenta (es genérica)

TRIVIAL = re.compile(r"^(end|else|do|then|\}|\{|\)|\]|\},|\),|end\)|end,|end\)\)|return|break|repeat|"
                     r"local\s+[\w,\s]+=\s*[\w.,\s]+|[\w.]+\s*=\s*[\w.]+|if\s+not\s+\w+\s+then\s+return(\s+\w+)?\s+end|"
                     r"return\s+[\w.]+|return\s+(true|false|nil)|local\s+\w+|for\s+\w+\s*=.*do|end\s*\)?\s*;?)$")


def normalizar(src: str) -> list:
    """-> [(número de línea, texto normalizado)] sin comentarios ni líneas triviales."""
    src = src.replace("\r\n", "\n")
    trozos = []
    for tipo, t in renombrar.trozos_lua(src):
        trozos.append("\n" * t.count("\n") if tipo == "comentario" else t)
    out = []
    for n, l in enumerate("".join(trozos).split("\n"), 1):
        l = renombrar.cambiar(l)
        l = re.sub(r"\s+", " ", l).strip()
        if len(l) < 12 or TRIVIAL.match(l):
            continue
        out.append((n, l))
    return out


def funciones(lineas_src: str) -> dict:
    """-> {huella del cuerpo: nombre} de las funciones con 3 o más líneas no triviales."""
    src = lineas_src.replace("\r\n", "\n")
    trozos = []
    for tipo, t in renombrar.trozos_lua(src):
        trozos.append("\n" * t.count("\n") if tipo == "comentario" else t)
    lineas = "".join(trozos).split("\n")
    out = {}
    pila = []
    for i, l in enumerate(lineas):
        m = re.match(r"^(\s*)(?:local\s+)?function\s+([\w.:]+)\s*\(", l)
        if m and not re.search(r"\bend\s*$", l):
            pila.append((m.group(1), m.group(2), i))
            continue
        if pila and re.match(r"^" + re.escape(pila[-1][0]) + r"end\b", l):
            ind, nombre, desde = pila.pop()
            cuerpo = []
            for x in lineas[desde + 1:i]:
                x = re.sub(r"\s+", " ", renombrar.cambiar(x)).strip()
                if len(x) >= 12 and not TRIVIAL.match(x):
                    cuerpo.append(x)
            if len(cuerpo) >= 3:
                out[hashlib.sha1("\n".join(cuerpo).encode()).hexdigest()] = nombre
    return out


def leer(p: pathlib.Path) -> str:
    return p.read_bytes().decode("utf-8", "replace")


def de_polestar():
    """-> lista de (ruta relativa, líneas normalizadas, funciones)."""
    out = []
    for p in sorted(UPSTREAM.rglob("*.lua")):
        if "Guides" in p.parts[-2] or p.name.startswith(("Data", "Codex")) and p.stat().st_size > 400_000:
            continue  # los datos de guías y del Codex: no son código
        if p.stat().st_size > 1_500_000:
            continue
        s = leer(p)
        out.append((p.relative_to(UPSTREAM).as_posix(), normalizar(s), funciones(s)))
    return out


def nuestros(pedidos: list, dist: pathlib.Path | None = None) -> list:
    if pedidos:
        return [RAIZ / x for x in pedidos]
    out = []
    for base in ([dist] if dist else NUESTRO):
        for p in sorted(base.rglob("*.lua")):
            if p.stat().st_size > 1_500_000:
                continue
            out.append(p)
    return out


class Indice:
    def __init__(self, ups):
        self.ups = ups
        self.donde = collections.defaultdict(list)   # línea -> [(i archivo, k posición)]
        self.archivos_de = collections.defaultdict(set)
        for i, (_, lineas, _) in enumerate(ups):
            for k, (_, l) in enumerate(lineas):
                self.donde[l].append((i, k))
                self.archivos_de[l].add(i)
        self.fn = {}
        for i, (_, _, fns) in enumerate(ups):
            for h, nombre in fns.items():
                self.fn.setdefault(h, (i, nombre))

    def comparar(self, ruta: pathlib.Path):
        s = leer(ruta)
        lineas = normalizar(s)
        fns = funciones(s)
        total = len(lineas) or 1
        iguales = collections.Counter()     # archivo -> líneas nuestras que están en él
        mejor_tramo = collections.Counter()  # archivo -> tramo más largo
        tramos = []                          # (largo, archivo, desde nuestra línea, hasta)
        prev = {}
        inicio = {}
        for k, (n, l) in enumerate(lineas):
            ahora, ini = {}, {}
            archivos = self.archivos_de.get(l)
            if archivos and len(archivos) <= FRECUENTE:
                for i in archivos:
                    iguales[i] += 1
                for (i, j) in self.donde[l]:
                    largo = prev.get((i, j - 1), 0) + 1
                    ahora[(i, j)] = largo
                    ini[(i, j)] = inicio.get((i, j - 1), n)
                    if largo > mejor_tramo[i]:
                        mejor_tramo[i] = largo
            # los tramos que se cortan aquí
            for (i, j), largo in prev.items():
                if (i, j + 1) not in ahora and largo >= REAL:
                    tramos.append((largo, i, inicio[(i, j)], lineas[k - 1][0]))
            prev, inicio = ahora, ini
        for (i, j), largo in prev.items():
            if largo >= REAL:
                tramos.append((largo, i, inicio[(i, j)], lineas[-1][0]))
        fn_iguales = collections.defaultdict(list)
        for h, nombre in fns.items():
            if h in self.fn:
                i, suyo = self.fn[h]
                fn_iguales[i].append(nombre + ("" if suyo == nombre else " = " + suyo))
        candidatos = set(iguales) | set(fn_iguales)
        if not candidatos:
            return None
        def peso(i): return (mejor_tramo[i], len(fn_iguales[i]), iguales[i])
        i = max(candidatos, key=peso)
        return {
            "archivo": (ruta.relative_to(RAIZ) if ruta.is_relative_to(RAIZ) else ruta).as_posix(), "polestar": self.ups[i][0],
            "pct": round(100 * iguales[i] / total), "tramo": mejor_tramo[i], "fn": fn_iguales[i],
            "tramos": sorted((t for t in tramos if t[1] == i), reverse=True), "lineas": total,
        }


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    revisar = "--revisar" in args
    ver = None
    if "--tramos" in args:
        k = args.index("--tramos")
        ver = int(args[k + 1])
        del args[k:k + 2]
    pedidos = [a for a in args if not a.startswith("--")]
    if not UPSTREAM.is_dir() or not any(UPSTREAM.rglob("*.lua")):
        print("PARECIDO: no hay upstream/ con qué comparar (bien: nada que revisar)")
        return 0
    idx = Indice(de_polestar())
    filas = []
    # --revisar mira lo que viaja: el build (ALFA_DIST, o dist/) si existe; si no, motor/ y src/.
    dist = None
    if revisar and not pedidos:
        d = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
        dist = d if not d.is_absolute() and (RAIZ / d).is_dir() else (d if d.is_dir() else None)
        if dist is not None and not dist.is_absolute():
            dist = RAIZ / dist
    for p in nuestros(pedidos, dist):
        r = idx.comparar(p)
        if r:
            filas.append(r)
    filas.sort(key=lambda r: (-r["tramo"], -len(r["fn"]), -r["pct"]))
    malos = [r for r in filas if r["tramo"] >= TOPE]
    if revisar:
        for r in malos:
            print(f"FALLA EN: parecido: {r['archivo']} tiene {r['tramo']} líneas seguidas iguales a Polestar ({r['polestar']})")
        print(f"PARECIDO: {len(malos)} archivos con un tramo igual de {TOPE} líneas o más")
        return 1 if malos else 0
    print(f"| Archivo | Se parece a (Polestar) | % líneas | Tramo | Funciones iguales |")
    print(f"|---|---|---:|---:|---|")
    for r in filas:
        if not pedidos and r["tramo"] < REAL and not r["fn"] and r["pct"] < 30:
            continue
        fn = ", ".join(r["fn"][:6]) + (f" (+{len(r['fn']) - 6})" if len(r["fn"]) > 6 else "")
        print(f"| {r['archivo']} | {r['polestar']} | {r['pct']} | {r['tramo']} | {fn or '—'} |")
        if ver is not None or pedidos:
            for largo, _, desde, hasta in r["tramos"]:
                if largo >= (ver or REAL):
                    print(f"|   tramo de {largo} | líneas {desde}-{hasta} | | | |")
    print(f"PARECIDO: {len(filas)} archivos con algo en común; {len(malos)} con un tramo de {TOPE}+ líneas")
    return 0


if __name__ == "__main__":
    sys.exit(main())

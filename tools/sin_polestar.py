"""Inventario de lo que Alfa todavía usa de Polestar (1.4.5, fase 1 de docs/PLAN-SIN-POLESTAR.md).

Uso (desde la raíz):
  python -I tools/sin_polestar.py            escribe docs/SIN-POLESTAR-INVENTARIO.md
  python -I tools/sin_polestar.py --contar   solo dice cuántos usos quedan (y qué parte sube o baja)
  python -I tools/sin_polestar.py --aceptar  guarda lo de ahora, por parte, en tools/sin_polestar.json
                                             (1.4.7: tools/prueba.py falla si una parte sube)

Cuenta, sin tocar nada de Polestar:
  1. Cada uso del motor desde el código propio de src/: «A.Algo» (A = N.A, el
     espacio del motor), «Alfa.Algo» y los alias locales («local C = A.Compat»
     y luego «C.GetMapName»; «local function Lk() return A.Lookup end» y luego
     «Lk().Algo»). Por función usada y por módulo.
  2. Lo que los archivos propios de motor/ usan del motor («ns.Algo»), y qué
     archivos de motor/ todavía vienen de Polestar (tools/legal.py,
     DERIVADOS_POLESTAR; hasta la 1.4.9, motor/BASE.json).
  3. Los parches sobre Polestar (hasta la 1.4.9, tools/parches.py; desde la 1.5.0
     ya no existen: cuenta 0, y si alguien vuelve a traer ese archivo, cuenta otra vez).
  4. Los datos (fase 2): qué funciones de Codex, QuestDB, ItemDB, Lookup, Nav,
     Dungeons, Guides y Levels llama Alfa y qué campos lee de lo que devuelven
     (aproximado: variables asignadas con esa llamada y sus «.campo» en las
     líneas siguientes; «Q.F.campo» de QuestDB), junto con los campos que el
     Codex del motor arma en cada registro (sus decode*).

Es un conteo por texto (no un analizador de Lua): los alias se siguen en orden
dentro de cada archivo, así que un nombre reutilizado puede caer en otra parte.
Sirve para medir el avance de una versión a otra, no como lista exacta.
prueba.py lo usa como línea «POLESTAR: N usos» y, desde la 1.4.7, como trinquete (falla si una parte sube).
1.5.0: la cuenta es 0; prueba.py falla con un solo uso que vuelva (además del trinquete).
"""
import collections
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import renombrar  # noqa: E402

SRC = RAIZ / "src"
MOTOR = RAIZ / "motor"
SALIDA = RAIZ / "docs" / "SIN-POLESTAR-INVENTARIO.md"

# Partes del motor, para agrupar (lo demás va en «Núcleo del motor»).
PARTES = {
    "Compat": "Compatibilidad con el cliente",
    "Nav": "Navegación", "Travel": "Navegación", "Pins": "Navegación", "RouteLines": "Navegación",
    "RouteStrokes": "Navegación", "PlayerPoint": "Navegación", "FormatDistance": "Navegación",
    "DirectTravelCost": "Navegación", "SetHideKeepsArrow": "Navegación", "Journey": "Navegación",
    "Engine": "Motor de guías", "Guides": "Motor de guías", "RegisterGuide": "Motor de guías",
    "RegisterPack": "Motor de guías", "Levels": "Motor de guías", "CharState": "Motor de guías",
    "Codex": "Datos", "Lookup": "Datos", "QuestDB": "Datos", "ItemDB": "Datos", "Search": "Datos",
    "Dungeons": "Datos", "Names": "Datos",
    "UI": "Interfaz del motor", "Theme": "Interfaz del motor", "Widgets": "Interfaz del motor",
    "Anim": "Interfaz del motor", "GamepadUI": "Interfaz del motor", "CloseOnEscape": "Interfaz del motor",
    "CreateFrameUnder": "Interfaz del motor", "DragLocked": "Interfaz del motor", "RegisterOptions": "Interfaz del motor",
    "Maps": "Mapas", "QoL": "Comodidades del motor", "Rares": "Raros", "Gear": "Equipo", "Talents": "Talentos",
    "Alts": "Personajes", "Hooks": "Ganchos del motor",
}
NUCLEO = "Núcleo del motor (eventos, ajustes, tiempos, comandos)"
# Lo que es una base de datos (fase 2).
DATOS = ("Codex", "QuestDB", "ItemDB", "Lookup", "Nav", "Dungeons", "Guides", "Levels", "Search", "Names")

_ID = r"[A-Za-z_]\w*"


def limpio(ruta: pathlib.Path) -> str:
    """El código sin comentarios; los textos largos (o con salto) se vacían, con sus líneas."""
    src = ruta.read_bytes().decode("utf-8", "replace").replace("\r\n", "\n")
    out = []
    for tipo, t in renombrar.trozos_lua(src):
        if tipo == "comentario":
            out.append("\n" * t.count("\n"))
        # 1.5.0: también los textos con espacio (frases para el jugador: «Hola, soy Alfa. …»);
        # los nombres que sí cuentan, como M.Motor("Compat"), nunca llevan espacio.
        elif tipo == "texto" and ("\n" in t or len(t) > 60 or " " in t):
            out.append('""' + "\n" * t.count("\n"))
        else:
            out.append(t)
    return "".join(out)


def modulo_de(ruta: pathlib.Path) -> str:
    rel = ruta.relative_to(RAIZ).as_posix()
    if rel.startswith("src/"):
        return rel.split("/")[1]
    return rel


class Usos:
    def __init__(self):
        self.por_funcion = collections.Counter()      # "Compat.GetMapName" -> n
        self.por_modulo = collections.Counter()       # "Alfa_Rutas" -> n
        self.por_modulo_raiz = collections.defaultdict(collections.Counter)  # modulo -> {Compat: n}
        self.archivos = collections.defaultdict(set)  # "Compat.GetMapName" -> {archivo}
        self.escrituras = collections.Counter()       # "A.Algo = ..." desde src
        self.campos = collections.defaultdict(collections.Counter)  # "Codex.Item" -> {campo: n}
        self.total = 0

    def sumar(self, raiz: str, sub: str | None, ruta: pathlib.Path):
        clave = raiz + ("." + sub if sub else "")
        self.por_funcion[clave] += 1
        m = modulo_de(ruta)
        self.por_modulo[m] += 1
        self.por_modulo_raiz[m][raiz] += 1
        self.archivos[clave].add(ruta.relative_to(RAIZ).as_posix())
        self.total += 1


_ALIAS_A = re.compile(r"local\s+(" + _ID + r")\s*=\s*(?:N\.A|AlfaNucleo\.A|N\s+and\s+N\.A|Alfa|rawget\(\s*_G\s*,\s*\"Alfa\"\s*\)|ns)\s*(?:$|[\n;)]|--|\s+local\b|\s*$)", re.M)


_MOTOR_DIN = re.compile(r"(?<![\w])(?:[\w.]*\.)?Motor\(\s*\"(" + _ID + r")\"\s*\)(?:\s*[.:]\s*(" + _ID + r"))?")


def accesores(carpeta: pathlib.Path) -> dict:
    """Funciones de un módulo que solo devuelven una parte del motor:
    «function M.Codex() local C = A.Codex ... return C end», «local function QD()
    return M.Motor("QuestDB") end». -> {nombre: parte}."""
    out = {}
    for ruta in sorted(carpeta.rglob("*.lua")):
        lineas = limpio(ruta).split("\n")
        for i, linea in enumerate(lineas):
            m = re.match(r"\s*(?:local\s+)?function\s+([\w.]+)\s*\(([^)]*)\)(.*)$", linea)
            if not m or m.group(1).endswith(".Motor") or m.group(1) == "Motor":
                continue
            if re.search(r"\bend\s*$", m.group(3)):
                cuerpo = m.group(3)
            elif linea.startswith(("function", "local function")):
                fin = next((j for j in range(i + 1, min(i + 30, len(lineas))) if re.match(r"end\b", lineas[j])), None)
                if fin is None:
                    continue
                cuerpo = "\n".join(lineas[i + 1:fin])
            else:
                continue
            if "return" not in cuerpo:
                continue
            partes = set(re.findall(r"(?<![\w.])(?:N\.)?A\.(" + _ID + r")", cuerpo))
            partes |= {x for x, _ in _MOTOR_DIN.findall(cuerpo)}
            if len(partes) == 1:
                out[m.group(1)] = partes.pop()
    return out


def revisar_archivo(ruta: pathlib.Path, u: Usos, raices_motor: tuple, acc: dict | None = None):
    """Cuenta los usos del motor en un archivo. raices_motor: los nombres que valen
    por el espacio del motor en ese archivo («A», «Alfa»; «ns» en motor/).
    acc: los accesores del módulo (accesores())."""
    texto = limpio(ruta)
    acc = acc or {}
    raices = set(raices_motor)
    for m in _ALIAS_A.finditer(texto):
        raices.add(m.group(1))
    raices.discard("_")
    alt = "|".join(sorted(map(re.escape, raices), key=len, reverse=True))
    # A.Algo (y N.A.Algo / AlfaNucleo.A.Algo), con su segundo nivel si lo hay.
    uso = re.compile(r"(?<![\w.:])(?:(?:N|AlfaNucleo)\.A|" + alt + r")\s*\.\s*(" + _ID + r")(?:\s*[.:]\s*(" + _ID + r"))?")
    # local X = A.Sub | A and A.Sub ; local a, b = A.X, A.Y ; local function X() return A.Sub end
    alias_uno = re.compile(r"local\s+(" + _ID + r"(?:\s*,\s*" + _ID + r")*)\s*=\s*([^\n]+)")
    alias_fn = re.compile(r"local\s+function\s+(" + _ID + r")\s*\(\s*\)\s*return\s+(?:(?:" + alt + r")\s+and\s+)?(?:" + alt + r")\.(" + _ID + r")\s+end")
    acc_alt = "|".join(sorted(map(re.escape, acc), key=len, reverse=True)) or "(?!x)x"
    valor = re.compile(r"^(?:[\w.]+\s+and\s+)?(?:(?:" + alt + r")\.(" + _ID + r")|(" + acc_alt + r")\s*\([^()]*\)"
                       r"|(?:[\w.]*\.)?Motor\(\s*\"(" + _ID + r")\"\s*\))(?:\s+or\s+nil)?$")
    alias = {}      # nombre -> parte del motor («C» -> «Compat»)
    alias_f = {}    # nombre de función -> parte («Lk» -> «Lookup»)
    escritura = re.compile(r"(?:^|\n)\s*(?:function\s+(?:" + alt + r")\.(" + _ID + r")\s*\(|(?:" + alt + r")\.(" + _ID + r")\s*=(?!=))")
    for m in escritura.finditer(texto):
        u.escrituras[(m.group(1) or m.group(2))] += 1
    lineas = texto.split("\n")
    # var -> (clave de la llamada de datos, línea donde se asignó)
    vars_datos = {}
    for n, linea in enumerate(lineas):
        # alias nuevos en esta línea
        ma = alias_uno.search(linea)
        if ma:
            nombres = [x.strip() for x in ma.group(1).split(",")]
            valores = [x.strip() for x in _partir_comas(ma.group(2))]
            for i, nombre in enumerate(nombres):
                v = valores[i] if i < len(valores) else ""
                mv = valor.match(v)
                if mv:
                    alias[nombre] = mv.group(1) or acc.get(mv.group(2) or "") or mv.group(3)
                elif nombre in alias:
                    del alias[nombre]
        mf = alias_fn.search(linea)
        if mf:
            alias_f[mf.group(1)] = mf.group(2)
        # usos directos
        for m in uso.finditer(linea):
            raiz, sub = m.group(1), m.group(2)
            if raiz in raices:
                continue
            u.sumar(raiz, sub, ruta)
        # M.Motor("Engine") (Rutas: la parte del motor por su nombre)
        for m in _MOTOR_DIN.finditer(linea):
            u.sumar(m.group(1), m.group(2), ruta)
        # accesores del módulo encadenados: M.Codex().Item
        for nombre, parte in acc.items():
            for m in re.finditer(r"(?<![\w.:])" + re.escape(nombre) + r"\s*\([^()]*\)\s*[.:]\s*(" + _ID + r")", linea):
                u.sumar(parte, m.group(1), ruta)
        # usos por alias: C.Func / C:Func / Lk().Func
        for nombre, parte in list(alias.items()):
            for m in re.finditer(r"(?<![\w.:])" + re.escape(nombre) + r"\s*[.:]\s*(" + _ID + r")", linea):
                u.sumar(parte, m.group(1), ruta)
        for nombre, parte in alias_f.items():
            for m in re.finditer(r"(?<![\w.:])" + re.escape(nombre) + r"\s*\(\s*\)\s*[.:]\s*(" + _ID + r")", linea):
                u.sumar(parte, m.group(1), ruta)
        # datos: variables asignadas con una llamada a una base de datos
        partes_datos = {k: v for k, v in alias.items() if v in DATOS}
        for nombre, parte in partes_datos.items():
            for m in re.finditer(r"local\s+(" + _ID + r")\s*=\s*(?:[\w.]+\s+and\s+)?(?:llamar\(\s*|pcall\(\s*)?" + re.escape(nombre)
                                 + r"\s*[.:]\s*(" + _ID + r")\s*[(,]", linea):
                vars_datos[m.group(1)] = (parte + "." + m.group(2), n)
            # Q.F.campo (QuestDB: el índice de cada campo)
            for m in re.finditer(r"(?<![\w.])" + re.escape(nombre) + r"\.F\.(" + _ID + r")", linea):
                u.campos[parte + ".F"][m.group(1)] += 1
        for m in re.finditer(r"local\s+(" + _ID + r")\s*=\s*(?:llamar\(\s*)?(?:" + alt + r")\.(" + "|".join(DATOS)
                             + r")\s*[.:]\s*(" + _ID + r")\s*[(,]", linea):
            vars_datos[m.group(1)] = (m.group(2) + "." + m.group(3), n)
        for var, (clave, desde) in list(vars_datos.items()):
            if n - desde > 80:
                del vars_datos[var]
                continue
            for m in re.finditer(r"(?<![\w.:])" + re.escape(var) + r"\s*\.\s*(" + _ID + r")(?!\s*\()", linea):
                u.campos[clave][m.group(1)] += 1
            for m in re.finditer(r"(?<![\w.:])" + re.escape(var) + r"\s*\[\s*\"(\w+)\"\s*\]", linea):
                u.campos[clave][m.group(1)] += 1


def _partir_comas(s: str) -> list:
    out, nivel, actual = [], 0, ""
    for c in s:
        if c in "([{":
            nivel += 1
        elif c in ")]}":
            nivel -= 1
        if c == "," and nivel == 0:
            out.append(actual)
            actual = ""
        else:
            actual += c
    out.append(actual)
    return out


def motor_archivos() -> tuple:
    """-> (nuevos, reescritos): archivos .lua de motor/. Reescrito = lo que tools/legal.py lleva en
    DERIVADOS_POLESTAR (lo que todavía viene de Polestar; vacía desde la 1.5.0)."""
    import legal
    base = {}
    for patron, _ in legal.DERIVADOS_POLESTAR:
        if patron.startswith("motor/"):
            for f in RAIZ.glob(patron):
                base[f.relative_to(MOTOR).as_posix()] = "derivado"
    nuevos, reescritos = [], []
    for ruta in sorted(MOTOR.rglob("*.lua")):
        rel = ruta.relative_to(MOTOR).as_posix()
        (reescritos if base.get(rel) else nuevos).append(rel)
    return nuevos, reescritos


def parches_de() -> tuple:
    """-> (Counter por archivo, Counter por parte, cuántos PARCHES, cuántos AGREGADOS)."""
    if not (RAIZ / "tools" / "parches.py").exists():  # 1.5.0: ya no hay parches sobre Polestar
        return collections.Counter(), collections.Counter(), 0, 0
    import parches
    por_archivo = collections.Counter(r for r, *_ in parches.PARCHES)
    por_archivo.update(r for r, *_ in parches.AGREGADOS)
    por_parte = collections.Counter()
    for r, n in por_archivo.items():
        partes = r.split("/")
        clave = partes[0] if partes[0] != "Alfa" or len(partes) < 3 else "Alfa/" + partes[1]
        por_parte[clave] += n
    return por_archivo, por_parte, len(parches.PARCHES), len(parches.AGREGADOS)


def campos_del_codex() -> dict:
    """Los campos que arma cada decode* del Codex del motor (upstream renombrado o dist/)."""
    cand = list((RAIZ / "upstream").glob("polestar-*/Polestar/Lookup/Codex.lua")) + [RAIZ / "dist" / "Alfa" / "Lookup" / "Codex.lua"]
    ruta = next((c for c in cand if c.exists()), None)
    if not ruta:
        return {}
    texto = limpio(ruta)
    out = {}
    for m in re.finditer(r"local function decode(\w+)\((.*?)\n(.*?)\nend\n", texto, re.S):
        nombre, cuerpo = m.group(1), m.group(3)
        if nombre in ("Source", "Spawns"):
            continue
        locales = set(re.findall(r"local\s+([\w\s,]+?)\s*=", cuerpo))
        locales = {x.strip() for l in locales for x in l.split(",")}
        campos = set(re.findall(r"(?<![\w.\"])([a-zA-Z]\w*)\s*=(?!=)", cuerpo))
        campos |= set(re.findall(r"\b(?:rec|o|boss)\.(\w+)\s*(?:,|=)", cuerpo))
        campos |= set(re.findall(r'\["(\w+)"\]\s*=', cuerpo))
        campos -= locales | {"t", "n", "i", "k"}
        out[nombre] = sorted(campos)
    return out


def inventario() -> dict:
    u = Usos()
    acc_mod = {c.name: accesores(c) for c in sorted(SRC.iterdir()) if c.is_dir()}
    for ruta in sorted(SRC.rglob("*.lua")):
        if ruta.parent.name == "Idiomas":
            continue
        revisar_archivo(ruta, u, ("A", "Alfa"), acc_mod.get(modulo_de(ruta)))
    um = Usos()
    nuevos, reescritos = motor_archivos()
    for rel in nuevos + reescritos:
        revisar_archivo(MOTOR / rel, um, ("ns",))
    por_archivo, por_parte, n_parches, n_agregados = parches_de()
    return {"src": u, "motor": um, "nuevos": nuevos, "reescritos": reescritos, "parches_archivo": por_archivo,
            "parches_parte": por_parte, "n_parches": n_parches, "n_agregados": n_agregados}


def total(inv: dict) -> int:
    return inv["src"].total + inv["motor"].total + inv["n_parches"] + inv["n_agregados"] + len(inv["reescritos"])


def contar() -> tuple:
    """-> (total, desglose en texto). Para tools/prueba.py."""
    inv = inventario()
    return total(inv), (f"src {inv['src'].total}, motor/ {inv['motor'].total}, parches {inv['n_parches'] + inv['n_agregados']}, "
                        f"archivos reescritos {len(inv['reescritos'])}")


def parte_de(raiz: str) -> str:
    return PARTES.get(raiz, NUCLEO)


# 1.4.7: el trinquete. Las partes (src por parte del motor, motor/ por parte,
# parches, archivos reescritos) se guardan en tools/sin_polestar.json con
# --aceptar; tools/prueba.py falla si alguna SUBE frente a lo aceptado o pasa
# del tope de tools/alfa.json -> "sin_polestar" ({"parte": tope, "total": tope}).
ACEPTADO = RAIZ / "tools" / "sin_polestar.json"


def partes(inv: dict | None = None) -> dict:
    inv = inv or inventario()
    out = collections.Counter()
    for clave, n in inv["src"].por_funcion.items():
        out["src: " + parte_de(clave.split(".")[0])] += n
    for clave, n in inv["motor"].por_funcion.items():
        out["motor: " + parte_de(clave.split(".")[0])] += n
    out["parches"] = inv["n_parches"] + inv["n_agregados"]
    out["archivos reescritos"] = len(inv["reescritos"])
    return dict(sorted(out.items()))


def trinquete(inv: dict | None = None) -> tuple[list, list]:
    """-> (lo que subió o pasó su tope, lo que bajó), en texto."""
    inv = inv or inventario()
    ahora = partes(inv)
    suben, bajan = [], []
    if ACEPTADO.exists():
        antes = json.loads(ACEPTADO.read_text(encoding="utf-8")).get("partes", {})
        for p in sorted(set(ahora) | set(antes)):
            a, n = antes.get(p, 0), ahora.get(p, 0)
            if n > a:
                suben.append(f"{p}: {a} -> {n}")
            elif n < a:
                bajan.append(f"{p}: {a} -> {n}")
    else:
        suben.append(f"falta {ACEPTADO.relative_to(RAIZ).as_posix()} (python -I tools/sin_polestar.py --aceptar)")
    cfg = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))
    topes = cfg.get("sin_polestar") or {}
    for p, tope in topes.items():
        n = total(inv) if p == "total" else ahora.get(p, 0)
        if isinstance(tope, (int, float)) and n > tope:
            suben.append(f"{p}: {n} pasa del tope {tope} (tools/alfa.json)")
    return suben, bajan


def aceptar(inv: dict | None = None) -> dict:
    inv = inv or inventario()
    datos = {"total": total(inv), "partes": partes(inv)}
    ACEPTADO.write_bytes((json.dumps(datos, ensure_ascii=False, indent=1, sort_keys=True) + "\n").encode("utf-8"))
    return datos


def informe(inv: dict) -> str:
    u, um = inv["src"], inv["motor"]
    L = []
    L.append("# Alfa sin Polestar: inventario (fase 1)")
    L.append("")
    L.append("Lo arma `python -I tools/sin_polestar.py` (no se edita a mano). Plan: `docs/PLAN-SIN-POLESTAR.md`.")
    L.append("Es un conteo por texto: sirve para ver cuánto falta de una versión a otra, no como lista exacta.")
    L.append("")
    L.append("## Resumen")
    L.append("")
    L.append("| Qué | Cuántos |")
    L.append("|---|---:|")
    L.append(f"| Usos del motor desde `src/` (`A.*`, `Alfa.*` y sus alias) | {u.total} |")
    L.append(f"| Usos del motor (`ns.*`) desde los archivos propios de `motor/` | {um.total} |")
    L.append(f"| Parches a archivos de Polestar (`tools/parches.py`: PARCHES + AGREGADOS) | {inv['n_parches']} + {inv['n_agregados']} |")
    L.append(f"| Archivos de `motor/` que reescriben uno de Polestar | {len(inv['reescritos'])} |")
    L.append(f"| Archivos de `motor/` nuevos de Alfa (pero cargados dentro del motor) | {len(inv['nuevos'])} |")
    L.append(f"| **Total (lo que `prueba.py` dice como «POLESTAR: N usos»)** | **{total(inv)}** |")
    L.append("")
    # Por parte
    L.append("## Desde `src/`, por parte del motor")
    L.append("")
    partes = collections.Counter()
    for clave, n in u.por_funcion.items():
        partes[parte_de(clave.split(".")[0])] += n
    L.append("| Parte | Usos |")
    L.append("|---|---:|")
    for p, n in partes.most_common():
        L.append(f"| {p} | {n} |")
    L.append("")
    L.append("## Desde `src/`, por módulo")
    L.append("")
    L.append("| Módulo | Usos | Lo que más usa |")
    L.append("|---|---:|---|")
    for m, n in u.por_modulo.most_common():
        top = ", ".join(f"{r} {k}" for r, k in u.por_modulo_raiz[m].most_common(5))
        L.append(f"| {m} | {n} | {top} |")
    L.append("")
    L.append("## Desde `src/`, por función usada")
    L.append("")
    L.append("Agrupado por parte; `Parte` sola = la tabla o el espacio entero (sin función).")
    L.append("")
    por_raiz = collections.defaultdict(list)
    for clave, n in u.por_funcion.items():
        por_raiz[clave.split(".")[0]].append((clave, n))
    raices = sorted(por_raiz, key=lambda r: (-sum(n for _, n in por_raiz[r]), r))
    for parte in [p for p, _ in partes.most_common()]:
        L.append(f"### {parte}")
        L.append("")
        L.append("| Función | Usos | Módulos |")
        L.append("|---|---:|---|")
        for r in raices:
            if parte_de(r) != parte:
                continue
            for clave, n in sorted(por_raiz[r], key=lambda x: (-x[1], x[0])):
                mods = sorted({a.split("/")[1] for a in u.archivos[clave]})
                txt = ", ".join(mods[:6]) + (f" y {len(mods) - 6} más" if len(mods) > 6 else "")
                L.append(f"| `{clave}` | {n} | {txt} |")
        L.append("")
    if u.escrituras:
        L.append("### Lo que `src/` escribe en el espacio del motor")
        L.append("")
        L.append("Funciones o valores que Alfa pone en `A.*` (al quitar Polestar tienen que vivir en otro lado).")
        L.append("")
        L.append("| Nombre | Veces |")
        L.append("|---|---:|")
        for k, n in sorted(u.escrituras.items(), key=lambda x: (-x[1], x[0])):
            L.append(f"| `A.{k}` | {n} |")
        L.append("")
    # 1.4.8: con qué se cambia cada nombre (la tabla de tools/migrar.py)
    import migrar
    L.append("## Con qué se cambia (1.4.8)")
    L.append("")
    L.append("Lo que `tools/migrar.py` cambia solo (misma firma, mismas respuestas): `Compat.X` -> `N.Cliente.Y`"
             " (`motor/Alfa/Base/Cliente.lua`), la interfaz del motor -> el Kit y `N.Ventana`, y la capa"
             " (`motor/Alfa/Base/Capa.lua`). Lo que no está aquí todavía no tiene nombre de Alfa.")
    L.append("")
    L.append(migrar.tablas_md())
    L.append("")
    # motor/
    L.append("## `motor/`")
    L.append("")
    L.append("Archivos de Alfa que viven dentro del motor (se cargan con su `.toc` y usan `ns`, su espacio).")
    L.append("")
    L.append("| Archivo | Tipo | Usos de `ns.*` |")
    L.append("|---|---|---:|")
    for rel in inv["nuevos"] + inv["reescritos"]:
        tipo = "reescribe uno de Polestar" if rel in inv["reescritos"] else "nuevo de Alfa"
        L.append(f"| `motor/{rel}` | {tipo} | {um.por_modulo.get('motor/' + rel, 0)} |")
    L.append("")
    L.append("Lo que más usan de `ns`:")
    L.append("")
    L.append("| Función | Usos |")
    L.append("|---|---:|")
    for clave, n in um.por_funcion.most_common(40):
        L.append(f"| `ns.{clave}` | {n} |")
    L.append("")
    # Parches
    L.append("## Parches (`tools/parches.py`)")
    L.append("")
    L.append("Cada parche cambia un texto de un archivo de Polestar al construir (`tools/build.py`).")
    L.append("")
    L.append("| Parte | Parches |")
    L.append("|---|---:|")
    for p, n in inv["parches_parte"].most_common():
        L.append(f"| `{p}` | {n} |")
    L.append("")
    L.append("| Archivo | Parches |")
    L.append("|---|---:|")
    for p, n in sorted(inv["parches_archivo"].items(), key=lambda x: (-x[1], x[0])):
        L.append(f"| `{p}` | {n} |")
    L.append("")
    # Datos
    L.append("## Datos (para la fase 2)")
    L.append("")
    L.append("Qué piden los módulos a las bases del motor y qué campos leen de lo que devuelven.")
    L.append("Los campos son aproximados: las variables asignadas con esa llamada y sus `.campo` en las 80 líneas siguientes.")
    L.append("")
    for base in DATOS:
        fns = sorted(((c, n) for c, n in u.por_funcion.items() if c.split(".")[0] == base), key=lambda x: (-x[1], x[0]))
        if not fns:
            continue
        L.append(f"### {base}")
        L.append("")
        L.append("| Función o tabla | Usos | Campos que lee Alfa |")
        L.append("|---|---:|---|")
        for clave, n in fns:
            campos = u.campos.get(clave)
            txt = ", ".join(f"`{c}`" for c, _ in sorted(campos.items(), key=lambda x: (-x[1], x[0]))) if campos else ""
            L.append(f"| `{clave}` | {n} | {txt} |")
        L.append("")
    dec = campos_del_codex()
    if dec:
        L.append("### Lo que arma el Codex del motor en cada registro")
        L.append("")
        L.append("Los campos de cada `decode*` de `Lookup/Codex.lua`, con los de sus partes (fuentes, metas, jefes, entrada): la forma que tendría que dar una base propia.")
        L.append("")
        L.append("| Registro | Campos |")
        L.append("|---|---|")
        for k in sorted(dec):
            L.append(f"| {k} | {', '.join(f'`{c}`' for c in dec[k])} |")
        L.append("")
    return "\n".join(L) + "\n"


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    inv = inventario()
    if "--aceptar" in sys.argv:
        d = aceptar(inv)
        print(f"POLESTAR: {d['total']} usos aceptados por parte -> {ACEPTADO.relative_to(RAIZ).as_posix()}")
        for p, n in d["partes"].items():
            print(f"  {p}: {n}")
        return 0
    if "--contar" in sys.argv:
        print(f"POLESTAR: {total(inv)} usos")
        suben, bajan = trinquete(inv)
        for m in suben:
            print("  SUBE", m)
        for m in bajan:
            print("  BAJA", m)
        return 1 if suben else 0
    texto = informe(inv)
    viejo = SALIDA.read_bytes().decode("utf-8") if SALIDA.exists() else None
    if viejo != texto:
        SALIDA.write_bytes(texto.encode("utf-8"))
    print(f"POLESTAR: {total(inv)} usos (src {inv['src'].total}, motor/ {inv['motor'].total}, "
          f"parches {inv['n_parches']} + {inv['n_agregados']}, archivos reescritos {len(inv['reescritos'])}) -> {SALIDA.relative_to(RAIZ).as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

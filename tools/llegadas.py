"""En qué versión llegó cada ajuste (1.4.3, mejora 99): python -I tools/llegadas.py

1. Corre tools/banco/llegadas.lua (con ALFA_DIST, después de tools/build.py)
   para saber todos los ajustes de fábrica de ahora.
2. Para cada versión publicada desde la 1.3.1 (sus etiquetas vX.Y.Z), mira si
   el código de esa versión (src/, motor/ y, hasta la 1.4.9, tools/parches.py) ya nombraba
   todas las partes del ajuste después de la primera («viajeCompacto» de
   «nav.viajeCompacto»). La primera versión que las nombra es la suya; lo que
   ya estaba en la 1.3.0 no se anota (es de antes), y lo que ninguna nombraba
   llegó en la versión de ahora (tools/alfa.json).
3. Escribe src/Alfa_Nucleo/Llegadas.lua (N.LLEGADAS), que lee N.LlegoEn.

Se corre al cerrar cada versión (antes de empaquetar), como tools/mapa.py.
Polestar (upstream/) no cambia desde antes de la 1.3.0: sus palabras cuentan
como de antes. Solo lee git (git ls-tree / git cat-file): no cambia nada del repositorio.

1.4.4: las palabras salen solo del CÓDIGO: antes de juntarlas se quitan los
comentarios y los textos para el jugador (una cadena con espacios, acentos o
signos); las cadenas que parecen nombres («encargos», "manada.encargos")
se quedan, porque así se leen los ajustes (N.Get(ID, "encargos")). Antes,
«encargos» de un texto de Lya de la 1.3.x hacía creer que manada.encargos ya
existía, y /alfa seguro no lo apagaba. En tools/parches.py (Python) se quitan
sus comentarios y cada cadena se lee como Lua (son pedazos de código Lua).
Y un ajuste que hoy sale de un A.RegisterDefaults(<módulo>, { clave = ... })
(«lya.animo»: RegisterDefaults(ID, { animo = true }) con ID = "lya") se busca
en los RegisterDefaults de ese módulo en cada versión, no en cualquier
palabra: «animo», «jefes» o «logros» ya eran nombres del código de Lya mucho
antes de ser ajustes (y manada.logros no es lya.logros).
"""
import json
import os
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
DESDE = (1, 3, 0)
SALIDA = RAIZ / "src" / "Alfa_Nucleo" / "Llegadas.lua"
TOKEN = re.compile(rb"[A-Za-z_][A-Za-z0-9_]*")
NOMBRE = re.compile(rb"[A-Za-z0-9_.:]*")
LARGA = re.compile(rb"\[(=*)\[")


def _cadena_corta(s: bytes, i: int) -> int:
    """Fin (exclusivo) de la cadena "..." o '...' que empieza en s[i]."""
    q = s[i:i + 1]
    j = i + 1
    while j < len(s):
        c = s[j:j + 1]
        if c == b"\\":
            j += 2
            continue
        if c == q or c == b"\n":
            return j + 1
        j += 1
    return j


def solo_codigo_lua(s: bytes) -> bytes:
    """El código Lua sin comentarios ni textos para el jugador."""
    out = []
    i, n, ini = 0, len(s), 0
    while i < n:
        c = s[i:i + 1]
        if c == b"-" and s[i:i + 2] == b"--":
            out.append(s[ini:i])
            m = LARGA.match(s, i + 2)
            if m:
                cierre = b"]" + m.group(1) + b"]"
                f = s.find(cierre, m.end())
                i = n if f < 0 else f + len(cierre)
            else:
                f = s.find(b"\n", i)
                i = n if f < 0 else f
            out.append(b" ")
            ini = i
            continue
        if c in (b'"', b"'"):
            out.append(s[ini:i])
            f = _cadena_corta(s, i)
            dentro = s[i + 1:f - 1]
            out.append(b' "' + dentro + b'" ' if NOMBRE.fullmatch(dentro) else b" ")
            i = ini = f
            continue
        if c == b"[":
            m = LARGA.match(s, i)
            if m:
                out.append(s[ini:i])
                cierre = b"]" + m.group(1) + b"]"
                f = s.find(cierre, m.end())
                i = ini = n if f < 0 else f + len(cierre)
                out.append(b" ")
                continue
        i += 1
    out.append(s[ini:])
    return b"".join(out)


def solo_codigo_py(s: bytes) -> bytes:
    """tools/parches.py sin comentarios; cada cadena, leída como Lua."""
    import io
    import tokenize
    out = []
    try:
        for t in tokenize.tokenize(io.BytesIO(s).readline):
            if t.type == tokenize.COMMENT:
                continue
            if t.type == tokenize.STRING or t.type == getattr(tokenize, "FSTRING_MIDDLE", -1):
                txt = t.string
                m = re.match(r"(?is)([rbuf]*)('''|\"\"\"|'|\")", txt)
                if m and t.type == tokenize.STRING:
                    q = m.group(2)
                    txt = txt[m.end():len(txt) - len(q)]
                out.append(solo_codigo_lua(txt.encode("utf-8")))
            elif t.type == tokenize.NAME:
                out.append(t.string.encode("utf-8"))
            out.append(b" ")
    except (tokenize.TokenError, SyntaxError, IndentationError):
        return solo_codigo_lua(s)
    return b"".join(out)


REGISTRA = re.compile(rb"RegisterDefaults\s*\(\s*([^,()]*?)\s*,")
LLAVE = re.compile(rb"([A-Za-z_][A-Za-z0-9_]*)\"?\s*\]?\s*=(?!=)")
ID_LOCAL = re.compile(rb"local\s+ID\s*=\s*\"([A-Za-z0-9_]+)\"")
ID_MODULO = re.compile(rb"\b([A-Z][A-Za-z]*)\.ID\s*=\s*\"([A-Za-z0-9_]+)\"")
ID_DE_LOCAL = re.compile(rb"\b([A-Z][A-Za-z]*)\.ID\s*=\s*ID\b")


def claves_de_fabrica(s: bytes) -> list:
    """Las tablas de A.RegisterDefaults(<módulo>, { ... }) del código (ya limpio):
    -> [ (módulo, claves) ]; módulo "ID" o "M.ID" se resuelve después (fabrica_de)."""
    out = []
    mid = ID_LOCAL.search(s)
    for m in REGISTRA.finditer(s):
        a, c = s.find(b"{", m.end()), s.find(b")", m.end())
        if a < 0 or (0 <= c < a):
            continue
        arg = m.group(1).strip()
        if arg.startswith(b'"') and arg.endswith(b'"'):
            mod = arg[1:-1]
        elif arg == b"ID" and mid:
            mod = mid.group(1)
        elif arg in (b"ID", b"M.ID"):
            mod = b"M.ID"
        else:
            continue
        prof, j = 0, a
        while j < len(s):
            ch = s[j:j + 1]
            if ch == b"{":
                prof += 1
            elif ch == b"}":
                prof -= 1
                if prof == 0:
                    break
            j += 1
        out.append((mod, set(LLAVE.findall(s[a:j]))))
    return out


def modulo_de(s: bytes):
    """El id del módulo que pone un archivo: M.ID = "x" (o D.ID = ID con
    local ID = "x", Mazmorras). -> (0 si es M.ID / 1 si es otro, "x") | None"""
    m = ID_MODULO.search(s)
    if m:
        return (0 if m.group(1) == b"M" else 1, m.group(2))
    m, loc = ID_DE_LOCAL.search(s), ID_LOCAL.search(s)
    if m and loc:
        return (0 if m.group(1) == b"M" else 1, loc.group(1))
    return None


def fabrica_de(archivos) -> dict:
    """archivos: [ (ruta, (palabras, llamadas, módulo)) ] -> { "lya": {claves} }"""
    ids = {}
    for ruta, (_, _, mod) in sorted(archivos, key=lambda x: x[0]):
        c = carpeta(ruta)
        if mod and (c not in ids or mod[0] < ids[c][0]):
            ids[c] = mod
    ids = {c: m[1] for c, m in ids.items()}
    out = {}
    for ruta, (_, llamadas, _) in archivos:
        for mod, claves in llamadas:
            if mod == b"M.ID":
                mod = ids.get(carpeta(ruta))
            if mod:
                out.setdefault(mod.decode(), set()).update(claves)
    return out


def carpeta(ruta: str) -> str:
    """src/Alfa_Lya/Animo.lua -> src/Alfa_Lya ; motor/... -> motor"""
    partes = ruta.replace("\\", "/").split("/")
    return "/".join(partes[:2]) if partes[0] == "src" else partes[0]


def palabras_codigo(ruta: str, s: bytes) -> tuple:
    """-> (palabras del código, sus RegisterDefaults, su M.ID)"""
    if ruta.endswith(".py"):
        return set(TOKEN.findall(solo_codigo_py(s))), [], None
    s = solo_codigo_lua(s)
    return set(TOKEN.findall(s)), claves_de_fabrica(s), modulo_de(s)


def git(*args, entrada=None) -> bytes:
    return subprocess.run(["git", *args], cwd=RAIZ, input=entrada, capture_output=True, check=True).stdout


def etiquetas() -> list:
    out = []
    for t in git("tag").decode().split():
        m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", t)
        if m:
            v = tuple(int(x) for x in m.groups())
            if v >= DESDE:
                out.append((v, t))
    return sorted(out)


def cuenta(ruta: str) -> bool:
    return (ruta.startswith(("src/", "motor/")) and ruta.endswith(".lua") and "/Idiomas/" not in ruta
            and not ruta.endswith("/Llegadas.lua")) or ruta == "tools/parches.py"


def palabras_de(tag: str, cache: dict) -> tuple:
    """-> (palabras, { carpeta: claves de fábrica })"""
    blobs, rutas = [], {}
    for linea in git("ls-tree", "-r", tag).decode("utf-8", "replace").splitlines():
        meta, ruta = linea.split("\t", 1)
        partes = meta.split()
        if partes[1] == "blob" and cuenta(ruta):
            blobs.append(partes[2])
            rutas[partes[2]] = ruta
    faltan = [b for b in blobs if b not in cache]
    if faltan:
        crudo = git("cat-file", "--batch", entrada=("\n".join(faltan) + "\n").encode())
        i = 0
        while i < len(crudo):
            fin = crudo.index(b"\n", i)
            sha, _, tam = crudo[i:fin].split()
            tam = int(tam)
            cache[sha.decode()] = palabras_codigo(rutas.get(sha.decode(), ""), crudo[fin + 1:fin + 1 + tam])
            i = fin + 1 + tam + 1
    todas = set()
    for b in blobs:
        todas |= cache[b][0]
    return todas, fabrica_de([(rutas[b], cache[b]) for b in blobs])


def palabras_ahora() -> tuple:
    todas, archivos = set(), []
    for base in ("src", "motor"):
        for p in (RAIZ / base).rglob("*.lua"):
            if "Idiomas" not in p.parts and p.name != "Llegadas.lua":
                x = palabras_codigo(p.name, p.read_bytes())
                todas |= x[0]
                archivos.append((p.relative_to(RAIZ).as_posix(), x))
    # (hasta la 1.4.9 también tools/parches.py; desde la 1.5.0 ya no existe: sale de git en las versiones viejas)
    parches = RAIZ / "tools" / "parches.py"
    if parches.exists():
        todas |= palabras_codigo("parches.py", parches.read_bytes())[0]
    return todas, fabrica_de(archivos)


def ajustes_de_ahora() -> list:
    import prueba
    salida, cortado = prueba.correr("llegadas.lua")
    if cortado:
        raise SystemExit("la escena se cortó: " + cortado)
    out = []
    for l in salida:
        if l.startswith("AJUSTE "):
            _, ruta, tipo = l.split()
            out.append((ruta, tipo))
    if not out:
        raise SystemExit("la escena no dio ajustes:\n" + "\n".join(salida[-20:]))
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ahora_v = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))["version"]
    ajustes = ajustes_de_ahora()
    cache = {}
    tags = etiquetas()
    conjuntos, fabricas = [], []
    for v, t in tags:
        pal, fab = palabras_de(t, cache)
        conjuntos.append((f"{v[0]}.{v[1]}.{v[2]}", pal))
        fabricas.append(fab)
    pal, fab = palabras_ahora()
    conjuntos.append((ahora_v, pal))
    fabricas.append(fab)
    # Polestar (upstream/) es el mismo desde antes de la 1.3.0 (tools/alfa.json):
    # lo que ya traía cuenta como de antes.
    viejas = set()
    for p in (RAIZ / "upstream").rglob("*.lua"):
        viejas |= palabras_codigo(p.name, p.read_bytes())[0]
    conjuntos[0] = (conjuntos[0][0], conjuntos[0][1] | viejas)
    conjuntos[-1] = (conjuntos[-1][0], conjuntos[-1][1] | viejas)
    por_version = {}
    for ruta, tipo in sorted(ajustes):
        # Si hoy sale de un A.RegisterDefaults de su módulo, se busca ahí.
        modulo, clave1 = (ruta.split(".") + [""])[0], (ruta.split(".") + [""])[1].encode()
        if clave1 in fabricas[-1].get(modulo, ()):
            llego = ahora_v
            for i, fab in enumerate(fabricas):
                if clave1 in fab.get(modulo, ()):
                    llego = None if i == 0 else conjuntos[i][0]
                    break
            if llego:
                por_version.setdefault(llego, []).append(ruta)
            continue
        # Una parte que el código de ahora no nombra entera se arma al correr
        # («"limpia" .. nombre», «manada_grupo»): cuenta por sus pedazos.
        partes = []
        for p in ruta.split(".")[1:] or [ruta]:
            if p.encode() in conjuntos[-1][1]:
                partes.append(p.encode())
            else:
                for x in re.split(r"_|(?<=[a-z])(?=[A-Z])", p):
                    if x:
                        partes.append(x.encode())
        llego = None
        for i, (ver, palabras) in enumerate(conjuntos):
            if all(p in palabras for p in partes):
                llego = None if i == 0 else ver
                break
        else:
            llego = ahora_v
        if llego:
            por_version.setdefault(llego, []).append(ruta)
    # 1.5.0: una respuesta ya dada no se pierde. Sin el motor, los ajustes que antes
    # salían de A.RegisterDefaults ahora salen de N.Fabrica y sus palabras ya estaban
    # en la 1.3.0, así que se «olvidaban». Lo que el Llegadas.lua del último commit ya
    # decía se queda; solo se agrega lo nuevo.
    antes = {}
    try:
        viejo = subprocess.run(["git", "show", "HEAD:src/Alfa_Nucleo/Llegadas.lua"], cwd=RAIZ,
                               capture_output=True, check=True).stdout.decode("utf-8")
        ver = None
        for linea in viejo.splitlines():
            m = re.match(r'\s*\["([0-9.]+)"\]\s*=\s*\{', linea)
            if m:
                ver = m.group(1)
                continue
            m = re.match(r'\s*"([A-Za-z0-9_.:]+)",', linea)
            if m and ver:
                antes[m.group(1)] = ver
    except (subprocess.CalledProcessError, OSError):
        pass
    rutas_ahora = {r for r, _ in ajustes}
    ya = {r for lista in por_version.values() for r in lista}
    for ruta, ver in antes.items():
        if ruta not in rutas_ahora:
            continue
        for v in list(por_version):
            if ruta in por_version[v] and v != ver:
                por_version[v].remove(ruta)
        if ruta not in por_version.get(ver, []):
            por_version.setdefault(ver, []).append(ruta)
    por_version = {v: sorted(set(l)) for v, l in por_version.items() if l}
    lineas = [
        "-- Alfa - Núcleo: en qué versión llegó cada ajuste (1.4.3, mejora 99).",
        "-- toxic3000 / La Jauría. GPL-3.0.",
        "--",
        "-- GENERADO por tools/llegadas.py: no se edita a mano (se vuelve a correr al",
        "-- cerrar cada versión). Lo que ya estaba en la 1.3.0 no sale aquí. Lo lee",
        "-- N.LlegoEn(ruta) (Seguro.lua): Ajustes dice «Llegó en la 1.4.2» y",
        "-- /alfa seguro sabe qué es lo nuevo de la última versión.",
        "",
        "local _, N = ...",
        "N.LLEGADAS = {",
    ]
    def clave(v):
        return tuple(int(x) for x in v.split("."))
    total = 0
    for ver in sorted(por_version, key=clave):
        rutas = sorted(por_version[ver])
        total += len(rutas)
        lineas.append(f'\t["{ver}"] = {{')
        for r in rutas:
            lineas.append(f'\t\t"{r}",')
        lineas.append("\t},")
    lineas.append("}")
    SALIDA.write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(ajustes)} ajustes; {total} llegaron después de la 1.3.0 -> {SALIDA.relative_to(RAIZ)}")
    for ver in sorted(por_version, key=clave):
        print(f"  {ver}: {len(por_version[ver])}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

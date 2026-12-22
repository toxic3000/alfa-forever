"""El tablero de pruebas (1.8.3, mejora 50). Lo corre tools/prueba.py (línea TABLERO, informativa: nunca falla).

Dice, por módulo, cuántas escenas del banco lo tocan, y por versión, cuántas escenas se hicieron, cuántas nacieron de un
error que llegó al juego («-- juego: Archivo.lua:línea», tools/errores_banco.py) y cuántos errores guardó tu juego con esa
versión (solo lectura de lo guardado, sin nombres; sin juego en disco queda en «sin juego»). Escribe
docs/notas-<versión>/tablero.md, que se regenera solo.

Cómo cuenta una escena a un módulo: el archivo de la escena nombra al módulo (`Alfa_Comercio`, `AlfaComercio`, `N.Viaje`...).
Es una cuenta por nombre, no de líneas ejecutadas: sirve para saber dónde hay poco, no para jurar que algo está probado.

1.9.0 (batería): además de contar escenas, dice qué archivos de Alfa NINGUNA escena nombra (`sin_nombrar`) y, con lo que
deja BANCO_COBERTURA=<archivo.json> (tools/banco/run.py: un gancho de líneas de Lua), cuántas líneas de cada módulo corrieron
de verdad (`por_lineas`). El segundo número es aproximado: las líneas «con código» se estiman leyendo el archivo (sin
comentarios, sin líneas que solo cierran), y los paquetes de datos (guías, senderos, textos) no cuentan.

Uso:
  python -I tools/cobertura.py            escribe el tablero y lo resume
  python -I tools/cobertura.py --medir [n]  cuántas líneas corren de verdad con n escenas (de fábrica 24; con más de 40 entran las lentas y tarda media hora)
  python -I tools/cobertura.py --prueba   autoprueba con un banco de mentira
"""
from __future__ import annotations

import json
import pathlib
import re
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))

BANCO = RAIZ / "tools" / "banco"
POCAS = 3  # menos escenas que esto: «poco probado»
ESCENA = re.compile(r"^prueba_(\d{3})[a-z]?_.*\.lua$")
JUEGO = re.compile(r"^--\s*juego:\s*Alfa")


def version_actual(raiz: pathlib.Path = RAIZ) -> str:
    try:
        return str(json.loads((raiz / "tools" / "alfa.json").read_text(encoding="utf-8")).get("version") or "")
    except (OSError, ValueError):
        return ""


def version_de(escena: str) -> str | None:
    """prueba_182_x.lua -> 1.8.2"""
    m = ESCENA.match(escena)
    return ".".join(m.group(1)) if m else None


def modulos(raiz: pathlib.Path = RAIZ) -> dict[str, list[str]]:
    """-> {módulo: [palabras que lo nombran en una escena]}. Los paquetes de datos (Senderos, Guias...) van con su módulo."""
    out: dict[str, list[str]] = {}
    src = raiz / "src"
    if src.is_dir():
        for d in sorted(src.iterdir()):
            m = re.match(r"^(Alfa_[A-Za-z]+)", d.name)
            if d.is_dir() and m:
                base = m.group(1)
                out.setdefault(base, [base, base.replace("_", "")])
                if d.name != base:
                    out[base].append(d.name)
    mot = raiz / "motor" / "Alfa"
    if mot.is_dir():
        for d in sorted(mot.iterdir()):
            if d.is_dir():
                out["motor/" + d.name] = ["motor/Alfa/" + d.name, "Alfa" + d.name, "N." + d.name, "ns." + d.name, "A." + d.name]
    return out


def cuenta_escenas(banco: pathlib.Path, mods: dict[str, list[str]]) -> tuple[dict[str, list[str]], dict[str, dict]]:
    """-> ({módulo: [escenas]}, {versión: {"escenas": n, "del_juego": n}})"""
    por_mod: dict[str, list[str]] = {m: [] for m in mods}
    por_ver: dict[str, dict] = {}
    for ruta in sorted(banco.glob("prueba_*.lua")):
        try:
            texto = ruta.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for m, palabras in mods.items():
            if any(re.search(r"(?<![A-Za-z0-9_])" + re.escape(p) + r"(?![A-Za-z0-9])", texto) for p in palabras):
                por_mod[m].append(ruta.name)
        v = version_de(ruta.name)
        if v:
            d = por_ver.setdefault(v, {"escenas": 0, "del_juego": 0})
            d["escenas"] += 1
            if any(JUEGO.match(l.strip()) for l in texto.splitlines()[:20]):
                d["del_juego"] += 1
    return por_mod, por_ver


def errores_del_juego() -> dict[str, int] | None:
    """-> {versión: errores y fallas atrapadas que guardó tu juego} | None (sin juego en disco)."""
    try:
        import errores_banco as eb
        import leer_juego as lj
        archivos = eb.archivos_del_juego()
    except Exception:  # noqa: BLE001 (el tablero nunca tumba la prueba)
        return None
    if not archivos:
        return None
    out: dict[str, int] = {}
    for a in archivos:
        datos, de = lj.cargar(a, [])
        c = lj.tabla(datos.get("AlfaNucleoDB")) if de else {}
        e = lj.tabla(c.get("errores"))
        for campo in ("lista", "silencio"):
            for x in lj.lista(e.get(campo)):
                x = lj.tabla(x)
                v = str(x.get("v") or "?")
                out[v] = out.get(v, 0) + int(lj.num(x.get("n"), 1))
    return out


# ---------------------------------------------------------------------------
# 1.9.0 (batería): lo que ninguna escena nombra, y las líneas que de verdad corrieron
# ---------------------------------------------------------------------------
DATOS = re.compile(r"^(Alfa_(Datos|Guias|Guides|Senderos|Viajes|Textos|Idioma|Ingles|Mazmorras_Consejos|Codex)|motor/Media)")


def _fuentes(raiz: pathlib.Path) -> list[tuple[str, pathlib.Path]]:
    """-> [(módulo, ruta)] de cada .lua propio de lógica (sin paquetes de datos ni textos)."""
    out = []
    for base in ("src", "motor"):
        r = raiz / base
        if not r.is_dir():
            continue
        for p in sorted(r.rglob("*.lua")):
            rel = p.relative_to(raiz)
            if "Idiomas" in rel.parts or p.name.startswith("Textos"):
                continue
            mod = rel.parts[1] if base == "src" else "motor/" + rel.parts[2]
            if base == "motor" and len(rel.parts) < 4:
                continue
            if DATOS.match(mod):
                continue
            out.append((mod, p))
    return out


def sin_nombrar(raiz: pathlib.Path = RAIZ, banco: pathlib.Path | None = None) -> dict[str, list[str]]:
    """-> {módulo: [archivos que ninguna escena (ni su ayudante) nombra]}. Por el nombre del archivo, como todo lo de aquí."""
    banco = banco or raiz / "tools" / "banco"
    todo = "\n".join(p.read_text(encoding="utf-8", errors="replace") for p in sorted(banco.glob("*.lua")))
    out: dict[str, list[str]] = {}
    for mod, p in _fuentes(raiz):
        if not re.search(r"(?<![A-Za-z0-9_])" + re.escape(p.stem) + r"(?![A-Za-z0-9_])", todo):
            out.setdefault(mod, []).append(p.relative_to(raiz).as_posix())
    return out


def lineas_con_codigo(texto: str) -> set[int]:
    """Las líneas (desde 1) que probablemente llevan instrucciones: sin blancos, sin comentarios (de una línea ni de bloque)
    y sin las que solo cierran (`end`, `}`, `)`, `else`...). Es una estimación."""
    res: set[int] = set()
    en_bloque = False
    for i, linea in enumerate(texto.splitlines(), 1):
        s = linea.strip()
        if en_bloque:
            if "]]" in s:
                en_bloque = False
            continue
        if s.startswith("--[["):
            en_bloque = "]]" not in s
            continue
        if not s or s.startswith("--"):
            continue
        s = re.sub(r"\s*--.*$", "", s) if '"' not in s and "'" not in s else s
        if re.fullmatch(r"(end|else|do|then|repeat|\)|\}|\},?|end\)|end,|end\),?|\)\)|\}\)|end\}|else\s*\{?)[\s;,]*", s):
            continue
        res.add(i)
    return res


def por_lineas(raiz: pathlib.Path, golpes: dict[str, list[int]]) -> dict[str, dict]:
    """-> {módulo: {"lineas": con código, "corridas": las que corrieron, "archivos": n, "sin_correr": [archivos con 0 %]}}.
    `golpes` = lo que escribe BANCO_COBERTURA: {"Alfa_Bolsas/Bolsas.lua": [líneas que corrieron]}."""
    fix = {k.replace("\\", "/").lower(): set(v) for k, v in golpes.items()}
    out: dict[str, dict] = {}
    for mod, p in _fuentes(raiz):
        rel = p.relative_to(raiz).as_posix()
        # (en el juego el nombre cargado es «Alfa_Mod/Archivo.lua»; el del motor, «Alfa/Mod/Archivo.lua»)
        clave = rel[4:] if rel.startswith("src/") else rel[len("motor/"):]
        corridas = fix.get(clave.lower(), set())
        codigo = lineas_con_codigo(p.read_text(encoding="utf-8", errors="replace"))
        d = out.setdefault(mod, {"lineas": 0, "corridas": 0, "archivos": 0, "sin_correr": []})
        d["lineas"] += len(codigo)
        d["corridas"] += len(codigo & corridas)
        d["archivos"] += 1
        if codigo and not (codigo & corridas):
            d["sin_correr"].append(rel)
    return out


def cargar_golpes(rutas) -> dict[str, list[int]]:
    """Junta uno o varios archivos de BANCO_COBERTURA."""
    import json as _json
    todo: dict[str, set] = {}
    for r in rutas:
        try:
            for k, v in _json.loads(pathlib.Path(r).read_text(encoding="utf-8")).items():
                todo.setdefault(k, set()).update(v)
        except (OSError, ValueError):
            pass
    return {k: sorted(v) for k, v in todo.items()}


def armar(raiz: pathlib.Path = RAIZ, banco: pathlib.Path | None = None, juego: dict | None | bool = False,
          sinnom: dict | None = None, lineas: dict | None = None) -> tuple[str, dict]:
    banco = banco or raiz / "tools" / "banco"
    mods = modulos(raiz)
    por_mod, por_ver = cuenta_escenas(banco, mods)
    version = version_actual(raiz)
    if juego is False:
        juego = errores_del_juego()
    pocos = sorted((m for m, e in por_mod.items() if len(e) < POCAS), key=lambda m: (len(por_mod[m]), m))
    L = [f"# Tablero de pruebas de la {version or '?'}", "",
         "Se regenera solo con `python -I tools/cobertura.py` (y con cada `tools/prueba.py`). Una escena cuenta a un módulo "
         "cuando su archivo lo nombra: sirve para saber dónde hay poco, no para jurar que algo está probado.", "",
         "## Escenas por módulo", "", "| Módulo | Escenas | Ejemplo |", "|---|---:|---|"]
    for m, e in sorted(por_mod.items(), key=lambda x: (len(x[1]), x[0])):
        L.append(f"| {m} | {len(e)}{' (poco)' if len(e) < POCAS else ''} | {e[-1] if e else '-'} |")
    L += ["", f"Módulos con menos de {POCAS} escenas: {len(pocos)} de {len(por_mod)}"
          + (": " + ", ".join(pocos) if pocos else "") + ".", "",
          "## Errores por versión", "",
          "Escenas = las `prueba_<versión>_*` del banco. Del juego = las que nacieron de un error que llegó al juego "
          "(`-- juego: Archivo.lua:línea`). En tu juego = errores y fallas atrapadas que guardó con esa versión "
          + ("(lo guardado en disco)." if juego is not None else "(sin juego en disco)."), "",
          "| Versión | Escenas | Del juego | En tu juego |", "|---|---:|---:|---:|"]
    versiones = sorted(set(por_ver) | set((juego or {}).keys()),
                       key=lambda v: [int(x) if x.isdigit() else 0 for x in re.findall(r"\d+", v)])
    for v in versiones:
        d = por_ver.get(v, {"escenas": 0, "del_juego": 0})
        L.append(f"| {v} | {d['escenas']} | {d['del_juego']} | {(juego or {}).get(v, 0) if juego is not None else 'sin juego'} |")
    if sinnom:
        L += ["", "## Archivos que ninguna escena nombra", "",
              "Por el nombre del archivo (1.9.0). No quiere decir que nadie los corra (muchas páginas se arman al abrir la "
              "ventana), sino que ninguna escena los pide por su nombre: ahí hay que mirar primero.", ""]
        total = sum(len(v) for v in sinnom.values())
        L.append(f"{total} archivos en {len(sinnom)} módulos.")
        L.append("")
        for m, v in sorted(sinnom.items(), key=lambda x: (-len(x[1]), x[0])):
            L.append(f"- {m}: " + ", ".join(pathlib.PurePosixPath(x).name for x in v[:12]) + ("..." if len(v) > 12 else ""))
    if lineas:
        L += ["", "## Líneas que corrieron de verdad", "",
              "Con `BANCO_COBERTURA` (1.9.0), sobre las escenas de `tools/bateria.py`. Aproximado: las líneas «con código» "
              "se estiman leyendo el archivo.", "", "| Módulo | Líneas | Corrieron | % | Archivos sin una línea corrida |", "|---|---:|---:|---:|---:|"]
        for m, d in sorted(lineas.items(), key=lambda x: (x[1]["corridas"] / max(1, x[1]["lineas"]), x[0])):
            L.append(f"| {m} | {d['lineas']} | {d['corridas']} | {100 * d['corridas'] // max(1, d['lineas'])} | {len(d['sin_correr'])} de {d['archivos']} |")
    L += ["", "## Lo que nunca debe pasar", "",
          "`tools/banco/nunca.lua`: 11 reglas que corren al final de CADA escena (ratón, guardado, avisos, textos sin armar, "
          "destino, ventanas, errores guardados, bloqueos, oro, colores sin cerrar). Los botones clicados los cuenta `prueba_botones.lua`.", ""]
    resumen = {"modulos": len(por_mod), "pocos": pocos, "sin_nombrar": sinnom, "por_lineas": lineas, "escenas": sum(d["escenas"] for d in por_ver.values()),
               "sin_ninguna": [m for m, e in por_mod.items() if not e], "version": version}
    return "\n".join(L) + "\n", resumen


def escribir(raiz: pathlib.Path = RAIZ) -> tuple[pathlib.Path, dict]:
    texto, resumen = armar(raiz, sinnom=sin_nombrar(raiz))
    version = resumen["version"] or "dev"
    ruta = raiz / "docs" / f"notas-{version}" / "tablero.md"
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(texto, encoding="utf-8", newline="\n")
    return ruta, resumen


def lineas_para_prueba() -> list[str]:
    """Para tools/prueba.py: informativa, nunca falla."""
    try:
        ruta, r = escribir()
        return [f"TABLERO: {r['modulos']} módulos, {len(r['pocos'])} con menos de {POCAS} escenas "
                f"({', '.join(r['pocos'][:6])}{'...' if len(r['pocos']) > 6 else ''}), {len(r['sin_ninguna'])} sin ninguna; "
                f"{r['escenas']} escenas de versión; escrito en {ruta.relative_to(RAIZ).as_posix()}"]
    except Exception as e:  # noqa: BLE001
        return [f"TABLERO: no se pudo armar ({e})"]


def autoprueba() -> int:
    malas = []
    d = pathlib.Path(tempfile.mkdtemp(prefix="alfa_cobertura_"))
    try:
        (d / "src" / "Alfa_Uno").mkdir(parents=True)
        (d / "src" / "Alfa_Dos").mkdir(parents=True)
        (d / "src" / "Alfa_Dos_Datos").mkdir(parents=True)
        (d / "tools").mkdir()
        (d / "tools" / "alfa.json").write_text('{"version": "1.8.3"}', encoding="utf-8")
        b = d / "tools" / "banco"
        b.mkdir()
        (b / "prueba_182_a.lua").write_text("NS_OF('Alfa_Uno')\n", encoding="utf-8")
        (b / "prueba_183_b.lua").write_text("-- juego: Alfa_Uno/x.lua:1\nAlfaUno.X() NS_OF('Alfa_Dos_Datos')\n", encoding="utf-8")
        texto, r = armar(d, b, {"1.8.2": 4})
        if "| Alfa_Uno | 2" not in texto:
            malas.append("no contó las dos escenas de Alfa_Uno")
        if "| Alfa_Dos | 1" not in texto:
            malas.append("el paquete de datos no suma a su módulo")
        if "| 1.8.3 | 1 | 1 | 0 |" not in texto or "| 1.8.2 | 1 | 0 | 4 |" not in texto:
            malas.append("la tabla de versiones no cuadra")
        if "Alfa_Uno_X" in r["pocos"]:
            malas.append("módulo inventado")
    finally:
        import shutil
        shutil.rmtree(d, ignore_errors=True)
    for m in malas:
        print("AUTOPRUEBA MAL:", m)
    print(f"AUTOPRUEBA: {'bien' if not malas else str(len(malas)) + ' fallas'}")
    return 1 if malas else 0


# Tardan minutos con el gancho de líneas: no entran en la medida corta (con más de MUCHAS escenas, sí).
LENTAS = {"prueba_190_dia_largo.lua", "prueba_191_rodear.lua", "prueba_191_cuatro_horas.lua", "prueba_190_paginas_letra.lua",
          "prueba_172_datos.lua", "prueba_174_guias_al_dia.lua", "prueba_188_mazmorra_entera.lua", "prueba_botones.lua", "prueba_letras.lua"}
CORTA, MUCHAS = 24, 40


def elegir_escenas(tope: int, banco: pathlib.Path | None = None) -> list[str]:
    """Las escenas para medir: por turnos, las más nuevas que nombran a cada módulo (así ninguno se queda sin las suyas)."""
    banco = banco or RAIZ / "tools" / "banco"
    por_mod, _ = cuenta_escenas(banco, modulos(RAIZ))
    colas = [list(reversed(e)) for _, e in sorted(por_mod.items(), key=lambda x: len(x[1]))]
    out: list[str] = []
    while len(out) < tope and any(colas):
        for c in colas:
            while c:
                e = c.pop(0)
                if e not in out and (tope > MUCHAS or e not in LENTAS):
                    out.append(e)
                    break
    return out[:tope]


def medir(tope: int = CORTA) -> int:
    """1.9.1 (45): las líneas que corren de verdad, con muchas escenas a la vez (antes, las 3 de tools/bateria.py). Cada
    escena escribe su propio archivo y se juntan al final (dos procesos en el mismo se pisaban)."""
    import concurrent.futures as cf
    import hashlib
    import time
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    escenas = elegir_escenas(tope)
    # Lo medido se guarda por escena y se reusa mientras no cambien ni el armado ni la escena: si se corta, sigue donde iba.
    # Con el gancho de líneas cada escena tarda de 2 a 4 veces más: aquí (y solo aquí) tiene más tiempo que en prueba.py.
    banco = RAIZ / "tools" / "banco"
    base = hashlib.sha1()
    for f in sorted(prueba.DIST.rglob("*.lua")) + sorted(x for x in banco.iterdir() if x.suffix in (".lua", ".py") and not x.name.startswith("prueba_")):
        base.update(f.name.encode() + f.read_bytes())
    d = pathlib.Path(tempfile.gettempdir()) / "alfa_cobertura"
    d.mkdir(exist_ok=True)
    prueba.TOPE_S = max(prueba.TOPE_S, 900)
    inicio = time.time()

    def una(e):
        r = d / (hashlib.sha1(base.digest() + e.encode() + (banco / e).read_bytes()).hexdigest() + ".json")
        if not r.exists():
            tmp = r.with_suffix(".tmp")
            tmp.unlink(missing_ok=True)
            _, cortado = prueba.correr(e, {"BANCO_COBERTURA": str(tmp)})
            if cortado or not tmp.exists():
                return e, None
            tmp.replace(r)
        print(f"  medida {e} ({time.time() - inicio:.0f} s)", flush=True)
        return e, r
    with cf.ThreadPoolExecutor(prueba.hilos()) as ex:
        res = list(ex.map(una, escenas))
    sin = [e for e, r in res if not r]
    lineas = por_lineas(RAIZ, cargar_golpes([r for _, r in res if r]))
    total, corr = sum(x["lineas"] for x in lineas.values()), sum(x["corridas"] for x in lineas.values())
    for m, x in sorted(lineas.items(), key=lambda q: q[1]["corridas"] / max(q[1]["lineas"], 1)):
        if x["lineas"]:
            print(f"  {100 * x['corridas'] / x['lineas']:3.0f} %  {m}: {x['corridas']} de {x['lineas']}")
    print(f"COBERTURA: {100 * corr / max(total, 1):.1f} % ({corr} de {total} líneas) con {len(escenas) - len(sin)} escenas, "
          f"{time.time() - inicio:.0f} s" + (f"; sin medir: {', '.join(sin)}" if sin else ""))
    return 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--prueba" in sys.argv:
        return autoprueba()
    if "--medir" in sys.argv:
        n = next((int(a) for a in sys.argv[1:] if a.isdigit()), CORTA)
        return medir(n)
    print("\n".join(lineas_para_prueba()))
    return 0


if __name__ == "__main__":
    sys.exit(main())

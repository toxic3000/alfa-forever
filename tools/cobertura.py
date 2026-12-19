"""El tablero de pruebas (1.8.3, mejora 50). Lo corre tools/prueba.py (línea TABLERO, informativa: nunca falla).

Dice, por módulo, cuántas escenas del banco lo tocan, y por versión, cuántas escenas se hicieron, cuántas nacieron de un
error que llegó al juego («-- juego: Archivo.lua:línea», tools/errores_banco.py) y cuántos errores guardó tu juego con esa
versión (solo lectura de lo guardado, sin nombres; sin juego en disco queda en «sin juego»). Escribe
docs/notas-<versión>/tablero.md, que se regenera solo.

Cómo cuenta una escena a un módulo: el archivo de la escena nombra al módulo (`Alfa_Comercio`, `AlfaComercio`, `N.Viaje`...).
Es una cuenta por nombre, no de líneas ejecutadas: sirve para saber dónde hay poco, no para jurar que algo está probado.

Uso:
  python -I tools/cobertura.py            escribe el tablero y lo resume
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


def armar(raiz: pathlib.Path = RAIZ, banco: pathlib.Path | None = None, juego: dict | None | bool = False) -> tuple[str, dict]:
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
    L += ["", "## Lo que nunca debe pasar", "",
          "`tools/banco/nunca.lua`: 10 reglas que corren al final de CADA escena (ratón, guardado, avisos, textos sin armar, "
          "destino, ventanas, errores guardados, bloqueos, oro). Los botones clicados los cuenta `prueba_botones.lua`.", ""]
    resumen = {"modulos": len(por_mod), "pocos": pocos, "escenas": sum(d["escenas"] for d in por_ver.values()),
               "sin_ninguna": [m for m, e in por_mod.items() if not e], "version": version}
    return "\n".join(L) + "\n", resumen


def escribir(raiz: pathlib.Path = RAIZ) -> tuple[pathlib.Path, dict]:
    texto, resumen = armar(raiz)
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


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--prueba" in sys.argv:
        return autoprueba()
    print("\n".join(lineas_para_prueba()))
    return 0


if __name__ == "__main__":
    sys.exit(main())

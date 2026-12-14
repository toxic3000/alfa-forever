"""Error del juego sin escena (1.7.8, guardianes, ficha 9). Lo corre tools/prueba.py (línea ERRORES DEL JUEGO).

La regla de la casa (CLAUDE.md, memoria «pruebas que fallan primero»): un error que salió en el juego de verdad
va primero al banco, con una escena que falla con el código de antes, y luego se arregla. Nadie lo revisaba:
leer_juego enseñaba los errores y no decía cuáles tenían escena.

Lee lo que guardó el juego (AlfaNucleoDB.errores: lista y silencio), solo lectura y sin nombres, con las
funciones de tools/leer_juego.py. Por cada `Archivo.lua:línea` de Alfa que salió con la versión de ahora
(tools/alfa.json) o la anterior, pide una escena de tools/banco/ con esta línea entre sus 20 primeras:

    -- juego: Alfa_Nucleo/DatosPropios.lua:3646

Lo que no se puede llevar al banco va en tools/errores_banco.json ({"Archivo.lua:línea": "por qué"}).
Sin lo guardado del juego en disco: «sin juego» (no falla).

Uso:
  python -I tools/errores_banco.py                 revisa lo guardado de tu juego
  python -I tools/errores_banco.py Alfa_Nucleo.lua revisa ese archivo (una copia, un respaldo)
  python -I tools/errores_banco.py --prueba        autoprueba con un juego de mentira (sin nombres)
"""
from __future__ import annotations

import json
import pathlib
import re
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import leer_juego as lj  # noqa: E402

BANCO = RAIZ / "tools" / "banco"
ACEPTADOS = RAIZ / "tools" / "errores_banco.json"
LUGAR = re.compile(r"(Alfa[\w]*[/\\][\w/\\]+\.lua):(\d+)")
CABECERA = re.compile(r"^--\s*juego:\s*(Alfa[\w]*/[\w/]+\.lua:\d+)")


def version_actual(raiz: pathlib.Path = RAIZ) -> str:
    try:
        return str(json.loads((raiz / "tools" / "alfa.json").read_text(encoding="utf-8")).get("version") or "")
    except (OSError, ValueError):
        return ""


def anterior(v: str) -> str:
    """1.7.8 -> 1.7.7 (la que el jugador tiene en su juego mientras se arma la de ahora)."""
    p = [int(x) for x in re.findall(r"\d+", v)]
    if len(p) >= 3 and p[2] > 0:
        p[2] -= 1
    elif len(p) >= 2 and p[1] > 0:
        p[1], p[2:] = p[1] - 1, [9]
    return ".".join(map(str, p))


def lugares_del_juego(c: dict, desde: str) -> dict[str, dict]:
    """-> {"Alfa_X/a.lua:12": {"n": veces, "v": versión, "que": "error" | "falla atrapada"}} de la versión `desde` en adelante."""
    e = lj.tabla(c.get("errores"))
    out = {}
    for campo, que, texto in (("lista", "error", "msg"), ("silencio", "falla atrapada", "err")):
        for x in lj.lista(e.get(campo)):
            x = lj.tabla(x)
            if lj.version_de(x.get("v")) < lj.version_de(desde):
                continue
            m = LUGAR.search(str(x.get(texto) or x.get("msg") or ""))
            if not m:
                continue
            lugar = m.group(1).replace("\\", "/") + ":" + m.group(2)
            d = out.setdefault(lugar, {"n": 0, "v": str(x.get("v") or "?"), "que": que})
            d["n"] += int(lj.num(x.get("n"), 1))
    return out


def escenas_con_cabecera(banco: pathlib.Path = BANCO) -> dict[str, list[str]]:
    """-> {"Alfa_X/a.lua:12": [escenas]} de las «-- juego: ...» de tools/banco/."""
    out = {}
    for ruta in sorted(banco.glob("*.lua")):
        try:
            lineas = ruta.read_text(encoding="utf-8", errors="replace").splitlines()[:20]
        except OSError:
            continue
        for l in lineas:
            m = CABECERA.match(l.strip())
            if m:
                out.setdefault(m.group(1), []).append(ruta.name)
    return out


def aceptados() -> dict[str, str]:
    if not ACEPTADOS.exists():
        return {}
    d = json.loads(ACEPTADOS.read_text(encoding="utf-8"))
    return {k: v for k, v in d.items() if not k.startswith("_")}


def revisar(archivos: list[pathlib.Path], version: str, banco: pathlib.Path = BANCO, acept: dict | None = None) -> tuple[list[str], bool]:
    """-> (líneas, ¿falta alguna escena?)."""
    if not archivos:
        return ["ERRORES DEL JUEGO: sin juego (no hay lo guardado de Alfa en disco): nada que revisar"], False
    desde = anterior(version) if version else ""
    escenas = escenas_con_cabecera(banco)
    acept = aceptados() if acept is None else acept
    lineas, faltan, vistos = [], 0, 0
    for a in archivos:
        avisos: list = []
        datos, de = lj.cargar(a, avisos)
        c = lj.tabla(datos.get("AlfaNucleoDB"))
        if not de or not c:
            lineas.append(f"ERRORES DEL JUEGO: {a.name}: no se pudo leer ({'; '.join(avisos) or 'sin AlfaNucleoDB'})")
            continue
        for lugar, d in sorted(lugares_del_juego(c, desde).items()):
            vistos += 1
            if lugar in escenas:
                lineas.append(f"ERRORES DEL JUEGO: {lugar} ({d['que']}, {d['n']} veces, {d['v']}): escena {', '.join(escenas[lugar])}")
            elif lugar in acept:
                lineas.append(f"ERRORES DEL JUEGO: {lugar} ({d['que']}): sin escena, aceptado: {acept[lugar]}")
            else:
                faltan += 1
                lineas.append(f"ERROR DEL JUEGO SIN ESCENA: {lugar} ({d['que']}, {d['n']} veces, con la {d['v']}): falta una escena "
                              f"con «-- juego: {lugar}» en tools/banco/ que falle con el código de antes")
    lineas.append(f"ERRORES DEL JUEGO: {vistos} lugares con la {desde or '?'} o después, {faltan} sin escena")
    return lineas, faltan > 0


def archivos_del_juego() -> list[pathlib.Path]:
    return sorted(lj.WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua")) or sorted(
        p.with_suffix("") for p in lj.WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua.bak"))


def lineas_para_prueba() -> tuple[list[str], bool]:
    return revisar(archivos_del_juego(), version_actual())


def autoprueba() -> int:
    """Un juego de mentira con el error del 14/12 (sin nombres): sin escena falla; con su cabecera, no."""
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_errores_banco_"))
    malas = []
    try:
        sv = carpeta / "SavedVariables"
        sv.mkdir()
        ruta = sv / "Alfa_Nucleo.lua"
        ruta.write_text('AlfaNucleoDB = { errores = { lista = {\n'
                        ' { msg = "Interface/AddOns/Alfa_Nucleo/DatosPropios.lua:3646: attempt to compare local \'s\'", n = 19, v = "1.7.7", t = 1 },\n'
                        ' { msg = "Interface/AddOns/Alfa_X/Viejo.lua:1: viejo", n = 4, v = "1.3.7", t = 1 } },\n'
                        ' silencio = { { err = "Alfa_Rutas/Cerca.lua:673: algo", n = 2, v = "1.7.8", t = 1 } } } }\n', encoding="utf-8")
        banco = carpeta / "banco"
        banco.mkdir()
        (banco / "prueba_otra.lua").write_text("-- nada\n", encoding="utf-8")
        l, malo = revisar([ruta], "1.7.8", banco, {})
        if not malo or not any("SIN ESCENA: Alfa_Nucleo/DatosPropios.lua:3646" in x for x in l):
            malas.append("sin escena no falla con el error de 3646")
        if any("Viejo.lua" in x for x in l):
            malas.append("pide escena para un error de hace muchas versiones")
        (banco / "prueba_3646.lua").write_text("-- banco: X=1\n-- juego: Alfa_Nucleo/DatosPropios.lua:3646\n", encoding="utf-8")
        l, malo = revisar([ruta], "1.7.8", banco, {"Alfa_Rutas/Cerca.lua:673": "a propósito (prueba)"})
        if malo:
            malas.append("con la escena y lo aceptado sigue fallando: " + " | ".join(l))
        l, malo = revisar([], "1.7.8", banco, {})
        if malo or "sin juego" not in l[0]:
            malas.append("sin juego en disco falla")
    finally:
        import shutil
        shutil.rmtree(carpeta, ignore_errors=True)
    for m in malas:
        print("AUTOPRUEBA MAL:", m)
    print(f"AUTOPRUEBA: {'bien' if not malas else str(len(malas)) + ' fallas'}")
    return 1 if malas else 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--prueba" in sys.argv:
        return autoprueba()
    args = [pathlib.Path(a) for a in sys.argv[1:] if not a.startswith("--")]
    l, malo = revisar(args or archivos_del_juego(), version_actual())
    print("\n".join(l))
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())

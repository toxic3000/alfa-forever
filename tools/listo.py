"""¿Está Alfa en condiciones para los jugadores? (1.5.0, tras la prueba de Toxic en el juego real)

Uso (desde la raíz):
  python -I tools/listo.py                 todo (unos 10-15 min)
  python -I tools/listo.py --sin-prueba    sin prueba.py ni la serie (lo demás sí)
  python -I tools/listo.py --dist dist     contra otra carpeta de build (sin armar)

La 1.5.0 pasó todo el banco («RESULTADO: todo bien», con la serie 1.5.0) y en el juego
estaba llena de errores. tools/prueba.py dice si el banco está contento; esto dice si el
addon está listo para la gente. Corre, en orden:

  1. PRUEBA      tools/prueba.py completo (y su serie 1.5.0, tools/serie150.py)
  2. SERIE       la serie 1.5.0 (si prueba.py no la corrió)
  3. PARIDAD     tools/paridad.py: lo mismo en la 1.4.6 (la que tienen los jugadores) y en
                 esta, en el juego fiel; falla con un «roto» o «peor» sin firmar en
                 tools/banco/referencia/paridad_aceptada.json
  4. PELEA       el detector de lo protegido en todas las escenas: lo que el juego bloquearía
                 («Alfa_X se ha bloqueado...») en prueba.py, en la serie con el juego fiel
                 (lo protegido se hereda, bolsas con cosas) y en la pelea de la paridad
  5. RUTAS       tools/banco/prueba_150_rutas_sanas.lua (si existe): ninguna ruta absurda
  6. RENDIMIENTO abrir cada página contra la 1.4.6 (mediana de 5 intercaladas, tras calentar): falla si una es más de
                 25 % más lenta (y al menos 3 ms más)
  7. CAPTURAS    las capturas de la 1.4.6 y de esta lado a lado (tools/banco/shot-paridad-*.png)
                 y la lista de las que más cambiaron, para que alguien las mire
  8. EN EL JUEGO la lista de lo que solo se puede ver en el juego, sacada de las notas
                 (docs/notas-1.4.7 a 1.5.0, «Revisar en el juego») y de los errores que ya se
                 vieron en el juego: docs/notas-1.5.0/revisar-en-el-juego.md. Cada punto se
                 marca en tools/banco/referencia/revisado_en_juego.json ({"id": "ok"}); uno
                 sin marcar es una razón para «no».

Termina con dos veredictos, cada uno con sus razones:
  «LISTO PARA PROBAR EN EL JUEGO: sí/no»   todo lo que el banco puede probar está en verde (pasos 1-7
                                          y las pruebas del banco de la lista del paso 8). Con «sí» (y el
                                          visto bueno de Toxic) se instala para probarlo en el juego.
  «LISTO PARA JUGADORES: sí/no»            lo anterior y las 15 cosas que solo el juego prueba, marcadas
                                          «ok» por Toxic en tools/banco/referencia/revisado_en_juego.json.
                                          Con «sí» se publica.
Código 0 solo si los dos dicen «sí». La salida completa queda en dist-paridad/listo.txt.
"""
from __future__ import annotations

import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
TOOLS = RAIZ / "tools"
BANCO = TOOLS / "banco"
BASE = RAIZ / "dist-paridad"
REVISADO = BANCO / "referencia" / "revisado_en_juego.json"
LISTA_JUEGO = RAIZ / "docs" / "notas-1.5.0" / "revisar-en-el-juego.md"
GUARDADA = BASE / "listo.txt"

SALIDA: list[str] = []


def decir(s: str = "") -> None:
    print(s, flush=True)
    SALIDA.append(s)


def argumento(nombre: str) -> str | None:
    if nombre in sys.argv:
        i = sys.argv.index(nombre)
        return sys.argv[i + 1] if i + 1 < len(sys.argv) else ""
    return None


def correr(args: list, entorno: dict | None = None, tope: int = 3600) -> tuple[int, list]:
    r = subprocess.run([sys.executable, "-I", *args], cwd=RAIZ, capture_output=True, text=True, encoding="utf-8",
                       errors="replace", env={**os.environ, "PYTHONIOENCODING": "utf-8", **(entorno or {})}, timeout=tope)
    return r.returncode, ((r.stdout or "") + (r.stderr or "")).splitlines()


# ---------------------------------------------------------------------------
# 8. Lo que solo se ve en el juego
# ---------------------------------------------------------------------------
# Los errores que Toxic vio en el juego con la 1.5.0 (29/11/2026): siempre en la lista.
VISTOS_EN_JUEGO = [
    "Mapa de Alfa: las zonas se ven como su tierra (sin rectángulos encimados) y de cerca no se ve el continente estirado y borroso.",
    "Flecha: a un objetivo cercano va derecho (sin vuelos absurdos, como a Colina del Centinela desde Los Humedales).",
    "Morir y revivir en tu cuerpo: la flecha deja «Vuelve a tu cuerpo» y vuelve a lo que seguías.",
    "Enciclopedia: abre rápido y su ventana queda en su lugar (sin moverse ni salirse).",
    "Bolsas abiertas y botín en pelea: ningún «Alfa_Bolsas se ha bloqueado de una acción…».",
    "Al entrar: Hoy no dice «Tus bolsas están llenas» si no lo están.",
]


def lista_en_juego() -> list[tuple[str, str, str]]:
    """-> [(id, fuente, texto)] de las secciones «revisar/mirar en el juego» de las notas."""
    out = [(hashlib.sha1(t.encode("utf-8")).hexdigest()[:8], "visto en el juego (1.5.0)", t) for t in VISTOS_EN_JUEGO]
    # (los vistos en el juego van en la lista curada, solo_juego; sus ids quedan para en_banco)
    carpetas = sorted(p for p in (RAIZ / "docs").glob("notas-1.*") if p.is_dir() and p.name >= "notas-1.4.7")
    titulo = re.compile(r"^#+ .*(revisar|mirar|probar|ver) en el juego", re.I)
    for c in carpetas:
        for md in sorted(c.glob("*.md")):
            if md.name in ("revisar-en-el-juego.md", "paridad-146.md", "banco-vs-juego.md"):
                continue
            dentro = False
            for linea in md.read_text(encoding="utf-8", errors="replace").splitlines():
                if linea.startswith("#"):
                    dentro = bool(titulo.match(linea))
                    continue
                if dentro and re.match(r"^\s*[-*] ", linea):
                    t = re.sub(r"^\s*[-*] +", "", linea).strip()
                    if t:
                        out.append((hashlib.sha1(t.encode("utf-8")).hexdigest()[:8], f"{c.name}/{md.name}", t))
    return out


CURADA = BANCO / "referencia" / "en_juego.json"


def curada() -> dict:
    """La lista ordenada (tools/banco/referencia/en_juego.json): solo_juego (las 15 que solo el
    juego prueba, bloquean), en_banco (id de una nota -> escena que la prueba, o el id de la de
    solo_juego que la incluye) y descartadas (notas de trabajo)."""
    if not CURADA.exists():
        return {"solo_juego": [], "en_banco": [], "descartadas": {}}
    return json.loads(CURADA.read_text(encoding="utf-8"))


def escenas_de_prueba(salida: list) -> dict:
    """De la salida de prueba.py: {escena: bien?} («-- escena» abre cada una)."""
    out, actual = {}, "prueba.lua"
    out[actual] = True
    for l in salida:
        m = re.match(r"^-- (\S+\.lua)", l)
        if m:
            actual = m.group(1)
            out.setdefault(actual, True)
        elif l.startswith(("FALLA EN", "ERROR", "ESCENA ROTA", "PRUEBA CORTADA")) and actual:
            out[actual] = False
        elif l.startswith(("ESCENA SIN FIN:", "PRUEBA CORTADA:")):
            n = l.split(":", 1)[1].split()[0]
            out[n] = False
    for l in salida:  # la serie: «ESCENARIO n: ... : FALLA en ...»
        if l.startswith("ESCENARIO") and "FALLA" in l:
            out["serie150"] = False
    return out


def escribir_lista(items: list, revisado: dict, c: dict, escenas: dict | None) -> tuple[list, list, list]:
    """-> (pendientes de solo_juego, escenas del banco que fallan, otros). Escribe el .md."""
    notas = {i: (f, t) for i, f, t in items}
    pend = [x for x in c["solo_juego"] if revisado.get(x["id"]) != "ok"]
    l = ["# Revisar en el juego antes de publicar", "",
         "Generado por `python -I tools/listo.py` (se reescribe) desde `tools/banco/referencia/en_juego.json` y las",
         "secciones «Revisar en el juego» de las notas (1.4.7 a 1.5.0). Se marca en",
         "`tools/banco/referencia/revisado_en_juego.json` con el id (`{\"j01\": \"ok\"}` o `{\"j01\": \"falla: qué pasó\"}`).", "",
         f"## Las 15 que solo el juego puede probar ({len(c['solo_juego']) - len(pend)} de {len(c['solo_juego'])} revisadas; bloquean)", ""]
    for x in c["solo_juego"]:
        marca = revisado.get(x["id"])
        caja = "x" if marca == "ok" else " "
        extra = f" — **{marca}**" if marca and marca != "ok" else ""
        banco = f" (el banco ya lo cubre en `{x['banco']}`; falta verlo de verdad)" if x.get("banco") else ""
        l.append(f"{len([y for y in c['solo_juego'] if c['solo_juego'].index(y) <= c['solo_juego'].index(x)])}. [{caja}] `{x['id']}` {x['texto']}{extra}  ")
        l.append(f"   _Por qué en el juego:_ {x['por_que']}{banco}")
    malas = []
    l += ["", "## Probadas en el banco (no hace falta mirarlas en el juego)", "", "| nota | prueba | estado |", "|---|---|---|"]
    for x in c["en_banco"]:
        f, t = notas.get(x["id"], ("?", x["id"]))
        b = x["banco"]
        if b.endswith(".lua"):
            ok = None if escenas is None else escenas.get(b, escenas.get("serie150", True) if b.startswith("serie150") else None)
            est = "sin correr" if ok is None else ("bien" if ok else "**FALLA**")
            if ok is False:
                malas.append(b)
        else:
            est = f"va en `{b}`"
        l.append(f"| `{x['id']}` {t[:140]} ({f}) | `{b}` | {est} |")
    conocidos = {x["id"] for x in c["en_banco"]} | set(c["descartadas"])
    otros = [(i, f, t) for i, f, t in items if i not in conocidos]
    l += ["", f"## Otras de las notas ({len(otros)}; no bloquean: si hay tiempo)", ""]
    fuente = None
    for i, f, t in otros:
        if f != fuente:
            l += ["", f"### {f}", ""]
            fuente = f
        marca = revisado.get(i)
        l.append(f"- [{'x' if marca == 'ok' else ' '}] `{i}` {t}")
    l += ["", "## Descartadas (notas de trabajo, no del juego)", ""]
    for i, por in c["descartadas"].items():
        f, t = notas.get(i, ("?", "?"))
        l.append(f"- `{i}` {t[:100]}… — {por}")
    LISTA_JUEGO.write_bytes(("\n".join(l) + "\n").encode("utf-8"))
    return pend, malas, otros


# ---------------------------------------------------------------------------
# Las capturas: cuánto cambió cada par
# ---------------------------------------------------------------------------
def diferencia_capturas() -> list[tuple[str, float]]:
    from PIL import Image, ImageChops, ImageStat
    out = []
    for p in sorted(BANCO.glob("shot-paridad-*.png")):
        if "solo150" in p.name:
            out.append((p.name, 100.0))
            continue
        img = Image.open(p).convert("L")
        w = img.width
        mitad = (w - 12) // 2
        a = img.crop((0, 28, mitad, img.height))
        b = img.crop((mitad + 12, 28, mitad + 12 + mitad, img.height))
        if a.size != b.size:
            b = b.resize(a.size)
        d = ImageChops.difference(a, b)
        out.append((p.name, ImageStat.Stat(d).mean[0] / 2.55))
    out.sort(key=lambda x: -x[1])
    return out


# ---------------------------------------------------------------------------
def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    inicio = time.time()
    razones: list[str] = []
    BASE.mkdir(exist_ok=True)
    otra = argumento("--dist")
    dist = (RAIZ / otra) if otra and not pathlib.Path(otra).is_absolute() else (pathlib.Path(otra) if otra else BASE / "150")
    decir(f"LISTO: {time.strftime('%Y-%m-%d %H:%M')} · build {dist}")

    # Armar (una vez para todo)
    if not otra:
        rc, s = correr([str(TOOLS / "build.py")], {"ALFA_DIST": str(dist)}, 900)
        decir("ARMADO: " + (s[-1] if s else "?"))
        if rc != 0:
            razones.append("no se pudo armar Alfa")
            return fin(razones, inicio)

    # 1-2. prueba.py y la serie
    serie_vista = False
    salida_prueba = None
    if "--sin-prueba" not in sys.argv:
        rc, s = correr([str(TOOLS / "prueba.py")], {"ALFA_DIST": str(dist)}, 3600)
        salida_prueba = s
        res = next((l for l in reversed(s) if l.startswith("RESULTADO:")), "RESULTADO: (no terminó)")
        serie = next((l for l in reversed(s) if l.startswith("SERIE 1.5.0:")), None)
        serie_vista = serie is not None
        malas = [l for l in s if l.startswith(("FALLA EN", "ERROR", "ESCENA ROTA", "ESCENA SIN FIN", "PRUEBA CORTADA", "CORTADO",
                                                "ESCENARIO")) and "bien" not in l]
        decir(f"PRUEBA: {res}" + (f" · {serie}" if serie else ""))
        for l in malas[:12]:
            decir("   " + l[:220])
        if rc != 0 or "todo bien" not in res:
            razones.append(f"tools/prueba.py no da «todo bien» ({len(malas)} líneas de falla)")
        if serie and not re.search(r", 0 fallas", serie):
            razones.append("la serie 1.5.0 tiene fallas: " + serie)
        bloqueos_prueba = [l for l in s if "ADDON_ACTION_BLOCKED" in l]
    else:
        bloqueos_prueba = []
        decir("PRUEBA: (saltada con --sin-prueba)")
    if not serie_vista:
        rc, s = correr([str(TOOLS / "serie150.py"), "--dist", str(dist)], None, 3600)
        serie = next((l for l in reversed(s) if l.startswith("SERIE 1.5.0:")), "SERIE 1.5.0: (no terminó)")
        decir(serie)
        for l in [x for x in s if x.startswith(("ESCENARIO", "   ["))][:12]:
            decir("   " + l[:220])
        if rc != 0:
            razones.append("la serie 1.5.0 tiene fallas: " + serie)

    # 6. (antes de la paridad: su tabla lo incluye) Rendimiento de las páginas contra la 1.4.6
    rc, s = correr([str(TOOLS / "paridad.py"), "--dist", str(dist), "--rendimiento"], None, 3600)
    lentas = [l for l in s if l.startswith("RENDIMIENTO ") and "MÁS LENTA" in l]
    decir(next((l for l in reversed(s) if l.startswith("RENDIMIENTO:")), "RENDIMIENTO: (no terminó)"))
    for l in lentas:
        decir("   " + l[:200])
    if rc != 0:
        razones.append(f"{len(lentas)} páginas más de 25 % más lentas que en la 1.4.6")

    # 6b. Entrar y abrir por primera vez contra la 1.4.6 (paridad.py --carga): la 1.4.6 cargaba sus
    # datos al entrar y la 1.5.0 al abrir lo que los usa. Informa, no bloquea.
    rc, s = correr([str(TOOLS / "paridad.py"), "--dist", str(dist), "--carga"], None, 3600)
    for l in s:
        if l.startswith("CARGA"):
            decir(l[:240])

    # 3. Paridad con la 1.4.6
    rc, s = correr([str(TOOLS / "paridad.py"), "--dist", str(dist)], None, 3600)
    for l in s:
        if l.startswith(("PARIDAD ROTO", "PARIDAD PEOR")):
            decir("   " + l[:240])
    res = next((l for l in reversed(s) if l.startswith("PARIDAD 1.4.6:")), "PARIDAD 1.4.6: (no terminó)")
    cuenta = next((l for l in reversed(s) if l.startswith("PARIDAD: ") and "," in l), "")
    decir(res + (f" · {cuenta[9:]}" if cuenta else ""))
    m = re.search(r"PARIDAD 1\.4\.6: (\d+) rotas", res)
    if rc != 0 or not m or m.group(1) != "0":
        razones.append(f"paridad con la 1.4.6: {m.group(1) if m else '?'} acciones rotas o peores sin firmar (docs/notas-1.5.0/paridad-146.md)")

    # 4. Lo protegido en pelea, en todas las escenas
    bloqueos = list(bloqueos_prueba)
    try:
        datos = json.loads((BASE / "paridad.json").read_text(encoding="utf-8"))
        for a in datos["150"]["acciones"].values():
            bloqueos += [f"paridad {a['id']}: {b}" for b in a.get("bloqueos") or []]
    except (OSError, ValueError, KeyError):
        pass
    sys.path.insert(0, str(TOOLS))
    import prueba
    prueba.DIST = dist
    for escena in sorted(x.name for x in BANCO.glob("serie150_*.lua") if x.name != "serie150_comun.lua") + ["prueba_140_dia.lua"]:
        salida, _ = prueba.correr(escena, {"BANCO_FIEL": "1"}, None, dist)
        bloqueos += [f"{escena} (juego fiel): {l[:200]}" for l in salida if "ADDON_ACTION_BLOCKED" in l and l.startswith("ERROR")]
    unicos = sorted(set(re.sub(r"ERROR x\d+ ", "", b) for b in bloqueos))
    decir(f"PELEA: {len(unicos)} acciones que el juego bloquearía")
    for b in unicos[:10]:
        decir("   " + b[:220])
    if unicos:
        razones.append(f"{len(unicos)} acciones que el juego bloquearía en pelea («Alfa_X se ha bloqueado…»)")

    # 5. Rutas sanas
    if (BANCO / "prueba_150_rutas_sanas.lua").exists():
        salida, cortado = prueba.correr("prueba_150_rutas_sanas.lua", None, None, dist)
        malas = [l for l in salida if l.startswith(("ERROR", "FALLA EN"))]
        fin_ok = any(l.startswith("PRUEBA:") for l in salida)
        decir(f"RUTAS: {'bien' if fin_ok and not malas and not cortado else 'con problemas'} ({len(malas)} fallas)")
        for l in malas[:6]:
            decir("   " + l[:220])
        if malas or cortado or not fin_ok:
            razones.append("rutas absurdas de la flecha (prueba_150_rutas_sanas.lua)")
    else:
        decir("RUTAS: falta tools/banco/prueba_150_rutas_sanas.lua (aún no la agrega quien arregla la flecha)")
        razones.append("sin la prueba de rutas sanas (prueba_150_rutas_sanas.lua)")

    # 7. Capturas
    try:
        difs = diferencia_capturas()
        decir(f"CAPTURAS: {len(difs)} pares en tools/banco/shot-paridad-*.png; las que más cambiaron (para mirarlas):")
        for n, d in difs[:12]:
            decir(f"   {n}: {d:.1f} % distinto")
    except Exception as e:  # noqa: BLE001
        decir(f"CAPTURAS: no se pudieron comparar ({e})")

    # 8. En el juego: las 15 que solo el juego prueba (bloquean); lo demás lo prueba el banco o no bloquea
    revisado = {}
    if REVISADO.exists():
        revisado = json.loads(REVISADO.read_text(encoding="utf-8"))
    items = lista_en_juego()
    c = curada()
    escenas = escenas_de_prueba(salida_prueba) if salida_prueba else None
    pend, malas_banco, otros = escribir_lista(items, revisado, c, escenas)
    fallan = [x for x in c["solo_juego"] if (revisado.get(x["id"]) or "").startswith("falla")]
    decir(f"EN EL JUEGO: {len(c['solo_juego'])} que solo el juego prueba, {len(c['solo_juego']) - len(pend)} revisadas, {len(fallan)} con falla; "
          f"{len(c['en_banco'])} de las notas probadas en el banco; {len(otros)} más que no bloquean (docs/notas-1.5.0/revisar-en-el-juego.md)")
    if malas_banco:
        razones.append("las pruebas del banco de la lista fallan: " + ", ".join(sorted(set(malas_banco))))
    del_juego = []
    if pend:
        del_juego.append(f"{len(pend)} de {len(c['solo_juego'])} cosas que solo el juego prueba sin revisar (docs/notas-1.5.0/revisar-en-el-juego.md)")
    if fallan:
        del_juego.append(f"{len(fallan)} cosas revisadas en el juego con falla")
    return fin(razones, inicio, del_juego)


def fin(razones: list, inicio: float, del_juego: list | None = None) -> int:
    """razones: lo que el banco no deja pasar; del_juego: lo que falta revisar en el juego."""
    del_juego = del_juego if del_juego is not None else ["la lista de lo que solo el juego prueba no se revisó"]
    decir(f"TIEMPO: {time.time() - inicio:.0f} s")
    decir("LISTO PARA PROBAR EN EL JUEGO: " + ("sí" if not razones else "no"))
    for r in razones:
        decir("  - " + r)
    jugadores = not razones and not del_juego
    decir("LISTO PARA JUGADORES: " + ("sí" if jugadores else "no"))
    if razones:
        decir("  - primero, lo del banco (arriba)")
    for r in del_juego:
        decir("  - " + r)
    GUARDADA.parent.mkdir(exist_ok=True)
    GUARDADA.write_bytes(("\n".join(SALIDA) + "\n").encode("utf-8"))
    return 0 if jugadores else 1


if __name__ == "__main__":
    sys.exit(main())

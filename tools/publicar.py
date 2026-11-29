"""Los pasos para publicar una versión de Alfa, con estado (1.4.9, mejora R74).

Uso (desde la raíz):
  python -I tools/publicar.py                  ENSAYO (de fábrica): dice qué haría, revisa lo que se
                                               puede revisar sin cambiar nada y no corre ningún paso
  python -I tools/publicar.py --estado         lo hecho hasta ahora en esta versión
  python -I tools/publicar.py --local          corre los pasos LOCALES que falten (build, pruebas,
                                               empaquetar, instalador). No sube nada ni hace commit.
  python -I tools/publicar.py --local --instalar   también instala en el juego (con WoW cerrado)
  python -I tools/publicar.py --probado        Toxic ya lo probó en el juego (se anota)
  python -I tools/publicar.py --subir          commit, etiqueta, push, versión de GitHub. SOLO con
                                               este interruptor y con las pruebas en «todo bien»;
                                               se detiene en CurseForge (eso es con Toxic)
  python -I tools/publicar.py --curseforge-listo   ya está en CurseForge (se anota)
  python -I tools/publicar.py --anunciar       el aviso de Discord (solo tras --curseforge-listo)
  python -I tools/publicar.py --olvidar        borra el estado de esta versión

Pedido de Toxic (29/11/2026): **no publicar nada hasta que la 1.5.0 esté
validada**. Por eso, sin interruptores, esto es un ensayo: no corre nada, no
hace commit, no sube, no publica. Subir pide `--subir` a propósito; anunciar
pide `--anunciar`; ninguno de los dos se adivina ni se encadena solo.

Los pasos son los de docs/VERSIONES.md y CLAUDE.md («Publicar una versión»):
  1 versión y CHANGELOG   tools/alfa.json y su sección (español e inglés)
  2 build                 python -I tools/build.py
  3 revisar               .venv/Scripts/python -I tools/revisar.py
  4 humo                  .venv/Scripts/python -I tools/humo.py
  5 textos                python -I tools/textos.py estado
  6 prueba                python -I tools/prueba.py   (tiene que decir «RESULTADO: todo bien»)
  7 instalar              python -I tools/instalar.py --aplicar   (con --instalar; WoW cerrado)
  8 probado en el juego   lo dice Toxic (--probado)
  9 empaquetar            python -I tools/empaquetar.py
 10 instalador            python -I instalador/construir.py
 11 commit y etiqueta     git commit «Alfa <versión>», git tag -a v<versión>       (--subir)
 12 push                  git push --follow-tags                                   (--subir)
 13 GitHub                gh release create con el zip, el instalador y los 10 PDF (--subir)
 14 CurseForge            CON TOXIC: él suelta el zip y se da «Add File» (--curseforge-listo)
 15 Discord               python -I tools/anunciar.py version <versión>            (--anunciar)
El estado vive en paquetes/publicar-<versión>.json (paquetes/ no se sube).
"""
from __future__ import annotations

import datetime
import json
import os
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
# Pedido de Toxic (29/11/2026): nada se publica hasta validar la 1.5.0. Una
# versión de antes no sube ni se anuncia salvo con --antes-de-1.5.0.
SIN_PUBLICAR_HASTA = (1, 5, 0)
ALFA = RAIZ / "tools" / "alfa.json"
PAQUETES = RAIZ / "paquetes"
VENV = RAIZ / ".venv" / "Scripts" / "python.exe"
MANUAL = RAIZ / "docs" / "manual"


def version() -> str:
    return json.loads(ALFA.read_text(encoding="utf-8"))["version"]


def py(*args) -> list:
    return [sys.executable, "-I", *args]


def venv(*args) -> list:
    return [str(VENV) if VENV.exists() else sys.executable, "-I", *args]


def pasos(v: str) -> list:
    """(clave, título, comando | None, cuándo: "local" | "instalar" | "humano" | "subir" | "anunciar")"""
    pdfs = [str(p) for p in sorted(MANUAL.glob("*.pdf"))]
    return [
        ("version", "versión y CHANGELOG", None, "local"),
        # 1.5.0: Alfa sin Polestar (motor/ y src/; ningún archivo de upstream/ ni parche).
        ("build", "build", py("tools/build.py"), "local"),
        ("revisar", "revisar", venv("tools/revisar.py"), "local"),
        ("humo", "humo", venv("tools/humo.py"), "local"),
        ("textos", "textos", py("tools/textos.py", "estado"), "local"),
        ("prueba", "prueba completa", py("tools/prueba.py"), "local"),
        ("instalar", "instalar en el juego", py("tools/instalar.py", "--aplicar"), "instalar"),
        ("probado", "probado en el juego (Toxic)", None, "humano"),
        ("empaquetar", "empaquetar", py("tools/empaquetar.py"), "local"),
        ("instalador", "instalador", py("instalador/construir.py"), "local"),
        ("commit", "commit y etiqueta", None, "subir"),
        ("push", "push", ["git", "push", "--follow-tags"], "subir"),
        ("github", "versión de GitHub", ["gh", "release", "create", f"v{v}", f"paquetes/Alfa-{v}.zip",
                                         "paquetes/Instalar-Alfa.exe", *pdfs, "--title", f"Alfa {v}",
                                         "--notes-file", f"paquetes/notas-{v}.md"], "subir"),
        ("curseforge", "CurseForge (con Toxic)", None, "humano"),
        ("discord", "aviso en Discord", py("tools/anunciar.py", "version", v), "anunciar"),
    ]


def archivo_estado(v: str) -> pathlib.Path:
    return PAQUETES / f"publicar-{v}.json"


def leer_estado(v: str) -> dict:
    p = archivo_estado(v)
    if p.exists():
        try:
            return json.loads(p.read_text(encoding="utf-8"))
        except ValueError:
            return {}
    return {}


def guardar_estado(v: str, estado: dict) -> None:
    PAQUETES.mkdir(exist_ok=True)
    archivo_estado(v).write_bytes((json.dumps(estado, ensure_ascii=False, indent=1, sort_keys=True) + "\n").encode("utf-8"))


def anotar(v: str, estado: dict, clave: str, como: str, detalle: str = "") -> None:
    estado[clave] = {"como": como, "cuando": datetime.datetime.now().strftime("%d/%m/%Y %H:%M"), "detalle": detalle[:300]}
    guardar_estado(v, estado)


def seccion_changelog(v: str) -> tuple[str | None, str | None]:
    """-> (parte en español, parte en inglés) de la sección «## <versión>» del
    CHANGELOG.md (cada una tras su «**Español**» / «**English**»), o None."""
    t = (RAIZ / "CHANGELOG.md").read_text(encoding="utf-8")
    for p in re.split(r"(?m)^## ", t):
        cab = p.split("\n", 1)[0]
        if not re.match(re.escape(v) + r"(?![\d.])", cab):
            continue
        cuerpo = p.split("\n", 1)[1] if "\n" in p else ""
        m_es = re.search(r"(?m)^\*\*Español\*\*\s*$", cuerpo)
        m_en = re.search(r"(?m)^\*\*English\*\*\s*$", cuerpo)
        if not m_es:
            return cuerpo, None
        es = cuerpo[m_es.end():m_en.start() if m_en and m_en.start() > m_es.end() else len(cuerpo)]
        en = cuerpo[m_en.end():] if m_en else None
        return es, en
    return None, None


def revisar_version(v: str) -> list:
    """Lo que se revisa sin cambiar nada. -> problemas"""
    problemas = []
    if not re.fullmatch(r"\d+\.\d+\.\d+", v):
        problemas.append(f"la versión {v!r} no es MAYOR.MENOR.PARCHE")
    es, en = seccion_changelog(v)
    if not es or not es.strip():
        problemas.append(f"CHANGELOG.md no tiene la sección de la {v}")
    elif not en or not en.strip():
        problemas.append(f"CHANGELOG.md no tiene la sección en inglés de la {v}")
    problemas += revisar_carpetas()
    try:
        tags = subprocess.run(["git", "tag", "--list", f"v{v}"], cwd=RAIZ, capture_output=True, text=True, timeout=30).stdout.strip()
        if tags:
            problemas.append(f"la etiqueta v{v} ya existe: sube el parche (nunca se baja el número)")
    except (OSError, subprocess.SubprocessError):
        problemas.append("no pude preguntar a git por las etiquetas")
    return problemas


def revisar_carpetas() -> list:
    """(1.5.0) Si ya hay un build en dist/ (o ALFA_DIST): que traiga el juego de carpetas de
    la 1.5.0 (tools/empaquetar.py, revisar_carpetas): ninguna de antes y los 7 Alfa_Textos_*."""
    dist = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
    if not dist.is_absolute():
        dist = RAIZ / dist
    if not (dist / "Alfa").is_dir():
        return []
    sys.path.insert(0, str(RAIZ / "tools"))
    import empaquetar
    carpetas = sorted(c for c in dist.iterdir() if c.is_dir())
    return [f"{dist.name}/: {m}" for m in empaquetar.revisar_carpetas(carpetas)]


def git_limpio() -> tuple[bool, str]:
    try:
        r = subprocess.run(["git", "status", "--porcelain"], cwd=RAIZ, capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.SubprocessError) as e:
        return False, str(e)
    sucio = [l for l in r.stdout.splitlines() if l.strip()]
    return not sucio, f"{len(sucio)} archivos sin commit"


def correr(cmd: list, timeout: int = 3600) -> tuple[bool, str]:
    try:
        r = subprocess.run(cmd, cwd=RAIZ, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    except (OSError, subprocess.SubprocessError) as e:
        return False, str(e)
    salida = (r.stdout or "") + (r.stderr or "")
    return r.returncode == 0, salida


def ok_prueba(salida: str) -> bool:
    return "RESULTADO: todo bien" in salida


def informe(v: str, estado: dict) -> None:
    for i, (clave, titulo, cmd, cuando) in enumerate(pasos(v), 1):
        e = estado.get(clave)
        marca = "hecho" if e and e.get("como") == "hecho" else (e.get("como") if e else "falta")
        extra = f" ({e['cuando']})" if e else ""
        print(f"  {i:2d}. {titulo:<30} {marca}{extra}   [{cuando}]")


def main(argv: list | None = None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    v = version()
    estado = leer_estado(v)
    conocidos = {"--estado", "--local", "--instalar", "--probado", "--subir", "--curseforge-listo", "--anunciar", "--olvidar",
                 "--antes-de-1.5.0"}
    raros = [a for a in argv if a not in conocidos]
    if raros:
        print("No conozco:", " ".join(raros), "(mira la ayuda al principio de tools/publicar.py)")
        return 2
    if "--olvidar" in argv:
        archivo_estado(v).unlink(missing_ok=True)
        print(f"PUBLICAR: olvidé el estado de la {v}")
        return 0
    if "--estado" in argv:
        print(f"PUBLICAR: Alfa {v}")
        informe(v, estado)
        return 0
    if "--probado" in argv:
        anotar(v, estado, "probado", "hecho", "Toxic lo probó en el juego")
        print(f"PUBLICAR: anotado que la {v} se probó en el juego")
        return 0
    if "--curseforge-listo" in argv:
        anotar(v, estado, "curseforge", "hecho", "subida a CurseForge con Toxic")
        print(f"PUBLICAR: anotado que la {v} ya está en CurseForge")
        return 0

    local, instalar, subir, anunciar = "--local" in argv, "--instalar" in argv, "--subir" in argv, "--anunciar" in argv
    ensayo = not (local or subir or anunciar)
    problemas = revisar_version(v)
    print(f"PUBLICAR: Alfa {v}" + ("  (ENSAYO: no corro nada, no subo nada)" if ensayo else ""))
    for p in problemas:
        print("  PROBLEMA", p)
    if ensayo:
        limpio, cuantos = git_limpio()
        print(f"  git: {'limpio' if limpio else cuantos}")
        for i, (clave, titulo, cmd, cuando) in enumerate(pasos(v), 1):
            e = estado.get(clave)
            hecho = e and e.get("como") == "hecho"
            como = " ".join(cmd) if cmd else {"version": "revisar tools/alfa.json y CHANGELOG.md",
                                              "probado": "Toxic lo prueba en el juego (--probado)",
                                              "commit": f'git commit -m "Alfa {v}" + git tag -a v{v}',
                                              "curseforge": "con Toxic: él suelta el zip, se llena y «Add File» (--curseforge-listo)"}.get(clave, "")
            print(f"  {i:2d}. {titulo:<30} {'hecho' if hecho else 'haría: ' + como}   [{cuando}]")
        print("PUBLICAR: ensayo terminado. Nada se corrió ni se subió (Toxic: no publicar hasta validar la 1.5.0).")
        return 1 if problemas else 0
    if problemas:
        print("PUBLICAR: me detengo (arregla lo de arriba).")
        return 1
    if (subir or anunciar) and tuple(int(x) for x in v.split(".")) < SIN_PUBLICAR_HASTA and "--antes-de-1.5.0" not in argv:
        print(f"PUBLICAR: la {v} es de antes de la 1.5.0 y Toxic pidió no publicar hasta validarla: no subo ni anuncio nada "
              "(si de verdad toca, agrega --antes-de-1.5.0).")
        subir = anunciar = False
        if not local:
            return 1
    anotar(v, estado, "version", "hecho")

    for clave, titulo, cmd, cuando in pasos(v):
        e = estado.get(clave)
        if e and e.get("como") == "hecho":
            continue
        if cuando == "local" and not local:
            print(f"PUBLICAR: falta «{titulo}» (con --local)")
            return 0
        if cuando == "instalar":
            if not instalar:
                print(f"PUBLICAR: «{titulo}» se salta (con --instalar, con WoW cerrado); sigo sin instalar")
                anotar(v, estado, clave, "saltado")
                continue
        if cuando == "humano":
            if clave == "probado" and (estado.get("instalar") or {}).get("como") == "saltado":
                print("PUBLICAR: sin instalar no hay prueba en el juego: me detengo (con --instalar, o --probado si ya lo probó)")
                return 0
            print(f"PUBLICAR: me detengo en «{titulo}». " + ("Cuando Toxic lo pruebe: --probado." if clave == "probado"
                  else "Súbelo a CurseForge con Toxic (él suelta el zip) y luego: --curseforge-listo."))
            return 0
        if cuando == "subir" and not subir:
            print(f"PUBLICAR: los pasos locales están listos. Subir («{titulo}» y lo que sigue) pide --subir a propósito.")
            return 0
        if cuando == "anunciar" and not anunciar:
            print("PUBLICAR: falta el aviso de Discord (con --anunciar, después de CurseForge).")
            return 0
        if cuando == "subir":
            if not (estado.get("prueba") or {}).get("como") == "hecho":
                print("PUBLICAR: la prueba completa no está en «todo bien»: no subo nada.")
                return 1
        print(f"PUBLICAR: {titulo}...")
        if clave == "commit":
            # Nunca «git add -A» a ciegas: un archivo nuevo sin anotar (una
            # carpeta de build, un respaldo) se queda fuera hasta que alguien lo
            # agregue a propósito. Se suben los cambios de lo que ya está en git.
            r = subprocess.run(["git", "status", "--porcelain"], cwd=RAIZ, capture_output=True, text=True, timeout=60)
            nuevos = [l[3:] for l in r.stdout.splitlines() if l.startswith("??")]
            if nuevos:
                print("PUBLICAR: hay archivos nuevos sin agregar a git; agrégalos a propósito (git add) o ignóralos y vuelve:")
                for n in nuevos[:40]:
                    print("   ", n)
                return 1
            ok, salida = correr(["git", "add", "-u"])
            if ok:
                ok, salida = correr(["git", "commit", "-m", f"Alfa {v}"])
            if ok:
                ok, salida = correr(["git", "tag", "-a", f"v{v}", "-m", f"Alfa {v}"])
        elif clave == "github":
            es, en = seccion_changelog(v)
            (PAQUETES / f"notas-{v}.md").write_bytes(((es or "") + "\n" + (en if en and en != es else "")).encode("utf-8"))
            ok, salida = correr(cmd, timeout=1800)
        else:
            ok, salida = correr(cmd)
            if clave == "prueba":
                ok = ok and ok_prueba(salida)
        anotar(v, estado, clave, "hecho" if ok else "falló", "" if ok else salida[-300:])
        if not ok:
            print(f"PUBLICAR: «{titulo}» falló:")
            print(salida[-2000:])
            return 1
    print(f"PUBLICAR: Alfa {v}: todo hecho.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

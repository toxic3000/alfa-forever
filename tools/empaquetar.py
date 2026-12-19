"""Arma el .zip de Alfa para subirlo a CurseForge.

Uso:  python -I tools/empaquetar.py        (antes corre tools/build.py)
      python -I tools/empaquetar.py --salida 1.3.7-fix
         (un zip con otro nombre, para un arreglo suelto: paquetes/1.3.7-fix.zip)
      python -I tools/empaquetar.py --revisar
         (1.4.7) solo las revisiones de abajo, sin escribir ningún zip

Deja paquetes/Alfa-<version>.zip con las carpetas de addon en la raiz del
zip (Alfa, Alfa_Nucleo, Alfa_Bolsas...), como pide CurseForge, mas
NOTICE-ALFA.txt dentro de la carpeta Alfa. Tambien escribe a un lado la
lista de carpetas y el tamano, para revisarlo antes de subir.

1.4.7 (mejora R70), antes de escribir el zip revisa (y no lo escribe si falla):
  * cada .toc dice la version de tools/alfa.json (como antes);
  * Alfa_Datos esta, con sus datos (Misiones, Pnj, ObjetosMundo, Objetos, Botin)
    y sus licencias (VMaNGOS, CMaNGOS con su COPYRIGHT, LEEME);
  * los avisos de licencia y los creditos (tools/legal.py) y NOTICE-ALFA.txt;
  * nada de desarrollo: ni .py, .bak, .orig, capturas shot-*, __pycache__,
    carpetas tools/banco/.git, ni archivos vacios;
  * el sello del build: Alfa/SELLO-ALFA.txt con la version, el commit (HEAD)
    y si habia cambios sin commit (sale tambien en el .json de a un lado);
  * (1.5.0) sin Polestar: ninguna carpeta de antes (Alfa_Codex*, Alfa_Guides*,
    Alfa_Nav*, Alfa_QuestDB, Alfa_ItemDB, Alfa_<idioma>) y los 7 Alfa_Textos_<idioma>;
  * los tamanos contra el zip anterior (paquetes/Alfa-<anterior>.json): una
    carpeta que falta, una nueva o una que crece mas de 25 % sale como AVISO
    (no detiene: puede ser a proposito).
ALFA_DIST elige otra carpeta de build (como en tools/prueba.py).
"""
import datetime
import json
import os
import pathlib
import subprocess
import sys
import zipfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
if not DIST.is_absolute():
    DIST = RAIZ / DIST

# Lo que tiene que viajar con Alfa_Datos (datos de VMaNGOS GPL-2+ y CMaNGOS GPL-3).
DATOS = "Alfa_Datos"
DATOS_ARCHIVOS = ["Alfa_Datos.toc", "Misiones.lua", "Pnj.lua", "ObjetosMundo.lua", "Objetos.lua", "Botin.lua",
                  "Mazmorras.lua", "Indices.lua", "Historia.lua", "LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md", "LEEME.md"]
# 1.5.0: los paquetes a pedido nuevos (carpeta -> lo que tiene que traer). Todos
# viajan solos (el zip lleva cada carpeta de dist/), pero uno vacío o sin sus
# licencias no se arma.
LICENCIAS_DATOS = ["LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md", "LEEME.md"]
A_PEDIDO = {
    "Alfa_Datos_Objetos": ["Alfa_Datos_Objetos.toc", "Catalogo.lua", "Fuentes.lua", "Indices.lua"] + LICENCIAS_DATOS,
    # 1.7.0 (D1): el botín de cada criatura (tools/botin.py)
    "Alfa_Datos_Botin": ["Alfa_Datos_Botin.toc", "Botin.lua"] + LICENCIAS_DATOS,
    "Alfa_Recoleccion_Nodos": ["Alfa_Recoleccion_Nodos.toc", "BaseAlfa.lua"] + LICENCIAS_DATOS,
    "Alfa_Mazmorras_Consejos": ["Alfa_Mazmorras_Consejos.toc", "Entregar.lua"],
    "Alfa_Ingles": ["Alfa_Ingles.toc", "Alfa_Nucleo.lua"],
    # (1.5.0, Senderos: el mapa a pie propio. 1.5.7: en franjas, una carpeta por franja: abajo,
    # de su índice motor/Alfa/Viaje/SenderosPartes.lua)
}


def senderos_a_pedido() -> dict:
    """1.5.7 (H1): las franjas del mapa a pie (Alfa_Senderos_<mapa>[_k]) según su índice
    (motor/Alfa/Viaje/SenderosPartes.lua, lo escribe tools/senderos.py empacar): cada una con su
    .toc, su archivo Mapa<mapa>_<k>.lua y su LEEME; con elevadores (los continentes), también la
    licencia de VMaNGOS. La Isla Zephras (2991) no tiene elevadores."""
    import re
    indice = RAIZ / "motor" / "Alfa" / "Viaje" / "SenderosPartes.lua"
    out = {}
    if not indice.is_file():
        return out
    texto = indice.read_text(encoding="utf-8")
    bajadas = next((l for l in texto.splitlines() if l.startswith("AlfaSenderos.BAJADAS")), "")
    for mapa, cuerpo in re.findall(r"\[(\d+)\] = \{(.*?)\},\n", texto):
        for k, (paquete, _, _) in enumerate(re.findall(r'\{ "(\w+)", (\d+), (\d+) \}', cuerpo), 1):
            archivos = [f"{paquete}.toc", f"Mapa{mapa}_{k}.lua", "LEEME.md"]
            if mapa != "2991":
                archivos.append("LICENSE-VMaNGOS.txt")
                archivos.append("LICENSE-CMaNGOS.md")  # -- 1.5.8 (senderos): zonas que no se pisan y pendiente
            if f"[{mapa}]" in bajadas:
                archivos.append(f"Saltos{mapa}_{k}.lua")  # -- 1.5.10: por dónde se salta o se deja uno caer
            out[paquete] = archivos
    # -- 1.5.8 (senderos): el grafo de puertas de cada continente (AlfaSenderos.PUERTAS, del mismo índice)
    m = re.search(r"AlfaSenderos\.PUERTAS = \{([^}]*)\}", texto)
    for mapa, paquete in re.findall(r'\[(\d+)\] = "(\w+)"', m.group(1) if m else ""):
        archivos = [f"{paquete}.toc", f"Puertas{mapa}.lua", "LEEME.md"]
        if mapa != "2991":
            archivos += ["LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md"]
        out[paquete] = archivos
    return out


A_PEDIDO.update(senderos_a_pedido())
# 1.4.9: la red de viaje propia (tools/viajes.py), con las mismas licencias.
VIAJES = "Alfa_Viajes"
VIAJES_ARCHIVOS = ["Alfa_Viajes.toc", "Nodos.lua", "Vuelos.lua", "Transportes.lua", "Portales.lua", "Posadas.lua",
                   "Hechizos.lua", "Elevadores.lua", "Caminos.lua", "LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md",
                   "LEEME.md"]
# Nada de desarrollo en el zip.
EXT_MALAS = {".py", ".pyc", ".bak", ".orig", ".rej", ".tmp", ".log", ".swp", ".psd", ".blend", ".zip", ".exe"}
CARPETAS_MALAS = {"__pycache__", ".git", "tools", "banco", "node_modules", ".venv"}
NOMBRES_MALOS = (".DS_Store", "Thumbs.db", "desktop.ini")
CRECE = 0.25


def nombre_pedido(argumentos: list) -> str | None:
    for i, a in enumerate(argumentos):
        if a == "--salida" and i + 1 < len(argumentos):
            return argumentos[i + 1]
        if a.startswith("--salida="):
            return a.split("=", 1)[1]
    return None


def sello() -> dict:
    """El commit de este build y si había cambios sin commit (en src/, motor/ o tools/)."""
    def git(*a):
        try:
            r = subprocess.run(["git", *a], cwd=RAIZ, capture_output=True, text=True, timeout=30)
            return r.stdout.strip() if r.returncode == 0 else ""
        except (OSError, subprocess.SubprocessError):
            return ""
    head = git("rev-parse", "--short=12", "HEAD")
    cambios = git("status", "--porcelain", "--", "src", "motor", "tools", "marca", "vendor")
    return {"commit": head or "?", "sin_commit": bool(cambios),
            "armado": datetime.datetime.now().strftime("%Y-%m-%d %H:%M")}


def revisar_version(carpetas: list, version: str) -> list[str]:
    malos = []
    for c in carpetas:
        for toc in c.glob("*.toc"):
            v = next((l.split(":", 1)[1].strip() for l in toc.read_text(encoding="utf-8").splitlines()
                      if l.startswith("## Version:")), None)
            if v != version:
                malos.append(f"{toc.relative_to(DIST)} dice version {v}, no {version}: vuelve a construir")
    return malos


def revisar_datos() -> list[str]:
    d = DIST / DATOS
    if not d.is_dir():
        return [f"falta {DATOS} (los datos propios de Alfa): corre tools/datos.py y tools/build.py"]
    malos = [f"falta {DATOS}/{a}" for a in DATOS_ARCHIVOS if not (d / a).is_file()]
    for a in DATOS_ARCHIVOS:
        f = d / a
        if f.is_file() and a.endswith(".lua") and f.stat().st_size < 1024:
            malos.append(f"{DATOS}/{a} casi vacío ({f.stat().st_size} bytes)")
    v = DIST / VIAJES
    if not v.is_dir():
        return malos + [f"falta {VIAJES} (la red de viaje de Alfa): corre tools/viajes.py y tools/build.py"]
    malos += [f"falta {VIAJES}/{a}" for a in VIAJES_ARCHIVOS if not (v / a).is_file()]
    # 1.5.7 (H1): sin el índice de las franjas no hay mapa a pie que revisar (ni que cargar)
    if not any(n.startswith("Alfa_Senderos") for n in A_PEDIDO):
        malos.append("falta el índice del mapa a pie (motor/Alfa/Viaje/SenderosPartes.lua): corre tools/senderos.py empacar")
    for carpeta, archivos in A_PEDIDO.items():
        c = DIST / carpeta
        if not c.is_dir():
            malos.append(f"falta {carpeta} (un paquete a pedido de Alfa): corre tools/build.py")
            continue
        malos += [f"falta {carpeta}/{a}" for a in archivos if not (c / a).is_file()]
    if (DIST / "Alfa_Mazmorras_Consejos").is_dir() and not any((DIST / "Alfa_Mazmorras_Consejos" / "Consejos").glob("*.lua")):
        malos.append("Alfa_Mazmorras_Consejos sin consejos (Consejos/*.lua)")
    # 1.5.0 (oleada 2): las guías de subir de nivel propias (tools/guias.py): el catálogo y
    # un paquete de pasos por facción y tramo, cada uno con sus avisos de licencia.
    for g in ["Alfa_Guias"] + [f"Alfa_Guias_{f}_{t}" for f in ("Alianza", "Horda") for t in (1, 2, 3)]:
        c = DIST / g
        if not (c / f"{g}.toc").is_file():
            malos.append(f"falta {g} (las guías de Alfa): corre tools/guias.py y tools/build.py")
            continue
        malos += [f"falta {g}/{a}" for a in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md")
                  if not (c / a).is_file()]
        if g != "Alfa_Guias" and not any(c.glob("Pasos*.lua")):
            malos.append(f"{g} sin pasos (Pasos*.lua)")
    return malos


# 1.5.0 (oleada 3): las carpetas del camino de Polestar (tools/build.py, CARPETAS_VIEJAS).
# Un zip sin Polestar no puede traer ninguna (el instalador y el juego las quitan).
IDIOMAS = ("deDE", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW")


def revisar_carpetas(carpetas: list) -> list[str]:
    sys.path.insert(0, str(RAIZ / "tools"))
    import build
    viejas = [c.name for c in carpetas if build.CARPETAS_VIEJAS.match(c.name)]
    malos = [f"{n}: carpeta de antes de la 1.5.0 (no debe viajar)" for n in viejas]
    nombres = {c.name for c in carpetas}
    malos += [f"falta Alfa_Textos_{l} (los textos de Alfa en ese idioma): corre tools/build.py"
              for l in IDIOMAS if f"Alfa_Textos_{l}" not in nombres]
    return malos


def revisar_licencias() -> list[str]:
    malos = []
    if not (DIST / "NOTICE-ALFA.txt").is_file():
        malos.append("falta NOTICE-ALFA.txt (lo escribe tools/build.py)")
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import legal
        legal.DIST = DIST
        malos += [f"legal: {m}" for m in legal.revisar()]
    except Exception as e:  # noqa: BLE001 (sin poder revisar, no se arma)
        malos.append(f"legal: no se pudo revisar ({e})")
    return malos


def revisar_desarrollo(carpetas: list) -> list[str]:
    malos = []
    for c in carpetas:
        for f in sorted(c.rglob("*")):
            rel = f.relative_to(DIST).as_posix()
            partes = set(f.relative_to(DIST).parts[:-1])
            if partes & CARPETAS_MALAS:
                malos.append(f"{rel}: carpeta de desarrollo")
                continue
            if not f.is_file():
                continue
            if f.suffix.lower() in EXT_MALAS or f.name in NOMBRES_MALOS or f.name.startswith("shot-") or f.name.startswith("__tmp_"):
                malos.append(f"{rel}: archivo de desarrollo")
            elif f.stat().st_size == 0:
                malos.append(f"{rel}: archivo vacío")
    return malos


def tamanos(carpetas: list) -> dict:
    return {c.name: sum(f.stat().st_size for f in c.rglob("*") if f.is_file()) for c in carpetas}


def anterior(version: str) -> dict | None:
    """El resumen del zip publicado antes que este (paquetes/Alfa-<x>.json, la versión más alta menor)."""
    def clave(v):
        try:
            return tuple(int(x) for x in v.split("."))
        except ValueError:
            return None
    yo = clave(version)
    mejor, datos = None, None
    for j in (RAIZ / "paquetes").glob("Alfa-*.json"):
        v = j.stem[len("Alfa-"):]
        k = clave(v)
        if not k or (yo and k >= yo):
            continue
        if mejor is None or k > mejor:
            try:
                datos = json.loads(j.read_text(encoding="utf-8"))
                mejor = k
            except (OSError, ValueError):
                pass
    return datos


def comparar(ahora: dict, antes: dict | None) -> list[str]:
    if not antes:
        return []
    avisos = []
    previas = set(antes.get("carpetas") or [])
    for c in sorted(previas - set(ahora)):
        avisos.append(f"la carpeta {c} venía en {antes.get('zip')} y ya no")
    for c in sorted(set(ahora) - previas):
        avisos.append(f"la carpeta {c} es nueva")
    viejos = antes.get("tamanos") or {}
    for c, n in sorted(ahora.items()):
        v = viejos.get(c)
        if v and n > v * (1 + CRECE):
            avisos.append(f"{c} creció {100 * (n - v) / v:.0f} % ({v / 1048576:.1f} -> {n / 1048576:.1f} MB)")
    total_antes = (antes.get("sin_comprimir_mb") or 0) * 1048576
    total = sum(ahora.values())
    if total_antes and abs(total - total_antes) > total_antes * CRECE:
        avisos.append(f"el total pasó de {total_antes / 1048576:.1f} a {total / 1048576:.1f} MB sin comprimir")
    return avisos


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    cfg = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))
    if not (DIST / "Alfa" / "Alfa.toc").exists():
        print(f"Falta {DIST.name}/: corre tools/build.py")
        return 1
    version = cfg["version"]
    solo_revisar = "--revisar" in sys.argv[1:]
    pedido = nombre_pedido(sys.argv[1:])
    if pedido:
        # Sin ruta ni .zip: un nombre suelto dentro de paquetes/.
        nombre = pathlib.Path(pedido).name
        if nombre.lower().endswith(".zip"):
            nombre = nombre[:-4]
        nombre += ".zip"
    else:
        nombre = f"Alfa-{version}.zip"
    salida = RAIZ / "paquetes" / nombre
    carpetas = sorted(p for p in DIST.iterdir() if p.is_dir())
    malos = (revisar_version(carpetas, version) + revisar_datos() + revisar_carpetas(carpetas) + revisar_licencias()
             + revisar_desarrollo(carpetas))
    for m in malos:
        print("NO SE ARMA:", m)
    tam = tamanos(carpetas)
    for a in comparar(tam, anterior(version)):
        print("AVISO TAMAÑO:", a)
    s = sello()
    if s["sin_commit"]:
        print(f"AVISO SELLO: hay cambios sin commit sobre {s['commit']} (el sello lo dice)")
    if malos:
        return 1
    if solo_revisar:
        print(f"REVISADO {DIST.name}/: {len(carpetas)} carpetas, {sum(tam.values()) / 1048576:.1f} MB, commit {s['commit']}"
              f"{' + cambios' if s['sin_commit'] else ''} (sin escribir el zip)")
        return 0
    salida.parent.mkdir(exist_ok=True)
    texto_sello = (f"Alfa {version}\ncommit {s['commit']}{' (con cambios sin commit)' if s['sin_commit'] else ''}\n"
                   f"armado {s['armado']}\n")
    total = 0
    # 1.8.2 (mejora 2): el zip lleva los archivos de cada addon juntos en uno (tools/juntar.py): al entrar, el juego
    # tarda ~6 ms por archivo. Lo de arriba se revisó en dist/ (sueltos); ALFA_SIN_JUNTAR=1 arma el zip sueltos.
    import shutil
    sys.path.insert(0, str(RAIZ / "tools"))
    import juntar
    fuente, cuenta = juntar.para_el_juego(DIST)
    if cuenta:
        print(f"JUNTOS: archivos de código {sum(a for a, _ in cuenta.values())} -> {sum(d for _, d in cuenta.values())}")
    try:
        with zipfile.ZipFile(salida, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for c in sorted(p for p in fuente.iterdir() if p.is_dir()):
                for f in sorted(c.rglob("*")):
                    if f.is_file():
                        z.write(f, f.relative_to(fuente).as_posix())
                        total += f.stat().st_size
            z.write(DIST / "NOTICE-ALFA.txt", "Alfa/NOTICE-ALFA.txt")
            z.writestr("Alfa/SELLO-ALFA.txt", texto_sello)
    finally:
        if fuente != DIST:
            shutil.rmtree(fuente, ignore_errors=True)
    tam_zip = salida.stat().st_size
    resumen = {"version": version, "zip": salida.name, "zip_mb": round(tam_zip / 1048576, 1),
               "sin_comprimir_mb": round(total / 1048576, 1), "carpetas": [c.name for c in carpetas],
               "tamanos": tam, "sello": s}
    (salida.with_suffix(".json")).write_text(json.dumps(resumen, indent=1, ensure_ascii=False), encoding="utf-8")
    print(f"OK {salida.relative_to(RAIZ)}: {len(carpetas)} carpetas, "
          f"{resumen['sin_comprimir_mb']} MB -> {resumen['zip_mb']} MB, commit {s['commit']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

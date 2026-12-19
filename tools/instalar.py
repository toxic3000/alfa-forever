"""Instala Alfa en el juego (para la prueba final). Por omision solo SIMULA.

Uso:
  python -I tools/instalar.py              muestra lo que haria, sin tocar nada
  python -I tools/instalar.py --aplicar    lo hace (con el juego cerrado)

Pasos:
1. Comprueba que WoW este cerrado: el juego reescribe los ajustes al salir.
2. Respalda WTF/ en respaldos/WTF-<fecha>.zip.
3. Copia dist/Alfa* a Interface/AddOns (reemplaza solo carpetas Alfa*).
   1.8.2 (mejora 2): con los archivos de cada addon juntos en uno (tools/juntar.py; ALFA_SIN_JUNTAR=1, sueltos).
   1.5.0: las carpetas de Alfa que ya no vienen en el build (las del camino de
   Polestar: Alfa_Codex*, Alfa_Guides*, Alfa_Nav*, Alfa_QuestDB, Alfa_ItemDB,
   Alfa_<idioma>...) se quitan de AddOns, antes respaldadas en
   respaldos/AddOns-viejas-<fecha>.zip. Solo las que su .toc dice que son de
   Alfa (autor Alfa, toxic3000 o La Jauria): nunca otro addon.
4. Pasa tus ajustes de Polestar a Alfa (Polestar.lua -> Alfa.lua, de la cuenta
   y de cada personaje), solo si Alfa.lua no existe todavia.
5. En AddOns.txt de cada personaje: activa Alfa* y desactiva los addons de la
   lista local (ver abajo). No desinstala nada: se quitan desde la app de
   CurseForge.

Los addons que se desactivan son cosa de cada PC, asi que no estan en el
codigo: van en tools/instalar_local.json (ignorado por git), con la forma
  {"desactivar": ["NombreDeCarpeta", "Prefijo-.*"]}
Cada entrada es una expresion regular que debe coincidir con el nombre
completo de la carpeta en Interface/AddOns. Sin ese archivo no se desactiva
ninguno.
"""
import datetime
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import zipfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import juntar  # noqa: E402
import renombrar  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parent.parent
JUEGO = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_")
ADDONS = JUEGO / "Interface" / "AddOns"
WTF = JUEGO / "WTF"
LOCAL = RAIZ / "tools" / "instalar_local.json"
# Por omision no se desactiva ningun otro addon: la lista va en LOCAL.
DESACTIVAR: list[str] = []


def desactivar() -> list[str] | None:
    """Los patrones de tools/instalar_local.json, o DESACTIVAR si no existe.
    None si el archivo esta mal escrito (para no instalar a medias)."""
    if not LOCAL.exists():
        print(f"- sin {LOCAL.relative_to(RAIZ)}: no se desactiva ningun otro addon. "
              "Para desactivar algunos, crea ese archivo con "
              '{"desactivar": ["NombreDeCarpeta", "Prefijo-.*"]}')
        return list(DESACTIVAR)
    try:
        datos = json.loads(LOCAL.read_text(encoding="utf-8"))
        lista = datos["desactivar"]
        if not (isinstance(lista, list) and all(isinstance(x, str) and x for x in lista)):
            raise ValueError("'desactivar' debe ser una lista de textos")
        for x in lista:
            re.compile(x)
    except (OSError, ValueError, KeyError, TypeError, re.error) as e:
        print(f"{LOCAL.relative_to(RAIZ)} esta mal escrito ({e}). "
              'Debe ser {"desactivar": ["NombreDeCarpeta", "Prefijo-.*"]}.')
        return None
    print(f"- lista de addons a desactivar: {LOCAL.relative_to(RAIZ)} ({len(lista)} patrones)")
    return lista


def toc_de(carpeta: pathlib.Path) -> str:
    for toc in sorted(carpeta.glob("*.toc")):
        try:
            return toc.read_text(encoding="utf-8", errors="replace")
        except OSError:
            pass
    return ""


def es_de_alfa(carpeta: pathlib.Path) -> bool:
    """Una carpeta de Alfa de cualquier versión (las viejas del motor decían «Author: Alfa»)."""
    if not (carpeta.name == "Alfa" or carpeta.name.startswith("Alfa_")):
        return False
    m = re.search(r"^##\s*Author:\s*(.+)$", toc_de(carpeta), re.M)
    autor = (m.group(1) if m else "").lower()
    return "alfa" in autor or "toxic" in autor or "jaur" in autor


def sobrantes(dist: pathlib.Path, addons: pathlib.Path) -> list[pathlib.Path]:
    """Las carpetas de Alfa instaladas que el build ya no trae."""
    if not addons.is_dir():
        return []
    nuevas = {c.name for c in dist.iterdir() if c.is_dir()}
    return sorted(d for d in addons.iterdir() if d.is_dir() and d.name not in nuevas and es_de_alfa(d))


def respaldar_carpetas(carpetas: list[pathlib.Path], destino: pathlib.Path) -> None:
    destino.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(destino, "w", zipfile.ZIP_DEFLATED) as z:
        for c in carpetas:
            for f in c.rglob("*"):
                if f.is_file():
                    z.write(f, f.relative_to(c.parent))


def quitar_viejas(dist: pathlib.Path, addons: pathlib.Path, zip_destino: pathlib.Path, aplicar: bool = True) -> list[pathlib.Path]:
    """Las carpetas viejas de Alfa en AddOns (sobrantes): con aplicar, primero las
    respalda en zip_destino y luego las borra. -> las que encontró.
    (1.5.0: aparte de main para que tools/serie150.py la pruebe sin instalar nada.)"""
    viejas = sobrantes(dist, addons)
    if viejas and aplicar:
        respaldar_carpetas(viejas, zip_destino)
        for v in viejas:
            shutil.rmtree(v)
    return viejas


def juego_abierto() -> bool:
    salida = subprocess.run(["tasklist", "/FI", "IMAGENAME eq Wow.exe"],
                            capture_output=True, check=True).stdout
    return b"wow.exe" in salida.lower()  # (en bytes: el aviso de Windows trae acentos que con -X utf8 no se leen)


def main() -> int:
    aplicar = "--aplicar" in sys.argv
    hacer = (lambda *_: None) if not aplicar else (lambda fn, *a: fn(*a))
    dist = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
    if not dist.is_absolute():
        dist = RAIZ / dist
    if not (dist / "Alfa").is_dir():
        print("Falta dist/: corre tools/build.py")
        return 1
    if aplicar and juego_abierto():
        print("WoW esta abierto: cierralo y vuelve a correr esto.")
        return 1
    print("APLICANDO" if aplicar else "SIMULACION (nada cambia; usa --aplicar)")
    patrones = desactivar()
    if patrones is None:
        return 1

    fecha = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    respaldo = RAIZ / "respaldos" / f"WTF-{fecha}.zip"
    print(f"- respaldo de WTF en {respaldo}")
    if aplicar:
        respaldo.parent.mkdir(exist_ok=True)
        with zipfile.ZipFile(respaldo, "w", zipfile.ZIP_DEFLATED) as z:
            for p in WTF.rglob("*"):
                if p.is_file():
                    z.write(p, p.relative_to(WTF.parent))

    # 1.8.2 (mejora 2): lo que va al juego, con los archivos de cada addon juntos (al entrar, cada archivo cuesta ~6 ms)
    fuente, cuenta = juntar.para_el_juego(dist)
    if cuenta:
        print(f"- archivos de código juntos: {sum(a for a, _ in cuenta.values())} -> {sum(d for _, d in cuenta.values())}")
    carpetas = sorted(p for p in fuente.iterdir() if p.is_dir())
    for c in carpetas:
        destino = ADDONS / c.name
        print(f"- copiar {c.name} a AddOns{' (reemplaza)' if destino.exists() else ''}")
        if aplicar:
            if destino.exists():
                shutil.rmtree(destino)
            shutil.copytree(c, destino)

    for viejo in WTF.rglob("SavedVariables/Polestar.lua"):
        nuevo = viejo.with_name("Alfa.lua")
        if nuevo.exists():
            print(f"- ya existe {nuevo.relative_to(WTF)}: se deja como esta")
            continue
        print(f"- pasar ajustes {viejo.relative_to(WTF)} -> Alfa.lua")
        if aplicar:
            texto = viejo.read_bytes().decode("latin-1")
            nuevo.write_bytes(renombrar.cambiar(texto).encode("latin-1"))

    zip_viejas = RAIZ / "respaldos" / f"AddOns-viejas-{fecha}.zip"
    viejas = quitar_viejas(dist, ADDONS, zip_viejas, aplicar)
    if viejas:
        print(f"- quitar {len(viejas)} carpetas viejas de Alfa (respaldo en {zip_viejas}): "
              + ", ".join(v.name for v in viejas))
    nombres = [c.name for c in carpetas]
    instalados = [p.name for p in ADDONS.iterdir() if p.is_dir()]
    apagar = []
    if patrones:
        patron = re.compile("^(" + "|".join(patrones) + ")$")
        apagar = [n for n in instalados if patron.match(n)]
    for lista in WTF.glob("Account/*/*/*/AddOns.txt"):
        lineas = lista.read_text(encoding="utf-8", errors="replace").splitlines()
        estado = {}
        for l in lineas:
            if ":" in l:
                k, v = l.split(":", 1)
                estado[k.strip()] = v.strip()
        for n in nombres:
            estado[n] = "enabled"
        for v in viejas:
            estado.pop(v.name, None)  # (1.5.0) la carpeta ya no está
        for n in apagar:
            estado[n] = "disabled"
        print(f"- {lista.relative_to(WTF)}: activar {len(nombres)} de Alfa, desactivar {len(apagar)}: "
              + ", ".join(apagar))
        if aplicar:
            lista.write_text("".join(f"{k}: {v}\n" for k, v in estado.items()), encoding="utf-8")
    if fuente != dist:
        shutil.rmtree(fuente, ignore_errors=True)
    print("Listo." if aplicar else "Fin de la simulacion.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

"""¿La prueba nueva falla con el código viejo? (1.4.3, mejora 96)

Uso (desde la raíz):
  python -I tools/falla_antes.py prueba_143_x.lua [otra.lua ...]
  python -I tools/falla_antes.py --ref v1.4.2 prueba_143_x.lua    contra otra versión (de fábrica: HEAD)
  python -I tools/falla_antes.py --ver prueba_143_x.lua           enseña toda la salida de la escena vieja

Regla de la casa (memoria «pruebas que fallan primero»): cada arreglo de un
bug va con una prueba que FALLA con el código de antes y pasa con el de ahora.
Esto lo confirma sin tocar tu carpeta de trabajo (nada de git stash ni
checkout): saca `src/`, `motor/`, `marca/`, `vendor/` y las herramientas de
construcción de `git archive <ref>` a una carpeta temporal, construye ahí (el
motor de Polestar, `upstream/`, se usa por un enlace, sin copiarlo) y corre la
escena de AHORA (tools/banco/<escena>) con ese build viejo.

Dice, por escena:
  «sí falla con <ref>»   bien: la prueba atrapa el error que arreglaste;
  «NO falla con <ref>»   la prueba no prueba el arreglo (o el error no era ése).
Termina con 1 si alguna NO falla con el código viejo (o si no se pudo construir).
La escena con el código de ahora se corre aparte con tools/escena.py.
"""
import io
import os
import pathlib
import shutil
import subprocess
import sys
import tarfile
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402

DE_GIT = ["src", "motor", "marca", "vendor", "tools/alfa.json", "LICENSE"]
# Las herramientas de construcción. parches.py, diferir.py, tramos.py y motor.py (y upstream/) solo
# los traen las versiones de antes de la 1.5.0, que se armaban desde Polestar: se sacan si esa
# versión los tiene (sacar() pregunta a git), y el enlace a upstream/ solo si está en disco.
HERRAMIENTAS = ["build.py", "renombrar.py", "sangrado.py", "ingles.py", "parches.py", "diferir.py", "tramos.py", "motor.py"]


def sacar(ref: str, destino: pathlib.Path) -> None:
    rutas = DE_GIT + ["tools/" + h for h in HERRAMIENTAS]
    existen = []
    for r in rutas:
        ok = subprocess.run(["git", "cat-file", "-e", f"{ref}:{r}"], cwd=RAIZ, capture_output=True).returncode == 0
        if ok:
            existen.append(r)
    datos = subprocess.run(["git", "archive", "--format=tar", ref, *existen], cwd=RAIZ, capture_output=True, check=True).stdout
    with tarfile.open(fileobj=io.BytesIO(datos)) as t:
        if hasattr(tarfile, "data_filter"):
            t.extractall(destino, filter="data")
        else:
            t.extractall(destino)


def enlazar(origen: pathlib.Path, enlace: pathlib.Path) -> None:
    """Un enlace a la carpeta (unión en Windows: no pide permisos)."""
    if os.name == "nt":
        subprocess.run(["cmd", "/c", "mklink", "/J", str(enlace), str(origen)], capture_output=True, check=True)
    else:
        enlace.symlink_to(origen, target_is_directory=True)


def construir(ref: str, carpeta: pathlib.Path) -> tuple:
    """-> (dist, salida del build) o (None, salida) si no se pudo."""
    sacar(ref, carpeta)
    if (RAIZ / "upstream").is_dir():
        enlazar(RAIZ / "upstream", carpeta / "upstream")
    dist = carpeta / "dist"
    r = subprocess.run([sys.executable, "-I", str(carpeta / "tools" / "build.py")], cwd=carpeta, capture_output=True,
                       text=True, encoding="utf-8", errors="replace",
                       env={**os.environ, "ALFA_DIST": str(dist), "PYTHONIOENCODING": "utf-8"})
    salida = (r.stdout or "") + (r.stderr or "")
    return (dist if r.returncode == 0 and (dist / "Alfa").is_dir() else None), salida


def limpiar(carpeta: pathlib.Path) -> None:
    enlace = carpeta / "upstream"
    # Primero el enlace, solo (rmtree no debe entrar a upstream/ de verdad).
    if enlace.exists() or os.path.lexists(enlace):
        try:
            os.rmdir(enlace) if os.name == "nt" else enlace.unlink()
        except OSError:
            subprocess.run(["cmd", "/c", "rmdir", str(enlace)], capture_output=True)
    if not os.path.lexists(enlace):
        shutil.rmtree(carpeta, ignore_errors=True)
    else:
        print(f"AVISO: no pude quitar el enlace {enlace}; borra la carpeta {carpeta} a mano (sin entrar al enlace)")


def fallas(salida: list) -> list:
    return [l for l in salida if l.startswith(("ERROR", "FALLA EN", "CORTADO", "SALE", "PRUEBA CORTADA", "lupa.lua51.LuaError"))]


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    ref = "HEAD"
    if "--ref" in args:
        i = args.index("--ref")
        ref = args[i + 1]
        del args[i:i + 2]
    ver = "--ver" in args
    escenas = [a for a in args if not a.startswith("--")]
    if not escenas:
        print(__doc__)
        return 1
    for e in escenas:
        if not (RAIZ / "tools" / "banco" / e).exists():
            print(f"No existe tools/banco/{e}")
            return 1
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_antes_"))
    malo = False
    try:
        print(f"Construyendo el código de {ref} en {carpeta} ...")
        dist, salida_build = construir(ref, carpeta)
        if not dist:
            print(salida_build[-3000:])
            print(f"FALLA ANTES: no se pudo construir {ref}")
            return 1
        print(salida_build.strip().splitlines()[-1] if salida_build.strip() else "")
        prueba.DIST = dist
        for escena in escenas:
            # Las capturas de la escena vieja, aparte (no pisan las de tools/banco).
            salida, cortado = prueba.correr(escena, {"BANCO_CAPTURAS": str(carpeta / "capturas")})
            if cortado:
                salida.append(f"PRUEBA CORTADA: {cortado}")
            f = fallas(salida)
            if ver:
                print("--", escena, f"(código de {ref})")
                for l in salida:
                    print(l)
            if f:
                print(f"FALLA ANTES: {escena}: sí falla con {ref} ({len(f)} líneas); bien, la prueba atrapa el error")
                for l in f[:6]:
                    print("    " + l[:220])
            else:
                print(f"FALLA ANTES: {escena}: NO falla con {ref}: la prueba no prueba el arreglo")
                malo = True
    finally:
        prueba.DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
        limpiar(carpeta)
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())

"""1.5.9 (guías): genera las guías EN UNA CARPETA TEMPORAL (no toca src/) y las pone en dist159-guias/ (la carpeta
de build de este equipo), con la versión en sus .toc como lo hace tools/build.py. Sirve para probar en el banco
unas guías candidatas sin regenerar src/ (eso se hace una sola vez, al final).

El destino es fijo: lo único que puede borrar son las carpetas dist159-guias/Alfa_Guias* (se comprueba cada una);
nunca src/, nunca otra carpeta de build y nunca nada fuera del proyecto.

Uso (antes: ALFA_DIST=dist159-guias python -I tools/build.py):
  python -I docs/notas-1.5.9/guias/poner_guias.py [--set NOMBRE=VALOR ...] [--d2] [--src CARPETA]
  --src CARPETA   pone las de esa carpeta (ya generadas) en vez de generarlas
"""
import json
import pathlib
import re
import shutil
import sys
import tempfile

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
DESTINO = RAIZ / "dist159-guias"
NOMBRE = re.compile(r"^Alfa_Guias(_(Alianza|Horda)_[123])?$")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402


def enlace(p: pathlib.Path) -> bool:
    """¿Es un enlace o una unión de Windows? (borrar por ella borraría lo de otro lado)"""
    return p.is_symlink() or (hasattr(p, "is_junction") and p.is_junction())


def quitar(p: pathlib.Path):
    """Borra una carpeta de guías de DESTINO; cualquier otra cosa es un error (y no borra nada)."""
    real = p.resolve()
    bien = (DESTINO.name == "dist159-guias" and not enlace(DESTINO) and not enlace(p) and p.is_dir()
            and NOMBRE.match(p.name) and real.parent == DESTINO.resolve() and DESTINO.resolve().parent == RAIZ
            and (RAIZ / "src").resolve() not in (real, *real.parents))
    if not bien:
        raise SystemExit(f"no borro {p} (solo dist159-guias/Alfa_Guias*)")
    shutil.rmtree(real)


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    if not DESTINO.is_dir() or enlace(DESTINO):
        raise SystemExit(f"falta {DESTINO}: arma antes con ALFA_DIST=dist159-guias python -I tools/build.py")
    i, origen, con_d2 = 0, None, False
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        elif args[i] == "--src":
            origen = pathlib.Path(args[i + 1]).resolve()
            i += 1
        elif args[i] == "--d2":
            con_d2 = True
        else:
            raise SystemExit(f"no entiendo {args[i]} (el destino es siempre {DESTINO.name}/)")
        i += 1
    if origen is None:
        origen = pathlib.Path(tempfile.mkdtemp(prefix="guias_src_"))
        (origen / "Alfa_Datos").mkdir()
        for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
            shutil.copyfile(G.SRC / "Alfa_Datos" / lic, origen / "Alfa_Datos" / lic)
        # (escribir_todo quita lo generado antes de G.SRC: aquí, la carpeta temporal recién creada)
        G.SRC, G.CATALOGO = origen, origen / "Alfa_Guias"
        w = G.Mundo()
        G.escribir_todo(G.rutas(w, None, G.pasada_d2() if con_d2 else None))
        ps = G.revisar(w)
        print(f"generadas en {origen}; GUIAS: {len(ps)} problemas", *ps[:10], sep="\n")
    nuevas = [c for c in sorted(origen.glob("Alfa_Guias*")) if c.is_dir() and NOMBRE.match(c.name)]
    if len(nuevas) != 7:
        raise SystemExit(f"en {origen} hay {len(nuevas)} carpetas de guías (esperaba 7): no toco {DESTINO.name}/")
    version = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))["version"]
    for vieja in sorted(DESTINO.glob("Alfa_Guias*")):
        quitar(vieja)
    for carpeta in nuevas:
        shutil.copytree(carpeta, DESTINO / carpeta.name)
        for toc in (DESTINO / carpeta.name).glob("*.toc"):
            toc.write_bytes(toc.read_bytes().replace(b"## Version: dev", f"## Version: {version}".encode()))
    print(f"guías puestas en {DESTINO.name}/ (versión {version}) desde {origen}")


if __name__ == "__main__":
    main()

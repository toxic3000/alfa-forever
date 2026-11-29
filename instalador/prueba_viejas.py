"""Prueba del instalador (1.5.0): al actualizar desde una versión de antes, quita las
carpetas que Alfa armaba desde Polestar (Alfa_Codex, Alfa_Guides..., «Author: Alfa»),
con una copia antes, y no toca ningún otro addon ni las carpetas de Alfa de ahora.

Uso:  python -I instalador/prueba_viejas.py      (sale con 1 si algo falla)
Todo pasa en una carpeta temporal: ni el juego ni WTF se tocan.
"""
import os
import pathlib
import sys
import tempfile
import zipfile

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))

fallas = []


def revisar(cond, que):
    print(("ok   " if cond else "FALLA ") + que)
    if not cond:
        fallas.append(que)


def carpeta(addons: pathlib.Path, nombre: str, autor: str, extra: str = "") -> None:
    d = addons / nombre
    d.mkdir(parents=True)
    (d / f"{nombre}.toc").write_text(f"## Interface: 16001\n## Title: {nombre}\n## Author: {autor}\n## Version: 1.4.9\n{extra}x.lua\n",
                                     encoding="utf-8")
    (d / "x.lua").write_text("-- viejo\n", encoding="utf-8")


def main() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        os.environ["LOCALAPPDATA"] = str(tmp / "local")
        import instalador as I
        forever = tmp / "_forever_"
        addons = forever / "Interface" / "AddOns"
        # Lo que hay instalado: Alfa 1.4.9 completo (con las carpetas del motor) y dos addons ajenos.
        for n in ("Alfa", "Alfa_Nucleo", "Alfa_Rutas"):
            carpeta(addons, n, "toxic3000 - La Jauria")
        viejas = ["Alfa_Codex", "Alfa_Codex_Mundo", "Alfa_Guides", "Alfa_Guides_Horde_Pasos1", "Alfa_Nav",
                  "Alfa_Nav_EK", "Alfa_QuestDB", "Alfa_ItemDB", "Alfa_esMX", "Alfa_deDE"]
        for n in viejas:
            carpeta(addons, n, "Alfa" if n != "Alfa_Nav_EK" else "Alfa; walking maps: Leffe's navigation maps")
        carpeta(addons, "Alfa_Ajeno", "Otra persona")  # se llama parecido, pero no es de Alfa
        carpeta(addons, "TomTom", "Otra persona")
        # El zip de la 1.5.0: Alfa, sus módulos y los paquetes nuevos.
        zip_path = tmp / "Alfa-1.5.0.zip"
        with zipfile.ZipFile(zip_path, "w") as z:
            for n in ("Alfa", "Alfa_Nucleo", "Alfa_Rutas", "Alfa_Datos", "Alfa_Textos_deDE"):
                z.writestr(f"{n}/{n}.toc", f"## Interface: 16001\n## Author: toxic3000 - La Jauria\n## Version: 1.5.0\nx.lua\n")
                z.writestr(f"{n}/x.lua", "-- nuevo\n")
        n = I.instalar(zip_path, forever, lambda *a: None)
        revisar(n == 5, f"se instalaron las 5 carpetas del zip ({n})")
        hay = {d.name for d in addons.iterdir() if d.is_dir()}
        for v in viejas:
            revisar(v not in hay, f"{v} (de antes de la 1.5.0) se quitó")
        revisar("Alfa_Ajeno" in hay and "TomTom" in hay, "los addons ajenos siguen ahí")
        revisar((addons / "Alfa" / "x.lua").read_text(encoding="utf-8") == "-- nuevo\n", "Alfa quedó con la versión nueva")
        respaldos = sorted((tmp / "local" / "AlfaInstalador" / "respaldos").glob("AddOns-viejas-*.zip"))
        revisar(len(respaldos) == 1, f"hay una copia de lo que se quitó ({len(respaldos)})")
        if respaldos:
            with zipfile.ZipFile(respaldos[0]) as z:
                dentro = {m.split("/")[0] for m in z.namelist()}
            revisar(set(viejas) <= dentro, "la copia trae todas las carpetas quitadas")
            revisar("Alfa" not in dentro and "TomTom" not in dentro, "la copia no trae lo que no se quitó")
        # Otra vez (ya sin viejas): nada que respaldar.
        I.instalar(zip_path, forever, lambda *a: None)
        respaldos = sorted((tmp / "local" / "AlfaInstalador" / "respaldos").glob("AddOns-viejas-*.zip"))
        revisar(len(respaldos) == 1, "instalar otra vez sin carpetas viejas no hace otra copia")
    print("PRUEBA VIEJAS:", "todo bien" if not fallas else f"{len(fallas)} fallas")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())

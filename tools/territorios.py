"""Alfa - Mundo: las máscaras del territorio de cada zona, de los mapas que Alfa midió (1.5.0).

Uso (después de /alfa mapas en el juego y `.venv/Scripts/python -I tools/mapas.py`):
  python -I tools/territorios.py          escribe src/Alfa_Mundo/Media/Territorios/<zona>.tga
                                          y src/Alfa_Mundo/Territorios.lua (la lista)
  python -I tools/territorios.py --ver    solo dice qué haría

El arte base de una zona es un rectángulo que se encima con sus vecinas. Para
pintarlo solo sobre su tierra («Más detalle al acercar el mapa», Lienzo.lua) hace
falta su forma: aquí sale de la rejilla que mide Alfa en el juego (tools/mapas.json:
de cada continente, qué zona dice el juego en cada una de sus 400 x 400 casillas;
C_Map.GetMapInfoAtPosition). Por zona: las casillas que son suyas dentro de su
rectángulo, estiradas a LADO x LADO texeles y difuminadas en la orilla (BORDE).
Blanco con alfa (y el mismo valor en el color). Todo es obra de Alfa: ni arte del
juego ni de nadie, solo lo que el juego contestó.

Las ciudades no van: su mapa se pinta con una orilla redonda propia
(Media/Borde/borde-ciudad.tga, tools/bordes.py).
Sin tools/mapas.json la lista queda vacía y el mapa de Alfa dibuja el arte de
siempre (el del continente entre zona y zona).
"""
from __future__ import annotations

import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
MAPAS = RAIZ / "tools" / "mapas.json"
DESTINO = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Territorios"
LISTA = RAIZ / "src" / "Alfa_Mundo" / "Territorios.lua"
LADO = 256      # texeles de cada máscara
BORDE = 3.0     # texeles de difuminado (desenfoque de la orilla)
CONTINENTE, ZONA = 2, 3
# Las ciudades no llevan máscara (Lienzo.lua las pinta con su orilla redonda antes de mirarla).
# Las seis capitales, por su uiMapID del cliente clásico (los números del juego, no datos de nadie):
# Ventormenta 1453, Orgrimmar 1454, Forjaz 1455, Cima del Trueno 1456, Darnassus 1457 y
# Entrañas 1458. Además, todo mapa que tools/mapas.json marque `ciudad = true` (el juego lo dice
# con C_Map.IsCityMap al medir con /alfa mapas): así salen solas las ciudades propias de Forever.
CIUDADES = {1453, 1454, 1455, 1456, 1457, 1458}
CABECERA = ("-- Alfa - Mundo: armado por tools/territorios.py con los mapas que Alfa midió en el juego\n"
            "-- (/alfa mapas). No se edita a mano. Las zonas con máscara de su territorio\n"
            "-- (Media/Territorios/<zona>.tga) para «Más detalle al acercar el mapa» (Lienzo.lua).\n"
            "local _, M = ...\n")


def filas_de(texto: str, lado: int) -> list:
    """Una fila «zona*veces,...» -> lista de lado zonas."""
    out = []
    for parte in texto.split(","):
        if "*" in parte:
            z, n = parte.split("*")
            out.extend([int(z)] * int(n))
    return (out + [0] * lado)[:lado]


def escribir_lista(ids) -> None:
    cuerpo = ", ".join(str(i) for i in sorted(ids))
    LISTA.write_bytes((CABECERA + "M.TERRITORIOS = { " + cuerpo + (" " if cuerpo else "") + "}\n").encode("utf-8"))


def main() -> int:
    ver = "--ver" in sys.argv
    if not MAPAS.exists():
        print("Falta tools/mapas.json: en el juego escribe /alfa mapas, sal (o /reload) y corre "
              ".venv/Scripts/python -I tools/mapas.py. La lista queda vacía (el mapa sigue completo).")
        if not ver and not LISTA.exists():
            escribir_lista([])
        return 1
    from PIL import Image, ImageFilter
    d = json.loads(MAPAS.read_text(encoding="utf-8"))
    marcos = {int(k): v for k, v in d["marcos"].items()}
    rejillas = {int(k): v for k, v in (d.get("rejilla") or {}).items()}
    lado = int(d.get("lado") or 400)
    hechas = []
    for cont, filas in rejillas.items():
        mc = marcos.get(cont)
        if not mc:
            continue
        grid = [filas_de(filas[j] if j < len(filas) else "", lado) for j in range(lado)]
        ancho_c, alto_c = mc["left"] - mc["right"], mc["top"] - mc["bottom"]
        for z, m in marcos.items():
            if m.get("tipo") != ZONA or m.get("padre") != cont or m.get("c") != mc.get("c"):
                continue
            if z in CIUDADES or m.get("ciudad") is True:
                continue
            # El rectángulo de la zona en el continente (0..1).
            x0, x1 = (mc["left"] - m["left"]) / ancho_c, (mc["left"] - m["right"]) / ancho_c
            y0, y1 = (mc["top"] - m["top"]) / alto_c, (mc["top"] - m["bottom"]) / alto_c
            if not (0 <= x0 < x1 <= 1.001 and 0 <= y0 < y1 <= 1.001):
                continue
            im = Image.new("L", (LADO, LADO), 0)
            px = im.load()
            suyas = 0
            for j in range(LADO):
                gy = min(lado - 1, int((y0 + (j + 0.5) / LADO * (y1 - y0)) * lado))
                for i in range(LADO):
                    gx = min(lado - 1, int((x0 + (i + 0.5) / LADO * (x1 - x0)) * lado))
                    if grid[gy][gx] == z:
                        px[i, j] = 255
                        suyas += 1
            if suyas < LADO * LADO * 0.05:
                continue  # casi nada suyo (una ciudad, un mapa raro): sin máscara
            im = im.filter(ImageFilter.GaussianBlur(BORDE))
            hechas.append(z)
            if not ver:
                DESTINO.mkdir(parents=True, exist_ok=True)
                rgba = Image.merge("RGBA", (im, im, im, im))
                rgba.save(DESTINO / f"{z}.tga")
    print(f"{len(hechas)} zonas con su máscara de territorio")
    if not ver and DESTINO.is_dir():
        for viejo in DESTINO.glob("*.tga"):
            if viejo.stem.isdigit() and int(viejo.stem) not in hechas:
                viejo.unlink()
                print(f"Quitada {viejo.name} (ya no lleva máscara)")
    if not ver:
        escribir_lista(hechas)
        print(f"Escrito {LISTA.relative_to(RAIZ).as_posix()} y {DESTINO.relative_to(RAIZ).as_posix()}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())

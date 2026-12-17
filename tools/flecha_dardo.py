"""La flecha de fábrica de la 1.8.0: el dardo con la huella de Lya (toxic3000 / La Jauría). GPL-3.0.

Uso (desde la raíz del proyecto):
  .venv/Scripts/python -I tools/flecha_dardo.py [carpeta_vista_previa]

Toxic eligió el 16/12 el «dardo con huella» en el acabado B (la ilustración lisa, la misma familia
que la Lya nueva). La forma y el acabado son los de tools/lya_hd.py (forma_dardo, flecha); aquí
solo se escriben las dos texturas que carga el juego, en motor/Alfa/Media/Nav/:

  dardo-lya.tga         lo que se tiñe (gris con transparencia): el dardo facetado y su halo
                        suave. Nav/Arrow.lua lo pinta con el color de la flecha: verde de lejos y
                        turquesa al llegar (arrow y arrowNear del tema).
  dardo-lya-huella.tga  lo fijo, con sus colores: la huella negra de Lya sobre el dardo y el
                        contorno oscuro que la separa del terreno.

Las dos de 128 x 128, la punta hacia arriba y centradas en el lienzo (Arrow.lua las gira con
SetRotation alrededor del centro). Al armar, tools/sangrado.py les sangra la orilla (Media/Nav).
Con una carpeta deja ahí dardo-lya-vista.png: la flecha en tres rumbos, de lejos y al llegar,
sobre pasto, nieve y el grafito de Alfa.
"""
import pathlib
import sys

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lya_hd as H  # noqa: E402

SALIDA = H.MEDIA_NAV
TINTE, FIJO = "dardo-lya.tga", "dardo-lya-huella.tga"
# Los colores de fábrica de la flecha en el tema de Alfa (Kit/Tokens.lua: arrow = el acento, arrowNear = éxito).
LEJOS, CERCA = (139, 224, 78), (107, 217, 153)


def texturas():
    """-> (tinte, fijo) de 128 x 128."""
    fijo, tinte = H.flecha("dardo", "B")
    assert fijo.size == tinte.size == (H.LADO, H.LADO), (fijo.size, tinte.size)
    return tinte, fijo


def vista(tinte, fijo, carpeta):
    carpeta.mkdir(parents=True, exist_ok=True)
    fondos = [(74, 104, 52), (214, 222, 230), (22, 28, 25)]
    rumbos = [0, 35, 200]
    z = 3
    celda = 64 * z
    hoja = Image.new("RGB", (celda * len(rumbos) * 2, celda * len(fondos)), (0, 0, 0))
    for j, fondo in enumerate(fondos):
        for i, (color, ang) in enumerate([(c, a) for c in (LEJOS, CERCA) for a in rumbos]):
            disco = H.flecha_en_pantalla((fijo, tinte), ang, color=color)
            c = Image.new("RGBA", (64, 64), fondo + (255,))
            c.alpha_composite(disco)
            hoja.paste(c.convert("RGB").resize((celda, celda), Image.LANCZOS), (i * celda, j * celda))
    destino = carpeta / "dardo-lya-vista.png"
    hoja.save(destino)
    print("vista:", destino)


def main():
    tinte, fijo = texturas()
    SALIDA.mkdir(parents=True, exist_ok=True)
    tinte.save(SALIDA / TINTE)
    fijo.save(SALIDA / FIJO)
    print("flecha:", SALIDA / TINTE, "y", FIJO, tinte.size)
    if len(sys.argv) > 1:
        vista(tinte, fijo, pathlib.Path(sys.argv[1]))
    return 0


if __name__ == "__main__":
    sys.exit(main())

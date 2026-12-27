"""Texturas propias de las comodidades (1.5.0), dibujadas por Alfa.

Uso:  python -I tools/comodidades_texturas.py

Escribe en src/Alfa_Comodidades/Media/ unas formas blancas (se tiñen en el
juego con SetVertexColor, del color del estilo):
  com-anillo.tga   aro (la marca del vuelo y su onda)
  com-bajar.tga    flecha hacia abajo (sobre el maestro de vuelo marcado)
  com-subir.tga    flecha hacia arriba (mejora de equipo: recompensas y bolsas)
  com-moneda.tga   moneda (la recompensa que más vale)
  com-mira.tga     mira (el botón de blanco y el de raros)
  com-brillo.tga   brillo suave redondo (detrás de un botón)
  cursor-aro.tga   aro delgado (el círculo del cursor y sus dos aros: Cursor.lua)
  com-infinito.tga el ∞ de las misiones nuevas de Forever (MisionesDatos.lua)
Nada copiado: son formas geométricas con borde suavizado (4x4 muestras por píxel).
"""
import math
import pathlib
import struct

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "src" / "Alfa_Comodidades" / "Media"


def tga(nombre, tam, alfa):
    """alfa(x, y) -> 0..1 con x, y en -1..1 (centro del píxel)."""
    filas = []
    sub = 4
    for py in range(tam):
        fila = bytearray()
        for px in range(tam):
            a = 0.0
            for sy in range(sub):
                for sx in range(sub):
                    x = ((px + (sx + 0.5) / sub) / tam) * 2 - 1
                    y = 1 - ((py + (sy + 0.5) / sub) / tam) * 2
                    a += max(0.0, min(1.0, alfa(x, y)))
            a /= sub * sub
            fila += bytes((255, 255, 255, int(round(a * 255))))
        filas.append(bytes(fila))
    cab = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, tam, tam, 32, 8 | 0x20)
    (SALIDA / nombre).write_bytes(cab + b"".join(filas))


def dentro_poligono(x, y, puntos):
    c = False
    n = len(puntos)
    for i in range(n):
        x1, y1 = puntos[i]
        x2, y2 = puntos[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return 1.0 if c else 0.0


FLECHA = [(0.0, 0.86), (0.72, 0.1), (0.3, 0.1), (0.3, -0.82), (-0.3, -0.82), (-0.3, 0.1), (-0.72, 0.1)]


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    tga("com-anillo.tga", 64, lambda x, y: 1.0 if 0.72 <= math.hypot(x, y) <= 0.92 else 0.0)
    tga("cursor-aro.tga", 128, lambda x, y: 1.0 if 0.84 <= math.hypot(x, y) <= 0.97 else 0.0)
    tga("com-subir.tga", 32, lambda x, y: dentro_poligono(x, y, FLECHA))
    tga("com-bajar.tga", 32, lambda x, y: dentro_poligono(x, -y, FLECHA))

    def moneda(x, y):
        r = math.hypot(x, y)
        if r > 0.86:
            return 0.0
        return 0.55 if 0.56 < r < 0.68 else 1.0

    tga("com-moneda.tga", 32, moneda)

    def mira(x, y):
        r = math.hypot(x, y)
        aro = 0.62 <= r <= 0.78
        cruz = (abs(x) <= 0.07 and 0.28 <= abs(y) <= 0.95) or (abs(y) <= 0.07 and 0.28 <= abs(x) <= 0.95)
        punto = r <= 0.12
        return 1.0 if (aro or cruz or punto) else 0.0

    tga("com-mira.tga", 64, mira)
    tga("com-brillo.tga", 64, lambda x, y: max(0.0, 1 - math.hypot(x, y)) ** 2)

    # 1.5.0 (oleada 3): el ∞ de las misiones nuevas de Forever. Una lemniscata
    # (x² + y²)² = a²(x² − y²) con trazo parejo: la distancia a la curva se
    # aproxima con |f| / |∇f|. Cabe en la franja del medio (se recorta 32x16).
    def infinito(x, y):
        a = 0.86
        r2 = x * x + y * y
        f = r2 * r2 - a * a * (x * x - y * y)
        gx = 4 * x * r2 - 2 * a * a * x
        gy = 4 * y * r2 + 2 * a * a * y
        g = math.hypot(gx, gy)
        d = abs(f) / g if g > 1e-6 else 0.0
        return max(0.0, min(1.0, (0.11 - d) / 0.03))

    tga("com-infinito.tga", 32, infinito)
    print("texturas en", SALIDA.relative_to(RAIZ).as_posix())


if __name__ == "__main__":
    main()

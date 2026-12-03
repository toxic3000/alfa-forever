"""Corre una escena del banco sin el tope de 300 s de prueba.py (solo para el análisis del caso).

Uso: ALFA_DIST=dist158-caso python -I docs/notas-1.5.8/caso/correr.py analisis158_caso_cocina.lua [NOMBRE=valor ...]
"""
import os
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402

prueba.TOPE_S = 3600


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    escena = sys.argv[1]
    entorno = {}
    for a in sys.argv[2:]:
        k, _, v = a.partition("=")
        entorno[k] = v
    salida, cortado = prueba.correr(escena, entorno)
    for l in salida:
        print(l)
    if cortado:
        print("CORTADA:", cortado)
    return 0


if __name__ == "__main__":
    sys.exit(main())

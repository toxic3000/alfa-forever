"""Corre una escena de análisis del banco con más tiempo que escena.py (300 s) y variables de entorno.

Uso: ALFA_DIST=dist158-envivo python -I docs/notas-1.5.8/envivo/correr.py escena.lua [NOMBRE=valor ...]
"""
import os
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402

prueba.TOPE_S = 1500
sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
escena = sys.argv[1]
entorno = dict(a.split("=", 1) for a in sys.argv[2:])
salida, cortado = prueba.correr(escena, entorno)
for l in salida:
    print(l)
if cortado:
    print("CORTADA:", cortado)

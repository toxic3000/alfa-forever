"""Tablas del juego instalado (solo leer, con tools/casc.py; nada se guarda): TaxiNodes y UiMapAssignment."""
import sys, pathlib
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import casc

def tabla(nombre, fid=None):
    c = casc.Casc()
    if fid:
        casc.TABLAS[nombre] = fid
    return {str(k): v for k, v in casc.tabla_completa(c, nombre).items()}

def taxi_nodes():
    return tabla("TaxiNodes")

def asignaciones():
    return tabla("UiMapAssignment", 1957219)  # (FileDataID de este cliente; el hash de su nombre lo confirma)

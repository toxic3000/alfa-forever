"""Botones sin nombre y vacíos sin salida de prueba_botones.lua (1.4.8, U70 y U71).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/botones.py             corre prueba_botones.lua y dice qué hay de nuevo
  python -I tools/botones.py --aceptar   guarda lo de ahora en tools/botones.json

prueba_botones.lua clica cada botón de cada página y anota dos cosas que el
jugador no puede resolver solo:
  * SIN NOMBRE: un botón de solo ícono, sin texto a la vista ni globo al pasar
    el ratón (no se sabe qué hace);
  * VACÍO SIN SALIDA: un vacío del Kit (K.Vacio) sin botón para seguir (y sin
    `sinSalida = true`, que dice que es una buena noticia y no hace falta).
Cada uno con una clave estable («archivo | ícono» o el título del vacío; sin la página,
que cambia con el orden en que la recorrida llega a cada botón).
Como trampas.json: lo que ya estaba (otros paquetes lo están arreglando) no
falla; uno nuevo sí. Al arreglar uno, `--aceptar` lo quita de la lista.
tools/prueba.py llama a lineas_para_prueba() con la salida de la escena.
"""
from __future__ import annotations

import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
LISTA = RAIZ / "tools" / "botones.json"
ESCENA = "prueba_botones.lua"
MARCAS = {"BOTON_SIN_NOMBRE": "sin nombre", "VACIO_SIN_SALIDA": "vacío sin salida"}


def leer(salida: list) -> dict:
    """-> {"sin nombre": [clave, ...], "vacío sin salida": [...]} de la salida de la escena."""
    out = {v: [] for v in MARCAS.values()}
    for linea in salida:
        marca, _, clave = linea.partition("\t")
        if marca in MARCAS and clave:
            out[MARCAS[marca]].append(clave.strip())
    return {k: sorted(set(v)) for k, v in out.items()}


def aceptadas() -> dict:
    if not LISTA.exists():
        return {v: [] for v in MARCAS.values()}
    try:
        d = json.loads(LISTA.read_text(encoding="utf-8"))
    except ValueError:
        return {v: [] for v in MARCAS.values()}
    return {v: list(d.get(v) or []) for v in MARCAS.values()}


def comparar(salida: list) -> tuple[list, int, list]:
    """-> (nuevas "tipo: clave", cuántas de antes siguen, arregladas "tipo: clave")."""
    ahora, antes = leer(salida), aceptadas()
    nuevas, viejas, arregladas = [], 0, []
    for tipo in MARCAS.values():
        a, b = set(antes.get(tipo, ())), set(ahora.get(tipo, ()))
        nuevas += [f"{tipo}: {k}" for k in sorted(b - a)]
        viejas += len(a & b)
        arregladas += [f"{tipo}: {k}" for k in sorted(a - b)]
    return nuevas, viejas, arregladas


def lineas_para_prueba(salida: list) -> list:
    """Las líneas que tools/prueba.py imprime (y un ERROR por cada nueva: falla)."""
    if not any(l.startswith("SIN NOMBRE (") for l in salida):
        return []  # (la escena no llegó al final: ya falla por otro lado)
    nuevas, viejas, arregladas = comparar(salida)
    out = [f"ERROR botones: {m} (nuevo; arréglalo o acéptalo con python -I tools/botones.py --aceptar)" for m in nuevas]
    out.append(f"AVISO BOTONES: {len(nuevas)} nuevos, {viejas} conocidos (tools/botones.json)"
               + (f", {len(arregladas)} ya arreglados (python -I tools/botones.py --aceptar)" if arregladas else ""))
    return out


def guardar(salida: list) -> dict:
    d = leer(salida)
    LISTA.write_bytes((json.dumps(d, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
    return d


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    salida, cortado = prueba.correr(ESCENA)
    if cortado or not any(l.startswith("SIN NOMBRE (") for l in salida):
        print("BOTONES: la escena no terminó", cortado or "")
        return 1
    if "--aceptar" in sys.argv:
        d = guardar(salida)
        print(f"BOTONES: aceptados {sum(len(v) for v in d.values())} en {LISTA.relative_to(RAIZ)}")
        return 0
    nuevas, viejas, arregladas = comparar(salida)
    for m in nuevas:
        print("NUEVO", m)
    for m in arregladas:
        print("ARREGLADO", m)
    print(f"BOTONES: {len(nuevas)} nuevos, {viejas} conocidos, {len(arregladas)} arreglados")
    return 1 if nuevas else 0


if __name__ == "__main__":
    sys.exit(main())

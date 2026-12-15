"""Botones sin nombre, vacíos sin salida y botones mudos de prueba_botones.lua (1.4.8, U70 y U71; 1.5.6, C1).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/botones.py             corre prueba_botones.lua y dice qué hay de nuevo
  python -I tools/botones.py --aceptar   guarda lo de ahora en tools/botones.json

prueba_botones.lua clica cada botón de cada página y anota cuatro cosas que el
jugador no puede resolver solo:
  * SIN NOMBRE: un botón de solo ícono, sin texto a la vista ni globo al pasar
    el ratón (no se sabe qué hace);
  * VACÍO SIN SALIDA: un vacío del Kit (K.Vacio) sin botón para seguir (y sin
    `sinSalida = true`, que dice que es una buena noticia y no hace falta);
  * SIN EFECTO (1.5.6, C1): un botón que no hace nada que se note, ni con el clic
    izquierdo ni como lo usa el jugador (Mayús/Ctrl, clic derecho, arrastrar); lo
    mudo a propósito que la escena reconoce sola (ya elegido, otro clic, se
    arrastra) no llega aquí. «Le di clic y no hizo nada» fue la queja más repetida
    de Toxic: ningún botón mudo nuevo pasa sin que alguien diga por qué;
  * NOMBRE REPETIDO (1.7.9, mejora 69): dos botones a la vista de una página con
    la misma clave de N.Uso (Alfa_Nucleo/Uso.lua): /alfa uso los contaría juntos y
    no se sabría cuál sobra. El nombre propio («bloque · texto») sale solo; si no
    alcanza, `uso = "..."` en el botón o alfaUsoBloque en su bloque. Su clave es
    «página | clave»; uno aceptado lleva su razón, como los mudos.
Cada uno con una clave estable («archivo | ícono», el título del vacío o
«carpeta/archivo | texto» con los números como #; sin la página, que cambia con
el orden en que la recorrida llega a cada botón).
Como trampas.json: lo que ya estaba no falla; uno nuevo sí. Al arreglar uno,
`--aceptar` lo quita de la lista. Los mudos y los repetidos aceptados llevan su razón
({clave: razón}); uno aceptado con --aceptar entra con «(sin revisar)»: escribe
su razón a mano.
tools/prueba.py llama a lineas_para_prueba() con la salida de la escena.
"""
from __future__ import annotations

import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
LISTA = RAIZ / "tools" / "botones.json"
ESCENA = "prueba_botones.lua"
MARCAS = {"BOTON_SIN_NOMBRE": "sin nombre", "VACIO_SIN_SALIDA": "vacío sin salida", "BOTON_SIN_EFECTO": "sin efecto",
          "BOTON_REPETIDO": "nombre repetido"}
CON_RAZON = ("sin efecto", "nombre repetido")
SIN_REVISAR = "(sin revisar)"


def leer(salida: list) -> dict:
    """-> {"sin nombre": [clave, ...], "vacío sin salida": [...], "sin efecto": [...]} de la salida de la escena."""
    out = {v: [] for v in MARCAS.values()}
    for linea in salida:
        marca, _, clave = linea.partition("\t")
        if marca in MARCAS and clave:
            out[MARCAS[marca]].append(clave.strip())
    return {k: sorted(set(v)) for k, v in out.items()}


def _json() -> dict:
    if not LISTA.exists():
        return {}
    try:
        return json.loads(LISTA.read_text(encoding="utf-8"))
    except ValueError:
        return {}


def aceptadas() -> dict:
    """-> {tipo: [clave, ...]} (los mudos traen su razón en el json; aquí solo la clave)."""
    d = _json()
    out = {}
    for v in MARCAS.values():
        x = d.get(v) or []
        out[v] = list(x.keys()) if isinstance(x, dict) else list(x)
    return out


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
    out = [f"ERROR botones: {m} (nuevo; arréglalo o acéptalo con su razón: python -I tools/botones.py --aceptar)" for m in nuevas]
    mudos = len(leer(salida).get("sin efecto", []))
    repetidos = len(leer(salida).get("nombre repetido", []))
    out.append(f"AVISO BOTONES: {len(nuevas)} nuevos, {viejas} conocidos (tools/botones.json), {mudos} mudos con su razón, "
               f"{repetidos} nombres repetidos"
               + (f", {len(arregladas)} ya arreglados (python -I tools/botones.py --aceptar)" if arregladas else ""))
    return out


def guardar(salida: list) -> dict:
    d = leer(salida)
    out = {}
    for tipo, claves in d.items():
        if tipo in CON_RAZON:
            viejo = _json().get(tipo) or {}
            if not isinstance(viejo, dict):
                viejo = {k: SIN_REVISAR for k in viejo}
            out[tipo] = {k: viejo.get(k, SIN_REVISAR) for k in claves}
        else:
            out[tipo] = claves
    LISTA.write_bytes((json.dumps(out, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
    return out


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
        sin = sum(1 for t in CON_RAZON for r in (d.get(t) or {}).values() if r == SIN_REVISAR)
        print(f"BOTONES: aceptados {sum(len(v) for v in d.values())} en {LISTA.relative_to(RAIZ)}"
              + (f" ({sin} sin razón: escríbela en el json)" if sin else ""))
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

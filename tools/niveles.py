"""Alfa - Mundo: el rango de niveles de cada zona, calculado aquí y no en el juego (1.5.0).

Uso (desde la raíz; después de tools/datos.py, que arma src/Alfa_Datos, y de tener
tools/mapas.json, lo que midió /alfa mapas):
  python -I tools/niveles.py          escribe src/Alfa_Mundo/NivelesDatos.lua
  python -I tools/niveles.py --ver    solo dice qué saldría (y las zonas)

Hasta la 1.5.0 el juego lo calculaba la primera vez que algo pedía los niveles de una
zona (Hoy, Rutas, el mapa, al subir de nivel): por cada lugar de cada criatura le
preguntaba al juego en qué zona caía (C_Map.GetMapPosFromWorldPos, ~27 000 veces, y otras
tantas de vuelta para revisar): segundos de trabajo en cada cuenta. Ahora sale de aquí,
con la misma regla de siempre (Alfa_Mundo/Niveles.lua, Nv.DeLista):
  - las criaturas normales (rango 0) sin nada que ofrecer (banderas 0) con nivel, de
    AlfaDatos (src/Alfa_Datos/Pnj.lua: «pnj_info» y sus lugares «pnj»; VMaNGOS y
    CMaNGOS, GPL); cada lugar cuenta una vez con el nivel medio de la criatura;
  - la zona de cada lugar, de la rejilla de tools/mapas.json (qué zona dijo el juego en
    cada una de las 400 x 400 casillas de cada continente): lo que cae en el mar o
    dentro de una mazmorra (otro mapa del mundo) no cuenta;
  - el rango, del 10 % al 90 % de esos niveles, sin los bichitos (más de BICHITOS
    niveles bajo la mediana); con menos de MINIMO lugares, la zona no tiene rango, y
    tampoco si pasa de RANGO_MAX niveles (un santuario) o es una capital.
  - (1.5.0, tercera ronda) cada criatura cuenta solo donde está la mayoría de sus
    lugares (o una zona con al menos la mitad de esos), y las de un solo lugar en todo
    el mundo no cuentan: la rejilla del juego pone algo de Tuercespina en el Bosque del
    Ocaso y los PNJ de eventos subían los techos. Revisado contra los rangos clásicos:
    ninguna zona se aleja más de 3 niveles (prueba_datos.py).
Las zonas que las bases no traen (las propias de Forever) siguen con el del juego
(C_Map.GetMapLevels), en Niveles.lua.

Formato: M.NIVELES_ZONA = { [zona] = { desde, hasta }, ... }. Solo números.
"""
from __future__ import annotations

import collections
import json
import math
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
PNJ = RAIZ / "src" / "Alfa_Datos" / "Pnj.lua"
MAPAS = RAIZ / "tools" / "mapas.json"
SALIDA = RAIZ / "src" / "Alfa_Mundo" / "NivelesDatos.lua"
MINIMO = 8        # lugares: con menos, la zona no tiene rango propio (igual que Niveles.lua)
BICHITOS = 8      # niveles bajo la mediana que ya no cuentan (igual que Niveles.lua)
RANGO_MAX = 25    # niveles: un rango más ancho no es de una zona de caza (igual que Niveles.lua)
SOLOS = 2         # lugares que necesita una criatura para contar (main)
# Las capitales no tienen rango (en ellas no se caza): ni van en la tabla.
CIUDADES = {1453, 1454, 1455, 1456, 1457, 1458}
ZONA = 3
CABECERA = ("-- Alfa - Mundo: armado por tools/niveles.py con los datos de Alfa (src/Alfa_Datos: VMaNGOS,\n"
            "-- GPL-2.0 o posterior, y CMaNGOS Classic-DB, GPL-3.0) y los mapas que Alfa midió en el juego\n"
            "-- (tools/mapas.json); no se edita a mano. Solo números: el rango de niveles de cada zona\n"
            "-- (Niveles.lua lo usa sin calcular nada en el juego).\n"
            "local _, M = ...\n")


def bloques(texto: str) -> dict:
    """D.Agregar("tipo", [[ ... ]]) -> {tipo: {id: campos}}."""
    out = {}
    for tipo, cuerpo in re.findall(r'D\.Agregar\("([a-z_]+)", \[\[\n(.*?)\]\]\)', texto, re.S):
        t = out.setdefault(tipo, {})
        for linea in cuerpo.splitlines():
            if "\t" in linea:
                i, resto = linea.split("\t", 1)
                t[int(i)] = resto
    return out


def num(s, defecto=0):
    try:
        return float(s)
    except (TypeError, ValueError):
        return defecto


def cuantil(lista, total, q):
    meta, suma = total * q, 0
    for nivel, peso in lista:
        suma += peso
        if suma >= meta:
            return nivel
    return lista[-1][0]


def de_lista(lista):
    """Nv.DeLista de Niveles.lua, igual."""
    if not lista:
        return None
    lista = sorted(lista, key=lambda e: e[0])
    total = sum(p for _, p in lista)
    if total < MINIMO:
        return None
    piso = cuantil(lista, total, 0.5) - BICHITOS
    quedan = [e for e in lista if e[0] >= piso]
    resto = sum(p for _, p in quedan)
    if resto < MINIMO:
        return None
    lo, hi = math.floor(cuantil(quedan, resto, 0.1)), math.ceil(cuantil(quedan, resto, 0.9))
    lo = max(1, lo)
    hi = max(hi, lo)
    if hi - lo > RANGO_MAX:
        return None  # (un santuario como el Claro de la Luna: ahí no se caza)
    return lo, hi


def filas_de(texto: str, lado: int) -> list:
    out = []
    for parte in texto.split(","):
        if "*" in parte:
            z, n = parte.split("*")
            out.extend([int(z)] * int(n))
    return (out + [0] * lado)[:lado]


def main() -> int:
    for f in (PNJ, MAPAS):
        if not f.exists():
            print(f"Falta {f.relative_to(RAIZ).as_posix()} (tools/datos.py arma src/Alfa_Datos; /alfa mapas y tools/mapas.py, tools/mapas.json)")
            return 1
    datos = bloques(PNJ.read_text(encoding="utf-8"))
    info, lugares = datos.get("pnj_info", {}), datos.get("pnj", {})
    d = json.loads(MAPAS.read_text(encoding="utf-8"))
    marcos = {int(k): v for k, v in d["marcos"].items()}
    lado = int(d.get("lado") or 400)
    zonas_validas = {k for k, v in marcos.items() if v.get("tipo") == ZONA}
    # Los continentes con su rejilla, por mapa del mundo (c).
    continentes = collections.defaultdict(list)
    for cont, filas in (d.get("rejilla") or {}).items():
        m = marcos.get(int(cont))
        if not m:
            continue
        grid = [filas_de(filas[j] if j < len(filas) else "", lado) for j in range(lado)]
        if not any(v for fila in grid for v in fila):
            continue
        continentes[m["c"]].append((m, grid))

    def zona_de(c, wx, wy):
        for m, grid in continentes.get(c, ()):
            x = (wy - m["left"]) / (m["right"] - m["left"])
            y = (wx - m["top"]) / (m["bottom"] - m["top"])
            if 0 <= x < 1 and 0 <= y < 1:
                z = grid[int(y * lado)][int(x * lado)]
                return z if z in zonas_validas and z not in CIUDADES else None
        return None

    por_zona = collections.defaultdict(collections.Counter)
    contados = fuera = 0
    for npc, campos in info.items():
        c = campos.split(";")
        rango, nmin, nmax, banderas = num(c[0]), num(c[1]), num(c[2]), num(c[3]) if len(c) > 3 else 0
        if nmax < nmin:
            nmax = nmin
        if not (rango == 0 and banderas == 0 and nmax > 0):
            continue
        nivel = (nmin + nmax) / 2  # (como Niveles.lua: en Lua, 0 no cae al «or»)
        k = math.floor(nivel * 2 + 0.5) / 2
        zonas = []
        for g in (lugares.get(npc) or "").split("|"):
            p = g.split(",")
            if len(p) < 3:
                continue
            zonas.append(zona_de(int(p[0]), float(p[1]), float(p[2])))
        # Una criatura cuenta en la zona donde está la mayoría de sus lugares (los Kurzen de
        # Tuercespina que la rejilla pone en el Bosque del Ocaso no suben el techo de este);
        # en otra zona solo si ahí también tiene al menos la MITAD de los de su zona principal.
        cuantas = collections.Counter(z for z in zonas if z is not None)
        fuera += len(zonas) - sum(cuantas.values())
        # Una criatura de un solo lugar en todo el mundo (un PNJ de un evento, uno que llega
        # con una misión, un raro de paso) no dice de qué nivel es la zona.
        if not cuantas or len(zonas) < SOLOS:
            fuera += sum(cuantas.values())
            continue
        mayor = cuantas.most_common(1)[0][1]
        for z, n in cuantas.items():
            if n * 2 >= mayor:
                por_zona[z][k] += n
                contados += n
            else:
                fuera += n
    rangos = {}
    for z, cuentas in por_zona.items():
        r = de_lista(list(cuentas.items()))
        if r:
            rangos[z] = r
    cuerpo = ",\n".join(f"\t[{z}] = {{ {lo}, {hi} }}" for z, (lo, hi) in sorted(rangos.items()))
    texto = CABECERA + "M.NIVELES_ZONA = {\n" + cuerpo + ",\n}\n"
    print(f"{len(rangos)} zonas con su rango ({contados} lugares contados, {fuera} en el mar o en mazmorras)")
    if "--ver" in sys.argv:
        for z, (lo, hi) in sorted(rangos.items()):
            print(f"  {z}: {lo}-{hi}")
        return 0
    SALIDA.write_bytes(texto.encode("utf-8"))
    print(f"Escrito {SALIDA.relative_to(RAIZ).as_posix() if SALIDA.is_relative_to(RAIZ) else SALIDA}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

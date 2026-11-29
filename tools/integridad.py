"""Integridad del paquete de datos real (1.4.8, C68).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/integridad.py

Revisa src/Alfa_Datos tal como sale en el build (DIST/Alfa_Datos), sin el juego:
  * el .toc nombra archivos que existen y viajan sus licencias (VMaNGOS, CMaNGOS);
  * trae cada tipo que exige Alfa_Nucleo/DatosPropios.lua (AD.TIPOS), uno por
    bloque, y su versión de formato (D.Agregar("esquema", N)) es la de
    AD.ESQUEMA y la de tools/datos.py (ESQUEMA);
  * cada línea es «id<TAB>números» (ids > 0, sin repetir y en orden: la
    búsqueda binaria de DatosPropios.lua lo necesita), sin una sola letra
    (nada de textos de Blizzard: docs/LEGAL.md);
  * las misiones con 22 campos o menos (1.5.0), y cuentas mínimas por tipo (un paquete
    cortado o vacío se nota).
tools/prueba.py lo corre (línea DATOS).
"""
from __future__ import annotations

import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
NUCLEO = RAIZ / "src" / "Alfa_Nucleo" / "DatosPropios.lua"
LICENCIAS = ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md")
MINIMOS = {"misiones": 4000, "pnj": 5000, "objetos_mundo": 3000, "objetos": 1000, "botin": 100,
           "encuentros": 50, "pnj_info": 5000, "objetos_info": 1000, "vende": 500}
BLOQUE = re.compile(r'D\.Agregar\("(\w+)",\s*\[\[\n(.*?)\]\]\)', re.S)
ESQUEMA = re.compile(r'D\.Agregar\("esquema",\s*"(\d+)"\)')
# 1.5.0: «:» separa los pares de las mazmorras (orden:encuentro:PNJ) y las estadísticas del catálogo.
LINEA = re.compile(r"^(\d+)\t([-\d.,;/|:]*)$")
CAMPOS_MISION = 22  # 1.5.0: 16 de antes + recompensas, a elegir, dinero, reputación, xp, hechizo


def esperado() -> tuple[list, int | None]:
    """-> (AD.TIPOS, AD.ESQUEMA) leídos de DatosPropios.lua."""
    t = NUCLEO.read_text(encoding="utf-8")
    m = re.search(r"AD\.TIPOS\s*=\s*\{([^}]*)\}", t)
    tipos = re.findall(r'"(\w+)"', m.group(1)) if m else []
    e = re.search(r"AD\.ESQUEMA\s*=\s*(\d+)", t)
    return tipos, int(e.group(1)) if e else None


def revisar(dist: pathlib.Path | None = None) -> tuple[list, dict]:
    """-> (problemas, cuántos registros por tipo)."""
    carpeta = (dist or DIST) / "Alfa_Datos"
    problemas, cuentas = [], {}
    if not carpeta.is_dir():
        return [f"falta {carpeta.name} en el build"], cuentas
    toc = next(carpeta.glob("*.toc"), None)
    if not toc:
        return ["Alfa_Datos sin .toc"], cuentas
    archivos = [l.strip() for l in toc.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")]
    for a in archivos:
        if not (carpeta / a).is_file():
            problemas.append(f"el .toc nombra {a} y no está")
    for lic in LICENCIAS:
        if not (carpeta / lic).is_file():
            problemas.append(f"falta la licencia {lic}")
    tipos, esquema = esperado()
    sys.path.insert(0, str(RAIZ / "tools"))
    try:
        import datos
        if esquema != getattr(datos, "ESQUEMA", esquema):
            problemas.append(f"AD.ESQUEMA ({esquema}) y tools/datos.py ESQUEMA ({datos.ESQUEMA}) no coinciden")
    except Exception as e:  # noqa: BLE001 (sin las bases, datos.py igual se importa; si no, se dice)
        problemas.append(f"no pude leer tools/datos.py: {e}")
    vistos, esquemas = {}, []
    for a in archivos:
        p = carpeta / a
        if not p.is_file():
            continue
        texto = p.read_text(encoding="utf-8")
        esquemas += [int(x) for x in ESQUEMA.findall(texto)]
        for tipo, cuerpo in BLOQUE.findall(texto):
            if tipo in vistos:
                problemas.append(f"el tipo {tipo} viene dos veces ({vistos[tipo]} y {a})")
            vistos[tipo] = a
            anterior, n, malas = 0, 0, []
            for k, linea in enumerate(cuerpo.split("\n"), 1):
                if linea == "":
                    continue
                m = LINEA.match(linea)
                if not m:
                    malas.append(k)
                    continue
                i = int(m.group(1))
                if i <= 0 or i <= anterior:
                    malas.append(k)
                anterior = max(anterior, i)
                n += 1
                if tipo == "misiones" and m.group(2).count(";") > CAMPOS_MISION - 1:
                    malas.append(k)
            if malas:
                problemas.append(f"{a}: {len(malas)} líneas de {tipo} con forma rara, repetidas o fuera de orden (ej. línea {malas[0]})")
            cuentas[tipo] = n
    for t in tipos:
        if t not in vistos:
            problemas.append(f"falta el tipo {t} (lo exige AD.TIPOS)")
        elif cuentas.get(t, 0) < MINIMOS.get(t, 1):
            problemas.append(f"{t}: solo {cuentas.get(t, 0)} registros (mínimo {MINIMOS.get(t, 1)}): ¿cortado?")
    for t in vistos:
        if tipos and t not in tipos:
            problemas.append(f"el tipo {t} viene en el paquete y AD.TIPOS no lo pide")
    if esquemas != [esquema]:
        problemas.append(f"versión del formato {esquemas or 'ninguna'}; Alfa espera [{esquema}]")
    return problemas, cuentas


OBJETOS_TIPOS = ("catalogo", "fuentes", "recetas", "oficios")
OBJETOS_MINIMOS = {"catalogo": 15000, "fuentes": 8000, "recetas": 500, "oficios": 11}


def revisar_objetos(dist: pathlib.Path | None = None) -> tuple[list, dict]:
    """1.5.0: Alfa_Datos_Objetos (el catálogo a pedido): .toc, licencias, sus tres
    tipos con líneas de solo números, en orden, y su versión de formato."""
    carpeta = (dist or DIST) / "Alfa_Datos_Objetos"
    problemas, cuentas = [], {}
    if not carpeta.is_dir():
        return [f"falta {carpeta.name} en el build"], cuentas
    toc = next(carpeta.glob("*.toc"), None)
    if not toc:
        return ["Alfa_Datos_Objetos sin .toc"], cuentas
    archivos = [l.strip() for l in toc.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")]
    for lic in LICENCIAS:
        if not (carpeta / lic).is_file():
            problemas.append(f"Alfa_Datos_Objetos: falta la licencia {lic}")
    esq = None
    for a in archivos:
        p = carpeta / a
        if not p.is_file():
            problemas.append(f"Alfa_Datos_Objetos: el .toc nombra {a} y no está")
            continue
        texto = p.read_text(encoding="utf-8")
        m = re.search(r'D\.Agregar\("esquema_objetos",\s*"(\d+)"\)', texto)
        if m:
            esq = int(m.group(1))
        for tipo, cuerpo in BLOQUE.findall(texto):
            anterior, n, malas = 0, 0, 0
            for linea in cuerpo.split("\n"):
                if not linea:
                    continue
                mm = LINEA.match(linea)
                if not mm or int(mm.group(1)) <= anterior:
                    malas += 1
                    continue
                anterior, n = int(mm.group(1)), n + 1
            if malas:
                problemas.append(f"Alfa_Datos_Objetos/{a}: {malas} líneas de {tipo} con forma rara o fuera de orden")
            cuentas[tipo] = n
    for t in OBJETOS_TIPOS:
        if cuentas.get(t, 0) < OBJETOS_MINIMOS[t]:
            problemas.append(f"Alfa_Datos_Objetos: {t} con {cuentas.get(t, 0)} registros (mínimo {OBJETOS_MINIMOS[t]})")
    t = NUCLEO.read_text(encoding="utf-8")
    e = re.search(r"AD\.ESQUEMA_OBJETOS\s*=\s*(\d+)", t)
    if not e or esq != int(e.group(1)):
        problemas.append(f"Alfa_Datos_Objetos: versión del formato {esq}; Alfa espera {e and e.group(1)}")
    return problemas, cuentas


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    problemas, cuentas = revisar()
    p2, c2 = revisar_objetos()
    problemas += p2
    cuentas.update(c2)
    for m in problemas:
        print("DATOS", m)
    print(f"DATOS: {len(problemas)} problemas en el paquete ("
          + ", ".join(f"{k} {v}" for k, v in sorted(cuentas.items())) + ")")
    return 1 if problemas else 0


if __name__ == "__main__":
    sys.exit(main())

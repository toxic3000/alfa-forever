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
  * las misiones con 23 campos o menos (1.5.0: 22; 1.5.7: repetible), y cuentas mínimas por tipo
    (un paquete cortado o vacío se nota);
  * 1.5.7 (equipo 1): los planos (cada jefe de la lista de su mazmorra y en una parte que existe, cada
    lugar dentro de la caja de su parte, cajas con norte > sur y oeste > este) y los encuentros del juego
    (su mazmorra existe, su jefe está en la lista; las 4 de Forever con su lista de jefes).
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
           "encuentros": 50, "pnj_info": 5000, "objetos_info": 1000, "vende": 500,
           # 1.5.7 (equipo 1)
           "planos": 20, "encuentros_juego": 200, "bestias": 400, "habilidades_mascota": 40, "armas": 8,
           "bolsas": 70, "especialidades": 10, "rep_muerte": 400, "mision_fiesta": 40}
BLOQUE = re.compile(r'D\.Agregar\("(\w+)",\s*\[\[\n(.*?)\]\]\)', re.S)
ESQUEMA = re.compile(r'D\.Agregar\("esquema",\s*"(\d+)"\)')
# 1.5.0: «:» separa los pares de las mazmorras (orden:encuentro:PNJ) y las estadísticas del catálogo.
LINEA = re.compile(r"^(\d+)\t([-\d.,;/|:]*)$")
CAMPOS_MISION = 23  # 1.5.0: 16 de antes + recompensas, a elegir, dinero, reputación, xp, hechizo; 1.5.7: repetible
FOREVER = (2959, 2998, 2999, 3065)


def revisar_mazmorras(cuerpos: dict) -> list:
    """1.5.7 (equipo 1): que los planos y los encuentros del juego digan cosas posibles. -> problemas."""
    problemas = []
    jefes = {}
    for linea in cuerpos.get("mazmorras", "").split("\n"):
        if "\t" in linea:
            i, resto = linea.split("\t", 1)
            c = resto.split(";")
            jefes[int(i)] = len([x for x in (c[5] if len(c) > 5 else "").split(",") if x])
    solo, forever = {}, {}
    for linea in cuerpos.get("encuentros_juego", "").split("\n"):
        if "\t" not in linea:
            continue
        i, resto = linea.split("\t", 1)
        c = [int(x) if x.lstrip("-").isdigit() else 0 for x in resto.split(";")]
        if len(c) >= 7 and c[4] == 4 and c[0] in FOREVER:  # (las de Forever: su lista es la del juego)
            forever[c[0]] = forever.get(c[0], 0) + 1
            continue
        if len(c) < 7 or c[0] not in jefes:
            problemas.append(f"encuentros_juego: {i} apunta a una mazmorra que no está")
            continue
        if c[6] == 1:
            solo[c[0]] = max(solo.get(c[0], 0), c[1])
        elif c[1] > jefes[c[0]]:
            problemas.append(f"encuentros_juego: {i} dice ser el jefe {c[1]} de {c[0]}, que tiene {jefes[c[0]]}")
    for mp in FOREVER:
        if not forever.get(mp):
            problemas.append(f"encuentros_juego: la {mp} (de Forever) no trae su lista de jefes del juego")
    for linea in cuerpos.get("planos", "").split("\n"):
        if "\t" not in linea:
            continue
        i, resto = linea.split("\t", 1)
        mp = int(i)
        partes = (resto.split(";") + ["", "", ""])[:3]
        cajas = []
        for a in partes[0].split("|"):
            n = a.split(",")[:4]
            try:
                no, su, oe, es = (int(x) for x in n)
            except ValueError:
                problemas.append(f"planos: {mp} con una parte sin caja")
                continue
            if not (no > su and oe > es):
                problemas.append(f"planos: {mp} con una caja al revés")
            cajas.append((no, su, oe, es))
        for tipo, txt, pos in (("jefe", partes[1], 1), ("entrada", partes[2], 0)):
            for x in filter(None, txt.split("|")):
                v = [int(y) for y in x.split(",")]
                ala = v[pos]
                if tipo == "jefe" and not (0 < v[0] <= jefes.get(mp, 0) + solo.get(mp, 0)):
                    problemas.append(f"planos: {mp} con el jefe {v[0]}, que no está en su lista")
                if not (0 < ala <= len(cajas)):
                    problemas.append(f"planos: {mp} con un {tipo} en una parte que no existe")
                    continue
                no, su, oe, es = cajas[ala - 1]
                wx, wy = v[pos + 1], v[pos + 2]
                if not (su <= wx <= no and es <= wy <= oe):
                    problemas.append(f"planos: {mp} con un {tipo} fuera de la caja de su parte")
    return problemas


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
    vistos, esquemas, cuerpos = {}, [], {}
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
            cuerpos[tipo] = cuerpo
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
    if "planos" in tipos:
        problemas += revisar_mazmorras(cuerpos)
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

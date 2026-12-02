"""¿La versión de Alfa trae sus notas? (1.5.6, EXP-H1)

Uso (desde la raíz):
  python -I tools/notas_version.py            dice qué versiones tienen notas y qué falta
  python -I tools/notas_version.py --revisar  termina con 1 si falta algo (para tools/prueba.py)

De la 1.4.1 a la 1.5.5 nadie escribió las notas de versión (M.NOTAS en
src/Alfa_Bienvenida/Novedades.lua): al actualizar no salía nada que dijera
qué cambió y «Lo nuevo en Alfa 1.5.5 › Ver» abría las de la 1.4.0. Esto lo
cuida en cada versión. Revisa:
  1. Que la versión de tools/alfa.json tenga su entrada en M.NOTAS, con título
     y de 3 a 7 puntos.
  2. Que el título y cada punto de esa entrada tengan su inglés en
     src/Alfa_Bienvenida/Textos.lua (sin él, en inglés salen en español).
  3. Que M.NOTAS vaya de la más nueva a la más vieja y sin versiones repetidas.
  4. (Aviso, no falla) Que Lya traiga algo de esa versión en «Lo nuevo para ti»
     (src/Alfa_Lya/LoNuevo.lua).
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
NOVEDADES = RAIZ / "src" / "Alfa_Bienvenida" / "Novedades.lua"
TEXTOS = RAIZ / "src" / "Alfa_Bienvenida" / "Textos.lua"
LONUEVO = RAIZ / "src" / "Alfa_Lya" / "LoNuevo.lua"
ALFA = RAIZ / "tools" / "alfa.json"

MIN_PUNTOS, MAX_PUNTOS = 3, 7


def partes(v: str) -> tuple:
    m = re.match(r"^(\d+)\.(\d+)\.?(\d*)$", v.strip())
    if not m:
        return (0, 0, 0)
    return (int(m.group(1)), int(m.group(2)), int(m.group(3) or 0))


def leer_lua(ruta: pathlib.Path) -> str:
    return ruta.read_bytes().decode("utf-8")


def cadena_lua(s: str) -> str:
    """El contenido de una cadena de Lua entre comillas dobles, sin escapes."""
    return s.replace('\\"', '"').replace("\\\\", "\\")


def notas() -> list:
    """[(version, titulo, [textos de los puntos])] en el orden del archivo."""
    texto = leer_lua(NOVEDADES)
    i = texto.find("M.NOTAS = {")
    if i < 0:
        return []
    cuerpo = texto[i:]
    out = []
    # Cada entrada empieza con { version = "x", titulo = "y" ... puntos = {
    for m in re.finditer(r'\{\s*version\s*=\s*"([^"]+)"\s*,\s*titulo\s*=\s*"((?:[^"\\]|\\.)*)"', cuerpo):
        ini = m.end()
        sig = re.search(r'\{\s*version\s*=\s*"', cuerpo[ini:])
        fin = ini + sig.start() if sig else len(cuerpo)
        trozo = cuerpo[ini:fin]
        puntos = [cadena_lua(p) for p in re.findall(r'\{\s*"ic-[a-z0-9-]+"\s*,\s*"((?:[^"\\]|\\.)*)"', trozo)]
        out.append((m.group(1), cadena_lua(m.group(2)), puntos))
    return out


def ingles() -> set:
    texto = leer_lua(TEXTOS)
    claves = set()
    for m in re.finditer(r'\[\s*"((?:[^"\\]|\\.)*)"\s*\]\s*=', texto):
        claves.add(cadena_lua(m.group(1)))
    return claves


def main() -> int:
    revisar = "--revisar" in sys.argv
    version = json.loads(ALFA.read_text(encoding="utf-8"))["version"]
    lista = notas()
    fallas, avisos = [], []
    if not lista:
        fallas.append("no encontré M.NOTAS en " + str(NOVEDADES.relative_to(RAIZ)))
    vistas = {}
    for i, (v, _t, _p) in enumerate(lista):
        if v in vistas:
            fallas.append(f"la versión {v} sale dos veces en M.NOTAS")
        vistas[v] = i
        if i > 0 and partes(v) >= partes(lista[i - 1][0]):
            fallas.append(f"M.NOTAS no va de la más nueva a la más vieja: {lista[i - 1][0]} y luego {v}")
    entrada = next((x for x in lista if partes(x[0]) == partes(version)), None)
    if not entrada:
        fallas.append(f"la versión {version} (tools/alfa.json) no tiene notas en M.NOTAS "
                      f"(src/Alfa_Bienvenida/Novedades.lua): agrega su entrada arriba, con su inglés en Textos.lua")
    else:
        _v, titulo, puntos = entrada
        if not titulo.strip():
            fallas.append(f"las notas de la {version} no tienen título")
        if not (MIN_PUNTOS <= len(puntos) <= MAX_PUNTOS):
            fallas.append(f"las notas de la {version} tienen {len(puntos)} puntos (van de {MIN_PUNTOS} a {MAX_PUNTOS})")
        en = ingles()
        for t in [titulo] + puntos:
            if t not in en:
                fallas.append(f"sin inglés en src/Alfa_Bienvenida/Textos.lua: «{t[:70]}»")
        if lista and partes(lista[0][0]) != partes(version):
            fallas.append(f"la primera de M.NOTAS es la {lista[0][0]}, no la {version}")
    lonuevo = leer_lua(LONUEVO)
    if f'version = "{version}"' not in lonuevo:
        avisos.append(f"Lya no trae nada de la {version} en «Lo nuevo para ti» (src/Alfa_Lya/LoNuevo.lua, Ln.PUNTOS)")

    if not revisar:
        print(f"Versión de tools/alfa.json: {version}")
        for v, t, p in lista[:20]:
            print(f"  {v:7} {t} ({len(p)} puntos)")
    for a in avisos:
        print("NOTAS AVISO: " + a)
    for f in fallas:
        print("NOTAS FALTA: " + f)
    if fallas:
        return 1
    print(f"NOTAS AL DÍA: la {version} trae sus notas ({len(entrada[2])} puntos, con su inglés)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

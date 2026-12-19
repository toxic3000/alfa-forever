"""Cuentas viejas de cada versión desde la 1.4.6 que entran a la de hoy (1.8.9, la batería de pruebas).

Una cuenta de Alfa lleva anotado hasta qué migración llegó (AlfaDB.alfaSchema y AlfaDB.alfaMigraciones). Quien actualiza
desde la 1.5.0 trae las migraciones 1 a 9 hechas y le faltan 10 en adelante; quien viene de la 1.7.0, 1 a 14. Las
cuentas de verdad del banco (tools/banco/cuentas/cuenta_migracion0..5 y cuenta_actual, armadas de los respaldos del WTF
con tools/fixture_wtf.py) cubren lo que existió hasta la migración 5 y la 14; esta herramienta arma las de en medio
(esquema 6 a hoy) a partir de cuenta_actual: la misma cuenta con las migraciones de después sin hacer. Así cada versión
tiene una cuenta que «entra» como entraría su jugador, aunque ese respaldo no se haya guardado nunca.

  python -I tools/cuentas_versiones.py --versiones   escribe tools/banco/cuentas/versiones.json (versión -> migración,
                                                      de las etiquetas de git; va en git: sin él no hace falta git)
  python -I tools/cuentas_versiones.py --revisar     falla si hay una migración nueva sin cuenta (o el JSON viejo)
  python -I tools/cuentas_versiones.py --correr      corre prueba_149_cuentas con todas (reales y armadas) y dice cuál falló
  python -I tools/cuentas_versiones.py --lista       qué versión corresponde a qué cuenta

Las cuentas armadas NO se guardan en git (pesan lo mismo que cuenta_actual): `armar(carpeta)` las escribe en una
carpeta de prueba y las usa tools/prueba.py (escena prueba_149_cuentas.lua). Todo lo que sale de aquí es solo del banco.
"""
import json
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CUENTAS = RAIZ / "tools" / "banco" / "cuentas"
VERSIONES = CUENTAS / "versiones.json"
DESDE = (1, 4, 6)
BASE = CUENTAS / "cuenta_actual.lua"
PATRON = re.compile(r"N\.Migracion\((\d+)")


def _git(*args) -> str:
    r = subprocess.run(["git", *args], cwd=RAIZ, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout if r.returncode == 0 else ""


def migraciones_de(ref: str | None) -> list[int]:
    """Los números de migración que existen en una etiqueta (o en el árbol de trabajo si ref es None)."""
    if ref is None:
        nums = set()
        for carpeta in ("src", "motor"):
            for f in (RAIZ / carpeta).rglob("*.lua"):
                try:
                    nums |= {int(n) for n in PATRON.findall(f.read_text(encoding="utf-8", errors="replace"))}
                except OSError:
                    pass
        return sorted(nums)
    salida = _git("grep", "-hoE", r"N\.Migracion\([0-9]+", ref, "--", "src", "motor")
    return sorted({int(n) for n in PATRON.findall(salida)})


def etiquetas() -> list[str]:
    out = []
    for t in _git("tag", "--list", "v*").split():
        m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", t)
        if m and tuple(int(x) for x in m.groups()) >= DESDE:
            out.append(t)
    return sorted(out, key=lambda t: tuple(int(x) for x in t[1:].split(".")))


def calcular() -> dict:
    """versión -> la última migración que ya traía (de las etiquetas); «hoy» = el árbol de trabajo."""
    out = {}
    for t in etiquetas():
        n = migraciones_de(t)
        out[t[1:]] = max(n) if n else 0
    hoy = migraciones_de(None)
    out["hoy"] = max(hoy) if hoy else 0
    return out


def leer() -> dict:
    try:
        return json.loads(VERSIONES.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def _tapa(texto: str, esquema: int) -> str:
    """cuenta_actual con las migraciones de después de `esquema` sin hacer."""
    nl = "\r\n" if "\r\n" in texto else "\n"
    ini = texto.find('["alfaMigraciones"] = {')
    fin = texto.find("},", ini) if ini >= 0 else -1
    if ini < 0 or fin < 0:
        raise ValueError("la cuenta base no tiene alfaMigraciones")
    hechas = nl.join(f"    [{n}] = true," for n in range(1, esquema + 1))
    bloque = '["alfaMigraciones"] = {' + nl + hechas + nl + "  "
    texto = texto[:ini] + bloque + texto[fin:]
    texto, n = re.subn(r'\["alfaSchema"\] = \d+,', f'["alfaSchema"] = {esquema},', texto, count=1)
    if n != 1:
        raise ValueError("la cuenta base no tiene alfaSchema")
    return texto


def esquemas_armados(versiones: dict | None = None) -> list[int]:
    """Las migraciones que no tienen cuenta de verdad: de la 6 a la de hoy (la 14 es cuenta_actual)."""
    v = versiones if versiones is not None else leer()
    hoy = max(v.get("hoy", 0), max((n for n in v.values() if isinstance(n, int)), default=0), max(migraciones_de(None) or [0]))
    reales = {int(m.group(1)) for f in CUENTAS.glob("cuenta_migracion*.lua") if (m := re.search(r"(\d+)\.lua$", f.name))}
    reales.add(14)  # (cuenta_actual)
    return [e for e in range(6, hoy + 1) if e not in reales]


def armar(carpeta: pathlib.Path) -> list[pathlib.Path]:
    """Escribe en `carpeta` una cuenta por cada migración sin cuenta de verdad -> [archivos]."""
    carpeta = pathlib.Path(carpeta)
    carpeta.mkdir(parents=True, exist_ok=True)
    base = BASE.read_text(encoding="utf-8")
    v = leer()
    out = []
    for e in esquemas_armados(v):
        de = [k for k, n in v.items() if n == e and k != "hoy"]
        ruta = carpeta / f"cuenta_esquema{e:02d}.lua"
        cab = f"-- Cuenta armada por tools/cuentas_versiones.py: la de hoy con las migraciones de después de la {e} sin hacer"
        cab += f" ({', '.join(de) if de else 'ninguna versión publicada acabó ahí'}).\n"
        ruta.write_text(cab + _tapa(base, e), encoding="utf-8", newline="\n")
        out.append(ruta)
    return out


def revisar() -> list[str]:
    """Problemas: el JSON de versiones no conoce una migración nueva, o falta una etiqueta."""
    p = []
    v = leer()
    if not v:
        return ["tools/banco/cuentas/versiones.json no existe o no se lee: corre `python -I tools/cuentas_versiones.py --versiones`"]
    hoy = migraciones_de(None)
    if hoy and max(hoy) > v.get("hoy", 0):
        p.append(f"hay una migración nueva ({max(hoy)}) y versiones.json sigue en {v.get('hoy')}: corre --versiones (y su cuenta entra sola)")
    huecos = [n for n in range(1, max(hoy or [0]) + 1) if n not in hoy]
    if huecos:
        p.append(f"faltan migraciones en el código (números sin usar: {huecos}): una cuenta que dice haberlas hecho no las pide")
    for t in etiquetas():
        if t[1:] not in v:
            p.append(f"la versión {t[1:]} no está en versiones.json: corre --versiones")
    return p


def lista() -> list[str]:
    v = leer()
    por = {}
    for k, n in v.items():
        por.setdefault(n, []).append(k)
    reales = {int(m.group(1)): f.name for f in CUENTAS.glob("cuenta_migracion*.lua") if (m := re.search(r"(\d+)\.lua$", f.name))}
    armadas = set(esquemas_armados(v))
    out = []
    for n in sorted(por):
        quien = reales.get(n) or ("cuenta_actual.lua" if n == 14 else (f"armada (esquema {n})" if n in armadas else "?"))
        out.append(f"migración {n:2d} · {quien} · {', '.join(por[n])}")
    return out


def correr() -> int:
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    salida, cortado = prueba._escena("prueba_149_cuentas.lua")
    mal = [l for l in salida if l.startswith(("ERROR", "FALLA EN", "PRUEBA CORTADA"))]
    cuentas = [l for l in salida if l.startswith("cuenta:")]
    print(f"{len(cuentas)} corridas (cuenta y fase)")
    for l in mal:
        print(l)
    if cortado:
        print("CORTADA:", cortado)
    return 1 if mal or cortado else 0


def main() -> int:
    a = sys.argv[1:]
    if "--versiones" in a:
        v = calcular()
        VERSIONES.write_text(json.dumps(v, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
        print(f"{VERSIONES.relative_to(RAIZ).as_posix()}: {len(v) - 1} versiones, hoy en la migración {v['hoy']}")
        return 0
    if "--lista" in a:
        print("\n".join(lista()))
        return 0
    if "--correr" in a:
        return correr()
    p = revisar()
    for m in p:
        print("CUENTAS-VERSIONES", m)
    print(f"CUENTAS-VERSIONES: {len(p)} problemas ({len(esquemas_armados())} cuentas armadas, "
          f"{len(list(CUENTAS.glob('cuenta_migracion*.lua')))} reales + cuenta_actual)")
    return 1 if p else 0


if __name__ == "__main__":
    sys.exit(main())

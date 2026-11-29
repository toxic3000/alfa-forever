"""Los valores de fábrica de todos los ajustes, contra la referencia (1.4.7).

Uso (desde la raíz, después de tools/build.py):
  python -I tools/fabrica.py            compara con tools/banco/referencia/fabrica.json
  python -I tools/fabrica.py --aceptar  guarda los de ahora como referencia

Lo igual a fábrica no se guarda en AlfaDB (motor/Alfa/Base/Ajustes.lua): si un
valor de fábrica desaparece o cambia, cambia el ajuste de cada jugador que
nunca lo tocó. Al dejar Polestar cada parte que se rehace tiene que dar los
mismos valores. La escena tools/banco/prueba_147_fabrica.lua entra al juego
con todos los módulos y escribe cada valor (ruta -> valor) en una línea
«FABRICA_JSON {...}»; aquí se compara:
  - una ruta de la referencia que ya no está, o con otro valor: FALLA;
  - una ruta nueva: solo se cuenta (se acepta con --aceptar).
tools/prueba.py corre la misma comparación al correr la escena (sus fallas
salen como «FALLA EN: fábrica: ...»). Si el cambio es a propósito: --aceptar,
y si quien ya jugaba debe quedarse como estaba, una migración que anote el
valor viejo (N.Migracion; la siguiente libre es la 6).
"""
import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
REFERENCIA = RAIZ / "tools" / "banco" / "referencia" / "fabrica.json"
ESCENA = "prueba_147_fabrica.lua"
MARCA = "FABRICA_JSON "


def leer(salida: list) -> dict | None:
    """Las rutas de fábrica de la salida de la escena (None si no salió la línea)."""
    for l in salida:
        if l.startswith(MARCA):
            return json.loads(l[len(MARCA):])
    return None


def comparar(salida: list) -> tuple[list, int]:
    """-> (fallas, cuántas rutas nuevas). Sin referencia también es falla."""
    ahora = leer(salida)
    if ahora is None:
        return [f"la escena {ESCENA} no escribió los valores de fábrica"], 0
    if not REFERENCIA.exists():
        return [f"falta {REFERENCIA.relative_to(RAIZ).as_posix()} (python -I tools/fabrica.py --aceptar)"], 0
    ref = json.loads(REFERENCIA.read_text(encoding="utf-8"))
    fallas = []
    for ruta, v in ref.items():
        if ruta not in ahora:
            fallas.append(f"{ruta} ya no tiene valor de fábrica (era {json.dumps(v, ensure_ascii=False)})")
        elif ahora[ruta] != v:
            fallas.append(f"{ruta} cambió de {json.dumps(v, ensure_ascii=False)} a {json.dumps(ahora[ruta], ensure_ascii=False)}")
    nuevas = sum(1 for r in ahora if r not in ref)
    return fallas, nuevas


def lineas_para_prueba(salida: list) -> list:
    """Lo que tools/prueba.py agrega a la salida de la escena."""
    fallas, nuevas = comparar(salida)
    out = [f"FALLA EN: fábrica: {f}" for f in fallas[:40]]
    if len(fallas) > 40:
        out.append(f"FALLA EN: fábrica: y {len(fallas) - 40} más (python -I tools/fabrica.py)")
    if nuevas:
        out.append(f"AVISO fábrica: {nuevas} rutas nuevas sin aceptar (python -I tools/fabrica.py --aceptar)")
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    salida, cortado = prueba.correr(ESCENA)
    if cortado:
        print("La escena se cortó:", cortado)
        return 1
    ahora = leer(salida)
    if ahora is None:
        for l in salida[-30:]:
            print(l)
        print(f"La escena {ESCENA} no escribió los valores de fábrica")
        return 1
    if "--aceptar" in sys.argv:
        REFERENCIA.parent.mkdir(parents=True, exist_ok=True)
        texto = json.dumps(dict(sorted(ahora.items())), ensure_ascii=False, indent=0, sort_keys=True) + "\n"
        REFERENCIA.write_bytes(texto.encode("utf-8"))
        print(f"FABRICA: {len(ahora)} rutas aceptadas -> {REFERENCIA.relative_to(RAIZ).as_posix()}")
        return 0
    fallas, nuevas = comparar(salida)
    for f in fallas:
        print("FALLA", f)
    print(f"FABRICA: {len(ahora)} rutas, {len(fallas)} cambiadas o perdidas, {nuevas} nuevas")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())

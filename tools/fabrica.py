"""Los valores de fábrica de todos los ajustes, contra la referencia (1.4.7).

Uso (desde la raíz, después de tools/build.py):
  python -I tools/fabrica.py            compara con tools/banco/referencia/fabrica.json
  python -I tools/fabrica.py --aceptar  guarda los de ahora como referencia
  1.5.0: lo que se fue a propósito al dejar Polestar está en
  tools/banco/referencia/fabrica_quitadas.json ({ruta: razón}); lo demás que falte FALLA.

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


# 1.5.0 (oleada 3): las rutas que se van a propósito sin Polestar (lo que Alfa dejó
# de hacer: el relevo con TomTom, los puntos de OpenMap...), revisadas una por una:
# {ruta: razón}. Desde la 1.5.0 cuentan siempre (Alfa se arma sin Polestar); una ruta
# de aquí que vuelva a tener valor, o que no diga por qué se fue, FALLA.
QUITADAS = RAIZ / "tools" / "banco" / "referencia" / "fabrica_quitadas.json"


def quitadas() -> tuple[dict, list]:
    """-> ({ruta: razón}, fallas de la lista misma)."""
    if not QUITADAS.exists():
        return {}, []
    try:
        datos = json.loads(QUITADAS.read_text(encoding="utf-8"))
    except ValueError as e:
        return {}, [f"{QUITADAS.name} no se entiende: {e}"]
    if not isinstance(datos, dict):
        return {}, [f"{QUITADAS.name} debe ser {{ruta: razón}}"]
    fallas = [f"{QUITADAS.name}: {r} no dice por qué se quitó" for r, v in datos.items()
              if not (isinstance(v, str) and len(v.strip()) >= 10)]
    return {r: v for r, v in datos.items() if isinstance(v, str) and len(v.strip()) >= 10}, fallas


def comparar(salida: list, sin_polestar: bool = False) -> tuple[list, int]:
    """-> (fallas, cuántas rutas nuevas). Sin referencia también es falla.
    sin_polestar: una ruta que se fue y está en fabrica_quitadas.json (con su razón) no falla."""
    ahora = leer(salida)
    if ahora is None:
        return [f"la escena {ESCENA} no escribió los valores de fábrica"], 0
    if not REFERENCIA.exists():
        return [f"falta {REFERENCIA.relative_to(RAIZ).as_posix()} (python -I tools/fabrica.py --aceptar)"], 0
    ref = json.loads(REFERENCIA.read_text(encoding="utf-8"))
    fallas = []
    perdonar, malas = quitadas() if sin_polestar else ({}, [])
    fallas += malas
    for ruta in perdonar:
        if ruta not in ref:
            fallas.append(f"{QUITADAS.name}: {ruta} no está en la referencia (nada que quitar)")
        elif ruta in ahora:
            fallas.append(f"{QUITADAS.name}: {ruta} se dio por quitada pero tiene valor ({json.dumps(ahora[ruta], ensure_ascii=False)})")
    for ruta, v in ref.items():
        if ruta not in ahora and ruta in perdonar:
            continue
        if ruta not in ahora:
            fallas.append(f"{ruta} ya no tiene valor de fábrica (era {json.dumps(v, ensure_ascii=False)})")
        elif ahora[ruta] != v:
            fallas.append(f"{ruta} cambió de {json.dumps(v, ensure_ascii=False)} a {json.dumps(ahora[ruta], ensure_ascii=False)}")
    nuevas = sum(1 for r in ahora if r not in ref)
    return fallas, nuevas


def lineas_para_prueba(salida: list, sin_polestar: bool = True) -> list:
    """Lo que tools/prueba.py agrega a la salida de la escena."""
    fallas, nuevas = comparar(salida, sin_polestar)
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
        # 1.5.1: lo de fabrica_quitadas.json se queda en la referencia (si no, la lista
        # de quitadas falla con «no está en la referencia» al aceptar rutas nuevas).
        guardar = dict(ahora)
        if REFERENCIA.exists():
            viejo = json.loads(REFERENCIA.read_text(encoding="utf-8"))
            for ruta in quitadas()[0]:
                if ruta in viejo and ruta not in guardar:
                    guardar[ruta] = viejo[ruta]
        texto = json.dumps(dict(sorted(guardar.items())), ensure_ascii=False, indent=0, sort_keys=True) + "\n"
        REFERENCIA.write_bytes(texto.encode("utf-8"))
        print(f"FABRICA: {len(ahora)} rutas aceptadas -> {REFERENCIA.relative_to(RAIZ).as_posix()}")
        return 0
    # 1.5.0: lo de fabrica_quitadas.json (con su razón) se fue a propósito.
    fallas, nuevas = comparar(salida, sin_polestar=True)
    for f in fallas:
        print("FALLA", f)
    print(f"FABRICA: {len(ahora)} rutas, {len(fallas)} cambiadas o perdidas, {nuevas} nuevas")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())

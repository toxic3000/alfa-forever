"""Corre una o varias escenas del banco y enseña su salida (1.3.7).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/escena.py prueba_137_oro.lua [otra.lua ...]

Termina con código 1 si alguna escena da ERROR, FALLA EN o se corta.

1.5.9 (banco): ¿falla por azar? Cada escena muchas veces, y cuántas veces falló y por qué:
  python -I tools/escena.py --veces 20 [--hilos 4] prueba_158_desvio.lua [otra.lua ...]
  --hilos 1 (de fábrica) = una a la vez, como repite tools/prueba.py lo que falla por tiempo; 8 = la máquina ocupada,
  como corren todas en prueba.py. No enseña la salida de cada corrida: una línea por corrida y al final, por escena, «N de M mal» y
  las fallas que salieron (los números cambiados por #, para juntar las iguales). Termina con 1 si alguna falló.
"""
import pathlib
import re
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import prueba  # noqa: E402


def una_vez(escenas) -> int:
    malo = False
    for escena in escenas:
        if escena == "prueba_137c_bugs.lua":
            import casos137c
            salida, cortado = casos137c.correr_casos(prueba.correr, prueba.MODULOS)
        else:
            salida, cortado = prueba.correr(escena)
        print("--", escena, "(" + str(prueba.DIST) + ")")
        for l in salida:
            print(l)
        if cortado:
            print("PRUEBA CORTADA:", escena, cortado)
            malo = True
        if any(l.startswith(("ERROR", "FALLA EN")) for l in salida):
            malo = True
    return 1 if malo else 0


def muchas_veces(escenas, veces: int, hilos: int) -> int:
    from concurrent.futures import ThreadPoolExecutor

    def uno(trabajo):
        vuelta, escena = trabajo
        t0 = time.time()
        salida, cortado = prueba.correr(escena)
        fallas = [l for l in salida if l.startswith(("ERROR", "lupa"))]
        if cortado:
            fallas.append("CORTADA " + cortado)
        elif not (any(l.startswith("PRUEBA:") for l in salida) and any(l.startswith("errors:") for l in salida)):
            fallas.append("ESCENA SIN FIN")
        return escena, vuelta, time.time() - t0, fallas

    trabajos = [(v, e) for v in range(veces) for e in escenas]
    tabla = {e: {"mal": 0, "n": 0, "seg": 0.0, "por": {}} for e in escenas}
    inicio = time.time()
    with ThreadPoolExecutor(max_workers=max(1, hilos)) as pool:
        for escena, vuelta, seg, fallas in pool.map(uno, trabajos):
            t = tabla[escena]
            t["n"] += 1
            t["seg"] += seg
            print(f"{escena} vuelta {vuelta + 1}: {seg:.0f} s, {'MAL: ' + fallas[0][:200] if fallas else 'bien'}")
            sys.stdout.flush()
            if fallas:
                t["mal"] += 1
                for f in set(re.sub(r"-?\d+([.,]\d+)?", "#", x)[:180] for x in fallas):
                    t["por"][f] = t["por"].get(f, 0) + 1
    print(f"== {len(trabajos)} corridas, {hilos} a la vez, en {time.time() - inicio:.0f} s ({prueba.DIST})")
    for escena, t in tabla.items():
        print(f"{escena}: {t['mal']} de {t['n']} mal ({t['seg'] / max(1, t['n']):.0f} s cada una)")
        for f, n in sorted(t["por"].items(), key=lambda x: -x[1]):
            print(f"   {n}x {f}")
    return 1 if any(t["mal"] for t in tabla.values()) else 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    veces, hilos, escenas = 0, 1, []
    i = 0
    while i < len(args):
        if args[i] == "--veces" and i + 1 < len(args):
            veces = int(args[i + 1])
            i += 2
        elif args[i] == "--hilos" and i + 1 < len(args):
            hilos = int(args[i + 1])
            i += 2
        else:
            escenas.append(args[i])
            i += 1
    if veces > 0:
        return muchas_veces(escenas, veces, hilos)
    return una_vez(escenas)


if __name__ == "__main__":
    sys.exit(main())

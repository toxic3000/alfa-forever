"""El candado de tools/prueba.py, probado (1.7.9): una escena que da vueltas para siempre se corta, dice en qué línea iba,
no se repite, y con 3 atoradas (o al pasar el tope) toda la prueba se detiene. También la trampa «se llama sola».

Uso: python -I tools/prueba_candado.py   (unos 15 s; código 1 si algo no se cumple)
"""
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import prueba  # noqa: E402
import trampas  # noqa: E402

ESCENA = "atorada_candado.lua"  # (no se llama prueba_*: la suite no la corre)


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    fallas = []

    def revisa(bien, que):
        print(("bien  " if bien else "FALLA ") + que)
        if not bien:
            fallas.append(que)

    prueba.TOPE_S, prueba.ATASCO_ANTES_S = 12, 4
    t0 = time.time()
    salida, cortado = prueba.correr(ESCENA)
    traza = next((l for l in salida if l.startswith("ATASCO:")), "")
    revisa(bool(cortado) and time.time() - t0 < 25, f"la escena sin fin se corta: {cortado}")
    revisa("vueltaSinFin" in traza, f"dice en qué función iba: {traza[:160]}")
    revisa(prueba.atorada(salida, cortado), "una atorada no se repite")
    revisa(not prueba.CANDADO.por_que(60, 1800), "con una atorada sigue")
    revisa("tope de 30 minutos" in prueba.CANDADO.por_que(1801, 1800), "a los 30 minutos se corta")
    prueba.CANDADO.atoradas *= 3
    revisa("3 escenas" in prueba.CANDADO.por_que(60, 1800), "con 3 atoradas se corta")
    malo = "local O = {}\nlocal V = O\nfunction V.Puerta(...) return O.Puerta(...) end\n"
    revisa(trampas.se_llama_sola(malo) == [(3, "V.Puerta")], "la trampa ve a la que se llama sola")
    revisa(not trampas.se_llama_sola(malo.replace("local V = O", "local V = {}")), "y no acusa a la que no")
    print("CANDADO:", f"{len(fallas)} fallas")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())

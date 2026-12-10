"""Guardián de la cuenta única del valor (1.7.0, E1) y del único contador del oro (E2).

Uso (desde la raíz):
  python -I tools/valor.py            dice quién lee el precio de la subasta por su cuenta
  python -I tools/valor.py --revisar  sale con 1 si alguien nuevo lo lee sin razón anotada

Lo que vale un objeto se calcula en un solo lugar: src/Alfa_Comercio/Valor.lua
(AlfaComercio.Valor / ValorNeto). Antes había cuatro cuentas (el cuadro del
objeto, el oro por hora, la pesca y la recolección) y el mismo objeto salía
con dos cifras en dos pantallas.

Este guardián busca, en src/, quién lee el precio de la subasta directamente
(PrecioSubasta, NetoSubasta o M.Viejo). Precios.lua (el dueño de los precios)
y Valor.lua (la cuenta) pueden. Cualquier otro archivo necesita una razón en
tools/valor.json (por ejemplo: «el precio para publicar», «lo que cuesta
comprarlo»: preguntas distintas de «cuánto vale lo que tienes»). Uno nuevo sin
razón falla en tools/prueba.py; si alguien quiere el valor, que use Valor.

E2: el oro que ganas y gastas lo cuenta un solo oído, src/Alfa_Nucleo/Oro.lua
(N.Oro, mensaje ALFA_ORO con el cambio y su origen). Antes había cuatro cuentas
(bolsas, Hoy, el día de Lya y el oro por hora), cada una con su GetMoney y su
regla para el buzón. Quien escuche PLAYER_MONEY para otra cosa (repintar, guardar
cuánto tienes) anota su razón en tools/valor.json, sección «dinero».
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SRC = RAIZ / "src"
LISTA = RAIZ / "tools" / "valor.json"

DUENOS = {"Alfa_Comercio/Precios.lua", "Alfa_Comercio/Valor.lua"}
DUENO_DINERO = "Alfa_Nucleo/Oro.lua"
PATRON_DINERO = re.compile(r"[\"']PLAYER_MONEY[\"']")
# Cs.NetoSubasta (Rutas/Conseguir.lua) es un nombre propio de los planes que ya
# pregunta a AlfaComercio.Valor: no cuenta como lectura directa.
PATRON = re.compile(r"(?<!Cs\.)\b(PrecioSubasta|NetoSubasta)\b|\bM\.Viejo\s*\(")


def _sin_comentario(linea):
    """Quita el comentario de una línea de Lua (aproximado: respeta comillas simples y dobles)."""
    comilla = None
    i = 0
    while i < len(linea):
        c = linea[i]
        if comilla:
            if c == "\\":
                i += 2
                continue
            if c == comilla:
                comilla = None
        elif c in "\"'":
            comilla = c
        elif linea.startswith("--", i):
            return linea[:i]
        i += 1
    return linea


def lecturas(patron=PATRON, duenos=DUENOS):
    """-> {ruta relativa a src/: [(número de línea, texto)]}"""
    out = {}
    for p in sorted(SRC.rglob("*.lua")):
        rel = p.relative_to(SRC).as_posix()
        if rel in duenos:
            continue
        for n, linea in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            codigo = _sin_comentario(linea)
            if patron.search(codigo):
                out.setdefault(rel, []).append((n, linea.strip()))
    return out


def razones(seccion="subasta"):
    if not LISTA.exists():
        return {}
    return json.loads(LISTA.read_text(encoding="utf-8")).get(seccion, {})


def revisar(imprimir=True):
    """-> (problemas, avisos, lecturas)"""
    lee = lecturas()
    rz = razones()
    problemas, avisos = [], []
    for rel, lineas in lee.items():
        if not str(rz.get(rel, "")).strip():
            n, texto = lineas[0]
            problemas.append(f"{rel}:{n} lee el precio de la subasta por su cuenta ({texto[:80]}); "
                             "usa AlfaComercio.Valor o anota la razón en tools/valor.json")
    for rel in rz:
        if rel not in lee:
            avisos.append(f"{rel} ya no lee el precio de la subasta: quítalo de tools/valor.json")
    # E2: un solo oído del dinero.
    oyen = lecturas(PATRON_DINERO, {DUENO_DINERO})
    rzd = razones("dinero")
    for rel, lineas in oyen.items():
        if not str(rzd.get(rel, "")).strip():
            n, texto = lineas[0]
            problemas.append(f"{rel}:{n} escucha PLAYER_MONEY ({texto[:80]}); para contar el oro usa el mensaje "
                             "ALFA_ORO de N.Oro, o anota la razón en tools/valor.json («dinero»)")
    for rel in rzd:
        if rel not in oyen:
            avisos.append(f"{rel} ya no escucha PLAYER_MONEY: quítalo de tools/valor.json («dinero»)")
    if imprimir:
        for m in problemas:
            print("VALOR", m)
        for m in avisos:
            print("VALOR (aviso)", m)
        print(f"VALOR: {len(problemas)} cuentas del valor o del oro fuera de Valor.lua y N.Oro "
              f"({len(lee)} archivos leen el precio de la subasta y {len(oyen)} escuchan el dinero, todos con su razón)"
              if not problemas else f"VALOR: {len(problemas)} cuentas del valor o del oro fuera de Valor.lua y N.Oro")
    return problemas, avisos, lee


def main():
    problemas, _, lee = revisar()
    if "--revisar" in sys.argv:
        return 1 if problemas else 0
    for rel, lineas in sorted(lee.items()):
        print(f"  {rel}: {len(lineas)} ({razones().get(rel, 'SIN RAZÓN')})")
    return 0


if __name__ == "__main__":
    sys.exit(main())

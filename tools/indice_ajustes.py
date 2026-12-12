"""El índice de ajustes del buscador de Alfa (1.7.2).

Las páginas propias arman sus filas (K.FilaAjuste) al abrirse. Hasta la 1.7.1, la primera vez que escribías en el
buscador Alfa armaba TODAS las páginas a escondidas solo para saber qué ajustes tienen: ~8 MB que el juego ya no deja
soltar y un cuadro de 25 a 60 ms por página. Ahora lo que hay en cada una viene hecho: motor/Alfa/UI/IndiceFilas.lua.

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  .venv/Scripts/python -I tools/indice_ajustes.py             lo escribe (y hay que volver a armar)
  .venv/Scripts/python -I tools/indice_ajustes.py --revisar   falla si ya no es lo que hay en las páginas

Cada línea: página;clave del ajuste;título;descripción (los textos, con su clave en español de textos/: se traducen al
leerlos; «+a|b»: varios textos juntos con « + »). Lo que no es un texto fijo (el nombre de un personaje, una cuenta) no entra: se encuentra al abrir su página.
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402
import textos  # noqa: E402

SALIDA = RAIZ / "motor" / "Alfa" / "UI" / "IndiceFilas.lua"
CABECERA = """-- Alfa - Interfaz: los ajustes de las páginas propias, para el buscador (1.7.2). toxic3000. GPL-3.0.
--
-- Lo escribe tools/indice_ajustes.py (no se edita a mano): una línea por ajuste, «página<TAB>clave<TAB>título<TAB>
-- descripción». Sin esto, buscar armaba todas las páginas a escondidas (UI/Options.lua, filasDeIndice).

local B = AlfaBase
B.IndiceFilas = [==[
"""


def claves_de_texto():
    """texto como se ve en español -> su clave (sin contexto primero)"""
    out = {}
    for k in textos.pares():
        visto = re.sub(r" \[[^\]]*\]$", "", k)
        if visto not in out or k == visto:
            out[visto] = k
    return out


def compuesto(titulo, claves):
    """«Mayús + clic izquierdo» -> «+Mayús|clic izquierdo»: varios textos juntos (los clics de Curación) | None"""
    partes = titulo.split(" + ")
    if partes[0] not in claves:
        partes[0] = partes[0][:1].lower() + partes[0][1:]
    return "+" + "|".join(claves[x] for x in partes) if all(x in claves for x in partes) else None


def filas():
    salida, cortado = prueba.correr("indice_filas.lua")
    if cortado or any(l.startswith("ERROR") for l in salida):
        print("\n".join(salida[-12:]))
        raise SystemExit(f"INDICE DE AJUSTES: la escena no acabó ({cortado})")
    claves = claves_de_texto()
    out, fuera, vistas = [], [], set()
    for l in salida:
        if not l.startswith("FILA\t"):
            continue
        # (también los que hoy no se ven —un grupo plegado, lo que depende de otro ajuste—: «Ver» lleva a lo más cerca)
        _, pagina, clave, titulo, texto, _oculta = l.split("\t")
        tit = claves.get(titulo) or compuesto(titulo, claves)
        if not tit:
            fuera.append((pagina, titulo))
            continue
        linea = (pagina, clave, tit, claves.get(texto.replace("\1", "\n"), ""))
        if linea in vistas or any("\n" in x or "\t" in x or "]==]" in x for x in linea):
            continue
        vistas.add(linea)
        out.append("\t".join(linea))
    return out, fuera


def main():
    out, fuera = filas()
    nuevo = CABECERA + "\n".join(out) + "\n]==]\n"
    viejo = SALIDA.read_text(encoding="utf-8") if SALIDA.exists() else ""
    if "--revisar" in sys.argv:
        bien = nuevo == viejo
        print(f"INDICE DE AJUSTES: {len(out)} ajustes" + ("" if bien else
              ", atrasado (.venv/Scripts/python -I tools/indice_ajustes.py y volver a armar)"))
        if not bien:
            a, b = set(viejo.splitlines()), set(nuevo.splitlines())
            for x in sorted(b - a)[:5]:
                print("   falta:", x[:140])
            for x in sorted(a - b)[:5]:
                print("   sobra:", x[:140])
        return 0 if bien else 1
    SALIDA.write_bytes(nuevo.encode("utf-8"))
    print(f"{SALIDA.relative_to(RAIZ)}: {len(out)} ajustes, {len(nuevo) // 1024} KB; sin texto fijo (se encuentran al abrir su página): {len(fuera)}")
    for p, t in fuera:
        print("   ", p, t[:80])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

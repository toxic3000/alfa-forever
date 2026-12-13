"""Lo que hacían las guías de nivel de una versión, para probar que las nuevas no pierden a quien va a media guía (1.7.4).

Uso:
  ALFA_DIST=<armado viejo> .venv/Scripts/python -I tools/escena.py volcar_guias.lua > volcado.txt
  python -I tools/guias_antes.py volcado.txt 1.7.3

Deja tools/banco/referencia/guias<versión>.lua: por cada cadena de raza («a/humano»), sus guías (id, desde, hasta),
las misiones que acepta cada paso con el nivel al que el plan llega a esa zona y la clave de un paso de en medio de
cada guía (lo que guarda «g.va»). Solo números y claves de pasos (P.Clave): nada de textos.
La usa tools/banco/prueba_174_guias_al_dia.lua.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    texto = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
    version = sys.argv[2]
    cadenas = {}
    for linea in texto.splitlines():
        m = re.match(r"VOLCAR GUIA (([ah])/([a-z]+)/(\d+)) (\d+) (\d+)", linea)
        if m:
            c = cadenas.setdefault(f"{m.group(2)}/{m.group(3)}", {"guias": [], "pasos": [], "claves": {}})
            c["guias"].append((m.group(1), int(m.group(5)), int(m.group(6))))
            continue
        m = re.match(r"VOLCAR PASO (([ah])/([a-z]+)/(\d+)) (\d+) (\S+) (\S+)", linea)
        if m:
            c = cadenas[f"{m.group(2)}/{m.group(3)}"]
            c["pasos"].append((m.group(1), int(m.group(5)), m.group(6), m.group(7)))
    if not cadenas:
        raise SystemExit("El volcado no trae guías (¿corrió volcar_guias.lua?)")
    out = [f"-- Las guías de nivel de la {version}, para prueba_174_guias_al_dia.lua (tools/guias_antes.py). No se edita.",
           "return {", f'  version = "{version}",']
    for nombre in sorted(cadenas):
        c = cadenas[nombre]
        orden = {g[0]: i + 1 for i, g in enumerate(c["guias"])}
        guias = ", ".join(f'{{ "{g}", {d}, {h} }}' for g, d, h in c["guias"])
        pasos = ";".join(f"{n}:{orden[g]}:{q}" for g, n, _k, q in c["pasos"] if q != "-")
        claves = {}
        for g, _d, _h in c["guias"]:
            de = [k for gg, _n, k, _q in c["pasos"] if gg == g]
            if de:
                claves[g] = de[len(de) // 2]
        cl = ", ".join(f'["{g}"] = "{k}"' for g, k in claves.items())
        out.append(f'  ["{nombre}"] = {{ guias = {{ {guias} }},\n    claves = {{ {cl} }},\n    pasos = "{pasos}" }},')
    out.append("}")
    destino = RAIZ / "tools" / "banco" / "referencia" / f"guias{version.replace('.', '')}.lua"
    destino.write_bytes(("\n".join(out) + "\n").encode("utf-8"))
    print(f"Escrito {destino.relative_to(RAIZ)}: {len(cadenas)} cadenas, {destino.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()

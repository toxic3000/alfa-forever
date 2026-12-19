"""Los textos nuevos de la 1.8.2 a la 1.8.9, por tamaño, para probar las cajas (1.9.0, textos).

Lee las claves en español de textos/deDE/Alfa_1.8.[2-9]*.json (todo lo traducido en esas versiones) y escribe
tools/banco/referencia/textos190.lua con tres listas: títulos (hasta 38 letras), botones (hasta 16) y cuerpos (de 90 a 200).
Solo entran claves que se pueden pintar sin más (nada de %s con posición, nada de %5.1f): `%s` y `%d` se rellenan en la escena.
La usa prueba_190_avisos_largos.lua, que con cada lengua toma las traducciones MÁS largas de cada lista.

Uso: python -I tools/textos_largos.py
"""
import glob
import json
import pathlib
import re

RAIZ = pathlib.Path(__file__).resolve().parent.parent


def main() -> int:
    claves = {}
    for f in sorted(glob.glob(str(RAIZ / "textos" / "deDE" / "Alfa_1.8.[2-9]*.json"))):
        for k in json.loads(pathlib.Path(f).read_text(encoding="utf-8")):
            claves[k] = True
    ok = [k for k in claves if "|" not in k and "\n" not in k and not re.search(r"%(?!%|[sd]\b|[sd][^a-zA-Z])", k.replace("%s", "").replace("%d", "")) and "%1$" not in k]
    ok = [k for k in ok if "%" not in k.replace("%s", "").replace("%d", "").replace("%%", "")]
    titulos = sorted(k for k in ok if 6 <= len(k) <= 38)
    botones = sorted(k for k in ok if 3 <= len(k) <= 16)
    cuerpos = sorted(k for k in ok if 90 <= len(k) <= 200)

    def lua(lista):
        return "{\n" + "".join('\t"%s",\n' % k.replace("\\", "\\\\").replace('"', '\\"') for k in lista) + "}"

    out = ("-- Generado por tools/textos_largos.py: no se edita a mano.\nTEXTOS190 = {\n titulos = " + lua(titulos) + ",\n botones = " + lua(botones)
           + ",\n cuerpos = " + lua(cuerpos) + ",\n}\n")
    destino = RAIZ / "tools" / "banco" / "referencia" / "textos190.lua"
    destino.write_text(out, encoding="utf-8", newline="\n")
    print(f"{len(titulos)} títulos, {len(botones)} botones, {len(cuerpos)} cuerpos -> {destino.name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

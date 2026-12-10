"""Los tipos de mensaje de la Red de La Jauría (1.4.7, mejora R66): docs/RED.md.

Uso:
  python -I tools/red.py            escribe docs/RED.md
  python -I tools/red.py --revisar  no escribe; termina con 1 si una letra se
                                    repite o si docs/RED.md está atrasado

Cada mensaje de la Red (src/Alfa_Manada/Red.lua) es «1<letra>|...»: la letra
dice qué es. Una letra que dos archivos escuchan a la vez se pisa sin decir
nada (el segundo oyente reemplaza al primero, o AlfaManada.Red.Escuchar lo
rechaza y ese módulo se queda sordo). Esta herramienta lee la tabla del
código (no de un comentario):
  * los tipos propios de Red.lua (`tipo == "H"`, ...);
  * `R.Oyentes.X = ...`, `M.Red.Oyentes["X"]`, `R.Oyentes[TIPO]` con su
    `local TIPO = "x"` o `Algo.TIPO = "x"` del mismo archivo;
  * `AlfaManada.Red.Escuchar("X", ...)` o `pcall(R.Escuchar, Algo.TIPO, ...)`.
tools/prueba.py la corre (línea RED) y falla con una letra repetida.
"""
import pathlib
import re
import string
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SRC = RAIZ / "src"
SALIDA = RAIZ / "docs" / "RED.md"
RED_LUA = SRC / "Alfa_Manada" / "Red.lua"

_COMENTARIO = re.compile(r"--\[(=*)\[.*?\]\1\]|--[^\n]*", re.S)
_TIPO_LOCAL = re.compile(r"^\s*local\s+(TIPO\w*)\s*=\s*\"([A-Za-z])\"", re.M)
_TIPO_CAMPO = re.compile(r"^\s*(\w+)\.(TIPO\w*)\s*=\s*\"([A-Za-z])\"", re.M)
_OYENTE = re.compile(r"Oyentes\s*(?:\.\s*([A-Za-z])\b|\[\s*(\"[A-Za-z]\"|[\w.]+)\s*\])\s*=(?!=)")
_ESCUCHAR = re.compile(r"(?:\.Escuchar\s*\(|Escuchar\s*,)\s*(\"[A-Za-z]\"|\w+\.TIPO\w*|TIPO\w*)\s*,")
_PROPIO = re.compile(r"tipo\s*==\s*\"([A-Za-z])\"")
_LIBRE = re.compile(r"Libres\s*\[\s*(\"[A-Za-z]\"|[\w.]+)\s*\]\s*=\s*true")


def sin_comentarios(texto: str) -> str:
    # (los textos entre comillas no llevan «--» en estos archivos; basta con esto)
    return _COMENTARIO.sub("", texto)


def _resolver(arg: str, locales: dict, campos: dict) -> str | None:
    arg = arg.strip()
    if arg.startswith('"'):
        return arg.strip('"')
    if "." in arg:
        return campos.get(arg)
    return locales.get(arg)


def tabla() -> dict:
    """-> {letra: [(archivo, línea, cómo), ...]} con cada lugar que escucha esa letra."""
    out: dict = {}

    def poner(letra, ruta, n, como):
        out.setdefault(letra, []).append((ruta.relative_to(RAIZ).as_posix(), n, como))

    for ruta in sorted(SRC.rglob("*.lua")):
        if ruta.parent.name == "Idiomas":
            continue
        crudo = ruta.read_text(encoding="utf-8", errors="replace")
        if "Oyentes" not in crudo and "Escuchar" not in crudo:
            continue
        texto = sin_comentarios(crudo)
        locales = {m.group(1): m.group(2) for m in _TIPO_LOCAL.finditer(texto)}
        campos = {f"{m.group(1)}.{m.group(2)}": m.group(3) for m in _TIPO_CAMPO.finditer(texto)}
        libres = set()
        for m in _LIBRE.finditer(texto):
            letra = _resolver(m.group(1), locales, campos)
            if letra:
                libres.add(letra)
        for linea_n, linea in enumerate(texto.splitlines(), 1):
            for m in _OYENTE.finditer(linea):
                letra = m.group(1) or _resolver(m.group(2), locales, campos)
                if letra and len(letra) == 1:
                    poner(letra, ruta, linea_n, "oyente" + (", libre" if letra in libres else ""))
            for m in _ESCUCHAR.finditer(linea):
                letra = _resolver(m.group(1), locales, campos)
                if letra and len(letra) == 1:
                    poner(letra, ruta, linea_n, "Escuchar")
    # Los de Red.lua mismo (H, P, X, J, K).
    if RED_LUA.exists():
        texto = sin_comentarios(RED_LUA.read_text(encoding="utf-8", errors="replace"))
        vistos = set()
        for linea_n, linea in enumerate(texto.splitlines(), 1):
            for m in _PROPIO.finditer(linea):
                if m.group(1) not in vistos:
                    vistos.add(m.group(1))
                    poner(m.group(1), RED_LUA, linea_n, "propio de la Red")
    return out


def repetidas(t: dict | None = None) -> list[str]:
    """Las letras que escucha más de un archivo (o el mismo dos veces)."""
    t = t if t is not None else tabla()
    malas = []
    for letra, lugares in sorted(t.items()):
        archivos = {a for a, _, _ in lugares}
        if len(lugares) > 1 and (len(archivos) > 1 or len(lugares) > len(archivos)):
            malas.append(f"«{letra}»: " + ", ".join(f"{a}:{n}" for a, n, _ in lugares))
    return malas


# 1.7.0 (C11): letras que nadie escucha en el juego pero que no están libres: una prueba las usa
# a propósito. Sin esto, docs/RED.md daba `q` como libre y `prueba_140_social.lua` la usa como «tipo
# que no se conoce» (si alguien la tomara, esa prueba ya no probaría lo que dice).
RESERVADAS = {
    "q": "tools/banco/prueba_140_social.lua: el «tipo que no se conoce» (debe seguir sin oyente)",
}


# 1.5.7 (integración): los subtipos de «1g» (Alfa aprende Forever): «1g|<subtipo>|...», leídos del código
# de src/Alfa_Manada/Aprende.lua (`tipo == "x"`), para que un subtipo nuevo quede en docs/RED.md.
APRENDE_LUA = SRC / "Alfa_Manada" / "Aprende.lua"


def subtipos_aprende() -> list[str]:
    if not APRENDE_LUA.is_file():
        return []
    texto = sin_comentarios(APRENDE_LUA.read_text(encoding="utf-8", errors="replace"))
    return sorted(set(_PROPIO.findall(texto)), key=lambda x: (x.lower(), x.islower()))


def armar(t: dict | None = None) -> str:
    t = t if t is not None else tabla()
    L = ["# Los tipos de la Red de La Jauría", "",
         "Lo arma `python -I tools/red.py` desde el código (no se edita a mano). Cada mensaje de la Red",
         "(`src/Alfa_Manada/Red.lua`, prefijo `AlfaManada`) es `1<letra>|...`. Una letra nueva: elige una",
         "libre de abajo, regístrala con `AlfaManada.Red.Escuchar(letra, fn, libre)` (o `M.Red.Oyentes[letra]`",
         "dentro de La Jauría) y vuelve a correr esta herramienta. `tools/prueba.py` falla si una letra se repite.",
         "",
         "(Sin números de línea a propósito: así el documento solo cambia cuando cambia una letra.)",
         "",
         "| Letra | Archivo | Cómo |",
         "|---|---|---|"]
    for letra in sorted(t, key=lambda x: (x.lower(), x.islower())):
        for a, _, como in t[letra]:
            L.append(f"| `{letra}` | `{a}` | {como} |")
    usadas = set(t)
    libres = [c for c in string.ascii_uppercase + string.ascii_lowercase if c not in usadas and c not in RESERVADAS]
    L += ["", f"**Libres ({len(libres)}):** " + " ".join(f"`{c}`" for c in libres), ""]
    if RESERVADAS:
        L += ["**Reservadas (sin oyente a propósito, no se usan):** "
              + "; ".join(f"`{c}` ({por})" for c, por in sorted(RESERVADAS.items())), ""]
    L += [
          "Notas: `1Y` es de Lya (`src/Alfa_Lya/EnGrupo.lua`, por susurro). Los mensajes de grupo de Rutas",
          "(`3S/3W/3P`, `Alfa_Rutas/RutaGrupo.lua`) y los de Lya en el grupo van por otro prefijo y no cuentan aquí.", ""]
    sub = subtipos_aprende()
    if sub:
        L += ["`1g` (Alfa aprende Forever, `src/Alfa_Manada/Aprende.lua`) lleva un subtipo: `1g|<subtipo>|...`.",
              "Los de hoy: " + " ".join(f"`{c}`" for c in sub) + ". Desde la 1.5.7, `e` es la entrada de una mazmorra",
              "de Forever: `1g|e|<mapa>|<plano>|<x>|<y>` (la comparte quien la vio desde fuera, nunca desde dentro).", ""]
    return "\n".join(L)


def reservadas_usadas(t: dict | None = None) -> list[str]:
    """1.7.0 (C11): una letra reservada que ya escucha alguien (la prueba que la usa dejaría de probar)."""
    t = t if t is not None else tabla()
    return [f"«{c}» está reservada ({RESERVADAS[c]}) y la escucha " + ", ".join(f"{a}:{n}" for a, n, _ in t[c])
            for c in sorted(RESERVADAS) if c in t]


def revisar() -> tuple[list[str], bool]:
    """-> (letras repetidas o reservadas en uso, docs/RED.md atrasado). Para tools/prueba.py."""
    t = tabla()
    texto = armar(t)
    atrasado = not SALIDA.exists() or SALIDA.read_text(encoding="utf-8") != texto
    return repetidas(t) + reservadas_usadas(t), atrasado


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    t = tabla()
    malas = repetidas(t)
    for m in malas:
        print("RED REPETIDA", m)
    for m in reservadas_usadas(t):
        print("RED RESERVADA", m)
        malas.append(m)
    texto = armar(t)
    if "--revisar" in sys.argv:
        atrasado = not SALIDA.exists() or SALIDA.read_text(encoding="utf-8") != texto
        print(f"RED: {len(t)} tipos, {len(malas)} letras repetidas{', docs/RED.md atrasado' if atrasado else ''}")
        return 1 if (malas or atrasado) else 0
    SALIDA.write_text(texto, encoding="utf-8")
    print(f"RED: {len(t)} tipos, {len(malas)} letras repetidas; escrito {SALIDA.relative_to(RAIZ).as_posix()}")
    return 1 if malas else 0


if __name__ == "__main__":
    sys.exit(main())

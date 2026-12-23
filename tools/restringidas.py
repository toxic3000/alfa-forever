"""Funciones restringidas del juego en el código de Alfa (1.4.3, mejora 98).

Uso:
  python -I tools/restringidas.py             revisa y falla si hay una llamada nueva
  python -I tools/restringidas.py --lista     enseña cada llamada con su archivo y línea
  python -I tools/restringidas.py --anotar    agrega las nuevas a tools/restringidas.json
                                              con «por revisar» (luego se escribe el porqué)

El juego marca algunas funciones con `HasRestrictions = true` en su
documentación (referencia/wow-ui-source/.../Blizzard_APIDocumentationGenerated):
llamadas por un addon fuera de un clic del jugador (o en combate) salen como
«Alfa_X se ha bloqueado de una acción...» (lo de C_Club.SendCharacterInvitation
en la 1.2.3, SetRaidTarget en la 1.2.7). Esto busca cada uso en `src/` y
`motor/` y lo compara con la lista revisada `tools/restringidas.json`
({"archivo|función": "por qué está bien"}). Una pareja archivo+función que no
está en la lista hace fallar la prueba: o se revisa (va desde un botón seguro,
un clic del jugador, o solo se pregunta si existe) y se anota con su porqué,
o se arregla.

Cuenta como uso: el nombre en el código (`C_Club.SendCharacterInvitation(`,
`SetRaidTarget(`) y el nombre entre comillas (`rawget(_G, "SetRaidTarget")`).
Los comentarios no cuentan; los textos de macros (`/cast`, `/target`) tampoco,
porque los ejecuta el botón seguro del juego.
"""
import json
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DOCS = RAIZ / "referencia" / "wow-ui-source" / "Interface" / "AddOns" / "Blizzard_APIDocumentationGenerated"
# (en una copia de trabajo de git, .claude/worktrees/<nombre>, la referencia esta en la carpeta principal)
if not DOCS.is_dir() and RAIZ.parent.name == "worktrees":
    DOCS = RAIZ.parents[2] / DOCS.relative_to(RAIZ)
LISTA = RAIZ / "tools" / "restringidas.json"
CARPETAS = ("src", "motor")
POR_REVISAR = "por revisar"
# Globales viejos (Blizzard_Deprecated) que son la misma función restringida.
ALIAS = {"SendChatMessage": "C_ChatInfo.SendChatMessage", "RunMacroText": "C_Macro.RunMacroText"}


def restringidas() -> dict:
    """-> {"C_Club.SendCharacterInvitation": "ClubDocumentation.lua", "SetRaidTarget": ...}"""
    out = {}
    if not DOCS.is_dir():
        return out
    for doc in sorted(DOCS.glob("*.lua")):
        texto = doc.read_text(encoding="utf-8", errors="replace")
        m = re.search(r'^\s*Namespace\s*=\s*"([\w.]+)"', texto, re.M)
        ns = m.group(1) if m else None
        # Los métodos de los marcos (Type = "ScriptObject"): se buscan como «:Nombre(».
        metodo = not ns and re.search(r'^\s*Type\s*=\s*"ScriptObject"', texto, re.M)
        # Solo la sección de funciones (los eventos y tablas también tienen Name).
        f = re.search(r"^\s*Functions\s*=\s*\n?\s*\{", texto, re.M)
        if not f:
            continue
        fin = re.search(r"^\s*(Events|Tables)\s*=", texto[f.end():], re.M)
        bloque = texto[f.end(): f.end() + fin.start()] if fin else texto[f.end():]
        # Cada función: «Name = "X", Type = "Function", ... HasRestrictions = true» antes del siguiente Name.
        partes = re.split(r'(?=^\s*Name\s*=\s*"[\w]+",\s*\n\s*Type\s*=\s*"Function")', bloque, flags=re.M)
        for p in partes:
            n = re.match(r'\s*Name\s*=\s*"(\w+)",\s*\n\s*Type\s*=\s*"Function"', p)
            if not n:
                continue
            cabeza = p.split("Arguments =")[0].split("Returns =")[0]
            if re.search(r"HasRestrictions\s*=\s*true", cabeza):
                out[(":" if metodo else (ns + "." if ns else "")) + n.group(1)] = doc.name
    # Los nombres viejos que el juego aún trae y llaman a una restringida.
    for viejo, nuevo in ALIAS.items():
        if nuevo in out and viejo not in out:
            out[viejo] = out[nuevo]
    return out




def limpiar(texto: str) -> str:
    """Quita comentarios y textos (guardando los renglones), salvo un texto que
    es solo un nombre (`"SetRaidTarget"`): ese se queda, sin comillas."""
    def sin(m):
        return re.sub(r"[^\n]", " ", m.group(0))

    def cadena(m):
        s = m.group(0)
        if re.fullmatch(r"[\"'][A-Za-z_][\w.]*[\"']", s):
            return " " + s[1:-1] + " "
        return sin(m)

    # Los textos primero (un «--» dentro de un texto no es comentario).
    out, i = [], 0
    patron = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|\[(=*)\[.*?\]\2\]', re.S)
    for m in patron.finditer(texto):
        out.append(texto[i:m.start()])
        s = m.group(0)
        out.append(cadena(m) if s[0] in "\"'" else sin(m))
        i = m.end()
    out.append(texto[i:])
    return "".join(out)


def usos(nombres: dict) -> list:
    """-> [(archivo, línea, función)] de cada uso en src/ y motor/."""
    globales = {n for n in nombres if "." not in n and not n.startswith(":")}
    con_ns = {n for n in nombres if "." in n}
    metodos = {n[1:] for n in nombres if n.startswith(":")}
    patron_m = re.compile(r":\s*(" + "|".join(sorted(map(re.escape, metodos), key=len, reverse=True)) + r")\s*\(") if metodos else None
    patron_g = re.compile(r"(?<![\w.:])(" + "|".join(sorted(map(re.escape, globales), key=len, reverse=True)) + r")\b") if globales else None
    patron_n = re.compile(r"(?<![\w.:])(" + "|".join(sorted(map(re.escape, con_ns), key=len, reverse=True)) + r")\b") if con_ns else None
    out = []
    for base in CARPETAS:
        for ruta in sorted((RAIZ / base).rglob("*.lua")):
            rel = ruta.relative_to(RAIZ).as_posix()
            texto = limpiar(ruta.read_text(encoding="utf-8", errors="replace"))
            for n, linea in enumerate(texto.split("\n"), 1):
                for p in (patron_g, patron_n):
                    if p:
                        for m in p.finditer(linea):
                            # «local SetRaidTarget = ...» o «function X.SetRaidTarget» no es llamar.
                            antes = linea[:m.start()]
                            if re.search(r"\bfunction\s*$", antes):
                                continue
                            out.append((rel, n, m.group(1)))
                if patron_m:
                    for m in patron_m.finditer(linea):
                        out.append((rel, n, ":" + m.group(1)))
    return out


def leer_lista() -> dict:
    try:
        return json.loads(LISTA.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def revisar(imprimir=False) -> list:
    """-> lista de problemas («nueva: archivo|función (línea)»)."""
    nombres = restringidas()
    if not nombres:
        return ["no encontré la documentación del juego (referencia/wow-ui-source, rama «forever»)"]
    lista = leer_lista()
    problemas, vistos = [], set()
    for rel, n, f in usos(nombres):
        clave = f"{rel}|{f}"
        vistos.add(clave)
        if imprimir:
            print(f"{rel}:{n} {f} -> {lista.get(clave, 'NUEVA')}")
        if clave not in lista:
            problemas.append(f"nueva: {clave} (línea {n}; revisar que vaya desde un clic o botón seguro y anotarla en tools/restringidas.json)")
        elif lista[clave] == POR_REVISAR:
            problemas.append(f"sin revisar: {clave} (línea {n}; escribir el porqué en tools/restringidas.json)")
    # Lo anotado que ya no se usa: se avisa (no falla) para mantener la lista limpia.
    for clave in sorted(set(lista) - vistos):
        if not clave.startswith("_"):
            print(f"RESTRINGIDAS: {clave} ya no se usa (quitarla de tools/restringidas.json)")
    return sorted(set(problemas))


def anotar() -> int:
    nombres = restringidas()
    lista = leer_lista()
    nuevas = 0
    for rel, n, f in usos(nombres):
        clave = f"{rel}|{f}"
        if clave not in lista:
            lista[clave] = POR_REVISAR
            nuevas += 1
    tmp = LISTA.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(dict(sorted(lista.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    os.replace(tmp, LISTA)
    print(f"RESTRINGIDAS: {nuevas} anotadas como «{POR_REVISAR}» en {LISTA.relative_to(RAIZ)}")
    return 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--anotar" in sys.argv:
        return anotar()
    problemas = revisar(imprimir="--lista" in sys.argv)
    for p in problemas:
        print("RESTRINGIDA", p)
    print(f"RESTRINGIDAS: {len(restringidas())} funciones restringidas en el juego, {len(problemas)} usos sin revisar")
    return 1 if problemas else 0


if __name__ == "__main__":
    sys.exit(main())

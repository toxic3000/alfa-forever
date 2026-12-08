"""Ajustes a la vista que nadie lee (1.5.9, equipo bugs).

En la 1.5.8 había unos 20 ajustes que se veían, se guardaban y no hacían nada: al cambiar el motor se
cuidó que el ajuste siguiera existiendo, no que alguien lo leyera. Esto junta cada ajuste que el jugador
puede tocar (`kind = ..., key = "grupo.clave"` de las páginas y `clave = "grupo.clave"` de los controles
y de la configuración inicial) y busca quién lo lee en el código de Alfa. El valor de fábrica, la
migración, el perfil y el propio control no cuentan: eso es guardarlo, no usarlo.

    python -I tools/ajustes_vivos.py             lista los que nadie lee (sale con 1 si hay uno nuevo)
    python -I tools/ajustes_vivos.py --aceptar   anota los de hoy en tools/ajustes_vivos.json

Uno que sí se lee de una forma rara: «-- ajuste: vivo (razón)» en la línea del control.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
ACEPTADOS = RAIZ / "tools" / "ajustes_vivos.json"
OK = "ajuste: vivo"
# Datos, textos e idiomas: ahí no hay lógica.
FUERA = ("Alfa_Datos", "Alfa_Guias", "Alfa_Senderos", "Alfa_Viajes", "Alfa_Ingles", "Alfa_Textos", "Idiomas")

CADENA_ID = re.compile(r"^local\s+(?:[\w, ]*\b)?(ID)\b[^=]*=\s*\"(\w+)\"", re.M)
# Un control a la vista: una página (kind + key) o un control del Kit / un paso de la bienvenida (clave).
CONTROL = re.compile(r"\bkind\s*=\s*\"(?!button|binding|note|header|text|divider)\w+\".*?\bkey\s*=\s*(?:(ID)\s*\.\.\s*)?\"([\w.]+)\"")
CLAVE = re.compile(r"\bclave\s*=\s*(?:(ID)\s*\.\.\s*)?\"([\w.]+\.[\w.]+|\.[\w.]+)\"")

# (una `clave` también nombra avisos y sugerencias: solo cuenta la de un control o la de un paso con su título)
CONTROL_KIT = re.compile(r"\bK\.(?:Interruptor|Desplegable|Deslizador|Casilla|Segmentos|Color|Campo)\w*\(|\bclave\s*=\s*\"[\w.]+\",\s*titulo\s*=")
# Grupos cuyo módulo no se llama igual: ahí sus ajustes se leen por su nombre corto.
CASA = {"qol": ("src/Alfa_Comodidades/", "AlfaComodidades")}


def sin_comentarios(t: str) -> str:
    """El código con los comentarios en blanco (las mismas líneas). Deja «-- ajuste: vivo»."""
    t = re.sub(r"--\[(=*)\[.*?\]\1\]", lambda m: "\n" * m.group(0).count("\n"), t, flags=re.S)
    out = []
    for l in t.split("\n"):
        corte = l.find("--")
        # (un «--» dentro de un texto: solo si hay comillas abiertas antes)
        while corte >= 0 and l[:corte].count('"') % 2 == 1:
            corte = l.find("--", corte + 2)
        out.append(l if corte < 0 or OK in l else l[:corte])
    return "\n".join(out)


def archivos(raiz: pathlib.Path):
    for base in ("motor", "src"):
        for p in sorted((raiz / base).rglob("*.lua")):
            rel = p.relative_to(raiz).as_posix()
            if any(f in rel for f in FUERA) or p.name == "Textos.lua":
                continue
            yield rel, sin_comentarios(p.read_text(encoding="utf-8", errors="replace"))


def juntar(raiz: pathlib.Path):
    """-> (codigo {rel: [líneas]}, controles {ruta: ["archivo:línea"]}, lineas_de_control {(rel, n)})"""
    codigo, controles, suyas = {}, {}, set()
    for rel, t in archivos(raiz):
        codigo[rel] = t.split("\n")
        m = CADENA_ID.search(t)
        ident = m.group(2) if m else None
        for n, l in enumerate(codigo[rel], 1):
            for patron in (CONTROL, CLAVE):
                if patron is CLAVE and not CONTROL_KIT.search(l):
                    continue
                for con_id, clave in patron.findall(l):
                    ruta = (ident + clave) if con_id and ident else clave
                    if ruta.count(".") < 1 or ruta.startswith(".") or ruta.endswith("."):
                        continue
                    suyas.add((rel, n))
                    if OK not in l:
                        controles.setdefault(ruta, []).append(f"{rel}:{n}")
    return codigo, controles, suyas


# Funciones que guardan o registran: nombrar ahí el ajuste no es leerlo.
ESCRIBE = re.compile(r"(?:^|[.:_])(?:Set|Poner\w*|poner\w*|AjusteDeFabrica|Fabrica|Restablecer\w*|SetShown|SetAttribute|Emitir|Escuchar)$")
# (la función, su primer argumento con coma si lo hay, y el texto)
LLAMADA = r"([A-Za-z_][\w.:]*)\(\s*(?:(?:[\w.]+|\"[\w.]+\")\s*,\s*)?\"%s\""


def lee(linea: str, ruta: str, grupo: str, nombre: str, del_grupo: bool) -> bool:
    if nombre not in linea:
        return False
    # get("grupo.clave"), N.Ajuste("grupo.clave")
    for f in re.findall(LLAMADA % re.escape(ruta), linea):
        if not ESCRIBE.search(f):
            return True
    # local CAPA = "grupo.clave"; tipo == "npc" and "grupo.clave" or "grupo.otra"
    if re.search(r"^\s*local\b.*\"%s\"|\b(?:and|or)\s+\"%s\"" % (re.escape(ruta), re.escape(ruta)), linea):
        return True
    # N.Get("grupo", "clave")
    for f in re.findall(r"([A-Za-z_][\w.:]*)\(\s*\"%s\"\s*,\s*\"%s\"" % (re.escape(grupo), re.escape(nombre)), linea):
        if not ESCRIBE.search(f):
            return True
    # ajustes.grupo.clave
    if re.search(r"\b%s\.%s\b(?!\s*=[^=])" % (re.escape(grupo), re.escape(nombre)), re.sub(r"\"[^\"]*\"", '""', linea)):
        return True
    if not del_grupo:
        return False
    # En un archivo que trata de ese grupo: N.Get(ID, "clave"), M.Opcion("clave"), s.clave
    for f in re.findall(LLAMADA % re.escape(nombre), linea):
        if not ESCRIBE.search(f):
            return True
    return bool(re.search(r"[\w\])]\.%s\b(?!\s*=[^=])" % re.escape(nombre), re.sub(r"\"[^\"]*\"", '""', linea)))


def revisar(raiz: pathlib.Path = RAIZ) -> dict:
    """-> {ruta: ["archivo:línea" de su control]} de los que nadie lee."""
    codigo, controles, suyas = juntar(raiz)
    # Claves armadas: "nucleo.limpia" .. id  (con al menos dos letras después del punto).
    armadas = set()
    grupos_de, todo_de = {}, {}
    for rel, lineas in codigo.items():
        todo = todo_de[rel] = "\n".join(lineas)
        m = CADENA_ID.search(todo)
        grupos_de[rel] = {g for g in re.findall(r"\"(\w+)(?:\.\w[\w.]*)?\"", todo)}
        if m:
            grupos_de[rel].add(m.group(2))
        for pre in re.findall(r"\"(\w+\.\w\w+)\"\s*\.\.", todo):
            armadas.add(pre)
        if m:
            for pre in re.findall(r"\(\s*ID\s*,\s*\"(\w\w+)\"\s*\.\.", todo):
                armadas.add(m.group(2) + "." + pre)
    mudos = {}
    for ruta, donde in controles.items():
        grupo, nombre = ruta.split(".", 1)
        ultimo = nombre.rsplit(".", 1)[-1]
        if any(ruta.startswith(pre) for pre in armadas):
            continue
        vivo = False
        for rel, lineas in codigo.items():
            del_grupo = grupo in grupos_de[rel] or rel.lower().startswith(f"src/alfa_{grupo.lower()}/")
            if not del_grupo and grupo in CASA:
                del_grupo = rel.startswith(CASA[grupo][0]) or CASA[grupo][1] in todo_de[rel]
            for n, l in enumerate(lineas, 1):
                if ultimo in l and (rel, n) not in suyas and lee(l, ruta, grupo, ultimo, del_grupo):
                    vivo = True
                    break
            if vivo:
                break
        if not vivo:
            mudos[ruta] = donde
    return mudos


def aceptados() -> set:
    if not ACEPTADOS.exists():
        return set()
    return set(json.loads(ACEPTADOS.read_text(encoding="utf-8")).get("ajustes") or ())


def nuevas(h: dict | None = None) -> tuple[list, int]:
    """-> (los nuevos, en texto; cuántos aceptados siguen). Para tools/prueba.py."""
    h = revisar() if h is None else h
    ya = aceptados()
    return ([f"nadie lee «{r}» ({', '.join(h[r][:2])})" for r in sorted(h) if r not in ya], sum(r in ya for r in h))


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    raiz = RAIZ
    if "--raiz" in sys.argv:  # (otra copia del código, para compararla)
        raiz = pathlib.Path(sys.argv[sys.argv.index("--raiz") + 1])
    h = revisar(raiz)
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Ajustes a la vista que nadie lee y que ya estaban (tools/ajustes_vivos.py --aceptar). Uno nuevo hace fallar tools/prueba.py.",
             "ajustes": sorted(h)}
        ACEPTADOS.write_bytes((json.dumps(d, ensure_ascii=False, indent=1) + "\n").encode("utf-8"))
        print(f"AJUSTES VIVOS: {len(h)} aceptados en {ACEPTADOS.relative_to(RAIZ).as_posix()}")
        return 0
    for r in sorted(h):
        print(f"{r}  ({', '.join(h[r][:3])})")
    n, viejos = nuevas(h)
    total = len(juntar(raiz)[1])
    print(f"AJUSTES VIVOS: {total} a la vista, {len(h)} sin quien los lea: {len(n)} nuevos ({viejos} aceptados)")
    return 1 if n else 0


if __name__ == "__main__":
    sys.exit(main())

"""¿Cada habilidad que citan los consejos de jefe existe de verdad, y es de ese jefe? (1.9.6)

Uso (desde la raíz):
  python -I tools/consejos_fuente.py            revisa y dice, por jefe, en qué base está cada habilidad
  python -I tools/consejos_fuente.py --tabla    además escribe la tabla para tools/banco/prueba_196_consejos_jefes.lua

Los consejos nuevos (src/Alfa_Mazmorras_Consejos/Consejos/*.lua) llevan hz = { números de habilidad }. Aquí se buscan
en las bases libres bajadas con tools/fuentes.py (solo lectura): VMaNGOS (creature_spells, creature_ai_events) y
CMaNGOS (creature_ai_scripts, creature_template_spells). Un consejo general vale si la habilidad es de algún jefe de
la mazmorra. Termina con 1 si alguna habilidad no es de su jefe en ninguna de las dos.
"""
import pathlib
import re
import sqlite3
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CONSEJOS = RAIZ / "src" / "Alfa_Mazmorras_Consejos" / "Consejos"

# Las que no cuelga de su jefe ninguna tabla porque las lanza otra habilidad suya, en cadena.
ENCADENADAS = {
    12483: 12479,  # el embrujo de Jammal'an: 12479 se lo pone al jugador, y lo que lo cambia de bando es 12483
}


def carpeta_fuentes() -> pathlib.Path:
    for r in (RAIZ, *RAIZ.parents):
        if (r / "fuentes" / "vmangos" / "mundo.sqlite").is_file():
            return r / "fuentes"
    sys.exit("No están las bases: tools/fuentes.py las baja.")


def abrir(ruta: pathlib.Path) -> sqlite3.Connection:
    c = sqlite3.connect(f"file:{ruta.as_posix()}?mode=ro", uri=True)
    c.row_factory = sqlite3.Row
    return c


def de_vmangos(c, npc: int) -> set:
    ids = set()
    for r in c.execute("select spell_list_id from creature_template where entry=?", (npc,)):
        for s in c.execute("select * from creature_spells where entry=?", (r[0],)):
            ids |= {s[f"spellId_{k}"] for k in range(1, 9)}
    for e in c.execute("select * from creature_ai_events where creature_id=?", (npc,)):
        for k in (1, 2, 3):
            for a in c.execute("select datalong from creature_ai_scripts where id=? and command=15", (e[f"action{k}_script"],)):
                ids.add(a[0])
    return ids - {0, None}


def de_cmangos(c, npc: int) -> set:
    ids = set()
    for e in c.execute("select * from creature_ai_scripts where creature_id=?", (npc,)):
        ids |= {e[f"action{k}_param1"] for k in (1, 2, 3) if e[f"action{k}_type"] == 11}
    for s in c.execute("select * from creature_template_spells where entry=?", (npc,)):
        ids |= {s[f"spell{k}"] for k in range(1, 11)}
    return ids - {0, None}


def citadas(archivo: pathlib.Path):
    """-> [(jefe | None, {habilidades})] de un archivo de consejos."""
    texto = archivo.read_text(encoding="utf-8")
    compartidos = {m[1]: numeros(m[2]) for m in re.finditer(r"local (\w+) = \{(.*?hz = \{[^}]*\}) \}", texto, re.S)}
    out = []
    cuerpo = texto[texto.index("M.Consejos[\""):]
    trozos = re.split(r"\n\t(?=general = |\[\d+\] = )", cuerpo)[1:]
    for t in trozos:
        jefe = re.match(r"\[(\d+)\]", t)
        ids = numeros(t)
        for nombre, suyos in compartidos.items():
            if re.search(rf"\b{nombre}\b", t):
                ids |= suyos
        out.append((int(jefe[1]) if jefe else None, ids))
    return out


def numeros(t: str) -> set:
    return {int(n) for lista in re.findall(r"hz = \{([^}]*)\}", t) for n in re.findall(r"\d+", lista)}


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    f = carpeta_fuentes()
    v, c = abrir(f / "vmangos" / "mundo.sqlite"), abrir(f / "cmangos" / "mundo.sqlite")
    malo, tabla = False, []
    for archivo in sorted(CONSEJOS.glob("*.lua")):
        if "hz = {" not in archivo.read_text(encoding="utf-8"):
            continue
        print("--", archivo.name)
        lista = citadas(archivo)
        todas = set()
        for npc, ids in lista:
            if npc is None:
                continue
            vm, cm = de_vmangos(v, npc), de_cmangos(c, npc)
            todas |= vm | cm
            for i in sorted(ids):
                base = ENCADENADAS.get(i, i)
                donde = [n for n, s in (("VMaNGOS", vm), ("CMaNGOS", cm)) if base in s]
                hay = v.execute("select 1 from spell_template where entry=?", (i,)).fetchone()
                if not donde or not hay:
                    malo = True
                print(f"  {npc} {i}: {' y '.join(donde) if donde and hay else 'NO ESTÁ'}")
            suyas = sorted((vm | cm | {k for k, b in ENCADENADAS.items() if b in vm | cm}) - {0})
            tabla.append(f"  [{npc}] = {{ {', '.join(map(str, suyas))} }},")
        for npc, ids in lista:
            for i in sorted(ids if npc is None else ()):
                if i not in todas:
                    malo = True
                    print(f"  general {i}: NO ESTÁ")
    if "--tabla" in sys.argv:
        print("\n".join(tabla))
    print("Mal: hay habilidades que no son de su jefe." if malo else "Bien: todas son de su jefe.")
    return 1 if malo else 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Alfa - Mundo: con quién puede tratar cada facción y qué oficio enseña cada entrenador (1.5.0, R53).

Uso (desde la raíz; antes `python -I tools/fuentes.py`):
  python -I tools/servicios.py           escribe src/Alfa_Mundo/ServiciosDatos.lua
  python -I tools/servicios.py --ver     solo cuenta

AlfaDatos ya dice qué hace cada PNJ (sus banderas: vende, entrena, repara, posada...),
pero no a qué facción atiende ni qué oficio enseña un entrenador de oficios. Esto lo
saca de VMaNGOS (GPL-2.0 o posterior) y, para lo que enseña, también de CMaNGOS
Classic-DB (GPL-3.0); solo números:
  - facción: creature_template.faction -> faction_template.hostile_mask (2 Alianza,
    4 Horda): 1 te atiende solo la Alianza, 2 solo la Horda, 3 las dos, 0 ninguna;
  - oficio: los hechizos que enseña (npc_trainer y su plantilla) -> la línea de oficio
    de cada hechizo (skill_line_ability); la que más se repite.
Solo los PNJ con algo que ofrecer (vende, entrena, repara, posada, banco, subasta,
establos) que tienen algún lugar en el mundo (creature). Ningún nombre ni texto.

Formato (src/Alfa_Mundo/ServiciosDatos.lua): M.SERVICIOS = [[ una línea por PNJ
«id<TAB>facción[;oficio]» ]], en orden de id (Servicios.lua la busca por bytes).
"""
from __future__ import annotations

import collections
import pathlib
import sqlite3
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
FUENTE = RAIZ / "fuentes" / "vmangos" / "mundo.sqlite"
SALIDA = RAIZ / "src" / "Alfa_Mundo" / "ServiciosDatos.lua"
PATCH = 10        # 1.12 en VMaNGOS
BUILD = 5875
# npcflag: 4 vende, 16 entrena, 128 posada, 256 banco, 4096 subasta, 8192 establos, 16384 repara
OFRECE = 4 | 16 | 128 | 256 | 4096 | 8192 | 16384
OFICIOS = {164, 165, 171, 182, 186, 197, 202, 333, 393, 129, 185, 356}
CABECERA = ("-- Alfa - Mundo: armado por tools/servicios.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS\n"
            "-- Classic-DB (GPL-3.0); no se edita a mano.\n"
            "-- Solo números: id del PNJ, a quién atiende (1 Alianza, 2 Horda, 3 las dos, 0 ninguna) y, de un\n"
            "-- entrenador de oficios, la línea de su oficio. Lo lee Servicios.lua (R53).\n"
            "local _, M = ...\n")


def main() -> int:
    if not FUENTE.exists():
        print(f"Falta {FUENTE}: corre python -I tools/fuentes.py")
        return 1
    v = sqlite3.connect(f"file:{FUENTE.as_posix()}?mode=ro", uri=True)
    v.row_factory = sqlite3.Row
    hostil = {}
    for r in v.execute("select id, build, hostile_mask from faction_template order by build"):
        if r["build"] <= BUILD:
            hostil[r["id"]] = r["hostile_mask"] or 0
    plantillas = {}
    for r in v.execute("select entry, patch, faction, npc_flags, trainer_type, trainer_id from creature_template order by patch"):
        if r["patch"] <= PATCH:
            plantillas[r["entry"]] = r
    con_lugar = {r[0] for r in v.execute("select distinct id from creature")}
    linea_de = {}
    for r in v.execute("select spell_id, skill_id, build from skill_line_ability order by build"):
        if r["build"] <= BUILD and r["skill_id"] in OFICIOS:
            linea_de[r["spell_id"]] = r["skill_id"]
    # Lo que enseña cada uno: de las dos bases (VMaNGOS y CMaNGOS Classic-DB, GPL-3.0),
    # por su lista propia o por su plantilla; el oficio es la habilidad que pide el
    # hechizo (reqskill) o, si no, la línea del hechizo.
    ensena = collections.defaultdict(collections.Counter)

    def anotar(clave, spell, req):
        linea = req if req in OFICIOS else linea_de.get(spell)
        if linea:
            ensena[clave][linea] += 1
    for tabla in ("npc_trainer", "npc_trainer_template"):
        for r in v.execute(f"select entry, spell, reqskill, build_min from {tabla}"):
            if (r["build_min"] or 0) <= BUILD:
                anotar((tabla, r["entry"]), r["spell"], r["reqskill"])
    cm = RAIZ / "fuentes" / "cmangos" / "mundo.sqlite"
    plantilla_cm = {}
    if cm.exists():
        c = sqlite3.connect(f"file:{cm.as_posix()}?mode=ro", uri=True)
        for e, sp, req in c.execute("select entry, spell, reqskill from npc_trainer"):
            anotar(("cm", e), sp, req)
        for e, sp, req in c.execute("select entry, spell, reqskill from npc_trainer_template"):
            anotar(("cmt", e), sp, req)
        plantilla_cm = {e: t for e, t in c.execute("select Entry, TrainerTemplateId from creature_template") if t}
    filas = []
    for e in sorted(plantillas):
        r = plantillas[e]
        if not ((r["npc_flags"] or 0) & OFRECE) or e not in con_lugar:
            continue
        h = hostil.get(r["faction"], 0)
        f = (0 if h & 2 else 1) | (0 if h & 4 else 2)
        oficio = None
        if (r["npc_flags"] or 0) & 16 and r["trainer_type"] == 2:
            c = (ensena.get(("npc_trainer", e)) or ensena.get(("npc_trainer_template", r["trainer_id"] or 0))
                 or ensena.get(("cm", e)) or ensena.get(("cmt", plantilla_cm.get(e, 0))))
            if c:
                oficio = c.most_common(1)[0][0]
        filas.append(f"{e}\t{f}" + (f";{oficio}" if oficio else ""))
    texto = CABECERA + "M.SERVICIOS = [[\n" + "\n".join(filas) + "\n]]\n"
    oficios = sum(1 for x in filas if ";" in x)
    print(f"{len(filas)} PNJ con servicios ({oficios} entrenadores de oficio con su oficio), {len(texto.encode()) // 1024} KB")
    if "--ver" not in sys.argv:
        SALIDA.write_bytes(texto.encode("utf-8"))
        print(f"Escrito {SALIDA.relative_to(RAIZ).as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

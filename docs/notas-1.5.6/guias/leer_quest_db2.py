"""Lee las DB2 de misiones del cliente de Forever (solo lectura) y resume qué traen."""
import json
import pathlib
import sys
from collections import Counter

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import casc  # noqa

AQUI = pathlib.Path(__file__).resolve().parent
fids = json.loads((AQUI / "tablas_quest.json").read_text(encoding="utf-8"))
c = casc.Casc()
datos = json.loads((RAIZ / "fuentes" / "datos" / "alfa_datos.json").read_text(encoding="utf-8"))
base = {int(k) for k in datos["misiones"]}

res = {}
for nombre in ["QuestV2", "QuestPOIBlob", "QuestPOIPoint", "QuestObjective", "QuestLineXQuest", "QuestXP",
               "QuestInfo", "QuestSort", "QuestV2CliTask", "QuestHub", "AreaPOI", "QuestLine"]:
    fid = fids.get(nombre)
    try:
        t = c.tabla(fid)
    except Exception as e:  # noqa
        print(nombre, fid, "error", e)
        continue
    ids = sorted(t)
    print(f"== {nombre} ({fid}): {len(t)} filas; ids {ids[:3]}..{ids[-3:] if ids else ''}")
    for k in ids[:3] + ids[-3:]:
        print("   ", k, t[k][:14])
    res[nombre] = {str(k): v for k, v in t.items()}

(AQUI / "quest_db2.json").write_text(json.dumps(res, default=str), encoding="utf-8")

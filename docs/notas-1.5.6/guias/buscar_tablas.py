"""Busca en una sola pasada varias DB2 de misiones en el cliente de Forever (solo lectura)."""
import sys, pathlib, json
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import casc  # noqa

NOMBRES = ["QuestV2", "QuestPOIBlob", "QuestPOIPoint", "QuestXP", "QuestInfo", "QuestLineXQuest",
           "QuestLine", "QuestSort", "QuestObjective", "QuestV2CliTask", "QuestPOIPointCliTask",
           "QuestPOIBlobCliTask", "QuestMoneyReward", "QuestFactionReward", "QuestPackageItem",
           "Creature", "CreatureDisplayInfo", "AreaPOI", "QuestHub", "UiMapAssignment"]
c = casc.Casc()
hs = {casc.hash_tabla(n): n for n in NOMBRES}
hallado = {}
for fid in sorted(set(c.por_id) | set(c.otras)):
    try:
        h = c.hash_de(fid)
    except Exception:
        continue
    if h in hs:
        hallado[hs[h]] = fid
        print("hallada", hs[h], fid, flush=True)
print(json.dumps(hallado))
out = pathlib.Path(__file__).with_name("tablas_quest.json")
out.write_text(json.dumps(hallado), encoding="utf-8")

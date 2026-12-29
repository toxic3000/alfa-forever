"""Revisa que las traducciones nuevas usen los mismos términos que las de antes (1.9.0, textos).

Para cada término del juego de Alfa (la manada, el recuadro, la flecha, los oficios, el botín, Planes...) hay una palabra que cada
lengua ya usa en sus textos de siempre (alemán «Rudel» y «Tracker», francés «meute» y «suivi», ruso «стая» y «трекер»...). Este
recorrido mira los textos de textos/<lengua>/Alfa_1.8.[2-9]*.json Alfa_1.9*.json y Alfa_2.*.json y dice cuáles hablan del término (en la clave en
español) y no traen la palabra de siempre en su traducción. Es una lista para REVISAR a mano (a veces la frase se dice de otro modo
a propósito): una excepción con razón va en tools/glosario_textos.json como {"lengua|clave": "razón"}.

Uso:  python -I tools/glosario_textos.py [lengua,lengua]      lista y cuenta; termina con 1 si hay sin revisar
"""
import glob
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
# término (regex sobre la clave en español) -> { lengua: regex de la palabra de siempre en la traducción }
GLOSARIO = {
    "manada": (r"\bmanada\b", {"deDE": r"rudel", "frFR": r"meute", "ptBR": r"matilha", "ruRU": r"стая|стаи|стаю|стае|стаей|стай", "koKR": r"무리", "zhCN": r"狼群", "zhTW": r"狼群"}),
    "recuadro": (r"\brecuadro\b", {"deDE": r"tracker", "frFR": r"suivi", "ptBR": r"rastreador", "ruRU": r"трекер", "koKR": r"추적", "zhCN": r"追踪", "zhTW": r"追蹤"}),
    "flecha": (r"\bflecha\b", {"deDE": r"pfeil", "frFR": r"flèche", "ptBR": r"seta", "ruRU": r"стрел", "koKR": r"화살표", "zhCN": r"箭头", "zhTW": r"箭頭"}),
    "misión": (r"\bmisi[oó]n(es)?\b", {"deDE": r"quest", "frFR": r"quête", "ptBR": r"miss", "ruRU": r"задани", "koKR": r"퀘스트", "zhCN": r"任务", "zhTW": r"任務"}),
    "botín": (r"\bbot[ií]n\b", {"deDE": r"beute", "frFR": r"butin", "ptBR": r"saque", "ruRU": r"добыч", "koKR": r"전리품", "zhCN": r"战利品", "zhTW": r"戰利品"}),
    "oficio": (r"\boficios?\b", {"deDE": r"beruf", "frFR": r"métier", "ptBR": r"profiss", "ruRU": r"професси", "koKR": r"전문", "zhCN": r"专业", "zhTW": r"專業"}),
    "mazmorra": (r"\bmazmorras?\b", {"deDE": r"dungeon", "frFR": r"donjon", "ptBR": r"masmorra", "ruRU": r"подземель", "koKR": r"던전", "zhCN": r"地下城", "zhTW": r"地城"}),
    "bolsas": (r"\bbolsas?\b", {"deDE": r"tasche", "frFR": r"sac", "ptBR": r"bolsa", "ruRU": r"сумк|сумок", "koKR": r"가방", "zhCN": r"背包", "zhTW": r"背包"}),
    "subasta": (r"\bsubastas?\b", {"deDE": r"auktion", "frFR": r"enchère|hôtel des ventes|ventes", "ptBR": r"leil", "ruRU": r"аукцион", "koKR": r"경매", "zhCN": r"拍卖", "zhTW": r"拍賣"}),
    "jefe": (r"\bjefes?\b", {"deDE": r"boss", "frFR": r"boss", "ptBR": r"chefe", "ruRU": r"босс", "koKR": r"우두머리|보스", "zhCN": r"首领|BOSS", "zhTW": r"首領|BOSS"}),
}


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    lenguas = (sys.argv[1].split(",") if len(sys.argv) > 1 else list(next(iter(GLOSARIO.values()))[1]))
    excep = {}
    p = RAIZ / "tools" / "glosario_textos.json"
    if p.exists():
        excep = json.loads(p.read_text(encoding="utf-8"))
    n = 0
    for loc in lenguas:
        for f in sorted(glob.glob(str(RAIZ / "textos" / loc / "Alfa_[12].*.json"))):
            nombre = pathlib.Path(f).name
            if not re.match(r"Alfa_(1\.8\.[2-9]|1\.9|2\.)", nombre):
                continue
            for k, v in json.loads(pathlib.Path(f).read_text(encoding="utf-8")).items():
                for termino, (rx, por_lengua) in GLOSARIO.items():
                    if re.search(rx, k, re.I) and loc in por_lengua and not re.search(por_lengua[loc], v, re.I):
                        if f"{loc}|{k}" in excep:
                            continue
                        n += 1
                        print(f"{loc} [{nombre[5:-5]}] «{termino}»: {k[:90]}\n      => {v[:130]}")
    print(f"GLOSARIO: {n} traducciones nuevas sin la palabra de siempre")
    return 1 if n else 0


if __name__ == "__main__":
    sys.exit(main())

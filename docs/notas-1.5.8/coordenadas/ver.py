import sys, json, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from sv import cargar
d = cargar(sys.argv[1], sys.argv[2])
for clave in sys.argv[3].split("/"):
    if clave.isdigit() and int(clave) in d: clave = int(clave)
    d = d[clave]
print(json.dumps(d, ensure_ascii=False, indent=1, default=str)[: int(sys.argv[4]) if len(sys.argv) > 4 else 6000])

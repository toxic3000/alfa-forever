import json, os, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
d = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "calidad.json"), encoding="utf-8"))
NOM = {1411: 'Durotar', 1412: 'Mulgore', 1413: 'Baldíos', 1441: 'Mil Agujas', 1444: 'Feralas', 1445: 'Revolcafango', 1446: 'Tanaris', 1449: "Un'Goro", 1443: 'Desolace', 1442: 'Espolón', 1440: 'Vallefresno', 1454: 'Orgrimmar', 1456: 'Cima del Trueno', 1433: 'Crestagrana', 1432: 'Loch Modan', 1426: 'Dun Morogh', 1455: 'Forjaz', 1416: 'Alterac', 1458: 'Entrañas', 1425: 'Tierras Interiores', 1418: 'Tierras Inhóspitas', 1436: 'Páramos de Poniente', 1429: 'Elwynn', 1453: 'Ventormenta', 1427: 'Garganta', 1428: 'Estepas', 2548: 'puerto del este', 1431: 'Bosque del Ocaso', 1437: 'Los Humedales', 1417: 'Arathi', 1424: 'Trabalomas', 1447: 'Azshara', 1448: 'Frondavil', 1439: 'Costa Oscura', 1450: 'Claro de la Luna', 1451: 'Silithus', 1452: 'Cuna del Invierno'}
c = Counter(); ej = {}
n = 0
for f in d:
    b = f.get('sinTope') or (f.get('yd') if 'yd' in f and not f['corredor'] else None)
    if not (b and f['redPts'] > 2):
        continue
    n += 1
    if f['red'] > 2 * b:
        k = " / ".join(sorted([NOM.get(f['zo'], str(f['zo'])), NOM.get(f['zd'], str(f['zd']))]))
        c[k] += 1
        ej.setdefault(k, (round(f['red']), round(b), round(f['recto'])))
print("pares donde la red de bots mide más del doble que el mapa a pie: %d de %d" % (sum(c.values()), n))
for k, v in c.most_common(20):
    print("   %-40s %2d  ej. red %d / mapa a pie %d / recta %d" % (k, v, *ej[k]))

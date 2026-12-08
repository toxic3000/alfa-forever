import re,glob,sys
from collections import Counter
NOM={1453:'Ventormenta',1455:'Forjaz',1457:'Darnassus',1424:'Trabalomas',1416:'Alterac',1417:'Arathi',1434:'Tuercespina',1431:'Ocaso',1433:'Crestagrana',1437:'Humedales',1435:'Penas',1432:'LochModan',1418:'Baldias',1419:'Devastadas',1440:'Vallefresno',1441:'MilAgujas',1442:'Espolon',1443:'Desolace',1445:'Marjal',1446:'Tanaris',1444:'Feralas',1436:'Poniente',1439:'CostaOsc',1429:'Elwynn',1426:'DunMorogh',1438:'Teldrassil',1413:'Baldios',1425:'TInterior',1422:'PesteO',1423:'PesteE',1427:'Garganta',1428:'Ardientes',1447:'Azshara',1448:'Frondavil',1449:'UnGoro',1451:'Silithus',1452:'CunaInv',1450:'ClaroLuna',1447:'Azshara',1454:'Orgrimmar',1456:'CimaTrueno',1458:'Entranas',1411:'Durotar',1412:'Mulgore',1420:'Tirisfal',1421:'ArgenteosB'}
base=sys.argv[1] if len(sys.argv)>1 else 'src'
solo=sys.argv[2] if len(sys.argv)>2 else None
tot={}
for f in sorted(glob.glob(base+'/Alfa_Guias_*/Pasos*.lua')):
    t=open(f,encoding='utf-8').read()
    for m in re.finditer(r'G\.Registrar\(\{ id = "([^"]+)".*?pasos = \[\[\n(.*?)\]\]',t,re.S):
        gid,txt=m.groups()
        est=[]; 
        for l in txt.split('\n'):
            if l.startswith('Z'):
                z=l[1:].split(); z0=int(z[0]); 
                if est and est[-1][0]==z0: continue
                est.append([z0,z[1] if len(z)>1 else '',0,0])
            elif l.strip() and est:
                est[-1][2]+=1; est[-1][3]+=len(re.findall(r'(?:^| )E\d',l))
        n=len(est); tot[gid]=(n,sum(1 for e in est if e[2]<=3),sum(e[2] for e in est))
        if solo==gid:
            print(gid,' > '.join(f"{NOM.get(e[0],e[0])}({e[1]}:{e[2]}p,{e[3]}e)" for e in est))
for g,v in tot.items(): print(g,'estancias',v[0],'de <=3 pasos',v[1],'pasos',v[2])

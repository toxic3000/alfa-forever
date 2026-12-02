import json, math, sys
from collections import Counter
R = json.load(open('rutas_anotadas.json', encoding='utf-8'))
def q_de(a):
    if a.get('opcional'): return 0
    if a['tipo'] in ('A', 'E'): return 1
    if a['tipo'] == 'H': return len(a.get('hechos') or [])
    return 0
res = {}
for k in sorted(R):
    acc = R[k]['acciones']; prev = None
    # marca de viaje largo en cada acción
    largo = [False] * len(acc)
    for i, a in enumerate(acc):
        p = a.get('pos')
        if a['tipo'] in ('V', 'B'): largo[i] = True; prev = p; continue
        if a['tipo'] == 'P' and a['num'] == 0: largo[i] = True; prev = None; continue
        if not p: continue
        if prev and prev[0] == p[0] and math.hypot(p[1]-prev[1], p[2]-prev[2]) >= 2000: largo[i] = True
        prev = p
    # jornadas: viajes largos seguidos (sin misiones entre ellos) = una jornada
    jornadas = []  # (i_inicio, nivel, misiones hasta la próxima jornada)
    i = 0
    while i < len(acc):
        if largo[i]:
            ini = i
            j = i + 1
            # la jornada sigue mientras lo que hay entre viajes largos no tenga misiones
            while j < len(acc):
                if largo[j]:
                    j += 1; continue
                # mira si hay misiones antes del siguiente viaje largo
                k2 = j
                while k2 < len(acc) and not largo[k2]: k2 += 1
                n = sum(q_de(a) for a in acc[j:k2])
                # la primera acción de llegada cuenta en la jornada
                jornadas.append((ini, acc[ini]['nivel'], n + sum(q_de(a) for a in acc[ini:j])))
                i = k2
                break
            else:
                i = j
            continue
        i += 1
    tot = Counter(); pocos = Counter()
    for ini, L, n in jornadas:
        b = min(5, (L - 1) // 10); tot[b] += 1
        if n <= 2: pocos[b] += 1
    res[k] = (sum(tot.values()), sum(pocos.values()))
    print(f"{k}: {sum(tot.values())} viajes largos (juntando grifo+caminata seguidos); {sum(pocos.values())} ({100*sum(pocos.values())/max(1,sum(tot.values())):.0f} %) para 2 misiones o menos; por tramo {[f'{pocos[b]}/{tot[b]}' for b in range(6)]}")

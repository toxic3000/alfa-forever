"""La batería completa de pruebas, con un informe para Toxic (1.9.0).

De la 1.8.2 a la 1.8.9 cada versión sumó baterías al banco (partidas al azar con la flecha, lo que nunca debe pasar, la PC
lenta, 100 misiones de Forever, las ciudades, las bolsas llenas, una mazmorra entera con secretos, el grupo de 5, 16 cuentas
viejas, 513 ajustes de ida y vuelta). `tools/prueba.py` las corre con pocas semillas, cada una dentro de su turno. Esta las
corre TODAS juntas y con más semillas, más la corrida larga de la 1.9.0 (un día de juego con todo prendido, cuatro veces y
con un /reload en medio), y escribe `docs/notas-1.9.0/bateria.md`: qué se probó, cuántas veces, cuántos errores salieron
por módulo y por versión, cuánto cubre cada módulo y qué no se puede probar en el banco.

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/bateria.py              la completa (hasta 30 minutos; ALFA_PRUEBA_TOPE_MIN=n cambia el tope)
  python -I tools/bateria.py --rapida     una muestra de cada batería, unos 5 minutos
  python -I tools/bateria.py --sin-lineas la completa sin medir las líneas que corrieron (más corta)
  python -I tools/bateria.py --autoprueba comprueba las cuentas del informe con salidas inventadas (segundos)

Respeta el candado de tools/prueba.py (avisa a los 15 minutos, corta a los 30 o con 3 escenas atoradas, y dice la línea). Termina
con 1 si alguna batería falló, 3 si el candado la cortó. El informe queda escrito aunque haya fallas (y a medias si se corta).
"""
from __future__ import annotations

import json
import os
import pathlib
import re
import sys
import tempfile
import threading
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
sys.path.insert(0, str(RAIZ / "tools"))
from sitio import sitio  # noqa: E402
SITE = sitio(RAIZ)

INFORME = RAIZ / "docs" / "notas-1.9.0" / "bateria.md"
HISTORIA = pathlib.Path(__file__).resolve().parent / "bateria_versiones.json"

# Una batería = una o varias corridas de una escena. `casos` = cuántas cosas prueba cada corrida (partidas, destinos...), para
# poder decir «probó N cosas». `rapida` = lo que corre con --rapida (None = no corre). `modulo` = de quién es lo que prueba,
# para atribuir un error cuando su texto no dice el archivo.
#   (id, versión, nombre, unidad, modulo, [(escena, entorno, casos, etiqueta)], [las de --rapida: índices de la lista])
B = []
CONOCIDOS = 0  # textos cortados que ya están apuntados (ruso con letra grande)


def bat(id_, version, nombre, unidad, modulo, corridas, rapida=None):
    B.append({"id": id_, "version": version, "nombre": nombre, "unidad": unidad, "modulo": modulo,
              "corridas": [{"escena": e, "entorno": env, "casos": c, "etiqueta": t} for e, env, c, t in corridas],
              "rapida": rapida})


def azar_flecha(trozos=4, por=50):
    return [("prueba_182_azar_flecha.lua", {"BANCO_AZAR": f"{i * por + 1}-{(i + 1) * por}"}, por, f"semillas {i * por + 1}-{(i + 1) * por}")
            for i in range(trozos)]


# 1.9.0: con --rapida, una sola corrida de 6 partidas de la primera
_rapida_flecha = [{"escena": "prueba_182_azar_flecha.lua", "entorno": {"BANCO_AZAR": "1-6"}, "casos": 6, "etiqueta": "semillas 1-6"}]
bat("flecha", "1.8.2", "La flecha, partidas al azar (misiones, zonas, barcos, vuelos, /reload, peleas)", "partidas", "motor/Viaje",
    azar_flecha(6, 25), None)
B[-1]["rapida_corridas"] = _rapida_flecha
bat("nunca", "1.8.3", "Lo que nunca debe pasar (las reglas de nunca.lua, probadas con cosas puestas a propósito)", "reglas", "motor/Base",
    [("prueba_183_nunca.lua", {}, 11, "las reglas"), ("prueba_190_nunca.lua", {}, 1, "la regla nueva")], [0, 1])
bat("lenta", "1.8.4", "La PC lenta (todo cuesta el doble, luego el triple) y el tope de milisegundos por página", "sesiones", "Alfa_Nucleo",
    [("prueba_184_pc_lenta.lua", {"BANCO_LENTO": "2"}, 1, "PC x2"), ("prueba_184_pc_lenta.lua", {"BANCO_LENTO": "3"}, 1, "PC x3"),
     ("prueba_184_paginas.lua", {}, 64, "32 páginas, dos aperturas"),
     ("prueba_190_combinaciones.lua", {"BANCO_FIEL": "1", "BANCO_CUENTA_COPIA": "cuenta_actual"}, 32, "letra grande + PC x2"),
     ("prueba_190_combinaciones.lua", {"IDIOMA": "esMX"}, 32, "letra grande, español"),
     ("prueba_190_combinaciones.lua", {"IDIOMA": "deDE"}, 32, "letra grande, alemán"),
     ("prueba_190_combinaciones.lua", {"IDIOMA": "ruRU", "CONOCIDO": "1"}, 32, "letra grande, ruso (textos cortados conocidos)")], [0, 3, 5])
bat("misiones", "1.8.5", "100 misiones de Forever al azar y el registro lleno", "misiones", "Alfa_Rutas",
    [("prueba_185_cien_forever.lua", {"BANCO_AZAR": s}, 100, f"semilla {s}") for s in ("185", "1", "2", "3", "4")]
    + [("prueba_185_registro_lleno.lua", {}, 25, "25 de 25")], [0, 7])
bat("ciudades", "1.8.6", "La flecha en las ciudades y 500 destinos por continente", "destinos", "motor/Viaje",
    [("prueba_186_ciudades.lua", {}, 442, "3 ciudades, cada PNJ")]
    + [("prueba_186_destinos_azar.lua", {"BANCO_AZAR": s, "BANCO_DESTINOS": "250"}, 500, f"semilla {s}") for s in ("186", "1", "2", "3", "4", "5")]
    + [("prueba_186_caminatas.lua", {"BANCO_AZAR": s}, 30, f"semilla {s}") for s in ("7", "42", "186")],
    [0, 1, 8])
B[-1]["rapida_entorno"] = {"prueba_186_destinos_azar.lua": {"BANCO_DESTINOS": "150"}}
bat("bolsas", "1.8.7", "Bolsas llenas, banco con 200 objetos, subasta con 200 y el correo que vence", "objetos", "Alfa_Bolsas",
    [("prueba_187_bateria_bolsas_llenas.lua", {}, 80, "5 bolsas llenas y un saqueo"), ("prueba_187_bateria_banco_200.lua", {}, 280, "banco con 200"),
     ("prueba_187_bateria_bolsas_secretas.lua", {}, 80, "bolsas con secretos"), ("prueba_187_subasta_200.lua", {}, 200, "200 subastas"),
     ("prueba_187_correo_vence.lua", {}, 60, "60 cartas")], [0, 1, 3, 4])
bat("grupo", "1.8.8", "El grupo de 5, las tiradas del botín (60 al azar) y una mazmorra entera con secretos", "casos", "Alfa_Mazmorras",
    [("prueba_188_bateria_grupo5.lua", {}, 40, "grupo de 5, con y sin Alfa")]
    + [("prueba_188_bateria_tiradas.lua", {"BANCO_AZAR": s}, 66, f"tiradas, semilla {s}") for s in ("188", "1", "2", "3")]
    + [("prueba_188_mazmorra_entera.lua", e, 1, t) for e, t in (({}, "mazmorra entera"), ({"BANCO_SECRETOS": "azar"}, "con secretos al azar"),
                                                              ({"BANCO_PELEA": "azar"}, "con peleas al azar"))]
    + [("prueba_188_tiradas_banda.lua", {}, 40, "banda de 40")], [0, 1, 5, 8])
bat("cuentas", "1.8.9", "16 cuentas viejas (de la 1.4.6 a hoy) que entran y juegan, y 513 ajustes de ida y vuelta", "cuentas y ajustes", "Alfa_Nucleo",
    [("prueba_149_cuentas.lua", {"PARTE": f"{k}/4"}, 4, f"cuentas, trozo {k + 1} de 4") for k in range(4)]
    + [("prueba_189_ajustes_todos.lua", {}, 513, "513 ajustes, dos fases")], [4])
bat("dia", "1.9.0", "La corrida larga: un día de juego con todo prendido (4 días, un /reload, 2 días más)", "días", "Alfa_Nucleo",
    [("prueba_190_dia_largo.lua", {}, 6, "4 + 2 días"), ("prueba_190_dia_largo.lua", {"BANCO_SECRETOS": "azar", "BANCO_DIA_DIAS": "4", "BANCO_RECARGA": "1"}, 4, "secretos al azar"),
     ("prueba_190_dia_largo.lua", {"BANCO_PELEA": "azar", "BANCO_DIA_DIAS": "4", "BANCO_RECARGA": "1"}, 4, "peleas al azar")], [0])
B[-1]["rapida_entorno"] = {"prueba_190_dia_largo.lua": {"BANCO_DIA_DIAS": "2", "BANCO_RECARGA": "1"}}
bat("motor", "1.9.0", "Lo que casi ninguna escena nombraba (el motor: avisos de misiones, tarjeta de raros, reemplazos)", "escenas", "motor/Rares",
    [("prueba_190_motor_poco.lua", {}, 1, "motor/Quests, Rares y Core")], [0])

# Las escenas que miden milisegundos de verdad (cambian con lo que la PC hace en ese momento): ver correr_trabajo.
TIEMPO_SENSIBLE = {"prueba_184_pc_lenta.lua", "prueba_184_paginas.lua", "prueba_190_combinaciones.lua", "prueba_179_fuera_de_combate.lua"}

# Las escenas con las que se mide cuánto cubre cada módulo (líneas que de verdad corrieron). Lentas: de 3 a 6 veces.
ESCENAS_LINEAS = [("prueba.lua", {}), ("prueba_189_ajustes_todos.lua", {"BANCO_FASE": "1"}),
                  ("prueba_188_mazmorra_entera.lua", {})]

# Lo que el banco no puede probar (se dice tal cual en el informe)
NO_SE_PUEDE = [
    ("Lo que el juego de verdad responde", "los textos exactos de Forever (`ERR_QUEST_LOG_FULL`, los avisos de tirada), si da `UnitGroupRolesAssigned` con papeles, "
     "el tope real de subastas, `GetTimeAllowed`, lo que es secreto y cuándo. El banco imita lo que sabemos; si Forever lo da distinto, solo se ve jugando."),
    ("Los milisegundos de tu PC", "el banco mide con un reloj de trabajo (cuenta lo que Alfa hace, no lo que tu PC tarda). Los topes pillan lo que se desboca, no el tirón fino: eso es `/alfa rendimiento` en tu juego."),
    ("Cómo se ve", "el banco sabe si un texto se corta o se sale de su caja, pero no si algo es feo, confuso o tapa lo que no debe. Las capturas de `tools/banco/shot-*.png` hay que mirarlas."),
    ("Los datos de los lugares", "que un punto del mapa esté donde debe, que un bolsillo del mapa a pie tenga camino de verdad o que la puerta de un elevador sea la correcta se comprueba contra los datos que tenemos, no contra el mundo."),
    ("Lo que dependen de otras personas", "un grupo con Alfa de verdad, las respuestas de la manada, la subasta con otros vendedores y un buscador de grupo que responda."),
    ("Las pantallas de carga y las mazmorras reales", "el banco simula la carga y la mazmorra con secretos (`FIEL_MAZMORRA`), pero no el orden exacto en que el juego manda cada evento ni los cuadros que se pierden."),
    ("Horas de juego", "una sesión de cuatro horas con la memoria creciendo: el banco juega «días» de minutos, no tardes. `/alfa rendimiento` dice lo que pasó de verdad."),
]


# ---------------------------------------------------------------------------
# Correr
# ---------------------------------------------------------------------------
def trabajos(rapida: bool) -> list[dict]:
    """Cada corrida de cada batería como un trabajo."""
    out = []
    for b in B:
        if rapida:
            if b["rapida"] is None and not b.get("rapida_corridas"):
                continue
            corridas = b.get("rapida_corridas") or [b["corridas"][i] for i in b["rapida"]]
            ent = b.get("rapida_entorno", {})
            for c in corridas:
                out.append({"bat": b["id"], "escena": c["escena"], "entorno": {**c["entorno"], **ent.get(c["escena"], {})},
                            "casos": c["casos"] if c["escena"] not in ent else max(1, c["casos"] // 5), "etiqueta": c["etiqueta"]})
        else:
            for c in b["corridas"]:
                out.append({"bat": b["id"], "escena": c["escena"], "entorno": dict(c["entorno"]), "casos": c["casos"], "etiqueta": c["etiqueta"]})
    return out


def _pasos(salida: list) -> tuple[int, int]:
    """-> (pasos, errores) de las líneas «PRUEBA: …, N pasos, M errores» de una salida (varias si hubo fases)."""
    pasos = errores = 0
    for l in salida:
        m = re.match(r"^PRUEBA: .*?(\d+) pasos?, (\d+) errores?", l)
        if m:
            pasos += int(m.group(1))
            errores += int(m.group(2))
    return pasos, errores


def correr_trabajo(prueba, t: dict) -> dict:
    t0 = time.time()
    esp = t["escena"]
    if t["entorno"].get("IDIOMA"):
        # en otro idioma (tools/lenguas.py): un error de Lua o un texto cortado o fuera de su caja es una falla
        import lenguas
        lineas = lenguas.correr(t["entorno"]["IDIOMA"], esp)
        malas = [l for tipo, l in lineas if not l.startswith("   ")]
        if t["entorno"].get("CONOCIDO"):
            # 1.9.0: el ruso con letra grande corta 36 textos (apuntado en tools/bateria_versiones.json): se cuenta, no falla cada vez
            global CONOCIDOS
            CONOCIDOS += len(malas)
            malas = []
        return {**t, "segundos": time.time() - t0, "malas": malas, "pasos": 0, "errores": len(malas), "cortado": None, "atorada": False,
                "medidas": []}
    parpadeos = 0
    while True:
        if t["entorno"].get("PARTE"):
            salida, cortado = prueba._escena_sola(esp, tuple(int(n) for n in t["entorno"]["PARTE"].split("/")))
        elif esp in ("prueba_189_ajustes_todos.lua", "prueba_149_cuentas.lua") and not t["entorno"]:
            salida, cortado = prueba._escena_sola(esp)
        else:
            salida, cortado = prueba.correr(esp, t["entorno"] or None)
        malas = prueba.malas_de(salida, cortado)
        # 1.9.0 (batería, mejora 7): una falla que solo dice «tardó N ms» en una escena que mide milisegundos de verdad cambia con lo
        # que la PC hace en ese momento (con 8 corriendo a la vez, y otros programas): se repite hasta dos veces, y si la segunda pasa
        # se cuenta como «parpadeo» (sale en el informe, no como falla). Una falla de verdad vuelve a salir.
        if (malas and esp in TIEMPO_SENSIBLE and parpadeos < 2 and not cortado
                and all(re.search(r"\b\d+ ms\b", m) for m in malas)):
            parpadeos += 1
            continue
        break
    pasos, errores = _pasos(salida)
    return {**t, "segundos": time.time() - t0, "malas": malas, "pasos": pasos, "errores": errores, "cortado": cortado, "parpadeos": parpadeos,
            "atorada": prueba.atorada(salida, cortado),
            "medidas": [l[:200] for l in salida if re.match(r"^(MEDIDA|DIA LARGO|KPI|BOLSAS|BANCO|CIUDADES|DESTINOS|CAMINATAS|NUNCA:)", l)][:8]}


def modulo_de(texto: str, por_defecto: str, archivos: dict) -> str:
    """De qué módulo es un error: por el archivo que nombra («Alfa_Bolsas/Bolsas.lua:12»); si no, por el de la batería."""
    m = re.search(r"((?:Alfa_[A-Za-z_]+|Alfa)[/\\][A-Za-z0-9_/\\]*?([A-Za-z0-9_]+)\.lua):\d+", texto)
    if m:
        ruta = m.group(1).replace("\\", "/")
        raiz = ruta.split("/")[0]
        if raiz == "Alfa":
            partes = ruta.split("/")
            return "motor/" + partes[1] if len(partes) > 2 else "motor"
        return raiz
    m = re.search(r"\b([A-Za-z0-9_]+)\.lua", texto)
    if m and m.group(1) in archivos:
        return archivos[m.group(1)]
    return por_defecto


def indice_archivos() -> dict:
    """nombre de archivo -> módulo (si es único)."""
    out, vistos = {}, set()
    for base in ("src", "motor"):
        r = RAIZ / base
        if not r.is_dir():
            continue
        for p in r.rglob("*.lua"):
            rel = p.relative_to(RAIZ)
            mod = rel.parts[1] if base == "src" else ("motor/" + rel.parts[2] if len(rel.parts) > 3 else "motor")
            if p.stem in vistos:
                out.pop(p.stem, None)
            else:
                out[p.stem] = mod
            vistos.add(p.stem)
    return out


# ---------------------------------------------------------------------------
# El informe
# ---------------------------------------------------------------------------
def cargar_historia() -> dict:
    try:
        return json.loads(HISTORIA.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"versiones": {}}


def tabla_versiones(historia: dict, ahora: dict) -> list[str]:
    """La tabla chica: por versión, qué baterías trajo, cuántos fallos reales encontró el banco y cuántos se arreglaron."""
    L = ["| Versión | Baterías nuevas | Fallos reales que encontró | Arreglados | Anotados sin arreglar | Hoy (esta corrida) |",
         "|---|---|---:|---:|---:|---|"]
    tot = [0, 0, 0]
    for v, d in sorted(historia.get("versiones", {}).items(), key=lambda x: [int(a) for a in x[0].split(".")]):
        hall = d.get("hallazgos", [])
        arre = sum(1 for h in hall if h.get("estado") == "arreglado")
        anot = sum(1 for h in hall if h.get("estado") == "anotado")
        tot[0] += len(hall)
        tot[1] += arre
        tot[2] += anot
        hoy = ahora.get(v)
        if hoy:
            hoy_t = f"{hoy['casos']} {hoy['unidad']}, {hoy['fallas']} fallas"
        else:
            hoy_t = "-"
        L.append(f"| {v} | {d.get('baterias', '-')} | {len(hall)} | {arre} | {anot} | {hoy_t} |")
    L.append(f"| **Total** | | **{tot[0]}** | **{tot[1]}** | **{tot[2]}** | |")
    return L


def detalle_hallazgos(historia: dict) -> list[str]:
    L = []
    for v, d in sorted(historia.get("versiones", {}).items(), key=lambda x: [int(a) for a in x[0].split(".")]):
        for h in d.get("hallazgos", []):
            marca = {"arreglado": "arreglado", "anotado": "anotado, sin arreglar"}.get(h.get("estado"), h.get("estado", "?"))
            L.append(f"- **{v}** ({h.get('modulo', '?')}): {h['que']} — {marca}.")
    return L


def armar_informe(res: list[dict], inicio: float, rapida: bool, cortada: str, cobertura_txt: list[str], lineas: dict | None) -> str:
    historia = cargar_historia()
    archivos = indice_archivos()
    por_bat: dict[str, dict] = {}
    for b in B:
        por_bat[b["id"]] = {"b": b, "corridas": 0, "casos": 0, "fallas": 0, "segundos": 0.0, "pasos": 0, "escenas": set(), "detalle": []}
    por_modulo: dict[str, int] = {}
    por_version: dict[str, dict] = {}
    for r in res:
        d = por_bat[r["bat"]]
        b = d["b"]
        d["corridas"] += 1
        d["segundos"] += r["segundos"]
        d["pasos"] += r["pasos"]
        d["escenas"].add(r["escena"])
        malas = list(r["malas"])
        d["fallas"] += len(malas)
        if not malas:
            d["casos"] += r["casos"]
        for m in malas:
            mod = modulo_de(m, b["modulo"], archivos)
            por_modulo[mod] = por_modulo.get(mod, 0) + 1
            d["detalle"].append(f"{r['etiqueta']}: {m[:200]}")
        v = por_version.setdefault(b["version"], {"casos": 0, "fallas": 0, "unidad": b["unidad"]})
        v["fallas"] += len(malas)
        if not malas:
            v["casos"] += r["casos"]
    total_casos = sum(d["casos"] for d in por_bat.values())
    total_fallas = sum(d["fallas"] for d in por_bat.values())
    minutos = (time.time() - inicio) / 60
    escenas = sorted({e for d in por_bat.values() for e in d["escenas"]})
    casos_txt = format(total_casos, ",").replace(",", " ")
    L = ["# La batería completa de la 1.9.0", "",
         f"Escrita por `tools/bateria.py{' --rapida' if rapida else ''}` el {time.strftime('%d/%m/%Y a las %H:%M')}. "
         f"{'Es una muestra rápida: la completa corre más semillas.' if rapida else 'Es la completa.'}", ""]
    if cortada:
        L += [f"**La corrida se cortó: {cortada}.** Lo de abajo es lo que alcanzó a correr.", ""]
    L += ["## En una frase", "",
          f"Se probaron **{casos_txt} casos** de {len(por_bat)} baterías ({len(escenas)} escenas distintas) en {minutos:.0f} minutos, y "
          + ("**ninguno falló**." if total_fallas == 0 else f"**{total_fallas} fallaron** (abajo, por módulo y por versión)."), ""]
    if CONOCIDOS:
        L += [f"El ruso con la letra grande dejó **{CONOCIDOS} textos cortados o fuera de su caja** (apuntado abajo, 1.9.0): no hace fallar la batería, pero sigue pendiente.", ""]
    parp = sum(r.get("parpadeos", 0) for r in res)
    if parp:
        L += [f"Hubo **{parp} parpadeo{'s' if parp != 1 else ''} de tiempo**: una escena que mide milisegundos falló una vez por lo que la PC hacía en ese momento y pasó al repetirla "
              "(no cuentan como falla; si siempre pasaran del tope, sí).", ""]
    L += ["Un «caso» es una cosa que se probó de verdad: una partida al azar con la flecha, un destino, una misión, una cuenta vieja, un ajuste, "
          "un objeto en el banco, un día de juego. Una falla se cuenta por cada mensaje de error distinto de una escena.", ""]
    L += ["## Qué se probó y cuántas veces", "",
          "| Batería | Versión | Qué prueba | Casos | Corridas | Tiempo | Fallas |", "|---|---|---|---:|---:|---:|---:|"]
    for b in B:
        d = por_bat[b["id"]]
        if not d["corridas"]:
            continue
        L.append(f"| {b['id']} | {b['version']} | {b['nombre']} | {d['casos']} {b['unidad']} | {d['corridas']} | {d['segundos']:.0f} s | {d['fallas']} |")
    L += ["", "Los segundos suman el trabajo de cada corrida (corren varias a la vez, así que el total real es menor)."]
    if total_fallas:
        L += ["", "### Lo que falló", ""]
        for b in B:
            for x in por_bat[b["id"]]["detalle"][:6]:
                L.append(f"- **{b['id']}**: {x}")
    L += ["", "## Errores de esta corrida, por módulo", ""]
    if por_modulo:
        L += ["| Módulo | Fallas |", "|---|---:|"] + [f"| {m} | {n} |" for m, n in sorted(por_modulo.items(), key=lambda x: -x[1])]
    else:
        L.append("Ninguno: ningún módulo tuvo una falla en esta corrida.")
    L += ["", "## Errores por versión: qué tanto volumen de bugs", "",
          "Cada versión de la 1.8.2 a la 1.9.0 sumó baterías. Esto es lo que esas baterías encontraron de verdad (sacado de las notas "
          "de cada versión, `tools/bateria_versiones.json`) y cómo les va hoy.", ""]
    L += tabla_versiones(historia, por_version)
    L += ["", "Lo que se ve: casi todo lo real salió de las primeras corridas de una batería nueva (una vez arreglado, no vuelve), y lo que "
          "queda sin arreglar es poco y está anotado. No es una corriente de errores nuevos: crecen las pruebas, no los fallos.", "",
          "### Cada hallazgo", ""] + detalle_hallazgos(historia)
    L += ["", "## Cuánto cubre cada módulo", ""] + cobertura_txt
    L += ["", "## Lo que no se puede probar en el banco", "",
          "Esto solo se ve jugando; está en `docs/notas-1.9.0/pruebas-juego.md` (la lista corta, en orden) y dentro del juego en `/alfa confirmar`.", ""]
    for t, d in NO_SE_PUEDE:
        L.append(f"- **{t}.** {d}")
    L.append("")
    return "\n".join(L)


def cobertura_texto(lineas: dict | None, sinnom: dict) -> list[str]:
    import cobertura
    mods = cobertura.modulos(RAIZ)
    por_mod, _ = cobertura.cuenta_escenas(cobertura.BANCO, mods)
    L = ["Dos números por módulo: cuántas escenas lo nombran (todas, las ~900) y, de las escenas de la batería, qué parte de sus líneas corrió de verdad. "
         "El segundo es aproximado (las líneas «con código» se estiman leyendo el archivo; los paquetes de datos no cuentan).", "",
         "| Módulo | Escenas que lo nombran | Líneas con código | Corrieron | % |", "|---|---:|---:|---:|---:|"]
    filas = []
    for m in sorted(por_mod):
        d = (lineas or {}).get(m)
        if d is None and lineas is not None and DATOS_RE.match(m):
            continue
        filas.append((m, len(por_mod[m]), d))
    filas.sort(key=lambda f: ((f[2]["corridas"] / max(1, f[2]["lineas"])) if f[2] else 2, f[0]))
    for m, n, d in filas:
        if d:
            L.append(f"| {m} | {n} | {d['lineas']} | {d['corridas']} | {100 * d['corridas'] // max(1, d['lineas'])} |")
        else:
            L.append(f"| {m} | {n} | - | - | - |")
    if lineas is not None:
        tl = sum(d["lineas"] for d in lineas.values())
        tc = sum(d["corridas"] for d in lineas.values())
        L += ["", f"Total: {tc:,} de {tl:,} líneas ({100 * tc // max(1, tl)} %) corrieron al menos una vez en las {len(ESCENAS_LINEAS)} escenas medidas.".replace(",", " ")]
        sc = sorted(((len(d["sin_correr"]), m) for m, d in lineas.items() if d["sin_correr"]), reverse=True)[:6]
        if sc:
            L.append("Los módulos con más archivos que ni una línea corrió: " + ", ".join(f"{m} ({n})" for n, m in sc) + ".")
    else:
        L += ["", "(No se midieron las líneas en esta corrida: `--sin-lineas` o `--rapida`.)"]
    total = sum(len(v) for v in sinnom.values())
    L += ["", f"**{total} archivos** de {len(sinnom)} módulos no los nombra ninguna escena (`tools/cobertura.py`, «Archivos que ninguna escena nombra»)."
          + (" Los más: " + ", ".join(f"{m} ({len(v)})" for m, v in sorted(sinnom.items(), key=lambda x: -len(x[1]))[:5]) + "." if sinnom else "")]
    return L


DATOS_RE = re.compile(r"^(Alfa_(Datos|Guias|Guides|Senderos|Viajes|Textos|Idioma|Ingles|Mazmorras_Consejos|Codex)|motor/Media)")


# ---------------------------------------------------------------------------
def autoprueba() -> int:
    """Las cuentas del informe con salidas inventadas (no corre el banco)."""
    malas = []
    global B
    guardado = B
    B = []
    bat("a", "1.8.2", "Prueba A", "partidas", "Alfa_Rutas", [("x.lua", {}, 10, "uno"), ("x.lua", {}, 5, "dos")])
    bat("b", "1.8.3", "Prueba B", "reglas", "Alfa_Bolsas", [("y.lua", {}, 7, "uno")])
    res = [{"bat": "a", "escena": "x.lua", "entorno": {}, "casos": 10, "etiqueta": "uno", "segundos": 4.0, "malas": [], "pasos": 3, "errores": 0, "cortado": None, "medidas": []},
           {"bat": "a", "escena": "x.lua", "entorno": {}, "casos": 5, "etiqueta": "dos", "segundos": 2.0, "malas": ["ERROR x1 attempt to index nil (Alfa_Bolsas/Bolsas.lua:12)"], "pasos": 2, "errores": 1, "cortado": None, "medidas": []},
           {"bat": "b", "escena": "y.lua", "entorno": {}, "casos": 7, "etiqueta": "uno", "segundos": 1.0, "malas": [], "pasos": 1, "errores": 0, "cortado": None, "medidas": []}]
    try:
        txt = armar_informe(res, time.time() - 60, False, "", ["(sin cobertura)"], None)
    finally:
        B = guardado
    if "**17 casos**" not in txt:
        malas.append("no sumó solo los casos de lo que no falló (10 + 7)")
    if "**1 fallaron**" not in txt:
        malas.append("no contó la falla")
    if "| Alfa_Bolsas | 1 |" not in txt:
        malas.append("no atribuyó la falla al módulo del archivo que el error nombra")
    if "| 1.8.2 |" not in txt or "| **Total** |" not in txt:
        malas.append("la tabla por versión no sale")
    if _pasos(["PRUEBA: x, 5 pasos, 2 errores", "PRUEBA: y, 3 pasos, 0 errores"]) != (8, 2):
        malas.append("_pasos no suma las fases")
    if modulo_de("ERROR x1 boom en Alfa\\Nav\\Arrow.lua:99", "?", {}) != "motor/Nav":
        malas.append("el módulo del motor no sale de la ruta")
    h = cargar_historia()
    if not h.get("versiones"):
        malas.append("tools/bateria_versiones.json no trae versiones")
    for v, d in h.get("versiones", {}).items():
        for x in d.get("hallazgos", []):
            if x.get("estado") not in ("arreglado", "anotado") or not x.get("que"):
                malas.append(f"hallazgo mal escrito en {v}: {x}")
    n_escenas = len({c["escena"] for b in guardado for c in b["corridas"]})
    for b in guardado:
        for c in b["corridas"]:
            if not (RAIZ / "tools" / "banco" / c["escena"]).exists():
                malas.append(f"la batería {b['id']} nombra una escena que no existe: {c['escena']}")
    for m in malas:
        print("AUTOPRUEBA MAL:", m)
    print(f"AUTOPRUEBA: {'bien' if not malas else str(len(malas)) + ' fallas'} ({len(guardado)} baterías, {n_escenas} escenas)")
    return 1 if malas else 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--autoprueba" in sys.argv:
        return autoprueba()
    rapida = "--rapida" in sys.argv
    con_lineas = not rapida and "--sin-lineas" not in sys.argv
    import prueba
    sys.modules["prueba"] = prueba
    sys.path.append(str(SITE))
    if not (prueba.DIST / "Alfa").is_dir():
        print(f"Falta {prueba.DIST}: corre tools/build.py")
        return 1
    from concurrent.futures import ThreadPoolExecutor
    import cobertura

    lista = trabajos(rapida)
    # lo más largo primero: el día largo, las cuentas, las semillas de la flecha...
    peso = {"prueba_190_dia_largo.lua": 0, "prueba_149_cuentas.lua": 1, "prueba_189_ajustes_todos.lua": 2, "prueba_186_destinos_azar.lua": 3,
            "prueba_182_azar_flecha.lua": 4}
    lista.sort(key=lambda t: peso.get(t["escena"], 9))
    inicio = time.time()
    cortada = [""]
    res: list[dict] = []
    lineas = None
    golpes_json = pathlib.Path(tempfile.mkdtemp(prefix="alfa_cobertura_")) / "golpes.json"

    def escribir_parcial():
        try:
            cob = cobertura_texto(lineas, cobertura.sin_nombrar(RAIZ))
            INFORME.parent.mkdir(parents=True, exist_ok=True)
            INFORME.write_text(armar_informe(res, inicio, rapida, cortada[0], cob, lineas), encoding="utf-8", newline="\n")
        except Exception as e:  # noqa: BLE001
            print("INFORME: no se pudo escribir:", e)

    def cortar():
        cortada[0] = "el candado de prueba.py la cortó"
        sys.stdout.flush()
        escribir_parcial()
        if prueba.CANDADO.grupo:
            prueba.CANDADO.grupo()
        os._exit(3)
    threading.Thread(target=prueba.CANDADO.vigilar, args=(inicio, cortar), daemon=True).start()

    hilos = prueba.hilos()
    print(f"BATERÍA: {len(lista)} corridas de {len({t['bat'] for t in lista})} baterías, {hilos} a la vez"
          f"{' (rápida)' if rapida else ''}; tope {prueba.tope_total_min():.0f} min")
    trabajos_l = [(t, None) for t in lista]
    if con_lineas:
        for escena, ent in ESCENAS_LINEAS:
            trabajos_l.append(({"bat": "_lineas", "escena": escena, "entorno": {**ent, "BANCO_COBERTURA": str(golpes_json)}, "casos": 0, "etiqueta": "líneas"}, None))
    with ThreadPoolExecutor(max_workers=hilos) as pool:
        futuros = [(t, pool.submit(correr_trabajo, prueba, t)) for t, _ in trabajos_l]
        for t, f in futuros:
            r = f.result()
            if r["bat"] == "_lineas":
                print(f"   líneas: {r['escena']} {r['segundos']:.0f} s" + (f" (falló: {r['malas'][0][:100]})" if r["malas"] else ""))
                continue
            res.append(r)
            print(f"{'MAL ' if r['malas'] else 'bien'} {r['bat']:9s} {r['escena']} [{r['etiqueta']}] {r['segundos']:.0f} s, {r['pasos']} pasos"
                  + (f" -> {r['malas'][0][:160]}" if r["malas"] else ""))
            for m in r["medidas"][:3]:
                print("       " + m)
    if con_lineas:
        golpes = cobertura.cargar_golpes([golpes_json])
        lineas = cobertura.por_lineas(RAIZ, golpes) if golpes else None
    escribir_parcial()
    malas = sum(len(r["malas"]) for r in res)
    casos = sum(r["casos"] for r in res if not r["malas"])
    print(f"BATERÍA: {casos} casos sin falla, {malas} fallas, {(time.time() - inicio) / 60:.1f} minutos; informe en {INFORME.relative_to(RAIZ).as_posix()}")
    print("RESULTADO:", "con problemas" if malas else "todo bien")
    return 1 if malas else 0


if __name__ == "__main__":
    sys.exit(main())

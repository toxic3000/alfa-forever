"""¿Qué cambió en el juego instalado desde que Alfa sacó sus datos de él? (1.7.2, 32).

toxic3000 / La Jauría. GPL-3.0.

Alfa saca del cliente (tools/casc.py, solo leer) los vuelos y las naves, los encuentros de mazmorra, las líneas de
historia, las piezas del mapa, los marcos de cada zona y el terreno del mapa a pie. Cada parche puede cambiar algo de eso
sin avisar. Aquí queda la firma de cada cosa con la que se generó lo que va en el paquete (tools/cliente.json, va en git),
y con un comando se sabe qué cambió y qué herramienta hay que volver a correr.

    python -I tools/cliente.py                  compara el juego instalado con la firma y dice qué cambió (1 si algo)
    python -I tools/cliente.py --rapido         lo mismo sin el terreno ni el minimapa (unos segundos)
    python -I tools/cliente.py --revisar        en una línea, para prueba.py. Sin el juego instalado: bien (0)
    python -I tools/cliente.py aceptar          ya se revisó: lo de hoy queda como la firma
    python -I tools/cliente.py aceptar terreno  ... solo el terreno (después de volver a armar los Senderos)
    python -I tools/cliente.py apuntar "..."    algo ya revisado que falta volver a generar (se quita al aceptar el terreno)

Qué se compara
  tablas        las filas de cada tabla que Alfa lee, sin sus textos (un cambio de traducción no cuenta)
  marcos        los que midió el juego (tools/mapas.json, /alfa mapas) contra su tabla (UiMapAssignment)
  terreno       cada pedazo de cada mapa de Senderos: su archivo, el de sus objetos y cada modelo que pone
  minimapa      los mosaicos de cada continente (TerrenoDatos.lua y las máscaras de costa)
  correcciones  lo que el juego corrige en vivo encima de sus tablas (Cache/ADB/*/DBCache.bin). Cambian cada semana y
                tools/casc.py no las aplica: solo se cuentan y se dice si traen filas que la tabla no tiene. No hacen fallar.

El juego baja los archivos poco a poco: uno que hoy «no está en disco» no se puede leer, y lo que se arme sin él sale
incompleto (en la 1.5.8 faltaban 99 objetos). Por eso la firma también dice cuántos faltan.

Copia de las filas de cada versión, para decir fila por fila qué cambió: fuentes/cliente/<versión>.json.gz (fuera de git).
"""
import gzip
import hashlib
import json
import os
import pathlib
import re
import struct
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
RAIZ = AQUI.parent
FIRMA = AQUI / "cliente.json"
COPIAS = RAIZ / "fuentes" / "cliente"

# tabla: (FileDataID si casc.TABLAS no la trae, sus columnas de texto, qué hay que volver a correr)
VIAJES = "tools/viajes.py (src/Alfa_Viajes)"
DATOS = "tools/datos.py (src/Alfa_Datos*)"
SENDEROS = "tools/senderos.py extraer, unir y empacar (src/Alfa_Senderos_*)"
MAPAS = "/alfa mapas en el juego, tools/mapas.py, tools/datos.py y tools/territorios.py"
TABLAS = {
    "TaxiNodes": (None, (0,), VIAJES),
    "TaxiPath": (None, (), VIAJES),
    "TaxiPathNode": (None, (), VIAJES),
    "DungeonEncounter": (None, (0,), DATOS),
    "QuestLineXQuest": (None, (), DATOS),
    "QuestPOIBlob": (None, (), DATOS),
    "QuestPOIPoint": (None, (), DATOS),
    "AreaTable": (None, (0, 1), DATOS + " y tools/viajes.py"),
    "Map": (None, (0, 1, 2, 3, 4), SENDEROS),
    "WMOAreaTable": (1355528, (0,), SENDEROS),
    "UiMap": (None, (0,), MAPAS),
    "UiMapAssignment": (1957219, (), MAPAS),
    "UiMapXMapArt": (None, (), "tools/revelar.py"),
    "WorldMapOverlay": (None, (), "tools/revelar.py"),
    "WorldMapOverlayTile": (None, (), "tools/revelar.py"),
}
CONTINENTES = {1414: 1, 1415: 0}  # uiMapID -> mapa (los de TerrenoDatos.lua)
MINIMAPA = 7                      # su lugar en la lista de archivos de cada pedazo (MAID)
CORRECCION = {1: "corregida", 2: "borrada", 3: "inválida", 4: "sin publicar"}


def corta(b) -> str:
    return hashlib.md5(b if isinstance(b, bytes) else json.dumps(b, separators=(",", ":")).encode()).hexdigest()[:12]


def contenido(c, fid) -> str:
    """La firma del contenido de un archivo del juego (no hace falta leerlo): "" si no está en disco."""
    if not fid:
        return "0"
    for ck in [c.por_id.get(fid)] + c.otras.get(fid, []):
        if ck is not None and c._en_disco(ck):
            return ck.hex()[:16]
    return ""


# ---------------------------------------------------------------------------
# Las tablas
# ---------------------------------------------------------------------------
def filas_de(c, tabla: str) -> dict:
    """{id: [números]} (los textos, en blanco: solo se guardan como su posición, que se corre con cualquier cambio)."""
    import casc
    fid, textos, _ = TABLAS[tabla]
    if fid:
        casc.TABLAS.setdefault(tabla, fid)
    out = {}
    for rid, f in casc.tabla_completa(c, tabla).items():
        out[str(rid)] = [0 if i in textos else (list(v) if isinstance(v, tuple) else v) for i, v in enumerate(f)]
    return out


def firma_tablas(c) -> tuple:
    firma, copia = {}, {}
    for t in TABLAS:
        filas = filas_de(c, t)
        copia[t] = filas
        firma[t] = {"filas": len(filas), "firma": corta(sorted(filas.items(), key=lambda kv: int(kv[0])))}
    return firma, copia


# ---------------------------------------------------------------------------
# El terreno y el minimapa
# ---------------------------------------------------------------------------
def partes_wmo(c, fid, memo) -> str:
    """La firma de un edificio: la suya y la de cada uno de sus grupos."""
    if fid in memo:
        return memo[fid]
    import senderos_terreno as AT
    suyo = contenido(c, fid)
    partes = [suyo]
    if suyo:
        try:
            d = c.leer_id(fid)
            for tag, p, n in AT.trozos(d):
                if tag == b"GFID":
                    partes += [contenido(c, g) for g in struct.unpack_from("<%dI" % (n // 4), d, p)]
        except Exception:  # noqa: BLE001 (cifrado: sin forma, igual que en senderos_modelos.py)
            partes.append("ilegible")
    memo[fid] = corta(partes) if all(partes) else ""
    return memo[fid]


def firma_terreno(c, mapa: int, memo: dict) -> tuple:
    """-> (firma por pedazo {"A_B": suelo + objetos}, archivos que el juego todavía no tiene en disco)"""
    import senderos_terreno as AT
    out, faltan = {}, set()
    for (A, B), f in sorted(AT.pedazos(c, mapa).items()):
        suelo = contenido(c, f[0])
        if not suelo:
            faltan.add(f[0])
        partes = [contenido(c, f[1])]
        if f[1] and not partes[0]:
            faltan.add(f[1])
        elif f[1]:
            wmos, m2s = AT.leer_obj(c.leer_id(f[1]))
            for fid in sorted({w[0] for w in wmos}):
                partes.append(partes_wmo(c, fid, memo))
                if not partes[-1]:
                    faltan.add(fid)
            for fid in sorted({m[0] for m in m2s}):
                partes.append(contenido(c, fid))
                if not partes[-1]:
                    faltan.add(fid)
        out["%d_%d" % (A, B)] = (suelo[:6] or "------") + corta(partes)[:6]
    return out, faltan


def firma_minimapa(c, mapa: int) -> dict:
    import senderos_terreno as AT
    return {"%d_%d" % k: [f[MINIMAPA], contenido(c, f[MINIMAPA])] for k, f in sorted(AT.pedazos(c, mapa).items())
            if len(f) > MINIMAPA and f[MINIMAPA]}


def en_texto(piezas: dict) -> str:
    return " ".join("%s:%s" % kv for kv in piezas.items())


def de_texto(t: str) -> dict:
    return dict(p.split(":") for p in t.split())


# ---------------------------------------------------------------------------
# Lo que ya va en el paquete, contra el juego de hoy
# ---------------------------------------------------------------------------
def marcos_distintos(copia: dict) -> list:
    """Los marcos que midió el juego (tools/mapas.json) que ya no salen de su tabla."""
    from casc import flotante
    medidos = json.loads((AQUI / "mapas.json").read_text(encoding="utf-8"))["marcos"]
    por = {}
    for f in copia["UiMapAssignment"].values():
        por.setdefault(f[4], []).append(f)
    mal = []
    for mapa, m in sorted(medidos.items(), key=lambda kv: int(kv[0])):
        for f in por.get(int(mapa), ()):
            (u0, v0), (u1, v1) = [flotante(x) for x in f[0]], [flotante(x) for x in f[1]]
            x0, y0, _, x1, y1, _ = [flotante(x) for x in f[2]]
            if u1 == u0 or v1 == v0 or f[6] != m["c"]:
                continue
            ancho, alto = (y1 - y0) / (u1 - u0), (x1 - x0) / (v1 - v0)
            izq, arriba = y1 + u0 * ancho, x1 + v0 * alto
            if max(abs(izq - m["left"]), abs(izq - ancho - m["right"]), abs(arriba - m["top"]), abs(arriba - alto - m["bottom"])) < 0.6:
                break
        else:
            mal.append(int(mapa))
    return mal


def mosaicos_distintos(mini: dict) -> list:
    """Los mosaicos de TerrenoDatos.lua que el juego ya dibuja con otro archivo (o ya no tiene, o tiene de más)."""
    t = (RAIZ / "src" / "Alfa_Mundo" / "TerrenoDatos.lua").read_text(encoding="utf-8")
    mal = []
    for ui, mapa in CONTINENTES.items():
        cuerpo = re.sub(r"--[^\n]*", "", re.search(r"\[%d\] = \{(.*?)\n\t\}" % ui, t, re.S).group(1))
        v = [int(x) for x in re.findall(r"\d+", cuerpo)]
        mios = {"%d_%d" % (v[i], v[i + 1] + k): v[i + 3] + k for i in range(0, len(v), 4) for k in range(v[i + 2])}
        hoy = {k: f[0] for k, f in mini[str(mapa)].items()}
        mal += [(ui, k) for k in sorted(set(mios) | set(hoy)) if mios.get(k) != hoy.get(k)]
    return mal


def correcciones(copia: dict) -> dict:
    """Lo que el juego corrige en vivo en nuestras tablas -> {tabla: {"filas": n, "nuevas": [ids que la tabla no trae]}}.
    DBCache.bin: 44 bytes de cabecera y, por registro, «XFTH», región, envío, id único, tabla (hash), fila, largo y estado."""
    import casc
    juego = pathlib.Path(casc.JUEGO) / "_forever_" / "Cache" / "ADB"
    nombres = {casc.hash_tabla(t): t for t in TABLAS}
    ultimo = {}
    for ruta in sorted(juego.glob("*/DBCache.bin")):
        b, p = ruta.read_bytes(), 44
        while p + 32 <= len(b):
            firma, _, envio, _, tabla, fila, largo, estado = struct.unpack_from("<4siIIIIIB", b, p)
            if firma != b"XFTH":
                break
            t = nombres.get(tabla)
            if t and envio >= ultimo.get((t, fila), (-1,))[0]:
                ultimo[(t, fila)] = (envio, estado, largo)
            p += 32 + largo
    out = {}
    for (t, fila), (_, estado, largo) in sorted(ultimo.items()):
        if estado != 1 and str(fila) not in copia[t]:
            continue  # (quita algo que aquí ni está: es de otro juego)
        d = out.setdefault(t, {"filas": 0, "nuevas": [], "quitadas": []})
        d["filas"] += 1
        if estado == 1 and largo and str(fila) not in copia[t]:
            d["nuevas"].append(fila)
        elif estado != 1:
            d["quitadas"].append(fila)
    return out


# ---------------------------------------------------------------------------
# Comparar
# ---------------------------------------------------------------------------
def medir(rapido: bool) -> tuple:
    """-> (la firma de hoy, la copia con las filas, avisos del paquete contra el juego)"""
    from casc import Casc
    c = Casc()
    firma = {"juego": c.version}
    firma["tablas"], copia = firma_tablas(c)
    detalle = {"tablas": copia}
    avisos = []
    mal = marcos_distintos(copia)
    if mal:
        avisos.append("marcos: %d mapas ya no miden lo que tools/mapas.json dice (%s) -> %s" % (len(mal), ", ".join(map(str, mal[:12])), MAPAS))
    if not rapido:
        import senderos
        firma["terreno"], firma["faltan"], memo = {}, {}, {}
        for mapa in sorted(senderos.PAQUETES):
            piezas, faltan = firma_terreno(c, mapa, memo)
            firma["terreno"][str(mapa)] = en_texto(piezas)
            firma["faltan"][str(mapa)] = len(faltan)
        mini = {str(m): firma_minimapa(c, m) for m in CONTINENTES.values()}
        detalle["minimapa"] = mini
        firma["minimapa"] = {m: {"mosaicos": len(v), "firma": corta(v)} for m, v in mini.items()}
        mal = mosaicos_distintos(mini)
        if mal:
            avisos.append("minimapa: %d mosaicos con otro archivo que TerrenoDatos.lua -> tools/terreno.py y tools/bordes.py costa" % len(mal))
    firma["correcciones"] = correcciones(copia)
    return firma, detalle, avisos


def copia_de(version: str) -> dict | None:
    ruta = COPIAS / (version + ".json.gz")
    if not ruta.exists():
        return None
    with gzip.open(ruta, "rt", encoding="utf-8") as f:
        return json.load(f)


def comparar(antes: dict, hoy: dict, detalle: dict) -> list:
    """Lo que cambió, en palabras: [texto]. Vacía: nada."""
    out = []
    vieja = copia_de(antes["juego"]) if antes["juego"] != hoy["juego"] else None
    for t, h in hoy["tablas"].items():
        a = antes["tablas"].get(t)
        if a == h:
            continue
        que = "es nueva en la lista" if not a else "%d filas -> %d" % (a["filas"], h["filas"])
        va = vieja and vieja["tablas"].get(t)
        if va:
            ha = detalle["tablas"][t]
            mas, menos = sorted(set(ha) - set(va), key=int), sorted(set(va) - set(ha), key=int)
            otras = sorted((k for k in set(ha) & set(va) if ha[k] != va[k]), key=int)
            que += "; nuevas %d %s, quitadas %d %s, cambiadas %d %s" % (
                len(mas), mas[:8], len(menos), menos[:8], len(otras), otras[:8])
        out.append("%s: %s -> %s" % (t, que, TABLAS[t][2]))
    for mapa, texto in hoy.get("terreno", {}).items():
        a, h = de_texto(antes.get("terreno", {}).get(mapa, "")), de_texto(texto)
        suelo = [k for k in h if k in a and a[k][:6] != h[k][:6]]
        objetos = [k for k in h if k in a and a[k][6:] != h[k][6:]]
        mas, menos = sorted(set(h) - set(a)), sorted(set(a) - set(h))
        if suelo or objetos or mas or menos:
            out.append("terreno del mapa %s: %d pedazos con otro suelo %s, %d con otros objetos %s, %d nuevos, %d quitados -> %s" % (
                mapa, len(suelo), suelo[:8], len(objetos), objetos[:8], len(mas), len(menos), SENDEROS))
    for mapa, h in hoy.get("minimapa", {}).items():
        a = antes.get("minimapa", {}).get(mapa)
        if a != h:
            que = ""
            if vieja and vieja.get("minimapa"):
                v = vieja["minimapa"].get(mapa, {})
                otros = [k for k, f in detalle["minimapa"][mapa].items() if v.get(k) != f]
                que = " (%d mosaicos: %s)" % (len(otros), ", ".join(otros[:8]))
            out.append("minimapa del mapa %s: otros mosaicos%s -> tools/bordes.py costa (y tools/terreno.py si cambiaron de archivo)" % (mapa, que))
    return out


def contar_correcciones(h: dict) -> list:
    return ["%s: %d filas corregidas en vivo%s%s" % (
        t, d["filas"], "; %d que la tabla no trae %s" % (len(d["nuevas"]), d["nuevas"][:20]) if d["nuevas"] else "",
        "; quita %s" % d["quitadas"][:20] if d["quitadas"] else "") for t, d in sorted(h.items())]


def guardar(firma: dict):
    FIRMA.write_bytes((json.dumps(firma, ensure_ascii=False, indent=1, sort_keys=True) + "\n").encode("utf-8"))


def main() -> int:
    args = sys.argv[1:]
    import casc
    if not os.path.isdir(os.path.join(casc.JUEGO, "Data")):
        print("CLIENTE: sin el juego instalado no hay con qué comparar")
        return 0
    antes = json.loads(FIRMA.read_text(encoding="utf-8")) if FIRMA.exists() else None
    if "apuntar" in args:
        antes.setdefault("pendiente", []).append(args[args.index("apuntar") + 1])
        guardar(antes)
        print("CLIENTE: apuntado (%d)" % len(antes["pendiente"]))
        return 0
    solo_terreno = "terreno" in args
    hoy, detalle, avisos = medir("--rapido" in args and "aceptar" not in args)
    if "aceptar" in args:
        if solo_terreno and antes:
            antes.update({k: hoy[k] for k in ("terreno", "faltan", "minimapa")})
            antes["pendiente"] = []
            hoy = antes
        else:
            hoy["pendiente"] = (antes or {}).get("pendiente", [])
        guardar(hoy)
        COPIAS.mkdir(parents=True, exist_ok=True)
        with gzip.open(COPIAS / (hoy["juego"] + ".json.gz"), "wt", encoding="utf-8") as f:
            json.dump(detalle, f, separators=(",", ":"))
        print("CLIENTE: la firma del juego %s quedó en tools/cliente.json" % hoy["juego"])
        for a in avisos:
            print("   OJO:", a)
        return 1 if avisos else 0
    if not antes:
        print("CLIENTE: falta tools/cliente.json (python -I tools/cliente.py aceptar)")
        return 1
    cambios = avisos + comparar(antes, hoy, detalle)
    print("CLIENTE: firma del juego %s, instalado %s; %d cambios sin revisar%s" % (
        antes["juego"], hoy["juego"], len(cambios), "; %d apuntados" % len(antes["pendiente"]) if antes.get("pendiente") else ""))
    for x in cambios:
        print("   ", x)
    if "--revisar" not in args:
        for x in antes.get("pendiente", []):
            print("    apuntado:", x)
        if hoy.get("faltan"):
            print("    archivos de terreno que el juego aún no tiene en disco: %s" % ", ".join("mapa %s: %d" % kv for kv in hoy["faltan"].items()))
        print("    correcciones en vivo (no cuentan):")
        for x in contar_correcciones(hoy["correcciones"]):
            print("       ", x)
    return 1 if cambios else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="replace")
    sys.exit(main())

"""Migra los usos del motor a lo propio de Alfa (1.4.7: el núcleo; 1.4.8: cliente e interfaz).

Uso (desde la raíz):
  python -I tools/migrar.py Alfa_Rutas [Alfa_Mundo ...]      módulos de src/
  python -I tools/migrar.py src/Alfa_Lya/Dia.lua             un archivo (o carpeta)
  python -I tools/migrar.py --motor motor/Alfa/UI/Options.lua   ns.X -> B.X en motor/
  python -I tools/migrar.py --ver Alfa_Rutas                  solo dice qué cambiaría
  python -I tools/migrar.py --tablas                          imprime las tablas viejo -> nuevo

Cambia, solo en el código (nunca en textos ni comentarios), lo que es nada más
un nombre con la misma firma:
  1.4.7  «A.RegisterEvent(» -> «N.Evento(», «A.Get(» -> «N.Ajuste(»,
         «A.Hooks.ItemLines(» -> «N.LineasObjeto(» (MAPA, GANCHOS)
  1.4.8  «A.GamepadUI()» -> «N.MandoActivo()», «A.UIParent» -> «N.Capa» (MAPA)
  1.4.9  «A.Nav.SetTarget(» -> «N.Viaje.Destino(», «local Nav = A.Nav» -> «N.Viaje» si todo
         lo que usa tiene nombre (VIAJE); «A.FormatDistance(» -> «N.Viaje.Distancia(» (MAPA);
         en motor/ «ns.Nav.X» -> «B.Viaje.Y»
         «A.Compat.GetLogQuests()» -> «N.Cliente.MisionesDelDiario()» (CLIENTE)
         «A.Theme.Color(» -> «K.Color(», «A.Anim.To(» -> «K.Animar(» (TEMA, ANIM)
         «A.UI.ShowCopy(» -> «K.Copiar(», «A.UI.ShowOptions(» -> «N.Ventana.Abrir(»
         «A.UI and A.UI.Options» -> «N.Ventana», y sus nombres: «O.Select(» ->
         «O.Seleccionar(» (VENTANA). N.Ventana deja leer lo que todavía no tiene
         nombre de Alfa (O.frame...), así que el alias se cambia siempre.
Sigue los alias del motor: «local A = N.A», «local A = M.A», «local A = Alfa»,
«local A = AlfaNucleo.A», «rawget(_G, "Alfa")», también de varios en una línea
(«local N, A, L = M.N, M.A, M.L», «local A, L, N = Alfa, ...»), y «local H =
A.Hooks». Los de una tabla del motor («local C = A.Compat», «local C = A and
A.Compat», «local Cp = M.Motor("Compat")», «local T = A.Theme», «local Q, C =
A.QuestDB, A.Compat»): si TODO lo que se usa de él tiene nombre nuevo (y no se
pasa entero a otra función ni se reasigna), el alias pasa a la tabla propia
(«local C = N.Cliente») y sus usos a los nombres nuevos; si no, se queda y se
dice qué falta. La guarda «A and A.Get» queda «N.Ajuste» («A.Compat and
A.Compat.X» queda «N.Cliente.Y»). Si al final un alias ya no se usa, se quita
(de su línea si había varios).

No cambia (lo dice al final, archivo:línea, para hacerlo a mano):
  - lo que no tiene la misma firma (A.NewTicker -> N.Ticker(clave, ...), A.Puerta,
    A.DesviosDeMensajes, A.Hooks sin función...) ni lo que no tiene nombre nuevo
    todavía (A.Engine, A.Codex, A.Nav, A.Widgets...: otras versiones);
  - lo que se ESCRIBE en el motor («A.Print = ...», «function A.Fire»): eso es
    envolver al motor; con la base va por B.AntesDeComando / B.AntesDePoner.
En motor/ (--motor) el destino es B (se agrega «local B = AlfaBase» si falta);
ahí solo cambian el núcleo, la capa y el cliente («ns.Compat.X» -> «B.Cliente.Y»).
Los archivos del Kit (src/Alfa_Nucleo/Kit) no pasan Theme -> Kit (el Kit lo envuelve).
Conserva los finales de línea de cada archivo (lee y escribe bytes).
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import renombrar  # noqa: E402

# motor -> base (N.<nombre> en src/, B.<nombre> en motor/). Misma firma.
MAPA = {
    "On": "Escuchar", "Off": "Soltar", "Fire": "Emitir",
    "RegisterEvent": "Evento", "UnregisterEvent": "QuitarEvento",
    "Get": "Ajuste", "Set": "PonerAjuste", "GetDefault": "AjusteDeFabrica", "RegisterDefaults": "Fabrica",
    "ResetSettings": "RestablecerAjustes", "DB": "BaseAjustes",
    "IsNewAccount": "CuentaNueva", "IsNewCharacter": "PersonajeNuevo",
    "OnInit": "AlCargar", "OnLogin": "AlConectar", "IsLoggedIn": "Conectado",
    "After": "Despues", "NewTimer": "Temporizador",
    "Safe": "Protegido", "SafeCall": "LlamarProtegido",
    "RegisterCommand": "Comando", "RunCommand": "CorrerComando", "Print": "Escribir",
    "RegisterOptions": "Pagina",
    "Hidden": "Oculto", "SetHidden": "Ocultar", "HideKeepsArrow": "OcultoConFlecha",
    "SetHideKeepsArrow": "OcultarConFlecha",
    "PlaySound": "Sonido", "PlaySoundFile": "Sonido",
    "Quoted": "Comillas", "StandingName": "NombreReputacion", "QualityName": "NombreCalidad",
    "DiscordURL": "DISCORD",
    # 1.4.8: la capa propia y la interfaz de mando (motor/Alfa/Base/Capa.lua)
    "UIParent": "Capa", "ArrowHidden": "FlechaOculta", "ToggleHidden": "AlternarOculto",
    "GamepadUI": "MandoActivo", "DragLocked": "ArrastreBloqueado",
    "CloseOnEscape": "CerrarConEsc", "CreateFrameUnder": "MarcoBajo",
    # 1.4.9: la navegación propia (motor/Alfa/Viaje): misma salida que ns.FormatDistance
    "FormatDistance": "Viaje.Distancia",
}
# A.Hooks.X -> N.Y
GANCHOS = {
    "ItemLines": "LineasObjeto", "UnitLines": "LineasUnidad", "ObjectLines": "LineasObjetoMundo",
    "ItemClick": "ClicObjeto", "AddLine": "AgregarLinea",
}
# 1.4.8: A.Compat.X -> N.Cliente.Y (motor/Alfa/Base/Cliente.lua). Misma firma y
# mismas respuestas (docs/notas-1.4.8/base.md).
CLIENTE = {
    # misiones
    "GetLogQuests": "MisionesDelDiario", "IsQuestReadyForTurnIn": "ListaParaEntregar",
    "IsOnQuest": "EnMision", "IsQuestCompleted": "MisionHecha", "IsQuestFailed": "MisionFallida",
    "IsQuestTrivial": "Trivial", "GetQuestLevel": "NivelMision", "GetQuestTitle": "TituloMision",
    "GetQuestObjectives": "ObjetivosMision", "ObjectiveLabel": "EtiquetaObjetivo",
    "GetLogCap": "TopeDiario", "RequestQuest": "PedirMision",
    # jugador
    "GetPlayerInfo": "Jugador", "GetPlayerFaction": "Faccion", "GetSkillRank": "RangoOficio",
    "GetSkillLineName": "NombreOficio", "SKILL_LINES": "OFICIOS", "IsSpellKnown": "ConoceHechizo",
    "IsPlayerSpell": "HechizoDelJugador", "GetFactionStanding": "Reputacion",
    "GetBindLocation": "Hogar", "GetMoney": "Dinero", "InCombat": "EnCombate",
    # mapa
    "MapToWorld": "MapaAMundo", "WorldToMap": "MundoAMapa", "GetPlayerWorldPosition": "PosicionJugador",
    "GetPlayerMapPosition": "PosicionEnMapa", "GetUnitMapPosition": "PosicionUnidad",
    "GetUnitZone": "ZonaUnidad", "GetContinentMap": "Continente", "MapName": "NombreMapa",
    "GetMapName": "NombreMapaJuego", "GetAreaName": "NombreArea", "GetPlayerFacing": "Orientacion",
    "CanOpenWorldMap": "PuedeAbrirMapa", "OpenWorldMap": "AbrirMapa", "IsInInstance": "EnInstancia",
    "GetInstanceMapID": "MapaInstancia", "IsOnTaxi": "EnVuelo",
    # objetos y hechizos
    "RequestItem": "PedirObjeto", "GetItemName": "NombreObjeto", "GetItemQuality": "CalidadObjeto",
    "GetItemCount": "CuantosObjetos", "ItemLink": "EnlaceObjeto", "ItemIcon": "IconoObjeto",
    "ItemUsable": "ObjetoUsable", "SpellIcon": "IconoHechizo", "SpellLink": "EnlaceHechizo",
    "GetSpellCooldown": "RecargaHechizo", "RequestSpell": "PedirHechizo",
    # unidades y mensajes
    "UnitFullName": "NombreCompleto", "GetNpcID": "IdPnj", "SenderIsMe": "SoyYo",
    "SenderIsUnit": "RemitenteEs", "SenderName": "NombreRemitente", "Now": "Ahora",
    # varios
    "IsSecret": "Secreto", "Readable": "Legible", "AddOnPresent": "HayAddon",
    "IsShiftKeyDown": "Mayus", "Supports": "Soporta",
}
# 1.4.8: A.Theme.X -> K.Y (src/Alfa_Nucleo/Kit/Comun.lua y Tokens.lua)
TEMA = {
    "Color": "Color", "Hex": "Hex", "ClassColor": "ColorClase", "Accent": "Acento", "Legible": "Legible",
    "FontSpec": "Letra", "Font": "Letra", "SetFace": "PonerCara", "SetOutline": "Contorno",
    "Media": "Medio", "Pixel": "Pixel", "OnChanged": "AlCambiarEstilo",
}
# 1.4.8: A.Anim.X -> K.Y
ANIM = {"To": "Animar", "Stop": "TerminarAnimacion", "IsRunning": "Animando", "FAST": "RAPIDO"}
# 1.4.8: A.UI.X -> (tabla, nombre)
UI = {"ShowCopy": ("Kit", "Copiar"), "ShowOptions": ("Ventana", "Abrir")}
# 1.4.8: A.UI.Options.X -> N.Ventana.Y
VENTANA = {
    "Select": "Seleccionar", "Search": "Buscar", "PagesOf": "PaginasDe", "ControlDe": "ControlDe",
    "RefreshNav": "Repintar", "MenuAlfa": "MenuAlfa", "MenuItems": "MenuItems",
    "SectionOf": "SeccionDe", "PageLabel": "EtiquetaDePagina",
}
# 1.4.9: A.Nav.X -> N.Viaje.Y (motor/Alfa/Viaje, docs/notas-1.4.9/base.md). Misma firma.
# El destino de la flecha (Destino, Soltar, Empezar...) le pasa la llamada al motor
# mientras la flecha sea suya: mismas respuestas. Estimar, Nodo, NodosConocidos,
# NodosPorAprender y Posada son propios (red de Alfa_Viajes + lo aprendido): mismas
# firmas y los mismos campos que se leen hoy (c, wx, wy, id, map, x, y; Estimar en
# segundos, ±25 % del motor, prueba_149_viaje.lua).
VIAJE = {
    "SetTarget": "Destino", "GetTarget": "DestinoActual", "IsOverride": "DestinoPropio",
    "ReleaseTarget": "Soltar", "ClearTarget": "Borrar", "KeepTarget": "Retener", "IsHeld": "Retenido",
    "Hold": "Sostener", "Unhold": "DejarDeSostener", "MoveTarget": "Mover",
    "GetTargetZoneName": "ZonaDestino", "GetTargetWorld": "MundoDestino", "TargetOffset": "Desfase",
    "GetDistance": "DistanciaDestino", "NextSpot": "OtroPunto",
    "StartTrip": "Empezar", "EndTrip": "Terminar", "Trip": "ViajeActual", "BackToGuide": "VolverALaGuia",
    "GetRoute": "Tramos", "EstimateTravel": "Estimar", "GetTaxiNode": "Nodo",
    "GetKnownTaxiNodes": "NodosConocidos", "UnknownTaxiOn": "NodosPorAprender", "BoundInn": "Posada",
    "DEFAULT_RADIUS": "RADIO",
}
# Del núcleo, pero no con la misma firma: se dice qué usar.
A_MANO = {
    "NewTicker": "N.Ticker(clave, seg, fn) o N.Cada (Alfa_Nucleo/Reloj.lua); B.Repetidor si de veras",
    "Puerta": "N.PonerPuerta(fn)",
    "DesviosDeMensajes": "N.Desviar(msg, fn)",
    "loadClock": "AlfaBase.medidas (start, last, login)",
    "NoteError": "AlfaBase.AnotarSinAvisar(err) o N.AnotarError",
    "CharState": "(1.5.0: motor de guías propio)",
    "Hooks": "N.LineasObjeto / N.LineasUnidad / N.LineasObjetoMundo / N.ClicObjeto / N.AgregarLinea",
}
# Las tablas del motor con nombre nuevo: sub -> (tabla de nombres, destino)
TABLAS = {"Compat": (CLIENTE, "Cliente"), "Theme": (TEMA, "Kit"), "Anim": (ANIM, "Kit"), "Nav": (VIAJE, "Viaje")}

_ID = r"[A-Za-z_]\w*"
_ES_MOTOR = re.compile(r"^(?:" + _ID + r"\.A|Alfa|rawget\(\s*_G\s*,\s*\"Alfa\"\s*\))$")
_LOCAL = re.compile(r"^([ \t]*)local[ \t]+(" + _ID + r"(?:[ \t]*,[ \t]*" + _ID + r")*)[ \t]*=[ \t]*([^\n]*)$", re.M)
_ALIAS_GANCHOS = r"^([ \t]*)local[ \t]+(" + _ID + r")[ \t]*=[ \t]*(?:{raices})\.Hooks[ \t]*(?:;[ \t]*)?(?:--[^\n]*)?(\r?\n|$)"
escrito = re.compile(r"^\s*(?:=(?!=)|,[^=\n]*=(?!=))")


def piezas(texto: str):
    return list(renombrar.trozos_lua(texto))


def solo_codigo(texto: str) -> str:
    """El texto con textos y comentarios cambiados por espacios (mismas posiciones)."""
    out = []
    for tipo, t in piezas(texto):
        out.append(t if tipo == "codigo" else re.sub(r"[^\n]", " ", t))
    return "".join(out)


def sin_comentarios(texto: str) -> str:
    """El texto con los comentarios cambiados por espacios (los textos quedan)."""
    out = []
    for tipo, t in piezas(texto):
        out.append(re.sub(r"[^\n]", " ", t) if tipo == "comentario" else t)
    return "".join(out)


def tiene_n(codigo: str) -> bool:
    return re.search(r"local\s+(?:[\w\s,]*,\s*)?N\s*(?:,[\w\s,]*)?=", codigo) is not None


def partir(s: str, base: int):
    """Partes de una lista de expresiones separadas por comas de primer nivel -> [(texto, ini, fin)]."""
    out, nivel, ini, i = [], 0, 0, 0
    comillas = None
    while i < len(s):
        c = s[i]
        if comillas:
            if c == "\\":
                i += 2
                continue
            if c == comillas:
                comillas = None
        elif c in "\"'":
            comillas = c
        elif c in "([{":
            nivel += 1
        elif c in ")]}":
            nivel -= 1
        elif c == "," and nivel == 0:
            out.append((s[ini:i], ini, i))
            ini = i + 1
        i += 1
    out.append((s[ini:], ini, len(s)))
    res = []
    for t, a, b in out:
        izq = len(t) - len(t.lstrip())
        t2 = t.strip()
        res.append((t2, base + a + izq, base + a + izq + len(t2)))
    return res


def locales(texto: str):
    """Las líneas «local a, b = x, y» -> [{nombres: [(n, ini, fin)], exprs: [(t, ini, fin)], ini, fin}]."""
    sc = sin_comentarios(texto)
    out = []
    for m in _LOCAL.finditer(sc):
        nombres = [(n.strip(), 0, 0) for n in m.group(2).split(",")]
        resto = m.group(3).rstrip(" \t\r;")
        exprs = partir(resto, m.start(3)) if resto else []
        out.append({"nombres": [n for n, _, _ in nombres], "exprs": exprs, "ini": m.start(), "fin": m.end(),
                    "sangria": m.group(1)})
    return out


def quitar_alias(nuevo: str, nombre: str) -> str:
    """Quita «nombre» de su línea local (la línea entera si era el único)."""
    for d in locales(nuevo):
        if nombre not in d["nombres"]:
            continue
        i = d["nombres"].index(nombre)
        if len(d["nombres"]) == 1:
            fin = nuevo.find("\n", d["ini"])
            fin = len(nuevo) if fin < 0 else fin + 1
            # La línea solo si no hay otra cosa después en ella (un comentario sí puede).
            return nuevo[:d["ini"]] + nuevo[fin:]
        if len(d["exprs"]) != len(d["nombres"]):
            return nuevo
        nombres = d["nombres"][:i] + d["nombres"][i + 1:]
        exprs = [e[0] for j, e in enumerate(d["exprs"]) if j != i]
        ini_e, fin_e = d["exprs"][0][1], d["exprs"][-1][2]
        linea = d["sangria"] + "local " + ", ".join(nombres) + " = " + ", ".join(exprs)
        return nuevo[:d["ini"]] + linea + nuevo[fin_e:]
    return nuevo


def usos_de(codigo: str, nombre: str) -> int:
    return len(re.findall(r"(?<![\w.:])" + re.escape(nombre) + r"(?![\w])", codigo))


def destinos(codigo: str, motor: bool, primero: int = 0) -> dict:
    """Los nombres de destino. N solo si el archivo define N antes de `primero`
    (la primera posición que se cambia); si no, el global AlfaNucleo."""
    mn = re.search(r"local\s+(?:[\w\s,]*,\s*)?N\s*(?:,[\w\s,]*)?=", codigo)
    n = "N" if mn and mn.start() <= primero else "AlfaNucleo"
    if motor:
        return {"Cliente": "B.Cliente", "Kit": None, "Ventana": None, "Viaje": "B.Viaje", "base": "B"}
    kit = "K" if re.search(r"local\s+K\s*=\s*(?:N|AlfaNucleo)\.Kit\b", codigo) else n + ".Kit"
    cl = "Cl" if re.search(r"local\s+Cl\s*=\s*(?:N|AlfaNucleo)\.Cliente\b", codigo) else n + ".Cliente"
    vi = "Vi" if re.search(r"local\s+Vi\s*=\s*(?:N|AlfaNucleo)\.Viaje\b", codigo) else n + ".Viaje"
    return {"Cliente": cl, "Kit": kit, "Ventana": n + ".Ventana", "Viaje": vi, "base": n,
            "Cliente!": n + ".Cliente", "Kit!": n + ".Kit", "Viaje!": n + ".Viaje"}


def migrar_tablas(texto: str, motor: bool, ruta: str, raices: list):
    """1.4.8: Compat/Theme/Anim/UI -> Cliente/Kit/Ventana. -> (texto, cambios, pendientes, alias_ui)"""
    codigo = solo_codigo(texto)
    alt0 = "|".join(re.escape(r) for r in sorted(set(raices), key=len, reverse=True)) or "(?!x)x"
    m0 = re.search(r"(?<![\w.:])(?:" + alt0 + r")\s*\.\s*(?:Compat|Theme|Anim|UI|Nav)\b|Motor\(\s*[\"'](?:Compat|Theme|Anim|Nav)", sin_comentarios(texto))
    dest = destinos(codigo, motor, m0.start() if m0 else len(codigo))
    en_kit = "Alfa_Nucleo/Kit/" in ruta.replace("\\", "/")
    tablas = {s: v for s, v in TABLAS.items() if dest.get(v[1]) and not (en_kit and s == "Theme")}
    alt = "|".join(re.escape(r) for r in sorted(set(raices), key=len, reverse=True))
    if not alt:
        return texto, 0, [], []
    R = r"(?<![\w.:])(?:" + alt + r")"
    cambios = 0
    pendientes = []

    # Alias de la interfaz: «local UI = A.UI» (no se cambia: tiene mucho más).
    alias_ui = []
    for d in locales(texto):
        for n, e in zip(d["nombres"], d["exprs"]):
            if re.fullmatch(R + r"\s*\.\s*UI", e[0]) or re.fullmatch(r"(?:" + alt + r")\s+and\s+" + R + r"\s*\.\s*UI", e[0]):
                alias_ui.append(n)
    U = ("(?<![\\w.:])(?:" + "|".join(re.escape(u) for u in alias_ui) + ")") if alias_ui else None

    # 1. Los alias de una tabla del motor (local C = A.Compat ..., y la función
    #    «local function CP() return M.Motor("Compat") end»): se deciden antes de
    #    cambiar nada, con el texto tal cual.
    def de_tabla(expr):
        for s in tablas:
            if (re.fullmatch(R + r"\s*\.\s*" + s, expr)
                    or re.fullmatch(r"(?:" + alt + r")\s+and\s+" + R + r"\s*\.\s*" + s, expr)
                    or re.fullmatch(_ID + r"\s*\.\s*Motor\(\s*[\"']" + s + r"[\"']\s*\)", expr)):
                return s
        return None

    sc = sin_comentarios(texto)
    # (nombre, ini y fin del expr, sub, es_funcion, ini y fin de su definición, via)
    #   via: la función de la que sale («local Cp = CP()»): no se cambia su expr.
    candidatos = []
    for m in re.finditer(r"^[ \t]*local[ \t]+function[ \t]+(" + _ID + r")[ \t]*\(\s*\)[ \t]*return[ \t]+([^\n]*?)[ \t]+end\b", sc, re.M):
        s = de_tabla(m.group(2).strip())
        if s:
            candidatos.append((m.group(1), m.start(2), m.start(2) + len(m.group(2)), s, True, m.start(), m.end(), None))
    funciones = {c[0]: c[3] for c in candidatos}
    otros = {}  # nombre -> cuántas definiciones que no son de una tabla
    for d in locales(texto):
        for n, e in zip(d["nombres"], d["exprs"]):
            s = de_tabla(e[0])
            ll = re.fullmatch(r"(" + _ID + r")\s*\(\s*\)", e[0])
            if s:
                candidatos.append((n, e[1], e[2], s, False, d["ini"], d["fin"], None))
            elif ll and ll.group(1) in funciones:
                candidatos.append((n, e[1], e[2], funciones[ll.group(1)], False, d["ini"], d["fin"], ll.group(1)))
            else:
                otros[n] = otros.get(n, 0) + 1
        for n in d["nombres"][len(d["exprs"]):]:
            otros[n] = otros.get(n, 0) + 1
    defs = {}
    for c in candidatos:
        defs.setdefault(c[0], []).append((c[5], c[6]))
    # Donde una función se llama para dar un alias (eso no es «pasarla entera»).
    llamadas_ok = [(c[1], c[2]) for c in candidatos if c[7]]

    def revisar(n, sub, fn):
        """-> (malo, usados)"""
        if otros.get(n) or len({c[3] for c in candidatos if c[0] == n}) > 1:
            return f"el nombre {n} también es otra cosa en este archivo", set()
        usados, malo = set(), None
        for m in re.finditer(r"(?<![\w.:])" + re.escape(n) + r"(?![\w])", codigo):
            if any(a <= m.start() < b for a, b in defs[n]):
                continue
            despues = codigo[m.end():]
            antes = codigo[max(0, m.start() - 12):m.start()]
            if fn:
                ll = re.match(r"\s*\(\s*\)", despues)
                if not ll:
                    malo = f"{n} se usa sin llamarla"
                    continue
                if any(a <= m.start() < b for a, b in llamadas_ok):
                    continue
                despues = despues[ll.end():]
            mm = re.match(r"\s*\.\s*(" + _ID + r")", despues)
            if mm:
                if escrito.match(despues[mm.end():]):
                    malo = f"{n}.{mm.group(1)} se escribe"
                usados.add(mm.group(1))
                continue
            if re.match(r"\s+(?:and|then|or)\b", despues) or re.search(r"\bnot\s+$", antes) \
                    or (re.search(r"type\(\s*$", antes) and re.match(r"\s*\)", despues)):
                continue
            if re.match(r"\s*=(?!=)", despues):
                malo = f"{n} se reasigna"
            else:
                malo = f"{n} se pasa entero"
        faltan = sorted(x for x in usados if x not in tablas[sub][0])
        if not malo and faltan:
            malo = "sin nombre nuevo: " + ", ".join(faltan)
        return malo, usados

    juicio = {}  # nombre -> malo (None = bien)
    for c in candidatos:
        if c[0] not in juicio:
            juicio[c[0]] = revisar(c[0], c[3], c[4])[0]
    # Una función solo cambia si todos los alias que salen de ella también.
    for c in candidatos:
        if c[7] and juicio.get(c[0]):
            juicio[c[7]] = juicio.get(c[7]) or f"{c[0]} (de {c[7]}()) no se puede: {juicio[c[0]]}"
    for c in candidatos:
        if c[7] and juicio.get(c[7]) and not juicio.get(c[0]):
            juicio[c[0]] = f"su función {c[7]} no se puede"
    rebind = []  # (ini, fin, nuevo texto de la expresión)
    miembros = {}  # alias -> (tabla de nombres, es_funcion)
    dichos = set()
    for n, ei, ef, sub, fn, di, df, via in candidatos:
        nombres, tabla = tablas[sub]
        malo = juicio.get(n)
        if malo:
            if n not in dichos:
                dichos.add(n)
                pendientes.append((texto.count("\n", 0, di) + 1, f"{n} = {sub}: {malo}"))
            continue
        if not via:
            rebind.append((ei, ef, dest[tabla + "!"] if not motor else dest[tabla]))
        miembros[n] = (nombres, fn)
    for ini, fin, t in sorted(rebind, reverse=True):
        texto = texto[:ini] + t + texto[fin:]
        cambios += 1

    def contar(s):
        nonlocal cambios
        cambios += 1
        return s

    # 2. Los usos, pieza por pieza (solo código).
    salida = []
    for tipo, t in piezas(texto):
        if tipo != "codigo":
            salida.append(t)
            continue

        if not motor:
            # La ventana: «A and A.UI and A.UI.Options», «A.UI and A.UI.Options», «A.UI.Options»,
            # «UI and UI.Options», «UI.Options» -> N.Ventana.
            v = dest["Ventana"]
            t = re.sub(r"(?:(?:" + alt + r")\s+and\s+)?" + R + r"\s*\.\s*UI\s+and\s+" + R + r"\s*\.\s*UI\s*\.\s*Options(?![\w])",
                       lambda m: contar(v), t)
            t = re.sub(R + r"\s*\.\s*UI\s*\.\s*Options(?![\w])(?!\s*=(?!=))", lambda m: contar(v), t)
            if U:
                t = re.sub(U + r"\s+and\s+" + U + r"\s*\.\s*Options(?![\w])", lambda m: contar(v), t)
                t = re.sub(U + r"\s*\.\s*Options(?![\w])(?!\s*=(?!=))", lambda m: contar(v), t)
            # A.UI.ShowCopy / A.UI.ShowOptions (y su guarda)
            nombres_ui = "|".join(UI)
            t = re.sub(R + r"\s*\.\s*UI\s+and\s+(?=" + R + r"\s*\.\s*UI\s*\.\s*(?:" + nombres_ui + r")\b)", "", t)
            t = re.sub(R + r"\s*\.\s*UI\s*\.\s*(" + nombres_ui + r")(?![\w])(?!\s*=(?!=))",
                       lambda m: contar(dest[UI[m.group(1)][0]] + "." + UI[m.group(1)][1]), t)
            if U:
                t = re.sub(U + r"\s+and\s+(?=" + U + r"\s*\.\s*(?:" + nombres_ui + r")\b)", "", t)
                t = re.sub(U + r"\s*\.\s*(" + nombres_ui + r")(?![\w])(?!\s*=(?!=))",
                           lambda m: contar(dest[UI[m.group(1)][0]] + "." + UI[m.group(1)][1]), t)
            # Los nombres de la ventana
            t = re.sub(r"(?<![\w.:])" + re.escape(v) + r"\s*\.\s*(" + _ID + r")(?![\w])",
                       lambda m: (contar(f"{v}.{VENTANA[m.group(1)]}") if m.group(1) in VENTANA else m.group(0)), t)
        # Compat / Theme / Anim directos (y su guarda «A.Compat and A.Compat.X»)
        for s, (nombres, tabla) in tablas.items():
            alt_n = "|".join(sorted(nombres, key=len, reverse=True))
            t = re.sub(R + r"\s*\.\s*" + s + r"\s+and\s+(?=" + R + r"\s*\.\s*" + s + r"\s*\.\s*(?:" + alt_n + r")(?![\w]))", "", t)

            def poner(m, nombres=nombres, tabla=tabla):
                x = m.group(1)
                if x not in nombres or escrito.match(m.string[m.end():]):
                    return m.group(0)
                return contar(f"{dest[tabla]}.{nombres[x]}")
            t = re.sub(R + r"\s*\.\s*" + s + r"\s*\.\s*(" + _ID + r")(?![\w])", poner, t)
        # Los alias que pasaron a la tabla propia: sus nombres nuevos.
        for n, (nombres, fn) in miembros.items():
            llamada = r"\s*\(\s*\)" if fn else ""
            t = re.sub(r"(?<![\w.:])(" + re.escape(n) + llamada + r")\s*\.\s*(" + _ID + r")(?![\w])",
                       lambda m, nombres=nombres: contar(f"{m.group(1)}.{nombres[m.group(2)]}") if m.group(2) in nombres else m.group(0), t)
        salida.append(t)
    texto = "".join(salida)

    # 3. Los alias de la ventana (local O = N.Ventana): sus nombres nuevos.
    if not motor:
        v = dest["Ventana"]
        alias_v = [n for d in locales(texto) for n, e in zip(d["nombres"], d["exprs"]) if e[0] == v]
        if alias_v:
            salida = []
            for tipo, t in piezas(texto):
                if tipo == "codigo":
                    for n in alias_v:
                        t = re.sub(r"(?<![\w.:])" + re.escape(n) + r"\s*\.\s*(" + _ID + r")(?![\w])(?!\s*=(?!=))",
                                   lambda m, n=n: contar(f"{n}.{VENTANA[m.group(1)]}") if m.group(1) in VENTANA else m.group(0), t)
                salida.append(t)
            texto = "".join(salida)
    return texto, cambios, pendientes, alias_ui


def migrar_texto(texto: str, motor: bool, ruta: str):
    """-> (texto nuevo, cambios, pendientes[(línea, qué)])"""
    codigo = solo_codigo(texto)
    if motor:
        raices = ["ns"]
        destino = "B"
        if re.search(r"local\s+B\s*=", codigo) and not re.search(r"local\s+B\s*=\s*AlfaBase\b", codigo):
            destino = "AlfaBase"
    else:
        raices = [n for d in locales(texto) for n, e in zip(d["nombres"], d["exprs"]) if _ES_MOTOR.match(e[0])]
        raices = [r for r in dict.fromkeys(raices) if r not in ("N", "_")]
        destino = "N" if tiene_n(codigo) else "AlfaNucleo"
    prefijos = ["N.A", "AlfaNucleo.A", "Alfa"] if not motor else []
    todas = sorted(set(raices + prefijos), key=len, reverse=True)
    alt = "|".join(re.escape(r) for r in todas)
    if not alt:
        return texto, 0, []
    ganchos = []
    if raices + prefijos:
        ganchos = [m.group(2) for m in re.finditer(_ALIAS_GANCHOS.format(raices=alt), codigo, re.M)]
    cambios = 0
    pendientes = []

    # 1. «A and A.X» (la guarda) -> «N.Y»; «A and A.Hooks and A.Hooks.X» -> «N.Y»
    guarda = re.compile(r"(?<![\w.:])(" + alt + r")\s+and\s+\1\s*\.\s*(" + _ID + r")(?![\w])(?!\s*\.\s*" + _ID + r")(?!\s*=(?!=))")
    # 2. «A.X» -> «N.Y» (no si se escribe: «A.X = ...»)
    uso = re.compile(r"(?<![\w.:])(" + alt + r")\s*\.\s*(" + _ID + r")(?![\w])")
    gancho = re.compile(r"(?<![\w.:])(" + alt + r")\s*\.\s*Hooks\s*\.\s*(" + _ID + r")(?![\w])")
    alias_g = re.compile(r"(?<![\w.:])(" + ("|".join(re.escape(g) for g in ganchos) or "(?!x)x") + r")\s*\.\s*(" + _ID + r")(?![\w])")

    salida = []
    for tipo, t in piezas(texto):
        if tipo != "codigo":
            salida.append(t)
            continue

        def poner_guarda(m):
            nonlocal cambios
            n = MAPA.get(m.group(2))
            if not n:
                return m.group(0)
            cambios += 1
            return f"{destino}.{n}"

        def poner_gancho(m):
            nonlocal cambios
            n = GANCHOS.get(m.group(2))
            if not n:
                return m.group(0)
            cambios += 1
            return f"{destino}.{n}"

        def poner(m, tabla=None):
            nonlocal cambios
            resto = m.string[m.end():]
            if escrito.match(resto):
                return m.group(0)  # se escribe en el motor: a mano
            # «A.UI.X», «A.Compat.X»...: no son del núcleo (las tablas van aparte)
            if tabla is None and re.match(r"\s*\.", resto) and m.group(2) in MAPA:
                return m.group(0)
            n = (tabla or MAPA).get(m.group(2))
            if not n:
                return m.group(0)
            if not motor and m.group(1) == "ns":
                return m.group(0)
            cambios += 1
            return f"{destino}.{n}"

        t = guarda.sub(poner_guarda, t)
        t = gancho.sub(poner_gancho, t)
        t = uso.sub(poner, t)
        if ganchos:
            t = alias_g.sub(lambda m: poner(m, GANCHOS), t)
        salida.append(t)
    nuevo = "".join(salida)

    # 1.4.8: las tablas del motor con nombre nuevo (Compat, Theme, Anim, UI).
    nuevo, c2, p2, alias_ui = migrar_tablas(nuevo, motor, ruta, todas)
    cambios += c2
    pendientes += p2

    # Alias que ya no se usan: fuera (de su línea, si había varios en ella).
    quitar = ganchos if motor else raices + ganchos + alias_ui
    for nombre in quitar:
        if usos_de(solo_codigo(nuevo), nombre) == 1:
            nuevo = quitar_alias(nuevo, nombre)
    if motor and cambios and destino == "B" and not re.search(r"local\s+B\s*=\s*AlfaBase\b", codigo):
        m = re.search(r"^local[ \t]+[\w, \t]*\bns\b[^\n]*=[ \t]*\.\.\.[^\n]*(\r?\n)", nuevo, re.M)
        fin = m.group(1) if m else ("\r\n" if "\r\n" in nuevo else "\n")
        linea = "local B = AlfaBase" + fin
        if m:
            nuevo = nuevo[:m.end()] + linea + nuevo[m.end():]
        else:
            nuevo = linea + nuevo

    # Lo que queda, para hacerlo a mano.
    codigo3 = solo_codigo(nuevo)
    vivas = [r for r in todas if usos_de(codigo3, r) > 0 or r in prefijos]
    if vivas:
        alt3 = "|".join(re.escape(r) for r in sorted(vivas, key=len, reverse=True))
        resto = re.compile(r"(?<![\w.:])(" + alt3 + r")\s*\.\s*(" + _ID + r")(?:\s*\.\s*(" + _ID + r"))?")
        for n, linea in enumerate(codigo3.split("\n"), 1):
            for m in resto.finditer(linea):
                raiz, sub = m.group(1), m.group(2)
                if not motor and raiz == "ns":
                    continue
                despues = linea[m.end():]
                if sub in MAPA and not m.group(3):
                    pendientes.append((n, f"{raiz}.{sub}" + (" (se escribe: envolver -> B.AntesDeComando/B.AntesDePoner)"
                                                             if escrito.match(despues) else " (revisar)")))
                elif sub in A_MANO:
                    pendientes.append((n, f"{raiz}.{sub}" + (f".{m.group(3)}" if m.group(3) else "") + f" -> {A_MANO[sub]}"))
                elif sub in TABLAS and m.group(3):
                    pendientes.append((n, f"{raiz}.{sub}.{m.group(3)} (sin nombre nuevo todavía)"))
    pendientes.sort()
    return nuevo, cambios, pendientes


def archivos(args: list) -> list:
    out = []
    for a in args:
        p = pathlib.Path(a)
        if not p.is_absolute():
            cand = [RAIZ / a, RAIZ / "src" / a]
            p = next((c for c in cand if c.exists()), RAIZ / a)
        if p.is_dir():
            out += sorted(x for x in p.rglob("*.lua") if "Idiomas" not in x.parts)
        elif p.exists():
            out.append(p)
        else:
            print(f"No existe: {a}")
    return out


def tablas_md() -> str:
    """Las tablas viejo -> nuevo en Markdown (las publica tools/sin_polestar.py)."""
    out = ["| Motor | Alfa |", "|---|---|"]
    for v, n in CLIENTE.items():
        out.append(f"| `Compat.{v}` | `N.Cliente.{n}` |")
    for v, n in TEMA.items():
        out.append(f"| `Theme.{v}` | `K.{n}` |")
    for v, n in ANIM.items():
        out.append(f"| `Anim.{v}` | `K.{n}` |")
    for v, (t, n) in UI.items():
        out.append(f"| `UI.{v}` | `{'K' if t == 'Kit' else 'N.' + t}.{n}` |")
    out.append("| `UI.Options` | `N.Ventana` |")
    for v, n in VENTANA.items():
        out.append(f"| `UI.Options.{v}` | `N.Ventana.{n}` |")
    for v, n in VIAJE.items():
        out.append(f"| `Nav.{v}` | `N.Viaje.{n}` |")
    out.append("| `FormatDistance` | `N.Viaje.Distancia` |")
    for v in ("UIParent", "ArrowHidden", "ToggleHidden", "GamepadUI", "DragLocked", "CloseOnEscape", "CreateFrameUnder"):
        out.append(f"| `{v}` | `N.{MAPA[v]}` |")
    return "\n".join(out)


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    if "--tablas" in args:
        print(tablas_md())
        return 0
    motor = "--motor" in args
    ver = "--ver" in args
    args = [a for a in args if a not in ("--motor", "--ver")]
    if not args:
        print(__doc__)
        return 1
    total, todos = 0, []
    for ruta in archivos(args):
        crudo = ruta.read_bytes()
        texto = crudo.decode("utf-8")
        nuevo, cambios, pendientes = migrar_texto(texto, motor, str(ruta))
        rel = ruta.relative_to(RAIZ).as_posix() if ruta.is_relative_to(RAIZ) else str(ruta)
        if cambios:
            total += cambios
            print(f"{rel}: {cambios} cambios")
            if not ver:
                ruta.write_bytes(nuevo.encode("utf-8"))
        for n, que in pendientes:
            todos.append(f"{rel}:{n}: {que}")
    print(f"MIGRAR: {total} cambios{' (sin escribir: --ver)' if ver else ''}")
    if todos:
        print(f"NO SE PUDO ({len(todos)}, a mano):")
        for t in todos:
            print("  " + t)
    return 0


if __name__ == "__main__":
    sys.exit(main())

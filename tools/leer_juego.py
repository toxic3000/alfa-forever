"""Lo que guardó Alfa en tu juego, resumido en español (1.7.2, puntos 47 y 48).

Uso (solo lee: no escribe nada, ni en el juego ni aquí):
  python -I -X utf8 tools/leer_juego.py                 lo último que guardó tu juego
  python -I -X utf8 tools/leer_juego.py --detalle       además, página por página y sesión por sesión
  python -I -X utf8 tools/leer_juego.py archivo.lua     lee ese Alfa_Nucleo.lua (una copia, un respaldo)

El juego guarda al salir o con /reload: lo que juegas ahora mismo todavía no está en el archivo.

Qué dice, en orden: versión y sesiones; errores y bloqueos (los de la versión que juegas, aparte de los de
antes); tirones, trabajo de fondo y memoria (AlfaNucleoDB.medidas, Alfa_Nucleo/Medidas.lua); experiencia y oro por
hora de cada día (Alfa_Inicio: camino.dias y sesiones, de cada personaje); vueltas de oro; lo que faltaba confirmar
(confirmar.pv contra los N.PorProbar del código); lo aprendido de Forever y cuánto falta pasar a
tools/aprendido.json (tools/aprende.py); qué páginas y botones usas y con cuántos días medidos (nucleo.uso); y qué
pesa en el archivo. Al final, esta versión contra la anterior (1.9.4: medidas.versiones, Alfa_Nucleo/MedidaVersion.lua).

Aguanta lo que venga: un archivo vacío o a medio escribir (lee la copia .bak del juego y lo dice), de otra versión
(lo que no trae sale como «sin datos») o campos con otra forma. Sale con 1 solo si no pudo leer nada.

Sin nombres: ni el tuyo ni el de otros jugadores, ni el reino, ni el número de la cuenta. Los botones que llevan
nombres del juego (una misión de tu lista, un lobo) se cuentan juntos; solo se escribe lo que es texto de Alfa
(los L["..."] de src/ y motor/). Al final, un repaso tapa cualquier nombre que se haya colado.

Lo prueba tools/prueba_leer_juego.py (lo corre tools/prueba.py).
"""
from __future__ import annotations

import datetime
import pathlib
import re
import statistics
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
try:
    import lupa.lua51 as lua51
except ImportError:
    sys.path.insert(0, str(RAIZ / "tools"))
    from sitio import sitio
    sys.path.insert(0, str(sitio(RAIZ)))
    import lupa.lua51 as lua51
sys.path.insert(0, str(RAIZ / "tools"))

JUEGO = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_")
WTF = JUEGO / "WTF"
DIAS_PARA_DECIDIR = 7     # punto 47: con menos días medidos no se quita nada
DIAS_A_LA_VISTA = 7
CLASES = {"WARRIOR": "guerrero", "PALADIN": "paladín", "HUNTER": "cazador", "ROGUE": "pícaro", "PRIEST": "sacerdote",
          "SHAMAN": "chamán", "MAGE": "mago", "WARLOCK": "brujo", "DRUID": "druida"}
# Cómo se llaman las páginas en la ventana (una que no esté aquí sale con su clave).
PAGINAS = {"inicio": "Inicio", "rutas": "Mis misiones", "mazmorras": "Mazmorras", "enciclopedia": "Enciclopedia",
           "planes": "Planes", "oficios": "Mis oficios", "recoleccion": "Juntar", "pesca": "Pescar",
           "comercio": "Vender y subastar", "builds": "Talentos", "combate": "Combate", "curacion": "Curación",
           "bolsas": "Bolsas", "dia": "Cómo voy", "mundo": "Mapa", "manada": "Mi manada", "lya": "Lya",
           "bienvenida": "Ajustes: Estilo y sonido", "comodidades": "Ajustes: Ayudas automáticas",
           "pantallas": "Ajustes: Dos pantallas", "vista": "Ajustes: Paisaje y gráficos",
           "appearance": "Ajustes: Apariencia", "guide": "Ajustes: Guía", "questing": "Ajustes: Misiones",
           "map": "Ajustes: Mapa", "discovery": "Ajustes: Mazmorras y raros", "gamepad": "Ajustes: Mando",
           "integrations": "Ajustes: Otros addons", "cambios": "Ajustes: Lo que cambiaste", "about": "Acerca de",
           "avisos": "Avisos", "flecha": "La flecha"}


# ------------------------------------------------------------------------------------------------ leer sin romperse
def a_python(v):
    if lua51.lua_type(v) == "table":
        return {k: a_python(v[k]) for k in v.keys()}
    return v


def leer_lua(ruta: pathlib.Path) -> dict:
    """Las variables que guarda ese archivo. ValueError (con el porqué en español) si no se puede."""
    texto = ruta.read_bytes().decode("utf-8", "replace")
    if not texto.strip("\ufeff\x00 \r\n\t"):
        raise ValueError("está vacío")
    # Sin bibliotecas: el archivo solo arma tablas (no puede correr nada).
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    lua.execute("for k in pairs(_G) do if k ~= '_G' then _G[k] = nil end end")
    try:
        lua.execute(texto)
    except lua51.LuaError as e:
        raise ValueError("está a medio escribir o dañado" if re.search(r"near|expected|unfinished", str(e))
                         else "no es un archivo de variables guardadas") from None
    g = lua.globals()
    return {k: a_python(g[k]) for k in g.keys() if k != "_G"}


def cargar(ruta: pathlib.Path, avisos: list) -> tuple[dict, pathlib.Path | None]:
    """Lo guardado en ese archivo o, si no se puede leer, en la copia que deja el juego (.bak). -> (datos, de cuál)"""
    nombre = ruta.name
    for intento in (ruta, ruta.with_name(nombre + ".bak")):
        if not intento.is_file():
            if intento is ruta:
                avisos.append(f"{nombre}: no existe")
            continue
        try:
            datos = leer_lua(intento)
        except (ValueError, OSError) as e:
            avisos.append(f"{intento.name}: {e if isinstance(e, ValueError) else 'no se pudo abrir'}")
            continue
        if intento is not ruta:
            avisos.append(f"{nombre}: leí la copia del juego, guardada el {fecha(intento.stat().st_mtime)}")
        return datos, intento
    return {}, None


def tabla(v) -> dict:
    return v if isinstance(v, dict) else {}


def lista(v) -> list:
    """Una lista de Lua (claves 1..n, con huecos) en su orden."""
    t = tabla(v)
    return [t[k] for k in sorted(k for k in t if isinstance(k, (int, float)) and not isinstance(k, bool))]


def num(v, si_no=0):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) and v == v and abs(v) != float("inf") else si_no


def en(t, *ruta):
    for k in ruta:
        t = tabla(t).get(k)
    return t


# ------------------------------------------------------------------------------------------------ cómo se escribe
def dia_de(t) -> datetime.datetime | None:
    try:
        return datetime.datetime.fromtimestamp(t) if num(t) > 0 else None
    except (OverflowError, OSError, ValueError):
        return None


def fecha(t) -> str:
    d = dia_de(t)
    return d.strftime("%d/%m %H:%M") if d else "?"


def dia(t) -> str:
    d = dia_de(t)
    return d.strftime("%d/%m") if d else "?"


def miles(n) -> str:
    return f"{num(n):,.0f}".replace(",", " ")


def oro(cobre) -> str:
    c = int(round(num(cobre)))
    s, c = "-" if c < 0 else "", abs(c)
    o, p, b = c // 10000, c // 100 % 100, c % 100
    return s + (f"{miles(o)} de oro" + (f" {p} de plata" if p else "") if o else f"{p} de plata" if p else f"{b} de cobre")


def rato(seg) -> str:
    m = int(round(num(seg) / 60))
    return f"{m // 60} h {m % 60:02d} min" if m >= 60 else f"{m} min"


def mb(kb) -> str:
    return f"{num(kb) / 1024:.1f}"


def cuantos(n, uno: str, varios: str) -> str:
    return f"{miles(n)} {uno if n == 1 else varios}"


def version_de(v) -> tuple:
    return tuple(int(x) for x in re.findall(r"\d+", str(v or ""))[:3])


# ------------------------------------------------------------------------------------------------ sin nombres
def nombres_privados(cuenta: dict, personajes: list) -> set:
    """Los nombres de jugadores y reinos que trae lo guardado (para que ninguno salga escrito)."""
    out = set()

    def poner(s):
        if isinstance(s, str):
            for x in (s, *s.split("-", 1)):
                x = x.strip()
                if len(x) >= 3 and not x.isdigit():
                    out.add(x)

    def quienes(t):
        for k, v in tabla(t).items():
            if k in ("quien", "jugador", "reino", "hermandad", "companero"):
                poner(v)
            elif isinstance(v, dict):
                quienes(v)

    manada = tabla(cuenta.get("manada"))
    for campo in ("primeraCaza", "companeros", "notas", "vigilados", "callados", "censo", "citas", "semanaManada"):
        for k in tabla(manada.get(campo)):
            poner(k)
    for k, f in tabla(en(cuenta, "inicio", "ficha")).items():
        poner(k)
        poner(tabla(f).get("nombre"))
        poner(tabla(f).get("reino"))
    for campo in ("recetas", "subastas"):
        for k in tabla(en(cuenta, "comercio", campo)):
            poner(k)
    quienes(manada)
    for _, d in personajes:
        quienes(d)
    return {x for x in out if x not in ("Tú", "tú", "consentimiento")}


def tapar(texto: str, nombres: set) -> str:
    for n in sorted(nombres, key=len, reverse=True):
        # (con su mayúscula: un jugador que se llame como una palabra común no borra media frase)
        for forma in {n, n.title(), n[:1].upper() + n[1:]}:
            if forma[:1].isupper():
                texto = re.sub(r"(?<!\w)" + re.escape(forma) + r"(?!\w)", "(un jugador)", texto)
    return texto


# ------------------------------------------------------------------------------------------------ los textos de Alfa
class Textos:
    """¿Es un texto de Alfa o un nombre del juego? (los L["..."] del código, escritos como Alfa_Nucleo/Uso.lua)"""

    def __init__(self, raiz: pathlib.Path = RAIZ):
        self.fijos, self.largos, self.con_hueco, self.claves = set(), [], [], {}
        self.por_pagina: dict = {}  # 1.7.9 (36): {página: {clave: nombre}} de lo que no es una página (la flecha)
        for base in ("src", "motor"):
            for ruta in (raiz / base).rglob("*.lua"):
                if "Idiomas" in ruta.parts or ruta.name.startswith("Datos"):
                    continue
                texto = ruta.read_text(encoding="utf-8", errors="replace")
                for m in re.finditer(r'(?:\bL\s*\[\s*|\bT\(\s*|\btexto\s*=\s*|\blabel\s*=\s*)"((?:[^"\\\n]|\\.)+)"', texto):
                    self._sumar(m.group(1))
                # Las claves puestas a mano (uso = "puerta.vendo"): el primer texto de su renglón.
                for renglon in texto.splitlines():
                    m = re.search(r'\buso\s*=\s*"([^"]+)"', renglon)
                    if m:
                        t = re.search(r'L\["((?:[^"\\]|\\.)+)"\]', renglon)
                        self.claves.setdefault(m.group(1), t.group(1) if t else None)
                if ruta.name == "Flecha.lua" and "USO_CLAVES" in texto:  # 1.7.9 (36): { "clave", L["nombre"] }
                    bloque = texto.split("Fl.USO_CLAVES = {", 1)[-1].split("\n}", 1)[0]
                    for m in re.finditer(r'\{\s*"(\w+)",\s*L\["((?:[^"\\]|\\.)+)"\]\s*\}', bloque):
                        self.por_pagina.setdefault("flecha", {})[m.group(1)] = m.group(2)
                if ruta.name == "Ventana.lua" and "V.USO_CLAVES = {" in texto:  # 1.7.9 (39): el mapa, { "clave", L["nombre"] }
                    bloque = texto.split("V.USO_CLAVES = {", 1)[-1].split("\n}", 1)[0]
                    for m in re.finditer(r'\{\s*"([^"]+)",\s*L\["((?:[^"\\]|\\.)+)"\]\s*\}', bloque):
                        self.por_pagina.setdefault("mapa", {})[m.group(1)] = m.group(2)
                if ruta.name == "UsoPlanes.lua":
                    for m in re.finditer(r'\["([\w.]+)"\]\s*=\s*\{\s*(?:nil|"([^"]+)")\s*,\s*"([^"]+)"\s*\}', texto):
                        self.claves[m.group(1)] = f"{m.group(2)} › {m.group(3)}" if m.group(2) else m.group(3)

    def _sumar(self, s: str):
        s = s.replace('\\"', '"')
        if "%s" in s:
            trozos = [re.escape(self._normal(x)) for x in s.split("%s")]
            if sum(len(re.findall(r"[^\W\d_]", x)) for x in s.split("%s")) >= 5:
                self.con_hueco.append((re.compile(".+".join(trozos) + r"\Z"), self._normal(s).replace("%s", "…")))
            return
        n = self._normal(s)
        self.fijos.add(n)
        if len(n.encode()) > 44:
            self.largos.append(n)

    @staticmethod
    def _normal(s: str) -> str:
        s = re.sub(r"%[-+0-9.]*[dfi]", "0", s).replace("%%", "%")
        s = re.sub(r"\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t|\|A.*?\|a", "", s)
        return re.sub(r"\s+", " ", re.sub(r"[0-9][0-9.,]*", "#", s))

    def decir(self, clave: str, con_hueco: bool = True) -> str | None:
        """Cómo se lee ese botón; None si trae un nombre del juego o de alguien (con_hueco = False: tampoco vale un
        texto de Alfa con un nombre dentro, que «Entrega de zumo» es una misión y no «Entrega %s»)."""
        if clave in self.claves:
            return self.claves[clave] or clave
        if re.fullmatch(r"\[[\w-]+\]", clave):
            return "el ícono «" + re.sub(r"^\[(?:ic|sec)-|\[|\]", "", clave) + "»"
        s = clave.strip()
        if s in self.fijos or clave == "otros":
            return s
        if len(clave.encode()) > 44:
            largo = next((x for x in self.largos if x.startswith(s)), None)
            if largo:
                return s + "…"
        return next((dicho for patron, dicho in self.con_hueco if patron.match(s)), None) if con_hueco else None


# ------------------------------------------------------------------------------------------------ cada parte
def parte_version(c: dict, pjs: list, instalada: str | None) -> tuple[list, str]:
    ent = [tabla(e) for e in lista(en(c, "medidas", "entradas"))]
    jugada = next((str(e["v"]) for e in reversed(ent) if e.get("v")), None)
    out = []
    if instalada and jugada and instalada != jugada:
        out.append(f"Instalada: la {instalada}. Todavía no la juegas: lo último guardado es de la {jugada}.")
    elif jugada or instalada:
        out.append(f"Versión: {jugada or instalada}.")
    else:
        out.append("No dice con qué versión jugaste.")
    if pjs:
        fichas = list(tabla(en(c, "inicio", "ficha")).values())
        dichos = []
        for f in sorted((tabla(f) for f in fichas), key=lambda f: -num(f.get("nivel"))):
            dichos.append(f"{CLASES.get(f.get('clase'), 'personaje')} {num(f.get('nivel')) or '?'}")
        out.append(f"Personajes con Alfa: {len(pjs)}" + (f" ({', '.join(dichos)})." if dichos else "."))
    por: dict = {}
    for e in ent:
        por.setdefault(str(e.get("v") or "?"), []).append(e)
    if por:
        out.append(f"Tus últimas {len(ent)} entradas al juego: " + "; ".join(
            f"{len(l)} con la {v} ({rato(sum(num(e.get('sesion')) for e in l))})" for v, l in por.items()) + ".")
    return out, jugada or instalada or ""


def aviso_del_sistema(clave, msg=None) -> bool:
    """1.7.9 (12): ¿es un aviso del sistema (no una falla del código de Alfa)? Igual que N.EsAvisoDelSistema:
    con la clave «guardado» solo el testigo («perdido (N s)», «otro (N s)»); lo que el juego no puede guardar
    («funcion AlfaNucleoCharDB.x») es una falla de Alfa."""
    if not isinstance(clave, str):
        return False
    if clave.startswith("destrabado"):
        return True
    return clave == "guardado" and isinstance(msg, str) and (msg.startswith("perdido (") or msg.startswith("otro ("))


def parte_errores(c: dict, jugada: str, detalle: bool) -> list:
    e = tabla(c.get("errores"))
    # 1.7.9 (12): los avisos del sistema (el testigo de guardado, «Alfa se destrabó solo») no son fallas: su propia
    # línea. Los que antes de la 1.7.9 quedaron entre las fallas en silencio, también ahí.
    silencio = [tabla(x) for x in lista(e.get("silencio"))]
    del_sistema = [x for x in silencio if aviso_del_sistema(x.get("clave"), x.get("msg"))]
    fallas = [x for x in silencio if not aviso_del_sistema(x.get("clave"), x.get("msg"))]
    sistema = [tabla(x) for x in lista(e.get("sistema"))] + del_sistema
    grupos = (("error", "errores", lista(e.get("lista")), "msg", "n"),
              ("bloqueo del juego", "bloqueos del juego", lista(e.get("bloqueos")), "fn", "count"),
              ("falla que Alfa atrapó sola", "fallas que Alfa atrapó solas", fallas, "err", "n"),
              ("aviso del sistema", "avisos del sistema", sistema, "clave", "n"))
    out = []
    for uno, varios, l, campo, veces in grupos:
        l = [tabla(x) for x in l]
        ahora = [x for x in l if jugada and version_de(x.get("v")) >= version_de(jugada)]
        antes = [x for x in l if x not in ahora]
        if ahora:
            out.append(f"CON LA {jugada}: {cuantos(len(ahora), uno, varios)}.")
            for x in sorted(ahora, key=lambda x: -num(x.get("t"))):
                que = f"{x.get('clave')}: {x.get('msg')}" if campo == "clave" else (x.get(campo) or x.get('msg') or x.get('clave') or '?')
                out.append(f"  - {que} "
                           f"({cuantos(num(x.get(veces), 1), 'vez', 'veces')}, {fecha(x.get('t'))}"
                           + (f", en {x['where']}" if isinstance(x.get("where"), str) else "") + ")")
        else:
            out.append(f"Con la {jugada or 'versión que juegas'}: {'ninguna' if uno.startswith('falla') else 'ningún'} {uno}.")
        if antes:
            ult = max(antes, key=lambda x: num(x.get("t")))
            dicho = f"De antes {'queda' if len(antes) == 1 else 'quedan'} {len(antes)} (lo último, con la {ult.get('v') or '?'}, el {dia(ult.get('t'))})."
            if ahora:
                out.append("  " + dicho)
            else:
                out[-1] += " " + dicho
            if detalle:
                out += [f"  - antes, {x.get('v') or '?'}: {x.get(campo) or '?'} ({cuantos(num(x.get(veces), 1), 'vez', 'veces')})" for x in antes]
    out += parte_barras(c)
    return out


def parte_barras(c: dict) -> list:
    """1.7.7: la sonda de las barras de acción (Alfa_Nucleo/SondasJuego.lua, N.Datos("sondas").barras)."""
    b = tabla(en(c, "sondas", "barras"))
    if not b:
        return ["Barras de acción: la sonda aún no mira nada (llegó con la 1.7.7)."]
    n, d, t = num(b.get("n")), num(b.get("d")), num(b.get("teclas"))
    out = [f"Barras de acción (con la {b.get('v') or '?'}): {cuantos(n, 'cambio mirado', 'cambios mirados')}, "
           f"{cuantos(d, 'desfase', 'desfases')} y {cuantos(t, 'pelea', 'peleas')} con una tecla de tus barras haciendo otra cosa."]
    u = tabla(b.get("ultima"))
    if u:
        extra = [x for x, si in (("en pelea", u.get("pelea")), ("seguimiento del juego escondido", u.get("seguimientoOculto")),
                                 ("barras con el estilo de Alfa", u.get("estilo")), ("avisos rojos callados", u.get("errores"))) if si]
        out.append(f"  - el último desfase, {u.get('cuando') or '?'}: esperaba la página {u.get('esperada')}, la barra estaba en "
                   f"{u.get('boton') or u.get('attr')}; actitud {u.get('forma') or 0}" + (", " + ", ".join(extra) if extra else "") + ".")
    k = tabla(b.get("ultimaTecla"))
    if k:
        out.append(f"  - la última tecla tomada, {k.get('cuando') or '?'}: {k.get('tecla')} hacía «{k.get('accion')}» en vez de {k.get('de')}.")
    return out


def tiron(t: dict) -> str:
    s = f"{num(t.get('ms')):.0f} ms"
    por = t.get("q")
    qm = num(t.get("qm"), None)
    if por and (qm is None or qm >= num(t.get("ms")) / 2):
        s += f" ({por})"
    elif t.get("clic"):
        s += f" (al tocar {'la ventana de Alfa' if t['clic'] == 'AlfaOptions' else t['clic']})"
    elif por:
        s += f" (en parte, {por}: {qm:.0f})"
    # 1.7.9 (20): la página de Alfa donde estaba el clic (Medidas.lua ya la guardaba: `pag`)
    if isinstance(t.get("pag"), str):
        s += f" en la página «{PAGINAS.get(t['pag'], t['pag'])}»"
    return s + (" en pelea" if t.get("pelea") else "")


def es_de_abrir(t: dict) -> bool:
    """1.7.9 (20): ¿el tirón fue al abrir o tocar la ventana de Alfa? (el clic en ella o una fase medida al abrirla)"""
    return t.get("clic") == "AlfaOptions" or str(t.get("q") or "").startswith("ventana de Alfa") or isinstance(t.get("pag"), str)


def con_causa(t: dict) -> bool:
    """Una causa que explica al menos la mitad del tirón (igual que Medidas.lua, M.Ligera)."""
    qm = num(t.get("qm"), None)
    return bool(t.get("q")) and (qm is None or qm >= num(t.get("ms")) / 2)


def antes_de(e: dict, version: tuple) -> bool:
    """Si la entrada es de una versión anterior a esa (la «v» que guardó el juego)."""
    n = tuple(int(x) for x in re.findall(r"\d+", str(e.get("v") or ""))[:3])
    return bool(n) and n < version


def archivos_instalados(juego: pathlib.Path = JUEGO) -> dict:
    """1.8.2 (1): {nombre corto: (archivos que el juego abre para cargarlo, si es a pedido)} de lo instalado."""
    out = {}
    try:
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import juntar
        for c in (juego / "Interface" / "AddOns").glob("Alfa*"):
            r = c.is_dir() and juntar.leer_toc(c)
            if r:
                lod = "loadondemand: 1" in r["toc"].read_text(encoding="utf-8", errors="replace").lower()
                out[re.sub(r"^Alfa_", "", c.name)] = (len(r["lua"]) + len(r["xml"]) + len(r["otros"]), lod)
    except (OSError, ImportError):
        pass
    return out


def por_archivo(con: list, archivos: dict) -> tuple | None:
    """1.8.2 (1): la recta «ms = a·archivos + b» sobre los addons que cargan al entrar (cargaA), -> (a, r², archivos).
    Lo que midió el juego (19/12/2026): en frío, ~6 ms por archivo pese lo que pese (R² 0,99); con /reload, < 1 ms."""
    xs, ys = [], []
    for e in con:
        for k, v in tabla(e.get("cargaA")).items():
            n, lod = archivos.get(str(k), (None, True))
            if n and not lod:
                xs.append(n)
                ys.append(num(v))
    if len(set(xs)) < 4:
        return None
    mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
    sxx = sum((x - mx) ** 2 for x in xs)
    sxy = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    syy = sum((y - my) ** 2 for y in ys)
    if not sxx or not syy:
        return None
    a = sxy / sxx
    return a, sxy * sxy / (sxx * syy), sum(n for n, lod in archivos.values() if not lod)


def parte_carga(ent: list, detalle: bool) -> list:
    """1.7.9 (26): lo que tarda en cargar cada addon de Alfa al entrar (cargaA), con los /reload aparte (recarga).
    1.8.2 (1): desde la 1.8.2 un paquete a pedido cuenta solo SU carga y lo que se esperó antes de pedirlo va aparte
    (esperaA): antes, «Guias_Alianza_2 6906 ms» era casi todo espera del juego. También cuánto cuesta cada archivo
    (la recta sobre lo instalado, solo con las entradas de la versión instalada) y los paquetes que cargó jugando."""
    out = []
    instalada = version_instalada()
    archivos = archivos_instalados()
    for titulo, l in (("Al entrar al juego", [e for e in ent if not e.get("recarga")]),
                      ("Con /reload", [e for e in ent if e.get("recarga")])):
        con = [e for e in l if tabla(e.get("cargaA"))]
        if not con:
            continue
        por: dict = {}
        for e in con:
            for k, v in tabla(e.get("cargaA")).items():
                por.setdefault(str(k), []).append(num(v))
        lentos = sorted(((sum(v) / len(v), max(v), k) for k, v in por.items()), reverse=True)[:3]
        total = sorted(sum(num(v) for v in tabla(e.get("cargaA")).values()) for e in con)
        # (antes de la 1.8.2, un paquete a pedido cargado antes de entrar traía la espera dentro)
        viejas = {k for e in con if antes_de(e, (1, 8, 2)) for k in tabla(e.get("cargaA"))
                  if archivos.get(str(k), (0, False))[1]}
        out.append(f"{titulo} ({cuantos(len(con), 'vez', 'veces')}, {len(por)} addons de Alfa medidos; carga de Alfa "
                   f"{total[len(total) // 2]:.0f} ms a la mitad): lo que más tarda, "
                   + ", ".join(f"{k} {media:.0f} ms (hasta {peor:.0f}){' con la espera dentro' if k in viejas else ''}"
                               for media, peor, k in lentos) + ".")
        espera = [(sum(num(v) for v in tabla(e.get("esperaA")).values()), e) for e in con if tabla(e.get("esperaA"))]
        if espera:
            ms, e = max(espera, key=lambda x: x[0])
            top = sorted(((num(v), k) for k, v in tabla(e.get("esperaA")).items()), reverse=True)[:3]
            out.append(f"  Antes de entrar, esperando al juego (no cuenta como carga de Alfa): hasta {ms / 1000:.1f} s ("
                       + ", ".join(f"{k} {v / 1000:.1f} s" for v, k in top) + ").")
        recta = por_archivo([e for e in con if instalada and str(e.get("v")) == instalada], archivos)
        if recta:
            a, r2, n = recta
            out.append(f"  Cada archivo cuesta unos {a:.1f} ms (R² {r2:.2f}; lo instalado abre {n} archivos al entrar: "
                       f"~{a * n / 1000:.1f} s solo por abrirlos).")
    jugando: dict = {}
    for e in ent:
        for k, v in tabla(e.get("cargas")).items():
            jugando.setdefault(str(k), []).append(num(v))
    if jugando:
        top = sorted(((max(v), k) for k, v in jugando.items()), reverse=True)[:4]
        out.append(f"Paquetes que cargó jugando ({len(jugando)}): " + ", ".join(f"{k} {v:.0f} ms" for v, k in top) + ".")
    if not out:
        out.append("Carga por addon: sin datos (se guarda desde la 1.7.9).")
    if detalle:
        for e in ent:
            ca = tabla(e.get("cargaA"))
            if ca:
                top = sorted(((num(v), k) for k, v in ca.items()), reverse=True)[:3]
                out.append(f"  - {e.get('f') or '?'}{' (/reload)' if e.get('recarga') else ''}: "
                           + ", ".join(f"{k} {v:.0f} ms" for v, k in top))
    return out


def parte_fluidez(c: dict, jugada: str, detalle: bool) -> list:
    ent = [tabla(e) for e in lista(en(c, "medidas", "entradas"))]
    if not ent:
        return ["Sin medidas guardadas (las hay desde la 1.5.6)."]
    out = []
    de_esta = [e for e in ent if str(e.get("v")) == jugada] or ent[-1:]
    antes = [e for e in ent if e not in de_esta]

    def resumen(l: list) -> dict:
        tirones = [(num(tabla(t).get("ms")), tabla(t)) for e in l for t in lista(e.get("tirones"))]
        entrada = [(num(tabla(t).get("ms")), tabla(t)) for e in l for t in lista(e.get("tironesE"))]
        entrada += [(num(en(e, "entrada", "pk")), {"ms": num(en(e, "entrada", "pk"))}) for e in l if not e.get("tironesE")]
        tareas = [(num(e.get("tareaP") or e.get("tarea")), str(e.get("tareaDe") or "?")) for e in l if num(e.get("tareaP") or e.get("tarea"))]
        # 1.7.9: desde la 1.7.9 memFin es lo vivo (sin basura); la base limpia es memL (primera pantalla de carga)
        def base(e): return num(e.get("memL")) if num(e.get("memL")) else num(e.get("mem"))
        crece = [(num(e.get("memFin")) - base(e), e) for e in l if base(e) and num(e.get("memFin"))]
        def peor(x): return max(x, key=lambda a: a[0], default=None)
        return {"tirones": tirones, "tiron": peor(tirones), "entrada": peor(entrada), "tarea": peor(tareas), "crece": peor(crece)}

    r = resumen(de_esta)
    out.append(f"Jugando: {cuantos(len(r['tirones']), 'tirón guardado', 'tirones guardados')} de 25 ms o más"
               + (f"; el más largo, {tiron(r['tiron'][1])}." if r["tiron"] else "."))
    # 1.7.9 (20): los de abrir o tocar la ventana de Alfa, y cuántos sin causa
    abrir = [t for _, t in r["tirones"] if es_de_abrir(t)]
    if abrir:
        sin = [t for t in abrir if not con_causa(t)]
        out.append(f"Al abrir o tocar Alfa: {cuantos(len(abrir), 'tirón', 'tirones')}, {len(sin)} sin causa"
                   + (f"; el más largo, {tiron(max(abrir, key=lambda t: num(t.get('ms'))))}." if abrir else "."))
    if r["entrada"]:
        out.append(f"Al entrar: el cuadro más largo, {tiron(r['entrada'][1])}.")
    if r["tarea"]:
        out.append(f"Trabajo de fondo más largo: {r['tarea'][0]:.1f} ms ({r['tarea'][1]}).")
    if r["crece"]:
        e = r["crece"][1]
        limpia = bool(num(e.get("memL")))
        s = (f"Memoria: lo que más creció fue de {mb(e['memL'] if limpia else e['mem'])} a {mb(e['memFin'])} MB en {rato(e.get('sesion'))}"
             + (" (las dos sin basura)" if limpia else ""))
        if num(e.get("memBasura")):
            s += f"; al salir había {mb(e['memBasura'])} MB de basura sin recoger, que no cuenta"
        a, b = tabla(e.get("memLA") if limpia else e.get("memA")), tabla(e.get("memFinA"))
        mas = max(((num(b[k]) - num(a[k]), k) for k in b if k in a), default=None)
        if mas and mas[0] > 1024:
            s += f"; casi todo en {mas[1]} (de {mb(a[mas[1]])} a {mb(b[mas[1]])} MB)"
        out.append(s + ".")
    # 1.7.9 (17): la memoria de todos los addons cada 5 min (serieL; barata, no es solo Alfa)
    largas = [e for e in de_esta if lista(e.get("serieL"))]
    if largas:
        e = max(largas, key=lambda e: num(e.get("sesion")))
        pts = [str(x).split(";") for x in lista(e.get("serieL"))]
        pts = [(int(x[0]), int(x[1])) for x in pts if len(x) >= 2 and x[0].isdigit() and x[1].isdigit()]
        if pts:
            out.append(f"Memoria de todos tus addons (cada 5 min, en la sesión de {rato(e.get('sesion'))}): "
                       f"{cuantos(len(pts), 'punto', 'puntos')}, de {mb(pts[0][1])} a {mb(pts[-1][1])} MB"
                       f" (lo más, {mb(max(b for _, b in pts))} MB).")
    out += parte_carga(de_esta, detalle)
    if antes:
        x = resumen(antes)
        out.append("Antes de esta versión: " + "; ".join(p for p in (
            f"tirón más largo, {x['tiron'][0]:.0f} ms" if x["tiron"] else "sin tirones guardados",
            f"al entrar, {x['entrada'][0]:.0f} ms" if x["entrada"] else "",
            f"trabajo de fondo, {x['tarea'][0]:.1f} ms" if x["tarea"] else "") if p) + ".")
    out += parte_secretos(c, detalle)
    if detalle:
        for e in ent:
            out.append(f"  - {e.get('f') or '?'} · {e.get('v') or '?'} · {rato(e.get('sesion'))} · archivos {num(e.get('carga')):.0f} ms · "
                       f"memoria {mb(e.get('mem'))} a {mb(e.get('memFin'))} MB · fondo {num(e.get('tareaP') or e.get('tarea')):.1f} ms · "
                       f"tirones: " + (", ".join(tiron(tabla(t)) for t in lista(e.get("tirones"))) or "ninguno"))
    return out


def parte_secretos(c: dict, detalle: bool = False) -> list:
    """1.7.8 (guardianes, ficha 9): la sonda de secretos (Alfa_Nucleo/Medidas.lua, AlfaNucleoDB.medidas.secretos):
    qué lugares de Alfa recibieron algo escondido dentro de una mazmorra, y si fue en pelea. Así la lista de
    FIEL_MAZMORRA (tools/banco/fiel.lua) sale del juego y no de suponer. Sin nombres: solo archivo:línea."""
    l = [tabla(x) for x in lista(en(c, "medidas", "secretos"))]
    if not l:
        return ["Secretos vistos en mazmorras: sin datos (la sonda llegó en la 1.7.8; entra a una mazmorra y juega un rato)."]
    v = str(en(c, "medidas", "secretosV") or "?")
    fuera = [x for x in l if num(x.get("c")) != 1]
    out = [f"Secretos vistos en mazmorras (con la {v}): {cuantos(len(l), 'lugar', 'lugares')} de Alfa; "
           f"{len(fuera)} fuera de pelea (eso es lo que el banco debe imitar)."]
    for x in sorted(l, key=lambda x: (num(x.get("c")), -num(x.get("n"))))[: (20 if detalle else 8)]:
        d = str(x.get("d") or "?")
        if not re.fullmatch(r"Alfa[\w]*/[\w/]+\.lua:\d+", d):
            d = "?"  # (solo archivo:línea de Alfa; cualquier otra cosa no se escribe)
        out.append(f"  - {d} · {'en pelea' if num(x.get('c')) == 1 else 'fuera de pelea'} · "
                   f"{cuantos(num(x.get('n'), 1), 'vez', 'veces')}")
    return out


def por_dia(p: dict) -> dict:
    """Lo jugado cada día de un personaje: { "aaaammdd": { seg, xp, ganado, dur, misiones, muertes } }."""
    ini = tabla(p.get("inicio"))
    out: dict = {}
    for k, d in tabla(en(ini, "camino", "dias")).items():
        d = tabla(d)
        if num(d.get("seg")) > 0:
            out.setdefault(str(k), {}).update(seg=num(d.get("seg")), xp=num(d.get("xp")))
    sesiones = [tabla(s) for s in lista(ini.get("sesiones"))]
    a = tabla(ini.get("actual"))
    if num(a.get("inicio")):
        sesiones.append({**a, "dur": max(0, num(a.get("visto")) - num(a["inicio"]))})
    for s in sesiones:
        d = dia_de(s.get("inicio"))
        if d:
            x = out.setdefault(d.strftime("%Y%m%d"), {})
            for campo, v in (("ganado", s.get("ganado")), ("dur", s.get("dur")), ("misiones", s.get("misiones")), ("muertes", s.get("muertes")),
                             ("correo", s.get("correo"))):
                x[campo] = x.get(campo, 0) + num(v)
    return out


def parte_ritmo(pjs: list, detalle: bool) -> list:
    out = []
    for i, (_, p) in enumerate(pjs, 1):
        dias = por_dia(p)
        if not dias:
            continue
        if len(pjs) > 1:
            out.append(f"Personaje {i}:")
        claves = sorted(dias)
        for k in claves if detalle else claves[-DIAS_A_LA_VISTA:]:
            d = dias[k]
            seg = d.get("seg") or d.get("dur") or 0
            partes = [f"{k[6:8]}/{k[4:6]}: {rato(seg)}"]
            if "xp" in d and d.get("seg"):
                partes.append(f"{miles(d['xp'])} de experiencia ({miles(d['xp'] / d['seg'] * 3600)} por hora)" if d["xp"] else "sin experiencia")
            if d.get("dur"):
                partes.append(f"ganaste {oro(d.get('ganado'))} ({oro(num(d.get('ganado')) / d['dur'] * 3600)} por hora)")
                partes.append(f"{cuantos(d.get('misiones', 0), 'misión', 'misiones')}, {cuantos(d.get('muertes', 0), 'muerte', 'muertes')}")
            out.append("  " + " · ".join(partes))
        seg = sum(num(d.get("seg")) for d in dias.values())
        xp = sum(num(d.get("xp")) for d in dias.values() if d.get("seg"))
        if seg:
            out.append(f"  En {len([1 for d in dias.values() if d.get('seg')])} días guardados: {rato(seg)}, {miles(xp / seg * 3600)} de experiencia por hora.")
    if out:
        out.append("  (El oro va al día en que empezó la sesión y no cuenta el correo ni la subasta.)")
    return out or ["Sin días guardados."]


CORTES = {"hecha": "terminada", "dejada": "la dejaste con Terminar", "pestana": "la cerraste con la X", "otra": "pusiste otra ruta encima"}


def parte_vueltas(pjs: list) -> list:
    """Las vueltas de oro (Alfa_Rutas/VueltaOro.lua): lo ganado y lo apartado para la subasta contra lo prometido."""
    todas = sorted((tabla(v) for _, p in pjs for v in lista(en(p, "rutas", "vueltasOro"))), key=lambda v: num(v.get("i")))
    if not todas:
        return ["Vueltas de oro: ninguna guardada todavía."]
    med = [v for v in todas if v.get("compara") and num(v.get("estimado")) > 0]
    out = [f"Vueltas de oro: {len(todas)} guardadas, {len([v for v in todas if v.get('hecha')])} terminadas, {len(med)} sirven para medir el cálculo."]

    def dejo(v):
        return num(v.get("ganado")) + num(v.get("guardado"))
    if med:
        dentro = sum(1 for v in med if abs(dejo(v) / num(v["estimado"]) - 1) <= 0.3)
        out.append(f"  En esas ganaste {sum(map(dejo, med)) / sum(num(v['estimado']) for v in med) * 100:.0f} % de lo que Alfa calculaba; {dentro} de {len(med)} a ±30 %.")
    for v in todas[-5:]:
        if not num(v.get("f")):
            out.append(f"  - {fecha(v.get('i'))}: sin su final guardado (seguía abierta o el juego se cerró).")
            continue
        out.append(f"  - {fecha(v.get('i'))}: {rato(num(v.get('seg')) or num(v.get('f')) - num(v.get('i')))}"
                   + (f" ({rato(v['quieto'])} quieto)" if num(v.get("quieto")) else "") + f", ganaste {oro(v.get('ganado') or v.get('oro'))}"
                   + (f" y apartaste {oro(v['guardado'])} para la subasta" if num(v.get("guardado")) else "")
                   + (f"; Alfa calculaba {oro(v['estimado'])}" if num(v.get("estimado")) else "")
                   + (f"; {CORTES[str(v['corte'])]}" if str(v.get("corte")) in CORTES else "") + ".")
    return out


def parte_ventas(c: dict, pjs: list) -> list:
    """1.9.8: sus ventas en la subasta (Alfa_Comercio/Semana.lua, 30 días): cuántas saben qué objeto fueron y cuántas dejaron
    menos de 5 de plata; aparte las cobradas desde que juega con la 1.9.8, que es la que debía cambiarlo."""
    todas = [v for v in (tabla(x) for _, p in pjs for x in lista(en(p, "comercio", "semana"))) if v.get("k") == "v"]
    if not todas:
        return ["Ventas en la subasta: ninguna guardada en 30 días."]
    desde = [num(tabla(f).get("t1")) for v, f in tabla(en(c, "medidas", "versiones")).items() if version_de(v) >= (1, 9, 8) and num(tabla(f).get("t1"))]

    def linea(que: str, l: list) -> str:
        n = len(l)
        con, chicas = sum(1 for v in l if num(v.get("id"))), sum(1 for v in l if num(v.get("c")) < 500)
        return f"{que}: {n}; Alfa sabe qué fueron {con} ({con / n * 100:.0f} %) y {chicas} dejaron menos de 5 de plata ({chicas / n * 100:.0f} %)."
    out = [linea("Ventas en la subasta, 30 días", todas)]
    nuevas = [v for v in todas if desde and num(v.get("t")) >= min(desde)]
    if nuevas:
        out.append("  " + linea("Desde la 1.9.8", nuevas))
    return out


EQUIPO_QUE = (("ofrecida", "ofrecida", "ofrecidas"), ("puesta", "puesta", "puestas"), ("estano", "«Esta no»", "«Esta no»"),
              ("ignorada", "dejada pasar", "dejadas pasar"), ("tirada", "tirada con «Para ti»", "tiradas con «Para ti»"))


def parte_equipo(c: dict, pjs: list) -> list:
    """1.7.7 (40): lo que hiciste con las mejoras que te ofreció Alfa (N.Equipo.Anotar: «equipo.avisos» en N.Uso
    y el registro corto por personaje, builds.medirEquipo), y en solo lectura los ajustes que lo cambian."""
    cuentas = tabla(en(c, "nucleo", "uso", "p", "equipo.avisos", "b"))
    reg = [tabla(x) for _, p in pjs for x in lista(en(p, "builds", "medirEquipo"))]
    decision = parte_decision(pjs)
    if not cuentas and not reg:
        return ["Mejoras de equipo: nada medido todavía (llegó con la 1.7.7)."] + decision
    n = {q: num(tabla(cuentas.get(q)).get("n")) for q, _, _ in EQUIPO_QUE}
    if not any(n.values()):
        for x in reg:
            if x.get("q") in n:
                n[x["q"]] += 1
    partes = [cuantos(n[q], uno, varios) for q, uno, varios in EQUIPO_QUE if n[q]]
    out = ["Mejoras de equipo: " + (", ".join(partes) if partes else "ninguna todavía") + "."]
    if n["ofrecida"]:
        out.append(f"  De lo ofrecido te pusiste el {n['puesta'] * 100 / n['ofrecida']:.0f} %.")
    if reg:
        ult = max(reg, key=lambda x: num(x.get("t")))
        out.append(f"  Lo último: {ult.get('q') or '?'}, {fecha(ult.get('t'))}.")
    return out + decision


# 1.7.9 (79): por qué no se ofreció cada pieza nueva (N.Equipo.Decidir, builds.decisionEquipo de cada personaje).
DECISION = (("ofrecida", "te la ofreció"), ("cola", "esperó detrás de otra oferta"),
            ("pelea", "llegó en pelea y no volvió a salir"), ("calma", "el aviso esperó o se calló (calma, tope, mazmorra)"),
            ("peor", "peor que lo que llevas"), ("poco", "gana menos del mínimo (gear.minUpgrade)"),
            ("igual", "ya la llevabas puesta"), ("nivel", "aún no tenías el nivel"),
            ("nopuedes", "no es para tu clase o aún no sabes usarla"), ("sindatos", "el juego aún no daba sus datos"),
            ("aparte", "«Esta no», la guía o marcada como basura"), ("dosmanos", "una mano contra tu arma de dos manos"),
            ("apagado", "la oferta estaba apagada"))
# 1.8.2 (39): por qué no se ofreció (el código corto que guarda N.Equipo.Decidir en x.p)
MOTIVO = {"2m": "tendría que quitar el arma de dos manos", "class": "no es para su clase",
          "armor": "armadura que no puede llevar", "weapon": "arma que no puede usar",
          "dualwield": "le falta Doble arma", "skill": "le falta entrenar esa arma",
          "learn": "le falta aprender Placas o Malla"}
ESTADISTICA = {"str": "fuerza", "agi": "agilidad", "sta": "aguante", "int": "intelecto", "spi": "espíritu",
               "armor": "armadura", "dps": "daño por segundo", "ap": "poder de ataque", "crit": "crítico", "hit": "golpe"}


def motivo(c) -> str | None:
    if not isinstance(c, str) or not c:
        return None
    if c in MOTIVO:
        return MOTIVO[c]
    m = re.fullmatch(r"nv:(\d+)", c)
    if m:
        return f"pide el nivel {m.group(1)}"
    m = re.fullmatch(r"(\w+):(-?[\d.]+)", c)
    if m:
        return f"{m.group(2)} de {ESTADISTICA.get(m.group(1), m.group(1))}"
    return c


def parte_decision(pjs: list) -> list:
    regs = [tabla(en(p, "builds", "decisionEquipo")) for _, p in pjs]
    regs = [r for r in regs if r]
    apagada = [num(r.get("apagada")) for r in regs if num(r.get("apagada"))]
    n = {q: 0 for q, _ in DECISION}
    for r in regs:
        for q, v in tabla(r.get("n")).items():
            if q in n:
                n[q] += int(num(v))
    if not any(n.values()):
        out = ["  Piezas nuevas: ninguna con su decisión medida todavía (se mide desde la 1.7.9)."]
    else:
        total = sum(n.values())
        partes = [f"{texto} {n[q]}" for q, texto in sorted(DECISION, key=lambda x: -n[x[0]]) if n[q]]
        out = [f"  Piezas nuevas que llegaron: {total}, cada una con su decisión: " + "; ".join(partes) + "."]
        if n["ofrecida"] == 0:
            no = max((q for q, _ in DECISION if q != "ofrecida"), key=lambda q: n[q])
            out.append(f"  Ninguna se ofreció; lo que más pasó: {dict(DECISION)[no]}.")
        ult = [tabla(x) for r in regs for x in lista(r.get("l"))]
        if ult:
            u = max(ult, key=lambda x: num(x.get("t")))
            por = motivo(u.get("p"))
            out.append(f"  La última pieza: {dict(DECISION).get(u.get('q'), u.get('q') or '?')}"
                       + (f" ({por})" if por else "") + f", {fecha(u.get('t'))}.")
            cuenta = {}
            for x in ult:
                m = motivo(x.get("p"))
                if m:
                    cuenta[m] = cuenta.get(m, 0) + 1
            if cuenta:
                out.append("  Por qué no se ofrecieron: " + "; ".join(f"{m} {c}" for m, c in sorted(cuenta.items(), key=lambda x: -x[1])) + ".")
    if apagada:
        out.append(f"  La oferta «Ponte esto» está apagada desde el {fecha(min(apagada))}: las piezas nuevas ni se miran.")
    return out


def por_probar(raiz: pathlib.Path = RAIZ) -> tuple:
    """Las dudas que registra el código: ({ id: titulo }, las que la lista del juego calla hasta que su sonda las ve)."""
    out, calladas = {}, set()
    for ruta in (raiz / "src").rglob("*.lua"):
        texto = ruta.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r'N\.PorProbar\(\{\s*id\s*=\s*"([^"]+)"(.{0,400}?)\btitulo\s*=\s*(?:L\[|T\()"((?:[^"\\]|\\.)+)"', texto, re.S):
            out[m.group(1)] = m.group(3)
            if re.search(r"\bcallado\s*=\s*true", m.group(2)):
                calladas.add(m.group(1))
    return out, calladas


def parte_confirmar(c: dict, raiz: pathlib.Path) -> list:
    vistas, (dudas, calladas) = tabla(en(c, "confirmar", "pv")), por_probar(raiz)
    out, si, no = [], [], []
    for id_, m in vistas.items():
        m = tabla(m)
        texto = f"  - {'SÍ' if m.get('e') == 'si' else 'NO'}: {dudas.get(id_, id_)} — {m.get('d') or 'sin detalle'} ({m.get('v') or '?'}, {dia(m.get('t'))})"
        (si if m.get("e") == "si" else no).append(texto + ("" if id_ in dudas else " [ya no se pregunta]"))
    faltan = [t for i, t in dudas.items() if i not in calladas and tabla(vistas.get(i)).get("e") not in ("si", "no")]
    out.append(f"{len(si)} {'va' if len(si) == 1 else 'van'} bien, {len(no)} no {'salió' if len(no) == 1 else 'salieron'} como se esperaba y "
               f"{len(faltan)} {'sigue' if len(faltan) == 1 else 'siguen'} sin verse (de {len([i for i in dudas if i not in calladas or i in vistas])} que pregunta el código de ahora).")
    out += no + si
    out += parte_sondas194(c)
    if faltan:
        out.append("  Sin ver: " + "; ".join(faltan) + ".")
    return out


def parte_aprendido(c: dict, raiz: pathlib.Path) -> list:
    a = tabla(c.get("aprende"))
    out = []
    n = {k: len(tabla(a.get(k))) for k in ("m", "p", "o", "b")}
    if not any(n.values()):
        return ["Nada aprendido todavía."]
    out.append(f"Tu juego guarda {cuantos(n['m'], 'misión', 'misiones')}, {cuantos(n['p'], 'personaje o criatura', 'personajes y criaturas')}, "
               f"{cuantos(n['o'], 'objeto del mundo', 'objetos del mundo')} y lo que soltaron {n['b']}.")
    try:
        import json
        import aprende
        todo = aprende.todo_vacio()  # 1.8.3 (28): la lista de claves es de aprende.py (antes, copiada aquí: KeyError)
        aprende.sumar(todo, {"m": a.get("m"), "p": a.get("p"), "o": a.get("o"), "b": a.get("b"), "bando": None, "mazmorras": c.get("mazmorras")})
        nuevo, ya = aprende.salida(todo), json.loads((raiz / "tools" / "aprendido.json").read_text(encoding="utf-8"))
        faltan = {k: len(set(map(str, nuevo.get(k) or {})) - set(ya.get(k) or {})) for k in ("misiones", "pnj", "objetos_mundo", "botin", "mazmorras")}
        dichos = [f"{v} {t}" for k, t in (("misiones", "misiones"), ("pnj", "personajes"), ("objetos_mundo", "objetos del mundo"), ("botin", "con botín"),
                                          ("mazmorras", "mazmorras")) for v in [faltan[k]] if v]
        out.append("Falta pasar al paquete de todos: " + ", ".join(dichos) + " (.venv/Scripts/python -I tools/aprende.py)." if dichos
                   else "Todo lo que se puede pasar ya está en tools/aprendido.json.")
    except Exception as e:  # noqa: BLE001 (otra forma de guardar lo aprendido no tumba el resumen)
        out.append(f"No se pudo comparar con tools/aprendido.json ({type(e).__name__}).")
    return out


def paginas_del_menu(raiz: pathlib.Path = RAIZ) -> list:
    """Las páginas del menú, en su orden (SECCIONES de motor/Alfa/UI/Options.lua). El Mapa no: abre su propia
    ventana y la cuenta de las páginas no lo ve."""
    try:
        t = (raiz / "motor" / "Alfa" / "UI" / "Options.lua").read_text(encoding="utf-8", errors="replace")
        bloque = t.split("local SECCIONES = {", 1)[1].split("\nlocal ", 1)[0]
        return [p for s in re.split(r"\n\t\{ key = ", bloque)[1:] if not re.search(r"\babre = ", s)
                for m in re.finditer(r"pages = \{([^}]*)\}", s) for p in re.findall(r'"(\w+)"', m.group(1))]
    except (OSError, IndexError):
        return []


def dias_medidos(c: dict, pjs: list) -> list:
    """Los días en que jugaste desde que Alfa cuenta el uso ("aaaammdd")."""
    u = tabla(en(c, "nucleo", "uso"))
    desde = dia_de(u.get("desde"))
    if not desde:
        return []
    primero = desde.strftime("%Y%m%d")
    out = {primero}
    for _, p in pjs:
        out |= {k for k, d in por_dia(p).items() if k >= primero and (num(d.get("seg")) or num(d.get("dur")))}
    for x in tabla(u.get("p")).values():
        for e in (tabla(x), *(tabla(b) for b in tabla(tabla(x).get("b")).values())):
            d = dia_de(e.get("t"))
            if d and d.strftime("%Y%m%d") >= primero:
                out.add(d.strftime("%Y%m%d"))
    return sorted(out)


# 1.7.9 (39): lo que N.Uso cuenta y no es una página (Alfa_Nucleo/Uso.lua, Us.GRUPOS) y el mapa, que se dicen aparte.
APARTE = ("entradas", "buscadores", "avisos", "mapa")
PUERTAS = {"tecla": "la tecla", "minimapa": "el minimapa", "esc": "el menú Esc", "recuadro": "el recuadro", "comando": "/alfa",
           "menu": "el menú de Alfa", "addons": "la lista de addons", "flotante": "el botón flotante", "juego": "los ajustes del juego",
           "otra": "otro lado (un aviso, Lya, otra ventana)"}
BUSCADORES = {"ventana": "la ventana de Alfa", "mapa": "la lupa del mapa", "enciclopedia": "la Enciclopedia", "bolsas": "las bolsas"}
COMO_AVISO = (("toco", "tocaste"), ("x", "cerraste con la X"), ("esc", "cerraste con Esc"), ("solo", "se fueron solos"),
              ("lya", "los dijo Lya"), ("otro", "los quitó Alfa"))


def parte_uso(c: dict, pjs: list, detalle: bool, raiz: pathlib.Path, textos: "Textos | None" = None) -> list:
    u = tabla(en(c, "nucleo", "uso"))
    p = {k: tabla(v) for k, v in tabla(u.get("p")).items() if k not in APARTE}
    if not p:
        return ["Nada contado todavía (Alfa cuenta el uso desde la 1.7.0)."]
    textos = textos or Textos(raiz)
    dias = dias_medidos(c, pjs)
    out = [f"{cuantos(len(dias), 'día de juego medido', 'días de juego medidos')} (desde el {fecha(u.get('desde'))}): "
           f"entraste {cuantos(num(u.get('entradas')), 'vez', 'veces')} y abriste Alfa {num(u.get('aperturas')):.0f}."
           + (f" Con menos de {DIAS_PARA_DECIDIR} no alcanza para decidir qué sobra." if len(dias) < DIAS_PARA_DECIDIR else "")]
    nombre = lambda k: PAGINAS.get(k, k)  # noqa: E731
    vistas = sorted(((num(x.get("n")), k) for k, x in p.items() if num(x.get("n")) > 0), reverse=True)
    out.append("Páginas que abres: " + (", ".join(f"{nombre(k)} {n}" for n, k in vistas) or "ninguna") + ".")
    nunca = [nombre(k) for k in paginas_del_menu(raiz) if not num(tabla(p.get(k)).get("n"))]
    if nunca:
        out.append("Del menú, sin abrir: " + ", ".join(nunca) + ". (El mapa de Alfa abre su propia ventana: va aparte, abajo.)")
    tocados, sin = [], {}
    for k, x in p.items():
        juntos = {"n": 0, "cuantos": 0}
        usados, quietos = {}, []
        for clave, e in tabla(x.get("b")).items():
            n = num(tabla(e).get("n"))
            dicho = textos.por_pagina.get(k, {}).get(str(clave)) or textos.decir(str(clave), k != "rutas")
            if dicho is None:  # (una misión, un jugador: un renglón de una lista, no un botón de Alfa)
                juntos["n"] += n
                juntos["cuantos"] += 1
            elif n > 0:
                usados[dicho] = usados.get(dicho, 0) + n
            else:
                quietos.append(dicho)
        if juntos["n"]:
            usados["un renglón de la lista" + (" (tus misiones)" if k == "rutas" else "")] = juntos["n"]
        tocados += [(n, k, d) for d, n in usados.items()]
        if quietos and num(x.get("n")):
            sin[k] = sorted(quietos)
    tocados.sort(key=lambda x: (-x[0], x[1], x[2]))
    out.append("Botones que tocaste: " + (", ".join(f"{d} {n} ({nombre(k)})" for n, k, d in (tocados if detalle else tocados[:8])) or "ninguno") + ".")
    if sin:
        out.append("Sin tocar en lo que sí abres: " + ", ".join(f"{nombre(k)} {len(l)}" for k, l in sorted(sin.items(), key=lambda x: -len(x[1]))) + "."
                   + ("" if detalle else " (--detalle dice cuáles)"))
    if detalle:
        out += [f"  - {nombre(k)}: {' · '.join(l)}" for k, l in sorted(sin.items(), key=lambda x: -len(x[1]))]
    return out


def parte_flecha(c: dict, textos: "Textos") -> list:
    """1.7.9 (36): lo que haces con la flecha (N.Uso, «flecha»: Alfa_Rutas/Flecha.lua y motor/Alfa/Nav/Arrow.lua). No es
    una página (no tiene visitas): sus acciones sin tocar se dicen aquí, de las que el código de ahora cuenta."""
    b = tabla(en(c, "nucleo", "uso", "p", "flecha", "b"))
    nombres = textos.por_pagina.get("flecha", {})
    camino = parte_flecha_camino(c)
    if not b:
        return ["La flecha: nada medido todavía (se cuenta desde la 1.7.9)."] + camino
    n = {str(k): num(tabla(v).get("n")) for k, v in b.items()}
    usadas = sorted(((v, k) for k, v in n.items() if v > 0), reverse=True)
    lista_ = ", ".join(f"{nombres.get(k, k)} {v:.0f}" for v, k in usadas) or "nada todavía"
    out = [f"La flecha: {len(usadas)} de {len(nombres) or len(n)} acciones usadas ({lista_})."]
    quietas = [nombres[k] for k in nombres if not n.get(k)]
    if quietas:
        out.append("  Sin tocar: " + ", ".join(quietas) + ".")
    return out + camino


def parte_flecha_camino(c: dict) -> list:
    """1.8.0 (punto 11): cómo te llevó la flecha en cada sesión (AlfaViaje/Atorado.lua → Medidas.lua, `flecha` de cada
    entrada): cuántos caminos pidió y cuánto tardó en hallarlos, cuántas veces volvió a buscar y cuántas te atoraste."""
    ent = [tabla(tabla(e).get("flecha")) for e in lista(en(c, "medidas", "entradas"))]
    ent = [e for e in ent if e]
    if not ent:
        return ["  Por dónde te lleva: nada medido todavía (se cuenta desde la 1.8.0)."]
    t = {}
    for e in ent:
        for k, v in e.items():
            t[str(k)] = t.get(str(k), 0) + num(v)
    peor_tarda = max(num(e.get("tiempoMax")) for e in ent)
    peor_atoro = max(num(e.get("atoradoMax")) for e in ent)
    hallados = t.get("hallados", 0)
    tarda = f"{t.get('tiempoSuma', 0) / hallados:.1f} s en promedio, {peor_tarda:.1f} s el peor" if hallados else "sin caminos hallados"
    out = [f"  Por dónde te lleva ({cuantos(len(ent), 'sesión', 'sesiones')}): pidió {cuantos(t.get('buscas', 0), 'camino', 'caminos')}"
           f" y los halló en {tarda}; volvió a buscar {cuantos(t.get('rebuscas', 0), 'vez', 'veces')}"
           f" y no halló camino {cuantos(t.get('sinCamino', 0), 'vez', 'veces')}."]
    # 1.8.1 (punto 15): en qué se fue ese tiempo: esperando el mapa a pie (su paquete, la pantalla de carga), en pelea o
    # buscando de verdad (Atorado.lua, At.Hallado). Las sesiones de antes de la 1.8.1 no lo traen.
    con = [e for e in ent if any(k in e for k in ("datosSuma", "peleaSuma", "buscaSuma"))]
    if hallados and con:
        peor = max(con, key=lambda e: num(e.get("tiempoMax")))
        out.append(f"  De ese tiempo ({cuantos(len(con), 'sesión', 'sesiones')} con partes): {t.get('datosSuma', 0):.1f} s esperando"
                   f" el mapa a pie, {t.get('peleaSuma', 0):.1f} s en pelea y {t.get('buscaSuma', 0):.1f} s buscando"
                   f" (la búsqueda más larga: {max(num(e.get('buscaMax')) for e in con):.1f} s). El peor,"
                   f" {num(peor.get('tiempoMax')):.1f} s: {num(peor.get('peorDatos')):.1f} esperando el mapa a pie,"
                   f" {num(peor.get('peorPelea')):.1f} en pelea y {num(peor.get('peorBusca')):.1f} buscando.")
    elif hallados:
        out.append("  De ese tiempo: sin partes todavía (esperando el mapa a pie, en pelea o buscando: se cuentan desde la 1.8.1).")
    # 1.8.2 (33): por qué volvió a buscar (Atorado.lua). Lo que vale 0 no se guarda: una sesión de la 1.8.2 que volvió a
    # buscar trae al menos una razón; las de antes, ninguna.
    razones = ("reSalio", "reFallo", "reSenal", "reAtorado", "reVacias", "reTarde", "reDestino")
    con_por = [e for e in ent if any(k in e for k in razones)]
    if con_por:
        s = {k: sum(num(e.get(k)) for e in con_por) for k in razones + ("rebuscas", "buscas")}
        por = f", {s['rebuscas'] / s['buscas']:.1f} por camino" if s["buscas"] else ""
        out.append(f"  Por qué volvió a buscar ({cuantos(len(con_por), 'sesión', 'sesiones')}{por}): te saliste del camino"
                   f" {s['reSalio']:.0f}, no había camino y te moviste {s['reFallo']:.0f}, algo cambió sin moverte"
                   f" {s['reSenal']:.0f}, atorado o al morir {s['reAtorado']:.0f}; de esas, {s['reVacias']:.0f} no buscaron nada."
                   f" Aparte: el camino llegó tarde {s['reTarde']:.0f} y el mismo destino otra vez {s['reDestino']:.0f}.")
    elif t.get("rebuscas", 0):
        out.append("  Por qué volvió a buscar: sin razones todavía (te saliste, sin camino, atorado: se cuentan desde la 1.8.2).")
    atoro = t.get("atorado", 0)
    out.append(f"  Atorado (10 s caminando sin avanzar): {cuantos(atoro, 'vez', 'veces')}"
               + (f", {t.get('atorado20', 0):.0f} de más de 20 s (lo más: {peor_atoro:.0f} s)" if atoro else "") + ".")
    out += _sin_camino(c)
    cerr = t.get("cierres", 0) + t.get("muertes", 0) + t.get("porAquiNo", 0)
    if cerr or t.get("otroPiso", 0):
        out.append(f"  Otro camino: al atorarte {t.get('cierres', 0):.0f}, probando otro piso {t.get('otroPiso', 0):.0f},"
                   f" al morir {t.get('muertes', 0):.0f}, con «Por aquí no» {t.get('porAquiNo', 0):.0f}"
                   f" ({cuantos(t.get('celdas', 0), 'celda cerrada', 'celdas cerradas')} por 30 min).")
    return out


CONTINENTES = {0: "Reinos del Este", 1: "Kalimdor", 2: "Zephras"}


def _sin_camino(c: dict) -> list:
    """1.8.6 (flecha, 3): de dónde a dónde la flecha no halló camino a pie (`sinCamino` de cada sesión, en texto
    «c,x,y,tx,ty,motivo,veces»; AlfaViaje/Atorado.lua → Medidas.lua). Sin nombres: solo coordenadas del mundo. Se juntan los
    iguales entre sesiones y salen los más repetidos primero; con cada uno, el comando del banco que lo repite."""
    juntos: dict = {}
    for e in lista(en(c, "medidas", "entradas")):
        for t in lista(tabla(e).get("sinCamino")):
            partes = str(t).split(",")
            if len(partes) != 7:
                continue
            try:
                cc, x, y, tx, ty, veces = int(partes[0]), int(partes[1]), int(partes[2]), int(partes[3]), int(partes[4]), int(partes[6])
            except ValueError:
                continue
            clave = (cc, x // 40, y // 40, tx // 40, ty // 40, partes[5])
            v = juntos.setdefault(clave, [cc, x, y, tx, ty, partes[5], 0])
            v[6] += veces
    if not juntos:
        return []
    filas = sorted(juntos.values(), key=lambda v: -v[6])
    out = [f"  Sin camino a pie ({cuantos(len(filas), 'lugar', 'lugares')}; para revisarlos con tools/banco/prueba_186_destinos_azar.lua):"]
    for cc, x, y, tx, ty, motivo, veces in filas[:6]:
        out.append(f"    {CONTINENTES.get(cc, 'mapa ' + str(cc))}: de ({x}, {y}) a ({tx}, {ty}), «{motivo}», {cuantos(veces, 'vez', 'veces')}.")
    if len(filas) > 6:
        out.append(f"    ... y {len(filas) - 6} más.")
    return out


def parte_flecha_tiempo(personajes: list) -> list:
    """1.9.1 (14): lo que la flecha prometió contra lo que tardó (AlfaViaje/Cumple.lua: AlfaCharDB.alfaViaje.cumple de cada
    personaje, en texto «modo,esperado,dicho,real»). Está en el Alfa.lua del personaje, no en el del Núcleo."""
    con, sin, veces = [], [], []
    for r in personajes:
        d, _ = cargar(pathlib.Path(r).with_name("Alfa.lua"), [])
        for t in lista(en(tabla(d.get("AlfaCharDB")), "alfaViaje", "cumple")):
            m = re.fullmatch(r"(?:pie|montado),(\d+),(\d+),(\d+)", str(t))
            if not m:
                continue
            esperado, dicho, real = (int(x) for x in m.groups())
            if esperado and real:
                con.append(abs(dicho - real) / real)
                sin.append(abs(esperado - real) / real)
                veces.append(real / esperado)
    if not con:
        return ["  El tiempo que promete la flecha: nada medido todavía (se cuenta desde la 1.9.1)."]
    medio = lambda t: statistics.median(t)  # noqa: E731
    return [f"  El tiempo que promete la flecha: falló un {medio(con) * 100:.0f} % en medio en {cuantos(len(con), 'caminata', 'caminatas')}"
            f" (sin corregirse, un {medio(sin) * 100:.0f} %; la meta, menos de 20); tardas {medio(veces):.2f} veces lo que tardarías sin detenerte."]


def _cuentas(b: dict) -> dict:
    return {str(k): num(tabla(v).get("n")) for k, v in tabla(b).items()}


def parte_mapa(c: dict, textos: "Textos") -> list:
    """1.7.9 (39): el mapa de Alfa (N.Uso, «mapa»: Alfa_Mundo/Ventana.lua, Capas.lua y MapaJuego.lua)."""
    x = tabla(en(c, "nucleo", "uso", "p", "mapa"))
    b = tabla(x.get("b"))
    if not x:
        return ["El mapa: nada medido todavía (se cuenta desde la 1.7.9)."]
    nombres = textos.por_pagina.get("mapa", {})
    n = _cuentas(b)
    out = [f"El mapa: abriste el de Alfa {cuantos(num(x.get('n')), 'vez', 'veces')} y el del juego {cuantos(n.get('juego · abierto', 0), 'vez', 'veces')}."]
    botones = sorted(((v, k) for k, v in n.items() if v > 0 and not k.startswith("capa · ") and k != "juego · abierto"), reverse=True)
    out.append("  Botones: " + (", ".join(f"{nombres.get(k, k)} {v:.0f}" for v, k in botones) or "ninguno") + ".")
    capas = []
    for k, e in b.items():
        e = tabla(e)
        if str(k).startswith("capa · ") and num(e.get("n")):
            capas.append((num(e.get("n")), str(k)[7:], num(e.get("si")), num(e.get("no"))))
    if capas:
        capas.sort(key=lambda t: (-t[0], t[1]))
        out.append("  Capas que tocaste: " + ", ".join(f"{k} (prendida {si:.0f}, apagada {no:.0f})" for _, k, si, no in capas) + ".")
    quietos = [v for k, v in nombres.items() if not n.get(k) and k != "juego · abierto"]
    if quietos and num(x.get("n")):
        out.append("  Sin tocar: " + ", ".join(quietos) + ".")
    return out


def parte_entradas(c: dict) -> list:
    """1.7.9 (39): por dónde abres Alfa (N.Uso, «entradas»: quien la abre dice su puerta, Us.Puerta)."""
    n = _cuentas(en(c, "nucleo", "uso", "p", "entradas", "b"))
    usadas = sorted(((v, k) for k, v in n.items() if v > 0), reverse=True)
    if not usadas:
        return ["Cómo abres Alfa: nada medido todavía (se cuenta desde la 1.7.9)."]
    out = ["Cómo abres Alfa: " + ", ".join(f"{PUERTAS.get(k, k)} {v:.0f}" for v, k in usadas) + "."]
    nunca = [v for k, v in PUERTAS.items() if not n.get(k) and k != "otra"]
    if nunca:
        out.append("  Nunca por: " + ", ".join(nunca) + ".")
    return out


def parte_buscadores(c: dict) -> list:
    """1.7.9 (39): cuántas búsquedas terminas en cada buscador (N.Uso, «buscadores»; nunca se guarda el texto)."""
    n = _cuentas(en(c, "nucleo", "uso", "p", "buscadores", "b"))
    usadas = sorted(((v, k) for k, v in n.items() if v > 0), reverse=True)
    if not usadas:
        return ["Búsquedas: nada medido todavía (se cuenta desde la 1.7.9)."]
    out = ["Búsquedas terminadas: " + ", ".join(f"{BUSCADORES.get(k, PAGINAS.get(k, k))} {v:.0f}" for v, k in usadas) + "."]
    nunca = [v for k, v in BUSCADORES.items() if not n.get(k)]
    if nunca:
        out.append("  Sin usar: " + ", ".join(nunca) + ".")
    return out


def parte_avisos(c: dict, detalle: bool) -> list:
    """1.7.9 (39): cada aviso de Alfa (N.Uso, «avisos»: «firma · id o título»), cuántas veces salió y cómo se fue."""
    b = {str(k): tabla(v) for k, v in tabla(en(c, "nucleo", "uso", "p", "avisos", "b")).items()}
    total = sum(num(e.get("n")) for e in b.values())
    if not total:
        return ["Avisos: nada medido todavía (se cuentan desde la 1.7.9)."]
    suma = {q: sum(num(e.get(q)) for e in b.values()) for q, _ in COMO_AVISO}
    out = [f"Avisos: salieron {total:.0f} ({len(b)} distintos); " + ", ".join(f"{t} {suma[q]:.0f}" for q, t in COMO_AVISO if suma[q]) + "."]
    solos = sorted(((num(e.get("solo")), num(e.get("n")), k) for k, e in b.items() if num(e.get("solo"))), key=lambda t: (-t[0], t[2]))
    if solos:
        out.append("  Los que más se van solos: " + ", ".join(f"{k} {s:.0f} de {n_:.0f}" for s, n_, k in (solos if detalle else solos[:8])) + ".")
    tocados = sorted(((num(e.get("toco")), num(e.get("n")), k) for k, e in b.items() if num(e.get("toco"))), key=lambda t: (-t[0], t[2]))
    if tocados:
        out.append("  Los que más tocas: " + ", ".join(f"{k} {t:.0f} de {n_:.0f}" for t, n_, k in (tocados if detalle else tocados[:5])) + ".")
    return out


def peso(v, nivel: int = 0) -> int:
    """Cuánto ocupa en el archivo del juego (aproximado: un renglón por campo, sin sangría)."""
    if isinstance(v, dict):
        return 5 + sum((len(str(k).encode()) + (9 if isinstance(k, str) else 6)) + peso(x, nivel + 1) for k, x in v.items())
    if isinstance(v, str):
        return len(v.encode()) + 2
    return len(repr(v)) if not isinstance(v, bool) else 5


def parte_peso(todo: dict, ruta: pathlib.Path) -> list:
    real = ruta.stat().st_size
    partes = []
    for nombre, t in todo.items():
        for k, v in tabla(t).items():
            partes.append((peso(v), f"{k}" if nombre == "AlfaNucleoDB" else f"{k} ({nombre})"))
    partes.sort(key=lambda x: -x[0])
    total = sum(x[0] for x in partes) or 1
    return [f"{real / 1024:.0f} KB. Lo que más: " + ", ".join(f"{k} {n / total * real / 1024:.0f}" for n, k in partes[:6]) + " KB (aproximado)."]


def parte_sobrevivir(pjs: list) -> list:
    """1.8.2 (frente 3): por qué caes y si los avisos llegan a tiempo. Las caídas de 7 días (Alfa_Combate/Caida.lua,
    «combate.caidas»), las que fueron donde ya habías caído (Alfa_Mundo/Rastro.lua, «mundo.caidasSemana»), los avisos
    de zona peligrosa antes y ya adentro (Alfa_Rutas/Peligro.lua, «rutas.peligroAvisos»), las salidas sin pociones ni
    vendas (Alfa_Inicio/Comida.lua, «inicio.salidas») y la sonda de «Viene uno más» (Alfa_Combate/VieneUno.lua)."""
    out = []
    caidas = [tabla(x) for _, p in pjs for x in lista(en(p, "combate", "caidas", "l"))]
    if caidas:
        dentro = sum(1 for x in caidas if x.get("dentro"))
        varios = sum(1 for x in caidas if num(x.get("cuantos")) >= 2)
        leidas = sum(1 for x in caidas if x.get("final"))
        out.append(f"Caídas guardadas (7 días): {len(caidas)}, {dentro} en mazmorra o banda y {len(caidas) - dentro} afuera; "
                   f"de las {leidas} con lo que te tumbó, {varios} con 2 o más pegándote.")
        quien: dict = {}
        zonas: dict = {}
        for x in caidas:
            if isinstance(x.get("final"), str):
                quien[x["final"]] = quien.get(x["final"], 0) + 1
            z = x.get("mazmorra") or x.get("zona")
            if isinstance(z, str):
                zonas[z] = zonas.get(z, 0) + 1
        if quien:
            out.append("  Lo que más te tumbó: " + ", ".join(f"«{k}» {n}" for k, n in sorted(quien.items(), key=lambda kv: -kv[1])[:3]) + ".")
        if zonas:
            out.append("  Dónde: " + ", ".join(f"{k} {n}" for k, n in sorted(zonas.items(), key=lambda kv: -kv[1])[:4]) + ".")
    else:
        out.append("Caídas guardadas: ninguna todavía (se guardan desde la 1.8.2).")
    for _, p in pjs:
        s = tabla(en(p, "mundo", "caidasSemana"))
        if num(s.get("n")):
            out.append(f"Caíste donde ya habías caído esa semana: {num(s.get('rep'))} de {num(s.get('n'))} caídas.")
        k = tabla(en(p, "rutas", "peligroAvisos"))
        if num(k.get("antes")) or num(k.get("dentro")):
            out.append(f"Zona peligrosa: {num(k.get('antes'))} avisos antes de entrar y {num(k.get('dentro'))} ya adentro.")
        sal = tabla(en(p, "inicio", "salidas"))
        if num(sal.get("n")):
            out.append(f"Salidas a cazar sin pociones ni vendas: {num(sal.get('sin'))} de {num(sal.get('n'))} (desde el {fecha(sal.get('desde'))}).")
        v = tabla(en(p, "combate", "vieneUno"))
        if v:
            out.append(f"«Viene uno más»: {num(v.get('avisos'))} avisos; en pelea el juego dio la amenaza legible {num(v.get('legible'))} veces"
                       f" y en secreto {num(v.get('secreto'))}.")
        # 1.9.7: quién te tumbó (Alfa_Combate/Quienes.lua), hasta dónde se revive (Alfa_Comodidades/ReviveAqui.lua) y tu hora
        cs = [tabla(x) for x in lista(en(p, "combate", "caidas", "l"))]
        if any("iban" in x for x in cs):
            out.append(f"Quién te tumbó (lista de la pelea): {sum(1 for x in cs if x.get('quien'))} con su nombre y "
                       f"{sum(1 for x in cs if x.get('iban'))} con cuántos iban por ti, de {len(cs)} caídas.")
        pc = tabla(en(p, "combate", "puedoCon"))
        if pc:
            out.append(f"«¿Puedo con esto?»: {num(pc.get('lineas'))} líneas, {num(pc.get('rojas'))} en rojo.")
        rv = tabla(en(p, "comodidades", "revive"))
        if num(rv.get("veces")):
            out.append(f"Hasta dónde se puede revivir: {num(rv.get('alcance'))} yd ({num(rv.get('veces'))} medidas).")
        horas: dict = {}
        for h in tabla(en(p, "suhora", "horas")).values():
            for que, s in tabla(h).items():
                horas[que] = horas.get(que, 0) + num(s)
        if sum(horas.values()):
            total = sum(horas.values())
            out.append("En qué se fue el tiempo: " + ", ".join(f"{k} {v * 100 / total:.0f} %" for k, v in sorted(horas.items(), key=lambda kv: -kv[1]))
                       + f" (de {total / 3600:.1f} h).")
    return out


def parte_sondas194(c: dict) -> list:
    """1.9.4 (9): las preguntas calladas al juego (Alfa_Nucleo/Sondas194.lua, sondas.s194), con sus cuentas."""
    s = tabla(en(c, "sondas", "s194"))
    if not s:
        return ["  Preguntas calladas al juego: sin respuestas todavía (se hacen solas al jugar, desde la 1.9.4)."]
    out = [f"  Preguntas calladas al juego (con la {s.get('v') or '?'}):"]
    n = lambda t, k: int(num(tabla(t).get(k)))  # noqa: E731
    sitios = (("fuera", "fuera de pelea"), ("pelea", "en pelea"), ("dentro", "en pelea dentro de una mazmorra"))
    for f, que in (("UnitHealth", "Su vida"), ("UnitHealthPercent", "Su vida en porcentaje")):
        dichos = []
        for k, donde in sitios:
            t = tabla(en(s, "vida", k, f))
            total = sum(n(t, x) for x in "lsn")
            if total:
                dichos.append(f"{donde}, se leyó {n(t, 'l')} de {total}" + (f" (en secreto {n(t, 's')})" if n(t, "s") else "")
                              + (f" (sin respuesta {n(t, 'n')})" if n(t, "n") else ""))
        if dichos:
            out.append(f"    {que}: " + "; ".join(dichos) + ".")
    t = tabla(s.get("curva"))
    if t:
        out.append(f"    Un ícono con la opacidad de una curva: con la vida en secreto, el juego la aceptó {n(t, 'a')} veces, no hizo caso {n(t, 'i')},"
                   f" dio error {n(t, 'e')} y no hubo con qué {n(t, 'n')}; con la vida legible, bien {n(t, 'l')}. (Aceptarla no prueba que se vea: falta el ojo.)")
    t = tabla(s.get("actitud"))
    if t:
        f, o = tabla(t.get("forma")), tabla(t.get("otra"))
        out.append(f"    La actitud en pelea: se leyó {n(f, 'l')} de {sum(n(f, x) for x in 'lsn')}; una habilidad de otra actitud: «se puede» {n(o, 'si')}, "
                   f"«falta ira» {n(o, 'ira')}, «no se puede» {n(o, 'no')}, en secreto {n(o, 's')}, sin respuesta {n(o, 'n')}.")
    t = tabla(s.get("chat"))
    if t:
        canales = sorted(((n(x, "g"), n(x, "m"), str(k)) for k, x in tabla(t.get("c")).items()), key=lambda x: (-x[0], -x[1], x[2]))
        out.append(f"    Grupos para mazmorra por el chat: {n(t, 'g')} de {n(t, 'm')} mensajes"
                   + (" (" + ", ".join(f"{k} {g} de {m}" for g, m, k in canales[:6]) + ")" if canales else "")
                   + (f"; {n(t, 's')} llegaron en secreto" if n(t, "s") else "") + ".")
    if s.get("bolsa"):
        out.append("    La quinta bolsa: " + {"normal": "lleva una bolsa normal, así que sí cabe", "componentes": "lleva una de componentes: no dice si cabe una normal",
                                              "vacia": "está vacía: no se puede saber leyendo"}.get(str(s["bolsa"]), "?") + ".")
    return out


# ------------------------------------------------------------------------------------------------ versión contra versión
HORAS_PARA_COMPARAR = 3
ACTIVIDADES = (("misiones", "misiones"), ("caza", "caza"), ("mazmorra", "mazmorra"), ("oficio", "oficio"))


def sesiones_con_fecha(c: dict, guardado: float) -> list:
    """[(versión, empieza, acaba, entrada)] de las últimas entradas. El juego guarda «dd/mm HH:MM» sin año: es el último
    que no pase de cuando se guardó el archivo."""
    out, tope = [], dia_de(guardado) or datetime.datetime.now()
    for e in (tabla(x) for x in lista(en(c, "medidas", "entradas"))):
        m = re.fullmatch(r"(\d\d)/(\d\d) (\d\d):(\d\d)", str(e.get("f") or ""))
        if not m or not e.get("v"):
            continue
        d, mes, h, mi = map(int, m.groups())
        for anio in (tope.year, tope.year - 1):
            try:
                t = datetime.datetime(anio, mes, d, h, mi)
            except ValueError:
                continue
            if t <= tope + datetime.timedelta(minutes=5):
                version = ".".join(map(str, version_de(e["v"]))) or str(e["v"])
                out.append((version, t, t + datetime.timedelta(seconds=num(e.get("sesion"))), e))
                break
    return out


def ficha_rearmada(c: dict, pjs: list, version: str, sesiones: list, guardado: float) -> dict:
    """Lo mismo que guarda la 1.9.4, sacado de lo que ya había: las entradas con su versión, los días de «Su hora» que se
    jugaron con una sola versión y las caídas con su hora. Lo que no se puede saber no se pone."""
    mias = [s for s in sesiones if s[0] == version]
    r: dict = {"rearmada": True, "n": len(mias), "s": sum(num(s[3].get("sesion")) for s in mias), "act": {}}
    tirones = [num(tabla(t).get("ms")) for s in mias for t in lista(s[3].get("tirones")) if not tabla(t).get("carga")]
    r["ti"], r["tm"] = len(tirones), max(tirones, default=0)
    fines = [s[3] for s in mias if num(s[3].get("memFin"))]
    if fines:
        r["me"] = num(fines[-1].get("memFin"))
        crece = [num(e.get("memFin")) - (num(e.get("memL")) or num(e.get("mem"))) for e in fines if num(e.get("memL")) or num(e.get("mem"))]
        r["mc"] = max(crece, default=0)
    de_quien: dict = {}
    for v, a, b, _ in sesiones:
        while a.date() <= b.date():
            de_quien.setdefault(a.strftime("%Y%m%d"), set()).add(v)
            a += datetime.timedelta(days=1)
    primero = min((s[1].strftime("%Y%m%d") for s in sesiones), default="")
    for _, p in pjs:
        for k, d in tabla(en(p, "suhora", "dias")).items():
            # (el día de la entrada más vieja pudo tener otra antes, que ya no está: no se sabe de quién es)
            if de_quien.get(str(k)) != {version} or (str(k) == primero and len(sesiones) >= 10):
                continue
            for act, x in tabla(d).items():
                b = r["act"].setdefault(str(act), {})
                for campo in ("s", "x", "c", "vu", "pi", "ci"):
                    b[campo] = num(b.get(campo)) + num(tabla(x).get(campo))
                r["xm"], r["d"] = num(r.get("xm")) + num(tabla(x).get("xm")), num(r.get("d")) + num(tabla(x).get("d"))
    # (las caídas se guardan 7 días: solo se cuentan contra las horas de esos días)
    desde = (dia_de(guardado) or datetime.datetime.now()) - datetime.timedelta(days=7)
    recientes = [s for s in mias if s[1] >= desde]
    if recientes and any("caidas" in tabla(p.get("combate")) for _, p in pjs):
        r["caS"] = sum(num(s[3].get("sesion")) for s in recientes)
        horas = [dia_de(tabla(x).get("t")) for _, p in pjs for x in lista(en(p, "combate", "caidas", "l"))]
        # (la entrada dice el minuto, no el segundo)
        r["ca"] = sum(1 for t in horas if t and any(a <= t <= b + datetime.timedelta(minutes=1) for _, a, b, _ in recientes))
    return r


def fichas_de_version(c: dict, pjs: list, guardado: float) -> dict:
    """{versión: ficha}: la que guardó el juego (desde la 1.9.4) o, si no hay, la rearmada."""
    out = {}
    for v, f in tabla(en(c, "medidas", "versiones")).items():
        if version_de(v) and num(tabla(f).get("s")) + num(tabla(f).get("n")) > 0:
            f = dict(f)
            if num(f.get("s")) and "ca" not in f and not f.get("re"):
                f["ca"] = 0  # (sin caídas no se escribe nada: cero de verdad)
            if f.get("re"):  # (la armó Mv.Sembrar con lo de antes de la 1.9.4)
                f["rearmada"] = True
            else:
                f["caS"] = f.get("s")
            out[str(v)] = f
    sesiones = sesiones_con_fecha(c, guardado)
    for v in {s[0] for s in sesiones} - set(out):
        if version_de(v):
            out[v] = ficha_rearmada(c, pjs, v, sesiones, guardado)
    return out


def renglones_de(f: dict) -> list:
    """[(qué, texto, falta poco para fiarse)] de una ficha; «sin datos» si no se sabe."""
    act = tabla(f.get("act"))
    activo = sum(num(tabla(x).get("s")) for x in act.values())
    horas = num(f.get("s")) / 3600
    nada = "sin datos"
    out = [("Horas jugadas", rato(f.get("s")))]
    x_total = sum(num(tabla(x).get("x")) for x in act.values())
    out.append(("Experiencia por hora, todo junto", miles(x_total / activo * 3600) if activo >= 600 else nada))
    for clave, nombre in ACTIVIDADES:
        a = tabla(act.get(clave))
        medido = num(a.get("s")) >= 600  # (Sh.MIN_MEDIDA: antes es un dato, no un ritmo)
        out.append((f"  en {nombre}", f"{miles(num(a.get('x')) / a['s'] * 3600)} ({oro(num(a.get('c')) / a['s'] * 3600)})" if medido else nada))
    out.append(("Experiencia que puso el descanso", f"{num(f.get('d')) / f['xm'] * 100:.0f} %" if num(f.get("xm")) else nada))
    v = tabla(act.get("viaje"))
    out.append(("Tiempo en viaje", f"{num(v.get('s')) / activo * 100:.0f} %" if activo >= 600 else nada))
    partes = [(nombre, num(v.get(k))) for k, nombre in (("vu", "vuelo"), ("pi", "camino"), ("ci", "ciudad"))]
    separado = sum(x for _, x in partes)
    out.append(("  de ese viaje", ", ".join(f"{nombre} {x / separado * 100:.0f} %" for nombre, x in partes) if separado else nada))
    out.append(("Caídas por hora", f"{num(f.get('ca')) / f['caS'] * 3600:.1f} ({num(f.get('ca')):.0f})" if num(f.get("caS")) and "ca" in f else nada))
    out.append(("Tirones por hora", (f"{num(f.get('ti')) / horas:.1f}" + (" o más" if f.get("rearmada") else "")
                                     + (f"; el peor, {num(f.get('tm')):.0f} ms" if num(f.get("tm")) else "")) if horas and "ti" in f else nada))
    out.append(("Memoria al salir", f"{mb(f['me'])} MB (creció hasta {mb(f.get('mc'))})" if num(f.get("me")) else nada))
    fl = [num(x) for x in lista(f.get("fl"))]
    out.append(("Error de la flecha, en medio", f"{statistics.median(fl):.0f} % en {cuantos(len(fl), 'caminata', 'caminatas')}" if fl else nada))
    out.append(("Avisos tocados", f"{num(f.get('at')):.0f} de {num(f.get('as')):.0f}" if num(f.get("as")) else nada))
    out.append(("Tandas", nada if f.get("rearmada") else f"{num(f.get('ta')):.0f} acabadas de {num(f.get('te')):.0f}"))
    out.append(("Oro que dejó la subasta", nada if f.get("rearmada") else oro(f.get("sb"))))
    return out


def parte_versiones(c: dict, pjs: list, guardado: float, instalada: str | None = None) -> list:
    """1.9.4 (8): la última versión jugada contra la anterior. Con menos de HORAS_PARA_COMPARAR, lo dice."""
    fichas = fichas_de_version(c, pjs, guardado)
    if not fichas:
        return ["Nada que comparar todavía: no hay ninguna sesión guardada con su versión."]
    orden = sorted(fichas, key=version_de, reverse=True)
    ahora, antes = orden[0], orden[1] if len(orden) > 1 else None
    a, b = fichas[ahora], fichas[antes] if antes else None
    out = []
    if instalada and version_de(instalada) > version_de(ahora):
        out.append(f"FALTA JUGAR: la {instalada} está instalada y no tiene ninguna sesión guardada. Lo que sigue es de las anteriores.")
    for v, f in ((ahora, a), (antes, b)):
        if f is not None and num(f.get("s")) < HORAS_PARA_COMPARAR * 3600:
            out.append(f"FALTA JUGAR: con la {v} hay {rato(f.get('s'))} y hacen falta {HORAS_PARA_COMPARAR} h; sus números todavía no prueban nada.")
    ra, rb = renglones_de(a), renglones_de(b) if b else []
    filas = [("", ahora, antes or "")] + [(que, x, rb[i][1] if rb else "") for i, (que, x) in enumerate(ra)]
    ancho = [max(len(f[i]) for f in filas) for i in range(3)]
    out += ["  " + "  ".join(f[i].ljust(ancho[i]) for i in range(3)).rstrip() for f in filas]
    viejas = [v for v, f in ((ahora, a), (antes, b)) if f and f.get("rearmada")]
    if viejas:
        out.append(f"  (La {' y la '.join(viejas)} no llevaba{'n' if len(viejas) > 1 else ''} esta cuenta: se rearmó con sus últimas entradas, sus días y sus caídas de 7 días.)")
    return out


def parte_tandas(pjs: list) -> list:
    """1.9.3 y 1.9.4: su meta de dos niveles, el peligro que eligió y cómo salieron sus tandas."""
    out = []
    for _, p in pjs:
        r = tabla(p.get("rutas"))
        m = tabla(r.get("tandaMeta"))
        if num(m.get("desde")) and num(m.get("hasta")):
            out.append(f"Su meta: del nivel {num(m['desde']):.0f} al {num(m['hasta']):.0f}"
                       + f"; peligro elegido: {r['paratiPeligro'] if isinstance(r.get('paratiPeligro'), str) else 'equilibrado (el de siempre)'}.")
        # 1.9.4 (7): lo prometido contra lo que fue (Alfa_Rutas/Prometido.lua, rutas.prometido)
        l = [x for x in map(tabla, lista(r.get("prometido"))) if num(x.get("ps")) > 0 and num(x.get("s")) > 0]
        hechas = [x for x in l if x.get("h") is True]
        if l:
            out.append(f"Lo que Alfa prometió en {cuantos(len(l), 'ruta', 'rutas')} ({len(hechas)} acabada{'' if len(hechas) == 1 else 's'}):")
        if hechas:
            tarda = statistics.median(x["s"] / x["ps"] for x in hechas)
            con_xp = [num(x.get("x")) / x["px"] for x in hechas if num(x.get("px")) > 0]
            out.append(f"  En medio, tardó {tarda:.2f} veces lo prometido" + (f" y dio {statistics.median(con_xp):.2f} veces la experiencia" if con_xp else "") + ".")
        for x in reversed(l[-8:]):
            fue = f"{miles(x.get('x'))} de experiencia" if isinstance(x.get("x"), (int, float)) else "sin saber la experiencia"
            out.append(f"  {fecha(x.get('t'))}, {'tanda' if x.get('que') == 'tanda' else 'ruta'}{' en grupo' if x.get('g') else ''}, nivel {num(x.get('nv')):.0f}: "
                       f"prometió {rato(x['ps'])}" + (f" y {miles(x['px'])} de experiencia" if num(x.get("px")) > 0 else "") + f"; fueron {rato(x['s'])} y {fue}, "
                       f"{cuantos(num(x.get('c')), 'caída', 'caídas')}, {num(x.get('mh')):.0f} de {num(x.get('mi')):.0f} misiones"
                       + (f", saltó {num(x.get('sl')):.0f}" if num(x.get("sl")) else "") + ("." if x.get("h") else "; la dejó antes."))
    return out or ["Tandas y meta de dos niveles (1.9.3): ninguna guardada todavía."]


# ------------------------------------------------------------------------------------------------ todo junto
def informe(ruta: pathlib.Path, personajes: list, detalle: bool = False, raiz: pathlib.Path = RAIZ,
            instalada: str | None = None, textos: "Textos | None" = None) -> tuple[list, bool]:
    """-> (líneas, si se pudo leer). `personajes`: las rutas de los Alfa_Nucleo.lua de cada personaje."""
    avisos: list = []
    todo, de = cargar(ruta, avisos)
    pjs = []
    for r in personajes:
        d, _ = cargar(r, avisos)
        if tabla(d.get("AlfaNucleoCharDB")):
            pjs.append((r, d["AlfaNucleoCharDB"]))
    c = tabla(todo.get("AlfaNucleoDB"))
    if not de or (not c and not pjs):
        if de:
            avisos.append(f"{de.name}: no trae nada de Alfa (AlfaNucleoDB)")
        return [f"AVISO: {a}" for a in avisos] + ["No hay nada que leer: juega un rato con Alfa y sal del juego (o /reload)."], False
    out = [f"Guardado por tu juego el {fecha(de.stat().st_mtime)}."] + [f"AVISO: {a}" for a in avisos]
    jugada = ""

    def seccion(titulo, fn, *args):
        out.extend(["", titulo])
        try:
            out.extend(fn(*args))
        except Exception as e:  # noqa: BLE001 (una parte con otra forma no tumba las demás)
            out.append(f"No se pudo leer esta parte ({type(e).__name__}: {str(e)[:80]}).")

    def version():
        nonlocal jugada
        l, jugada = parte_version(c, pjs, instalada)
        return l

    seccion("1. VERSIÓN Y SESIONES", version)
    seccion("2. ERRORES Y BLOQUEOS", parte_errores, c, jugada, detalle)
    seccion("3. FLUIDEZ Y MEMORIA", parte_fluidez, c, jugada, detalle)
    seccion("4. EXPERIENCIA Y ORO POR HORA", lambda: parte_ritmo(pjs, detalle) + parte_vueltas(pjs) + parte_ventas(c, pjs))
    seccion("5. LO QUE FALTABA CONFIRMAR", parte_confirmar, c, raiz)
    seccion("6. LO QUE APRENDIÓ DE FOREVER", parte_aprendido, c, raiz)
    def uso():
        t = textos or Textos(raiz)
        return (parte_uso(c, pjs, detalle, raiz, t) + parte_mapa(c, t) + parte_entradas(c) + parte_buscadores(c)
                + parte_avisos(c, detalle) + parte_flecha(c, t) + parte_flecha_tiempo(personajes) + parte_equipo(c, pjs))

    seccion("7. QUÉ USAS DE ALFA", uso)
    seccion("8. LO QUE PESA LO GUARDADO", parte_peso, todo, de)
    seccion("9. PELEAR Y SOBREVIVIR", parte_sobrevivir, pjs)  # 1.8.2 (frente 3)
    # 1.9.4 (8 y 10)
    seccion("10. ESTA VERSIÓN CONTRA LA ANTERIOR", lambda: parte_versiones(c, pjs, de.stat().st_mtime, instalada) + parte_tandas(pjs))
    nombres = nombres_privados(c, pjs)
    return [tapar(l, nombres) for l in out], True


def version_instalada(juego: pathlib.Path = JUEGO) -> str | None:
    try:
        m = re.search(r"##\s*Version:\s*(\S+)", (juego / "Interface" / "AddOns" / "Alfa" / "Alfa.toc").read_text(encoding="utf-8", errors="replace"))
        return m.group(1) if m else None
    except OSError:
        return None


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    detalle = "--detalle" in sys.argv
    if args:
        archivos = [pathlib.Path(a) for a in args]
        instalada = None
    else:
        archivos = sorted(WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua")) or sorted(
            p.with_suffix("") for p in WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua.bak"))
        instalada = version_instalada()
    if not archivos:
        print("No encontré nada guardado por Alfa en tu juego: entra con Alfa puesta y sal (o /reload).")
        return 1
    try:
        import instalar
        if not args and instalar.juego_abierto():
            print("El juego está abierto: lo que juegas ahora se guarda al salir o con /reload. Esto es lo anterior.")
    except Exception:  # noqa: BLE001 (saber si está abierto es solo un aviso)
        pass
    textos, bien = Textos(), False
    for i, a in enumerate(archivos, 1):
        personajes = [] if args else sorted(a.parent.parent.glob("*/*/SavedVariables/Alfa_Nucleo.lua"))
        if len(archivos) > 1:
            print(("" if i == 1 else "\n") + f"===== {a.name if args else 'Cuenta'} {i}")
        lineas, ok = informe(a, personajes, detalle, instalada=instalada, textos=textos)
        print("\n".join(lineas))
        bien = ok or bien
    return 0 if bien else 1


if __name__ == "__main__":
    sys.exit(main())

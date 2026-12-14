"""Cuentas viejas reales, sin datos de nadie, para el banco (1.4.9, mejora R75).

Uso (desde la raíz):
  python -I tools/fixture_wtf.py            arma tools/banco/cuentas/*.lua desde respaldos/WTF-*.zip
  python -I tools/fixture_wtf.py --revisar  solo revisa que las cuentas que ya están no lleven
                                            nombres ni textos (lo corre tools/prueba.py)
  python -I tools/fixture_wtf.py --actual   (1.7.7, B-7) solo cuenta_actual.lua: la cuenta del respaldo MÁS
                                            NUEVO (los ajustes de hoy del jugador, para las escenas «como tú»)

De los respaldos del WTF que deja tools/instalar.py (respaldos/, no se suben) toma
UNA cuenta por cada número de migración de Alfa que existió (AlfaDB.alfaSchema: sin
número, 1, 2, 3...: la más vieja de cada uno), lee sus variables guardadas de Alfa
(Alfa.lua, Alfa_Nucleo.lua, Alfa_Idioma.lua, de la cuenta y del personaje) y las
escribe como un archivo de variables guardadas del banco (BANCO_GUARDADAS):
tools/banco/prueba_149_cuentas.lua entra al juego con cada una (y otra vez, como
un /reload) y revisa que nada truene, que las migraciones corran una sola vez y
que los respaldos se muden.

Sin datos de nadie:
  - todo texto que no sea un nombre de Alfa (minúsculas, números, puntos, guiones:
    «ui.scale», «1.4.2», «clasico») se cambia por uno inventado y estable: «Nombre
    Reino» -> «Lobo3 Reino», «Nombre-Reino» -> «Lobo3-Reino», un GUID de jugador ->
    «Player-0-00000003», lo demás -> «Texto12» (el mismo texto, el mismo cambio);
  - tu personaje pasa a ser el del banco (Lobato-Forever), así lo de tu personaje
    sigue siendo «tuyo»;
  - las claves también (una lista de jugadores sigue siendo una lista, con otros
    nombres); los ajustes (AlfaDB.settings) conservan sus claves;
  - cada tabla de más de TOPE entradas se corta a las TOPE primeras (por clave):
    la forma se queda, los miles de precios y lugares no.
Nada sale de esta carpeta: el resultado se sube con el código (sin un solo nombre).
"""
from __future__ import annotations

import io
import pathlib
import re
import sys
import zipfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
RESPALDOS = RAIZ / "respaldos"
SALIDA = RAIZ / "tools" / "banco" / "cuentas"
TOPE = 30
YO_NOMBRE, YO_REINO = "Lobato", "Forever"  # el personaje del banco (tools/banco/api.lua)
GLOBALES = ("AlfaDB", "AlfaCharDB", "AlfaNucleoDB", "AlfaNucleoCharDB", "AlfaIdiomaDB", "AlfaRespaldosDB")
SIN_TOPE = ("settings", "alfaMigraciones", "alfaMigracionesFallos")

# ---------------------------------------------------------------------------
# Leer un archivo de variables guardadas del juego (formato fijo: Nombre = valor)
# ---------------------------------------------------------------------------
_ESC = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'", "a": "\a", "b": "\b", "f": "\f", "v": "\v", "\n": "\n"}


class Lector:
    def __init__(self, texto: str):
        self.t, self.i = texto, 0

    def blanco(self):
        t = self.t
        while self.i < len(t):
            c = t[self.i]
            if c in " \t\r\n,;":
                self.i += 1
            elif t.startswith("--", self.i):
                fin = t.find("\n", self.i)
                self.i = len(t) if fin < 0 else fin + 1
            else:
                break

    def cadena(self):
        t, q = self.t, self.t[self.i]
        self.i += 1
        out = []
        while True:
            c = t[self.i]
            if c == q:
                self.i += 1
                return "".join(out)
            if c == "\\":
                n = t[self.i + 1]
                if n.isdigit():
                    m = re.match(r"\d{1,3}", t[self.i + 1:])
                    out.append(chr(int(m.group(0))))
                    self.i += 1 + len(m.group(0))
                    continue
                out.append(_ESC.get(n, n))
                self.i += 2
                continue
            out.append(c)
            self.i += 1

    def valor(self):
        self.blanco()
        t = self.t
        c = t[self.i]
        if c in "\"'":
            return self.cadena()
        if c == "{":
            return self.tabla()
        for lit, v in (("true", True), ("false", False), ("nil", None)):
            if t.startswith(lit, self.i):
                self.i += len(lit)
                return v
        m = re.compile(r"-?(?:0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+|inf|nan)").match(t, self.i)
        if not m:
            raise ValueError(f"no entiendo en {self.i}: {t[self.i:self.i + 30]!r}")
        self.i = m.end()
        s = m.group(0)
        if "0x" in s:
            return int(s, 16)
        f = float(s)
        return int(f) if f.is_integer() and "." not in s and "e" not in s.lower() else f

    def tabla(self):
        self.i += 1
        out, n = {}, 0
        while True:
            self.blanco()
            if self.t[self.i] == "}":
                self.i += 1
                return out
            if self.t[self.i] == "[":
                self.i += 1
                k = self.valor()
                self.blanco()
                assert self.t[self.i] == "]"
                self.i += 1
                self.blanco()
                assert self.t[self.i] == "="
                self.i += 1
                v = self.valor()
            else:
                m = re.compile(r"([A-Za-z_]\w*)\s*=(?!=)").match(self.t, self.i)
                if m:
                    self.i = m.end()
                    k, v = m.group(1), self.valor()
                else:
                    n += 1
                    k, v = n, self.valor()
            if v is not None:
                out[k] = v


def leer(texto: str) -> dict:
    out = {}
    lec = Lector(texto)
    while True:
        lec.blanco()
        if lec.i >= len(texto):
            return out
        m = re.compile(r"([A-Za-z_]\w*)\s*=").match(texto, lec.i)
        if not m:
            raise ValueError(f"no entiendo en {lec.i}")
        lec.i = m.end()
        out[m.group(1)] = lec.valor()


# ---------------------------------------------------------------------------
# Sin datos de nadie
# ---------------------------------------------------------------------------
NOMBRE_ALFA = re.compile(r"^[a-z0-9_][A-Za-z0-9_.:\-/#%]*$")   # «ui.scale», «1.4.2», «clasico», «#ff8800»
RUTA_JUEGO = re.compile(r"^Interface[\\/]")                    # texturas del juego o de Alfa
GUID = re.compile(r"\bPlayer-\d+-[0-9A-Fa-f]{6,}\b")
CON_REINO = re.compile(r"^([^\s\-|]{2,12})-([A-Za-z][\w']{1,24})$")
NOMBRE_REINO = re.compile(r"^([A-Z][a-z']{1,11}) ([A-Z][\w']{1,24})$")
COLOR = re.compile(r"\|c[0-9a-fA-F]{8}|\|r")


class Anonimo:
    def __init__(self, yo: tuple[str, str] | None):
        self.yo = yo
        self.lobos: dict[str, str] = {}
        self.textos: dict[str, str] = {}
        self.guids: dict[str, str] = {}

    def lobo(self, nombre: str) -> str:
        if self.yo and nombre == self.yo[0]:
            return YO_NOMBRE
        if nombre not in self.lobos:
            self.lobos[nombre] = f"Lobo{len(self.lobos) + 1}"
        return self.lobos[nombre]

    def guid(self, m) -> str:
        g = m.group(0)
        if g not in self.guids:
            self.guids[g] = f"Player-0-{len(self.guids) + 1:08d}"
        return self.guids[g]

    def texto(self, s: str) -> str:
        if s == "" or NOMBRE_ALFA.match(s) or RUTA_JUEGO.match(s):
            return s
        if GUID.search(s) and GUID.sub("", s).strip("-: ") == "":
            return GUID.sub(self.guid, s)
        m = CON_REINO.match(s)
        if m:
            reino = YO_REINO if self.yo and m.group(2) == self.yo[1] else "Reino"
            return f"{self.lobo(m.group(1))}-{reino}"
        m = NOMBRE_REINO.match(s)
        if m:
            return f"{self.lobo(m.group(1))} Reino"
        if s not in self.textos:
            self.textos[s] = f"Texto{len(self.textos) + 1}"
        return self.textos[s]

    def limpiar(self, v, ruta=()):
        if isinstance(v, str):
            return self.texto(v)
        if isinstance(v, dict):
            dentro_ajustes = any(r in SIN_TOPE for r in ruta)
            claves = sorted(v, key=lambda k: (isinstance(k, str), str(k)))
            if not dentro_ajustes and len(claves) > TOPE:
                claves = claves[:TOPE]
            out = {}
            for k in claves:
                nk = k
                if isinstance(k, str) and not dentro_ajustes:
                    nk = self.texto(k)
                out[nk] = self.limpiar(v[k], ruta + (k,))
            return out
        return v


# ---------------------------------------------------------------------------
# Escribir (Lua, en orden: el mismo archivo da siempre el mismo texto)
# ---------------------------------------------------------------------------
def lua(v, sangria="") -> str:
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(v) if v == v and v not in (float("inf"), float("-inf")) else "0"
    if isinstance(v, str):
        s = v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
        return '"' + s + '"'
    if isinstance(v, dict):
        if not v:
            return "{}"
        partes = []
        for k in sorted(v, key=lambda k: (isinstance(k, str), str(k) if isinstance(k, str) else f"{k:012d}" if isinstance(k, int) else str(k))):
            clave = f"[{lua(k)}]"
            partes.append(f"{sangria}  {clave} = {lua(v[k], sangria + '  ')},")
        return "{\n" + "\n".join(partes) + "\n" + sangria + "}"
    return "nil"


# ---------------------------------------------------------------------------
def elegir() -> list[tuple[str, str]]:
    """-> [(zip, esquema)]: la más vieja de cada número de migración."""
    vistos, out = set(), []
    for z in sorted(RESPALDOS.glob("WTF-*.zip")):
        try:
            with zipfile.ZipFile(z) as zf:
                nombre = next((n for n in zf.namelist() if re.search(r"Account/[^/]+/SavedVariables/Alfa\.lua$", n)), None)
                if not nombre:
                    continue
                b = zf.read(nombre)
        except (OSError, zipfile.BadZipFile):
            continue
        m = re.search(rb'\["alfaSchema"\] = (\d+)', b)
        esquema = m.group(1).decode() if m else "0"
        if esquema not in vistos:
            vistos.add(esquema)
            out.append((z.name, esquema))
    return out


def armar(zip_nombre: str, esquema: str) -> tuple[str, dict]:
    with zipfile.ZipFile(RESPALDOS / zip_nombre) as zf:
        nombres = zf.namelist()
        cuenta = [n for n in nombres if re.search(r"Account/[^/]+/SavedVariables/Alfa(_Nucleo|_Idioma)?\.lua$", n)]
        personajes = [n for n in nombres if re.search(r"Account/[^/]+/[^/]+/[^/]+/SavedVariables/Alfa(_Nucleo)?\.lua$", n)]
        # (el primer personaje: su carpeta es «Nombre-Reino»)
        yo = None
        if personajes:
            carpeta = personajes[0].split("/")[-3]
            m = re.match(r"^(.+?)-(.+)$", carpeta)
            yo = (m.group(1), m.group(2)) if m else None
            pref = "/".join(personajes[0].split("/")[:-1])
            personajes = [n for n in personajes if n.startswith(pref)]
        an = Anonimo(yo)
        datos = {}
        for n in cuenta + personajes:
            texto = zf.read(n).decode("utf-8", errors="replace")
            for g, v in leer(texto).items():
                if g in GLOBALES:
                    datos[g] = an.limpiar(v)
    version = ""
    db = datos.get("AlfaDB") or {}
    since = (db.get("update") or {}).get("since") or {}
    version = since.get("version") or ""
    cab = (f"-- Cuenta vieja de Alfa para el banco (tools/fixture_wtf.py, 1.4.9 R75). No se edita a mano.\n"
           f"-- Migración {esquema}, Alfa {version or '?'}; sin nombres ni textos de nadie (todo inventado).\n")
    cuerpo = "\n".join(f"{g} = {lua(datos[g])}" for g in GLOBALES if g in datos)
    return cab + cuerpo + "\n", {"esquema": esquema, "version": version, "lobos": len(an.lobos), "textos": len(an.textos)}


# Lo que nunca debe quedar en una cuenta del banco (nombres reales de la carpeta).
def revisar() -> list[str]:
    problemas = []
    prohibidos = set()
    for z in sorted(RESPALDOS.glob("WTF-*.zip"))[:1] + sorted(RESPALDOS.glob("WTF-*.zip"))[-1:]:
        try:
            with zipfile.ZipFile(z) as zf:
                for n in zf.namelist():
                    p = n.split("/")
                    if len(p) > 4 and p[1] == "Account":
                        prohibidos.add(p[2].split("#")[0])
                        if len(p) > 5 and "-" in p[4]:
                            prohibidos |= set(p[4].split("-"))
        except (OSError, zipfile.BadZipFile):
            pass
    prohibidos = {x for x in prohibidos if len(x) >= 3}
    for f in sorted(SALIDA.glob("*.lua")):
        t = f.read_text(encoding="utf-8")
        for x in prohibidos:
            if re.search(r"(?<![A-Za-z0-9])" + re.escape(x) + r"(?![a-z0-9])", t):
                problemas.append(f"{f.name}: lleva «{x[:2]}…» (un nombre de la carpeta del juego)")
        if GUID.search(t.replace("Player-0-", "")):
            problemas.append(f"{f.name}: lleva un GUID de jugador")
    return problemas


def actual() -> pathlib.Path | None:
    """1.7.7 (B-7): la cuenta del respaldo más nuevo -> cuenta_actual.lua (sus ajustes de hoy, sin nombres)."""
    for z in sorted(RESPALDOS.glob("WTF-*.zip"), reverse=True):
        try:
            with zipfile.ZipFile(z) as zf:
                if not any(re.search(r"Account/[^/]+/SavedVariables/Alfa\.lua$", n) for n in zf.namelist()):
                    continue
        except (OSError, zipfile.BadZipFile):
            continue
        texto, info = armar(z.name, "actual")
        texto = texto.replace("Cuenta vieja de Alfa", "Tu cuenta de hoy", 1).replace("-- Migración actual,", "-- La más nueva,", 1)
        ruta = SALIDA / "cuenta_actual.lua"
        ruta.write_bytes(texto.encode("utf-8"))
        print(f"{ruta.relative_to(RAIZ).as_posix()}: Alfa {info['version'] or '?'}, {len(texto) // 1024} KB, "
              f"{info['lobos']} nombres y {info['textos']} textos cambiados")
        return ruta
    return None


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if "--actual" in sys.argv:
        SALIDA.mkdir(parents=True, exist_ok=True)
        if not actual():
            print("No hay respaldos en respaldos/ (los deja tools/instalar.py --aplicar).")
            return 1
        p = revisar()
        for m in p:
            print("CUENTAS", m)
        return 1 if p else 0
    if "--revisar" in sys.argv:
        p = revisar()
        for m in p:
            print("CUENTAS", m)
        print(f"CUENTAS: {len(p)} problemas en tools/banco/cuentas ({len(list(SALIDA.glob('*.lua')))} cuentas)")
        return 1 if p else 0
    elegidas = elegir()
    if not elegidas:
        print("No hay respaldos en respaldos/ (los deja tools/instalar.py --aplicar).")
        return 1
    SALIDA.mkdir(parents=True, exist_ok=True)
    for zn, esquema in elegidas:
        texto, info = armar(zn, esquema)
        ruta = SALIDA / f"cuenta_migracion{esquema}.lua"
        ruta.write_bytes(texto.encode("utf-8"))
        print(f"{ruta.relative_to(RAIZ).as_posix()}: Alfa {info['version'] or '?'}, {len(texto) // 1024} KB, "
              f"{info['lobos']} nombres y {info['textos']} textos cambiados")
    actual()
    p = revisar()
    for m in p:
        print("CUENTAS", m)
    return 1 if p else 0


if __name__ == "__main__":
    sys.exit(main())

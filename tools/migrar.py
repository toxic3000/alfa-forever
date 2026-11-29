"""Migra los usos del núcleo del motor a la base propia de Alfa (1.4.7).

Uso (desde la raíz):
  python -I tools/migrar.py Alfa_Rutas [Alfa_Mundo ...]      módulos de src/
  python -I tools/migrar.py src/Alfa_Lya/Dia.lua             un archivo (o carpeta)
  python -I tools/migrar.py --motor motor/Alfa/UI/Options.lua   ns.X -> B.X en motor/
  python -I tools/migrar.py --ver Alfa_Rutas                  solo dice qué cambiaría

Cambia, solo en el código (nunca en textos ni comentarios), lo que es nada más
un nombre con la misma firma: «A.RegisterEvent(» -> «N.Evento(», «A.Get(» ->
«N.Ajuste(», «A.Hooks.ItemLines(» -> «N.LineasObjeto(» (la tabla: MAPA abajo).
Sigue los alias del motor: «local A = N.A», «local A = M.A», «local A = Alfa»,
«local A = AlfaNucleo.A», «rawget(_G, "Alfa")», y «local H = A.Hooks». La
guarda «A and A.Get» queda «N.Ajuste» (N siempre existe en un módulo). Si al
final el alias ya no se usa, se quita su línea.

No cambia (lo dice al final, archivo:línea, para hacerlo a mano):
  - lo que no tiene la misma firma (A.NewTicker -> N.Ticker(clave, ...), A.Puerta,
    A.DesviosDeMensajes, A.Hooks sin función...) ni lo que no es del núcleo
    (A.UI, A.Theme, A.Compat, A.Engine, A.Codex...: otras versiones);
  - lo que se ESCRIBE en el motor («A.Print = ...», «function A.Fire»): eso es
    envolver al motor; con la base va por B.AntesDeComando / B.AntesDePoner.
En motor/ (--motor) el destino es B (se agrega «local B = AlfaBase» si falta).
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
}
# A.Hooks.X -> N.Y
GANCHOS = {
    "ItemLines": "LineasObjeto", "UnitLines": "LineasUnidad", "ObjectLines": "LineasObjetoMundo",
    "ItemClick": "ClicObjeto", "AddLine": "AgregarLinea",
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

_ID = r"[A-Za-z_]\w*"
# local A = N.A | M.A | AlfaNucleo.A | Alfa | rawget(_G, "Alfa")   (hasta fin de línea, ; o comentario)
_ALIAS = re.compile(r"^([ \t]*)local[ \t]+(" + _ID + r")[ \t]*=[ \t]*(?:" + _ID + r"\.A|Alfa|rawget\(\s*_G\s*,\s*\"Alfa\"\s*\))"
                    r"[ \t]*(?:;[ \t]*)?(?:--[^\n]*)?(\r?\n|$)", re.M)
_ALIAS_GANCHOS = r"^([ \t]*)local[ \t]+(" + _ID + r")[ \t]*=[ \t]*(?:{raices})\.Hooks[ \t]*(?:;[ \t]*)?(?:--[^\n]*)?(\r?\n|$)"


def piezas(texto: str):
    return list(renombrar.trozos_lua(texto))


def solo_codigo(texto: str) -> str:
    """El texto con textos y comentarios cambiados por espacios (mismas posiciones)."""
    out = []
    for tipo, t in piezas(texto):
        out.append(t if tipo == "codigo" else re.sub(r"[^\n]", " ", t))
    return "".join(out)


def tiene_n(codigo: str) -> bool:
    return re.search(r"local\s+(?:[\w\s,]*,\s*)?N\s*(?:,[\w\s,]*)?=", codigo) is not None


def migrar_texto(texto: str, motor: bool, ruta: str):
    """-> (texto nuevo, cambios, pendientes[(línea, qué)])"""
    codigo = solo_codigo(texto)
    if motor:
        raices = ["ns"]
        destino = "B"
        if re.search(r"local\s+B\s*=", codigo) and not re.search(r"local\s+B\s*=\s*AlfaBase\b", codigo):
            destino = "AlfaBase"
    else:
        raices = [m.group(2) for m in _ALIAS.finditer(codigo)]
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

    def nombre_destino(sub: str, viejo: str) -> str | None:
        if sub == "Hooks":
            return GANCHOS.get(viejo)
        return MAPA.get(viejo)

    # 1. «A and A.X» (la guarda) -> «N.Y»; «A and A.Hooks and A.Hooks.X» -> «N.Y»
    guarda = re.compile(r"(?<![\w.:])(" + alt + r")\s+and\s+\1\s*\.\s*(" + _ID + r")(?![\w])(?!\s*\.\s*" + _ID + r")(?!\s*=(?!=))")
    # 2. «A.X» -> «N.Y» (no si se escribe: «A.X = ...»)
    uso = re.compile(r"(?<![\w.:])(" + alt + r")\s*\.\s*(" + _ID + r")(?![\w])")
    gancho = re.compile(r"(?<![\w.:])(" + alt + r")\s*\.\s*Hooks\s*\.\s*(" + _ID + r")(?![\w])")
    alias_g = re.compile(r"(?<![\w.:])(" + ("|".join(re.escape(g) for g in ganchos) or "(?!x)x") + r")\s*\.\s*(" + _ID + r")(?![\w])")
    escrito = re.compile(r"^\s*(?:=(?!=)|,[^=\n]*=(?!=))")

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

    # Alias que ya no se usan: fuera su línea.
    quitar = ganchos if motor else raices + ganchos
    if quitar:
        codigo2 = solo_codigo(nuevo)
        for nombre in quitar:
            usos = len(re.findall(r"(?<![\w.:])" + re.escape(nombre) + r"(?![\w])", codigo2))
            if usos == 1:
                patron = re.compile(r"^[ \t]*local[ \t]+" + re.escape(nombre) + r"[ \t]*=[^\n]*\r?\n", re.M)
                m = patron.search(nuevo)
                if m and len(re.findall(r"(?<![\w.:])" + re.escape(nombre) + r"(?![\w])", solo_codigo(m.group(0)))) == 1:
                    nuevo = nuevo[:m.start()] + nuevo[m.end():]
                    codigo2 = solo_codigo(nuevo)
    if motor and cambios and destino == "B" and not re.search(r"local\s+B\s*=\s*AlfaBase\b", codigo):
        m = re.search(r"^local[ \t]+[\w, \t]*\bns\b[^\n]*=[ \t]*\.\.\.[^\n]*(\r?\n)", nuevo, re.M)
        fin = m.group(1) if m else ("\r\n" if "\r\n" in nuevo else "\n")
        linea = "local B = AlfaBase" + fin
        if m:
            nuevo = nuevo[:m.end()] + linea + nuevo[m.end():]
        else:
            nuevo = linea + nuevo

    # Lo que queda del núcleo, para hacerlo a mano.
    codigo3 = solo_codigo(nuevo)
    resto = re.compile(r"(?<![\w.:])(" + alt + r")\s*\.\s*(" + _ID + r")(?:\s*\.\s*(" + _ID + r"))?")
    for n, linea in enumerate(codigo3.split("\n"), 1):
        for m in resto.finditer(linea):
            raiz, sub = m.group(1), m.group(2)
            if not motor and raiz == "ns":
                continue
            despues = linea[m.end():]
            if sub in MAPA:
                pendientes.append((n, f"{raiz}.{sub}" + (" (se escribe: envolver -> B.AntesDeComando/B.AntesDePoner)"
                                                         if escrito.match(despues) else " (revisar)")))
            elif sub in A_MANO:
                pendientes.append((n, f"{raiz}.{sub}" + (f".{m.group(3)}" if m.group(3) else "") + f" -> {A_MANO[sub]}"))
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


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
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

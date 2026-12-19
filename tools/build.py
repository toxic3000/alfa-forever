"""Construye Alfa (1.5.0: sin Polestar).

Uso:  python -I tools/build.py            (deja todo en dist/; ALFA_DIST elige otra carpeta)

1. El addon Alfa sale de motor/ (su .toc propio, motor/Alfa/Alfa.toc, y sus
   atajos, motor/Alfa/Bindings.xml); encima, la marca (marca/), su LICENSE (la
   GPL-3.0 de Alfa) y su README.txt.
2. Copia los módulos propios de src/ (Alfa_*), con la versión de tools/alfa.json
   en cada .toc.
3. Los textos de cada idioma, a su paquete a pedido (Alfa_Textos_<idioma>), y el
   inglés a Alfa_Ingles (tools/ingles.py); el idioma de Alfa, elegible (AlfaIdioma).
4. Revisa lo que no se puede perder (TOC_FIJO, ATAJOS_FIJOS), que no salga ninguna
   carpeta de antes de la 1.5.0 (CARPETAS_VIEJAS) y escribe dist/NOTICE-ALFA.txt.
Ningún archivo de upstream/ ni parche: Alfa ya no se arma desde Polestar.
"""
import json
import os
import pathlib
import re
import shutil
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SALTO = chr(10)
RETORNO = chr(13)


# latin-1 conserva cada byte tal cual (hay datos empacados que no son UTF-8);
# los cambios de nombre son ASCII, asi que no se rompe ningun texto UTF-8.
def leer(p: pathlib.Path) -> str:
    return p.read_bytes().decode("latin-1")


def escribir(p: pathlib.Path, s: str) -> None:
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(s.encode("latin-1"))


def lineas_de(texto: str) -> list:
    """Parte en lineas solo por el salto de linea: splitlines() tambien corta
    en bytes como 0x85, que aparecen dentro de letras UTF-8 leidas como latin-1."""
    return texto.replace(RETORNO + SALTO, SALTO).rstrip(SALTO).split(SALTO)


def ajustar_toc(src: str, cfg: dict, principal: bool) -> str:
    """Pone la version de Alfa en todas las partes y la identidad en la principal."""
    campos = dict(cfg["toc"]) if principal else {}
    campos["Version"] = cfg["version"]
    # el TOC se leyo como latin-1: los textos nuevos (con acentos) entran como
    # sus bytes UTF-8 para que el archivo final siga siendo UTF-8 valido
    campos = {k: v.encode("utf-8").decode("latin-1") for k, v in campos.items()}
    vistos = set()
    out = []
    for linea in lineas_de(src):
        m = re.match(r"^##\s*([A-Za-z0-9_-]+)\s*:", linea)
        if m and m.group(1) in campos:
            clave = m.group(1)
            out.append(f"## {clave}: {campos[clave]}")
            vistos.add(clave)
            continue
        if principal and m and (m.group(1).startswith("Title-") or m.group(1).startswith("Notes-")):
            if m.group(1) not in campos:
                continue  # los títulos y notas por idioma que no vienen de tools/alfa.json se quitan
        out.append(linea)
    faltan = [f"## {k}: {v}" for k, v in campos.items() if k not in vistos]
    if faltan:
        pos = max(i for i, l in enumerate(out) if l.startswith("##")) + 1
        out[pos:pos] = faltan
    return SALTO.join(out) + SALTO


# ---------------------------------------------------------------------------
# 1.5.0: el addon Alfa, solo de motor/Alfa (su .toc y sus atajos propios)
# ---------------------------------------------------------------------------
# Lo que el .toc de Alfa NO puede perder (lo guardado de cada jugador y sus
# atajos): build.py se detiene si el .toc propio deja de decirlo.
TOC_FIJO = {
    "Interface": "16001",
    "SavedVariables": "AlfaDB",
    "SavedVariablesPerCharacter": "AlfaCharDB",
    "IconTexture": "Interface\\AddOns\\Alfa\\Media\\UI\\logo",
    "AddonCompartmentFunc": "Alfa_OnAddonCompartmentClick",
    "AddonCompartmentFuncOnEnter": "Alfa_OnAddonCompartmentEnter",
    "AddonCompartmentFuncOnLeave": "Alfa_OnAddonCompartmentLeave",
}
ATAJOS_FIJOS = [
    "ALFA_TOGGLE", "ALFA_HIDE", "ALFA_NEXT", "ALFA_PREV", "ALFA_FOCUS", "ALFA_MENU", "ALFA_OPTIONS",
    "ALFA_REPORT", "ALFA_NEXT_WAYPOINT", "ALFA_PREV_WAYPOINT", "ALFA_REOPEN_TAB",
    "CLICK AlfaQuestItemButton:LeftButton", "CLICK AlfaTargetButton:LeftButton", "CLICK AlfaRareButton:LeftButton",
    "CLICK AlfaHearthButton:LeftButton", "CLICK AlfaHealButton:LeftButton", "CLICK AlfaStepButton:LeftButton", "CLICK AlfaTravelButton:LeftButton",
    "CLICK AlfaBagButton:LeftButton",
]
# Las carpetas que armaba Alfa hasta la 1.4.9 (desde Polestar) y que ya no existen: el
# instalador (tools/instalar.py, instalador/) las quita de AddOns y Alfa_Nucleo
# (Viejas.lua) las apaga si alguien las dejó al copiar el zip a mano.
CARPETAS_VIEJAS = re.compile(r"^Alfa_(Codex(_\w+)?|Guides(_\w+)?|Nav(_\w+)?|QuestDB|ItemDB"
                             r"|deDE|esES|esMX|frFR|koKR|ptBR|ruRU|zhCN|zhTW|itIT)$")
IDIOMAS_PAQUETE = "Alfa_Textos_{loc}"
CARGA_IDIOMA = "CargaIdioma.lua"

_README = """Alfa {version}
El todo en uno de La Jauria para World of Warcraft: Forever. Hecho por toxic3000.

Instalar
- Lo facil: Instalar-Alfa.exe ({web}/releases/latest/download/Instalar-Alfa.exe).
- A mano: con el juego cerrado, borra las carpetas Alfa* que tengas en
  World of Warcraft/_forever_/Interface/AddOns/ (tus ajustes no se pierden:
  viven en WTF/), copia ahi todas las carpetas Alfa* del zip y vuelve a abrir
  el juego (un /reload no carga carpetas nuevas).

Codigo, reportes y versiones: {web}
Discord de La Jauria: {discord}

Licencia
Alfa es software libre bajo la GNU General Public License, version 3 (LICENSE).
Los creditos y avisos de autor de todo lo que usa estan en NOTICE-ALFA.txt,
en la pagina "Acerca de" del juego y en los archivos LICENSE* y CREDITOS.md
de cada carpeta.
"""

_NOTICE = """Alfa {version} - toxic3000 / La Jauria

Alfa es software libre bajo la GNU GPL version 3 (ver Alfa/LICENSE).
Alfa nacio en 2026 sobre Polestar (GPL-3.0, The Polestar authors, {repo}).
Desde la 1.5.0 todo el codigo, los datos y el arte de Alfa son propios; gracias
a Polestar por el punto de partida (ver «Acerca de» > Creditos y licencias).
Los datos de misiones, PNJ, objetos, viajes y nodos salen de VMaNGOS (GPL-2.0 o
posterior) y CMaNGOS Classic-DB (GPL-3.0): sus licencias viajan junto a cada
paquete de datos (LICENSE-VMaNGOS.txt, LICENSE-CMaNGOS.md, COPYRIGHT-CMaNGOS.md).
Las letras Inter, Fira Sans y Open Sans van con su licencia SIL OFL 1.1
(Alfa/Media/Fonts/*-OFL.txt).
"""

CARGA_IDIOMA_LUA = """-- Alfa: los textos de los módulos en el idioma de Alfa (generado por tools/build.py; no editar).
-- Va primero en Alfa_Nucleo: cada idioma viaja en su paquete a pedido (Alfa_Textos_<idioma>),
-- así al entrar solo se lee el tuyo. En español y en inglés no se carga ninguno.
do
	local hay = { %s }
	local loc = (AlfaIdioma and AlfaIdioma()) or (GetLocale and GetLocale()) or "enUS"
	if hay[loc] and not (AlfaNucleoIdiomas and AlfaNucleoIdiomas[loc]) then
		local cargar = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
		if cargar then pcall(cargar, "Alfa_Textos_" .. loc) end
	end
end
"""


def _toc_idioma(cfg: dict, loc: str) -> str:
    return SALTO.join([
        "## Interface: 16001",
        f"## Title: |cff8be04eAlfa|r - {loc}",
        f"## Notes: Alfa's texts in {loc}. Loaded on demand only when Alfa is in that language.",
        f"## Notes-esMX: Los textos de Alfa en {loc}. Se carga solo cuando Alfa está en ese idioma.",
        "## Author: toxic3000 - La Jauria",
        "## Version: " + str(cfg["version"]),
        "## X-License: GPL-3.0-only",
        "## Category: Alfa",
        "## Group: Alfa",
        "## LoadOnDemand: 1",
        "",
        "Textos.lua",
    ]) + SALTO


def paquetes_de_idioma(dist: pathlib.Path, cfg: dict, idiomas: pathlib.Path) -> list:
    """Cada Alfa_Nucleo/Idiomas/<loc>.lua a su paquete Alfa_Textos_<loc> (LoadOnDemand) y
    el cargador CargaIdioma.lua como primer archivo de Alfa_Nucleo. -> los idiomas."""
    hechos = []
    for origen in sorted(idiomas.glob("*.lua")):
        loc = origen.stem
        paquete = dist / IDIOMAS_PAQUETE.format(loc=loc)
        paquete.mkdir(parents=True, exist_ok=True)
        shutil.copy2(origen, paquete / "Textos.lua")
        escribir(paquete / f"{paquete.name}.toc", _toc_idioma(cfg, loc).encode("utf-8").decode("latin-1"))
        hechos.append(loc)
    shutil.rmtree(idiomas)
    nucleo = dist / "Alfa_Nucleo"
    lista = ", ".join(f"{l} = true" for l in hechos)
    escribir(nucleo / CARGA_IDIOMA, (CARGA_IDIOMA_LUA % lista).encode("utf-8").decode("latin-1"))
    toc = nucleo / "Alfa_Nucleo.toc"
    lineas = leer(toc).split(SALTO)
    for i, linea in enumerate(lineas):
        s = linea.strip()
        if s and not s.startswith("#"):
            lineas.insert(i, CARGA_IDIOMA + ("\r" if linea.endswith("\r") else ""))
            break
    escribir(toc, SALTO.join(lineas))
    return hechos


def _campos_toc(texto: str) -> dict:
    out = {}
    for linea in lineas_de(texto):
        m = re.match(r"^##\s*([A-Za-z0-9_-]+)\s*:\s*(.*?)\s*$", linea)
        if m:
            out[m.group(1)] = m.group(2)
    return out


def toc_propio(cfg: dict, dist: pathlib.Path) -> list:
    """Escribe dist/Alfa/Alfa.toc desde motor/Alfa/Alfa.toc. -> errores (lo que no se puede perder)."""
    plantilla = RAIZ / "motor" / "Alfa" / "Alfa.toc"
    if not plantilla.exists():
        return ["falta motor/Alfa/Alfa.toc (el .toc propio de Alfa)"]
    texto = ajustar_toc(leer(plantilla), cfg, True)
    campos = _campos_toc(texto)
    errores = [f"Alfa.toc: «## {k}» debe ser «{v}» (es «{campos.get(k)}»): lo guardado o los atajos de los jugadores dependen de eso"
               for k, v in TOC_FIJO.items() if campos.get(k) != v]
    archivos = [l.strip() for l in lineas_de(texto) if l.strip() and not l.lstrip().startswith("#")]
    alfa = dist / "Alfa"
    listados = set()
    for a in archivos:
        ruta = alfa / a.replace("\\", "/")
        if not ruta.is_file():
            print(f"AVISO: motor/Alfa/Alfa.toc nombra {a}, que ya no existe (se quita de la lista)")
            texto = SALTO.join(l for l in texto.split(SALTO) if l.strip() != a) + SALTO
            continue
        listados.add(ruta.resolve())
        if ruta.suffix.lower() == ".xml":
            for f in re.findall(r'file="([^"]+)"', leer(ruta)):
                listados.add((ruta.parent / f.replace("\\", "/")).resolve())
    for lua in sorted(alfa.rglob("*.lua")):
        if lua.resolve() not in listados:
            print(f"AVISO: motor/Alfa/{lua.relative_to(alfa).as_posix()} no está en motor/Alfa/Alfa.toc: no se carga")
    escribir(alfa / "Alfa.toc", texto)
    atajos = leer(alfa / "Bindings.xml") if (alfa / "Bindings.xml").exists() else ""
    nombres = re.findall(r'<Binding\s+name="([^"]+)"', atajos)
    errores += [f"Bindings.xml: falta el atajo {n} (la tecla que cada jugador le puso se perdería)"
                for n in ATAJOS_FIJOS if n not in nombres]
    return errores


def revisar_botones(dist: pathlib.Path) -> None:
    # Una tecla CLICK solo sirve si algún archivo de Alfa crea ese botón (con su nombre).
    codigo = "".join(leer(f) for f in dist.rglob("*.lua") if f.parts[len(dist.parts)] in ("Alfa", "Alfa_Comodidades", "Alfa_Rutas", "Alfa_Bolsas", "Alfa_Nucleo", "Alfa_Mundo"))
    for n in ATAJOS_FIJOS:
        m = re.match(r"CLICK (\w+):", n)
        if m and f'"{m.group(1)}"' not in codigo:
            print(f"AVISO: ningún archivo crea {m.group(1)}: su tecla ({n}) no hace nada")


def armar(cfg: dict, dist: pathlib.Path) -> int:
    """motor/ (el addon Alfa), marca/, src/ y los paquetes de datos propios."""
    if dist.exists():
        shutil.rmtree(dist)
    dist.mkdir(parents=True)
    motor = RAIZ / "motor"
    copiados = 0
    for origen in sorted(motor.rglob("*")):
        if not origen.is_file():
            continue
        destino = dist / origen.relative_to(motor)
        destino.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(origen, destino)
        copiados += 1
    marca = RAIZ / "marca"
    if marca.is_dir():
        for origen in marca.rglob("*"):
            # 1.7.0 (A2/A3): la letra y los fondos de los carteles (marca/letras, marca/fondos) no viajan en el addon
            if origen.is_file() and origen.relative_to(marca).parts[0] not in ("letras", "fondos"):
                destino = dist / origen.relative_to(marca)
                destino.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(origen, destino)
    alfa = dist / "Alfa"
    shutil.copy2(RAIZ / "LICENSE", alfa / "LICENSE")
    web = cfg["urls"]["issues"].rsplit("/issues", 1)[0]
    (alfa / "README.txt").write_text(_README.format(version=cfg["version"], web=web, discord=cfg["urls"]["discord"]),
                                     encoding="utf-8", newline="\r\n")
    errores = toc_propio(cfg, dist)
    if errores:
        print("EL ADDON ALFA NO SE PUEDE ARMAR ASÍ:")
        for e in errores:
            print("  -", e)
        return 1
    propios, cambiadas, revisadas, limpiadas = modulos_y_textos(dist, cfg)
    revisar_botones(dist)
    viejas = sorted(p.name for p in dist.iterdir() if p.is_dir() and CARPETAS_VIEJAS.match(p.name))
    if viejas:
        print("CARPETAS DE ANTES DE LA 1.5.0 EN EL BUILD (no deben salir):", ", ".join(viejas))
        return 1
    (dist / "NOTICE-ALFA.txt").write_text(_NOTICE.format(version=cfg["version"], repo=cfg["urls"]["repo"]),
                                          encoding="utf-8")
    idiomas = sorted(p.name for p in dist.iterdir() if p.name.startswith("Alfa_Textos_"))
    print(f"OK {dist.name}/: {copiados} archivos propios del addon Alfa, {propios} modulos propios, "
          f"{len(idiomas)} paquetes de idioma, idioma elegible en {cambiadas} archivos, "
          f"orillas limpias en {limpiadas} de {revisadas} texturas; ningún archivo de upstream/ ni parche")
    return 0


def modulos_y_textos(dist: pathlib.Path, cfg: dict) -> tuple:
    """Los módulos de src/, vendor/, las orillas de las texturas, los textos de cada
    idioma, el inglés a pedido y el idioma elegible.
    -> (módulos, archivos con idioma elegible, texturas revisadas, limpiadas)"""
    propios = 0
    src = RAIZ / "src"
    if src.is_dir():
        for carpeta in sorted(p for p in src.iterdir() if p.is_dir()):
            shutil.copytree(carpeta, dist / carpeta.name)
            for toc in (dist / carpeta.name).glob("*.toc"):
                escribir(toc, ajustar_toc(leer(toc), cfg, False))  # version unica
            propios += 1

    # Carga ligera (1.2.8): la base de nodos de Recoleccion (datos de GatherLite,
    # src/ los guarda tal cual) va al juego compacta: cada zona un texto
    # "x,y,..." en lugar de una lista de numeros, y Nodos.lua lo lee la primera
    # vez que esa zona hace falta. Los mismos numeros, menos memoria al entrar.
    base_rec = dist / "Alfa_Recoleccion" / "Base.lua"
    if base_rec.exists():
        texto = leer(base_rec)
        compacto = re.sub(r"(\[\d+\]\s*=\s*)\{([-0-9.,\s]*)\}",
                          lambda m: m.group(1) + '"' + ",".join(re.findall(r"-?[0-9.]+", m.group(2))) + '"', texto)
        escribir(base_rec, compacto)

    # Archivos de terceros que usan los modulos (vendor/<Modulo>/...), con su
    # licencia al lado: por ejemplo, las texturas de detalle de Mundo (MIT, ver
    # su VENDOR.md).
    vendor = RAIZ / "vendor"
    if vendor.is_dir():
        for origen in vendor.rglob("*"):
            if origen.is_file():
                destino = dist / origen.relative_to(vendor)
                if not destino.parts[len(dist.parts)] in {p.name for p in dist.iterdir()}:
                    print(f"AVISO: vendor/{origen.relative_to(vendor)} no tiene modulo en dist/")
                destino.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(origen, destino)

    # Orillas limpias en los iconos (tools/sangrado.py): sin borde negro al
    # escalar o tenir, en el mapa y en la interfaz. 1.1.8.
    import sangrado
    revisadas = limpiadas = 0
    for sub in ("Map", "Nav", "UI"):
        carpeta = dist / "Alfa" / "Media" / sub
        if carpeta.is_dir():
            r, c = sangrado.aplicar(carpeta)
            revisadas, limpiadas = revisadas + r, limpiadas + c

    # Los textos de los módulos en cada idioma: cada uno a su paquete a pedido,
    # Alfa_Textos_<idioma> (paquetes_de_idioma): al entrar solo se lee el tuyo.
    idiomas = dist / "Alfa_Nucleo" / "Idiomas"
    if idiomas.is_dir():
        paquetes_de_idioma(dist, cfg, idiomas)

    # 1.5.0 (O19): el inglés de los módulos (M.EN), a un paquete a pedido que
    # solo se carga cuando Alfa no está en español (tools/ingles.py).
    import ingles
    ingles.aplicar(dist, cfg)

    # El idioma de Alfa puede no ser el del juego (src/Alfa_Idioma): toda
    # pregunta por el idioma pasa por AlfaIdioma, y sin ese addon, por el juego.
    cambiadas = 0
    for lua in dist.rglob("*.lua"):
        if lua.parts[len(dist.parts)] == "Alfa_Idioma":
            continue
        texto = leer(lua)
        if "GetLocale()" in texto:
            escribir(lua, texto.replace("GetLocale()", "(AlfaIdioma or GetLocale)()"))
            cambiadas += 1
    return propios, cambiadas, revisadas, limpiadas


def main() -> int:
    cfg = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))
    dist = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
    return armar(cfg, dist)


if __name__ == "__main__":
    sys.exit(main())

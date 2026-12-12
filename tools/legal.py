"""Lo legal de Alfa, revisado solo (1.4.2; ampliado en la 1.4.3, docs/LEGAL.md).

Uso:  python -I tools/legal.py              revisa todo (después de tools/build.py; ALFA_DIST elige otra carpeta)
      python -I tools/legal.py --huellas    vuelve a anotar las huellas de lo de terceros (tools/huellas.json)
      python -I tools/legal.py --creditos   vuelve a escribir CREDITOS.md desde la página del juego

Revisa:
  1. Que cada aviso de licencia de lo de terceros viaje en el paquete (MIT y GPL
     lo exigen) y que «Acerca de» > Créditos y licencias nombre a cada uno.
  2. (1.4.3, mejora 91) Que el código (`src/`, `motor/`) no nombre otros addons
     ni sitios de datos fuera de lo declarado: detectar un addon para convivir
     con él, sus créditos y sus licencias (lista `PERMITIDOS`). Un sitio de datos
     (Wowhead, warcraft.wiki.gg, Icy Veins...) no se permite en ningún lado:
     regla 3 de docs/LEGAL.md. Una dirección web que no es de Alfa, tampoco.
  3. (1.4.3, mejora 92) Que los archivos de terceros con licencia (vendor/, la
     las bases de VMaNGOS y CMaNGOS, los LICENSE-*) sigan como
     se revisaron: su huella sha256 está en tools/huellas.json. Si alguien los
     cambia (o se quita su aviso), esto falla hasta revisar y correr --huellas.
  4. (1.4.3, mejora 93) Que CREDITOS.md (la página pública en GitHub) diga lo
     mismo que la del juego: se arma de motor/Alfa/UI/Options.lua y su inglés.
  5. (1.4.3, mejora 94) Que LICENSE-DATA.txt (raíz) diga de dónde sale cada
     tabla del Codex que va en el paquete.
  6. (1.5.0, oleada 3) Alfa se arma sin Polestar: Polestar se nombra (y su GPL viaja) solo
     si algo vuelve a DERIVADOS_POLESTAR; la historia (HISTORIA_POLESTAR) se pide siempre;
     lo que ya no viaja y la página de créditos sigue nombrando sale como «LEGAL AVISO».
  7. (1.5.0, oleada 3, E) Que las texturas que eran de Polestar (Media/Map, Nav,
     UI) sean las propias de tools/texturas_alfa.py: en motor/ y en el build, y
     ninguna igual pixel por pixel a una de Polestar (docs/LEGAL.md).
  8. (1.7.0, A2/A3/A6) Que los carteles usen solo lo propio: cada letra de
     marca/letras/ con su licencia OFL y su crédito en docs/LEGAL.md; cada fondo
     de marca/fondos/ con su captura de origen (una captura propia del juego) y
     su revisión a mano en fondos.json; la sección «Los carteles» de
     docs/LEGAL.md con el aviso de marcas; y que nada de eso viaje en el addon.
"""
import fnmatch
import hashlib
import json
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
HUELLAS = RAIZ / "tools" / "huellas.json"
CREDITOS_MD = RAIZ / "CREDITOS.md"


# -- 1.5.8 (senderos): los paquetes del mapa a pie de los dos continentes (sus franjas, del índice que escribe
# tools/senderos.py, y su grafo de puertas): llevan la licencia de CMaNGOS.
def _senderos_continentes() -> list:
    import re
    indice = RAIZ / "motor" / "Alfa" / "Viaje" / "SenderosPartes.lua"
    if not indice.is_file():
        return []
    texto = indice.read_text(encoding="utf-8")
    out = []
    for mapa, cuerpo in re.findall(r"\[(\d+)\] = \{(.*?)\},\n", texto):
        if mapa in ("0", "1"):
            out += re.findall(r'\{ "(\w+)", \d+, \d+ \}', cuerpo)
    m = re.search(r"AlfaSenderos\.PUERTAS = \{([^}]*)\}", texto)
    out += [p for mapa, p in re.findall(r'\[(\d+)\] = "(\w+)"', m.group(1) if m else "") if mapa in ("0", "1")]
    return out


SENDEROS_CONTINENTES = _senderos_continentes()

# (archivo en el build, de qué es)
AVISOS = [
    ("Alfa/LICENSE", "Alfa y Polestar (GPL-3.0)"),
    # 1.5.0 (paquete 5): Recolección y su base de nodos, propias (VMaNGOS y CMaNGOS); fuera GatherLite.
    ("Alfa_Recoleccion/LICENSE-VMaNGOS.txt", "el índice de nodos de Recolección: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Recoleccion/LICENSE-CMaNGOS.md", "el índice de nodos de Recolección: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Recoleccion/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (Recolección)"),
    ("Alfa_Recoleccion_Nodos/LICENSE-VMaNGOS.txt", "la base de nodos de Alfa: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Recoleccion_Nodos/LICENSE-CMaNGOS.md", "la base de nodos de Alfa: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Recoleccion_Nodos/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (nodos)"),
    ("Alfa_Datos/LICENSE-VMaNGOS.txt", "los datos propios de Alfa: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Datos/LICENSE-CMaNGOS.md", "los datos propios de Alfa: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Datos/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard"),
    # 1.5.0 (paquete 3): el catálogo de objetos, de las mismas bases.
    ("Alfa_Datos_Objetos/LICENSE-VMaNGOS.txt", "el catálogo de objetos de Alfa: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Datos_Objetos/LICENSE-CMaNGOS.md", "el catálogo de objetos de Alfa: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Datos_Objetos/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (objetos)"),
    # 1.7.0 (D1): el botín de cada criatura (tools/botin.py), de las mismas bases.
    ("Alfa_Datos_Botin/LICENSE-VMaNGOS.txt", "el botín de cada criatura: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Datos_Botin/LICENSE-CMaNGOS.md", "el botín de cada criatura: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Datos_Botin/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (botín)"),
    # 1.7.2 (28 y 29): qué objetos son de prueba y de qué otra forma se consiguen (tools/objetos_prueba.py), solo números.
    ("Alfa_Enciclopedia/LICENSE-VMaNGOS.txt", "los objetos de prueba y las otras formas de la Enciclopedia: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Enciclopedia/LICENSE-CMaNGOS.md", "los objetos de prueba y las otras formas de la Enciclopedia: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Enciclopedia/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (Enciclopedia)"),
    ("Alfa_Viajes/LICENSE-VMaNGOS.txt", "la red de viaje propia de Alfa: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Viajes/LICENSE-CMaNGOS.md", "la red de viaje propia de Alfa: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Viajes/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (viajes)"),
    # 1.5.0 (Senderos, el mapa a pie propio): del terreno del juego instalado; los elevadores, de VMaNGOS.
    ("Alfa_Senderos_Este/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Reinos del Este): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    # 1.5.7 (navegación, H1): Senderos por franjas; cada franja lleva la licencia de VMaNGOS (los elevadores).
    ("Alfa_Senderos_Este_2/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Reinos del Este, parte 2): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Este_3/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Reinos del Este, parte 3): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Este_4/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Reinos del Este, parte 4): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor_2/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor, parte 2): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor_3/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor, parte 3): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor_4/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor, parte 4): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor_5/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor, parte 5): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    # -- 1.5.8 (senderos): el grafo de puertas de cada continente (sus elevadores, de VMaNGOS) y, en cada paquete del
    # mapa a pie de los continentes, CMaNGOS: qué zonas no se pisan (posiciones de PNJ y objetos de VMaNGOS y
    # CMaNGOS) y dónde no cuenta la pendiente (los caminos de los bots de CMaNGOS) salen de ahí (no viaja ninguna).
    ("Alfa_Senderos_Este_Puertas/LICENSE-VMaNGOS.txt", "el grafo de puertas del mapa a pie (Reinos del Este): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa_Senderos_Kalimdor_Puertas/LICENSE-VMaNGOS.txt", "el grafo de puertas del mapa a pie (Kalimdor): los elevadores, de VMaNGOS (GPL-2.0 o posterior)"),
    *[(f"{p}/LICENSE-CMaNGOS.md", f"el mapa a pie de Alfa ({p}): zonas que no se pisan y pendiente, con CMaNGOS Classic-DB (GPL-3.0)")
      for p in SENDEROS_CONTINENTES],
    # 1.5.0 (paquete 5): Mundo sin OpenMap; sus servicios, de VMaNGOS.
    ("Alfa_Mundo/LICENSE-VMaNGOS.txt", "los servicios del mapa de Alfa: VMaNGOS (GPL-2.0 o posterior)"),
    # 1.5.0 (el mapa como en la 1.4.6, pedido de Toxic): el terreno volvió; su tabla de mosaicos
    # (solo números: los fileID de los mosaicos del minimapa del cliente) es de TerrainWorldMap.
    ("Alfa_Mundo/LICENSE-TerrainWorldMap.txt", "la tabla de mosaicos del terreno del mapa: TerrainWorldMap, de Dramacydal (MIT)"),
    ("Alfa_Mundo/LICENSE-CMaNGOS.md", "el mapa de Alfa: CMaNGOS Classic-DB (GPL-3.0)"),
    ("Alfa_Mundo/COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard (mapa)"),
    ("Alfa_Manada/LICENSE-OpenMap.txt", "la lógica de OpenMap en el mapa de la manada (MIT)"),
    # (1.5.0, oleada 3: Alfa_Builds ya no trae nada de Polestar: su código y su orden de talentos son de Alfa;
    # los hechizos, rangos y ramas de sus talentos salen de VMaNGOS, tools/talentos.py)
    ("Alfa_Builds/LICENSE-VMaNGOS.txt", "los talentos de los builds: VMaNGOS (GPL-2.0 o posterior)"),
    ("Alfa/Media/Fonts/Inter-OFL.txt", "la letra Inter (OFL)"),
    ("Alfa/Media/Fonts/FiraSans-OFL.txt", "la letra Fira Sans (OFL)"),
    ("Alfa/Media/Fonts/OpenSans-OFL.txt", "la letra Open Sans (OFL)"),
]
# 1.5.0 (oleada 2): las guías de subir de nivel propias (tools/guias.py), de los mismos datos:
# el catálogo y un paquete de pasos por facción y tramo, cada uno con sus avisos.
GUIAS = ["Alfa_Guias"] + [f"Alfa_Guias_{f}_{t}" for f in ("Alianza", "Horda") for t in (1, 2, 3)]
AVISOS += [(f"{p}/{lic}", f"las guías de Alfa ({p}): {que}") for p in GUIAS for lic, que in (
    ("LICENSE-VMaNGOS.txt", "VMaNGOS (GPL-2.0 o posterior)"), ("LICENSE-CMaNGOS.md", "CMaNGOS Classic-DB (GPL-3.0)"),
    ("COPYRIGHT-CMaNGOS.md", "el aviso de CMaNGOS sobre el material de Blizzard"))]
# Lo que debe nombrar la página de créditos (motor/Alfa/UI/Options.lua, ya en el build): las bases
# de datos, las letras y la historia con Polestar (abajo); OpenMap mientras Alfa_Manada traiga su aviso
# y TerrainWorldMap mientras Alfa_Mundo traiga el suyo (requeridos()).
# Shortest Path Forever, QuestieDB, pfQuest y GatherLite ya no viajan desde la 1.5.0; TerrainWorldMap
# volvió en la 1.5.0 con el terreno (su tabla de mosaicos, MIT): se pide mientras viaje su aviso.
CREDITOS_SIN_POLESTAR = ["VMaNGOS", "CMaNGOS Classic-DB", "SIL Open Font License"]
# 1.5.0 (oleada 3, decisión del coordinador): la historia de Alfa con Polestar se dice siempre, con
# estas palabras (la página «Créditos y licencias» y CREDITOS.md): que no desaparezca sin avisar.
HISTORIA_POLESTAR = ("Alfa nació en 2026 sobre Polestar (GPL-3.0, The Polestar authors). Desde la 1.5.0 todo el código, "
                     "los datos y el arte de Alfa son propios; gracias a Polestar por el punto de partida.")
SOLO_CON_POLESTAR = ["Shortest Path Forever", "QuestieDB", "pfQuest", "GatherLite"]
# Lo que todavía viaja y viene de Polestar (GPL-3.0): su crédito y su GPL se quedan
# mientras esta lista no esté vacía. Quien reescriba uno de cero (sin copiar) lo quita de
# aquí; con la lista vacía el crédito pasa a «Alfa nació sobre Polestar» (docs/LEGAL.md).
DERIVADOS_POLESTAR = [
    # 1.5.0 (oleada 3): vacía. A, B y F reescribieron lo último que venía de Polestar (MinimapButton,
    # Alerts, Arrow, PartyChat, Toast, GameMenu, Options y los builds); tools/parecido.py: ningún
    # tramo de 8 líneas ni función igual (el coordinador lo revisó). Si algo vuelve a venir de
    # Polestar, va aquí con su porqué, y su crédito y su GPL vuelven a ser obligatorios.
]

# --- 2. Nombres de otros addons y sitios de datos ---------------------------
# Otros addons (nombre exacto, como palabra). «Details» solo con «!» porque también
# es una palabra en inglés (quien lo detecta ya está en PERMITIDOS); «Attune» no: también
# es una función del motor (Dungeons.Attune).
ADDONS = ["Questie", "QuestieDB", "pfQuest", "TomTom", "Baganator", "Bagnon", "AdiBags", "ArkInventory",
          "Auctionator", "TradeSkillMaster", "DBM", "BigWigs", "Recount", "Skada", "Leatrix", "Leatrix_Plus",
          "Leatrix_Maps", "Pawn", "BetterFishing", "Mastercraft", "ElvUI", "WeakAuras", "GatherLite", "GatherMate",
          "GatherMate2", "HandyNotes", "OpenMap", "TerrainWorldMap", "Zygor", "RestedXP", "Guidelime", "OmniCC",
          "Bartender4", "Dominos", "Plater", "ForeverDungeonJournal", "GearQuestForever", "ForeverLevelingBiS",
          "Shortest Path Forever", "BugSack", "BugGrabber", "VuhDo", "Grid2", "HealBot"]
PATRON_ADDON = re.compile(
    r"(?<![\w])(" + "|".join(sorted(map(re.escape, ADDONS), key=len, reverse=True)) + r")(?![\w])"
    r"|\b(Details!)|(?i:\b(dbm|bigwigs|omnicc|recount|skada|tomtom|questie|baganator|bagnon|auctionator)\b)")
# Sitios de datos de terceros: nunca (regla 3 de docs/LEGAL.md).
SITIOS = re.compile(r"(?i)\b(wowhead|wowpedia|warcraft\.wiki(?:\.gg)?|icy[\s-]?veins|thottbot|allakhazam|wago\.tools"
                    r"|classicdb|evowow|wowdb|mmo-champion|wowtbc\.gg|method\.gg)\b")
# Direcciones web: solo las de Alfa (código, descarga, Discord, los formularios del reporte).
URL = re.compile(r"(?i)\bhttps?://([a-z0-9.-]+)")
HOSTS_PERMITIDOS = {"github.com", "www.github.com", "curseforge.com", "www.curseforge.com", "discord.gg",
                    "discord.com", "docs.google.com", "forms.gle", "paypal.com", "www.paypal.com"}
# Polestar es la base del motor (GPL-3.0, con crédito): puede salir en cualquier lado.
# Archivo (glob, desde la raíz) -> nombres que puede decir (o "*" = cualquier addon) y por qué.
PERMITIDOS = [
    ("src/Alfa_Bienvenida/Diagnostico.lua", "*", "detecta los addons que chocan con Alfa para convivir con ellos"),
    ("src/Alfa_Bienvenida/Textos.lua", {"TomTom"}, "el texto del diagnóstico sobre TomTom"),
    ("src/Alfa_Bolsas/Compat.lua", {"Baganator", "Bagnon", "AdiBags", "ArkInventory"}, "compatibilidad de bolsas declarada"),
    ("src/Alfa_Pesca/Compat.lua", {"BetterFishing"}, "compatibilidad de pesca declarada"),
    ("src/Alfa_Combate/Ventana.lua", {"Details", "Recount", "Skada"}, "si hay otro medidor, el de Alfa no sale"),
    ("src/Alfa_Combate/Pagina.lua", {"Details", "Recount", "Skada", "DBM", "BigWigs", "dbm", "bigwigs", "recount", "skada"}, "palabras de búsqueda de los ajustes"),
    ("src/Alfa_Comodidades/Pagina.lua", {"OmniCC", "omnicc"}, "palabras de búsqueda de los ajustes"),
    ("src/Alfa_Nucleo/Errores.lua", {"BugSack", "BugGrabber"}, "convive con BugSack: los errores siguen llegándole"),
    ("motor/Alfa/Viaje/Viaje.lua", {"TomTom"}, "convive con TomTom: su punto se mueve con el de Alfa"),
    ("src/Alfa_Nucleo/Informe.lua", {"BugSack", "Details", "WeakAuras"}, "el informe técnico lista los otros addons cargados"),
    ("src/Alfa_Builds/Pesos.lua", {"Pawn"}, "lee el formato de texto de escalas «( Pawn: v1 ...)» para importar"),
    ("src/Alfa_Comodidades/Mejoras.lua", {"Pawn"}, "convive con Pawn: con gear.hideForPawn las flechas de las bolsas son suyas"),
    # 1.5.6 (equipo 7): el ajuste gear.hideForPawn ya sale en Ajustes > Misiones > Recompensas y equipo.
    ("src/Alfa_Comodidades/Opciones.lua", {"Pawn"}, "el ajuste para convivir con Pawn (gear.hideForPawn: sus flechas en las bolsas)"),
    ("src/Alfa_Comodidades/Textos.lua", {"Pawn"}, "el inglés del ajuste para convivir con Pawn (gear.hideForPawn)"),
    # (1.5.0, paquete 5: Mundo, Recolección, la flecha y los avisos de transporte ya no nombran a nadie)
    ("src/Alfa_Manada/*.lua", {"OpenMap"}, "crédito: la lógica del mapa (MIT)"),
    # 1.5.0: el terreno volvió; su tabla de mosaicos y el lienzo que la usa nombran de dónde sale.
    ("src/Alfa_Mundo/TerrenoDatos.lua", {"TerrainWorldMap"}, "crédito: la tabla de mosaicos del terreno (MIT)"),
    ("src/Alfa_Mundo/Lienzo.lua", {"TerrainWorldMap"}, "crédito: de dónde sale la tabla de mosaicos del terreno (MIT)"),
    ("src/Alfa_Rutas/Oficios*.lua", {"GatherLite"}, "comentarios viejos que nombran la base de antes (paquete de Rutas)"),
    ("motor/Alfa/UI/Options.lua", "*", "«Créditos y licencias» y la opción de la flecha de TomTom"),
    ("motor/Alfa/Interfaz/Textos.lua", "*", "el inglés de «Créditos y licencias» y de la importación de escalas de Pawn"),
    ("motor/Alfa/Maps/MinimapButton.lua", {"Leatrix"}, "convive con el minimapa de Leatrix Plus"),
    # 1.5.0 (oleada 3): el inglés de Options.lua pasó a TextosAjustes.lua (agente A), y los
    # valores de fábrica de la navegación propia nombran la flecha de TomTom (convivir con ella).
    ("motor/Alfa/Interfaz/TextosAjustes.lua", "*", "el inglés de «Créditos y licencias» y de la opción de la flecha de TomTom"),
    ("motor/Alfa/Viaje/Fabrica.lua", {"TomTom", "tomtom"}, "los ajustes de convivir con la flecha de TomTom (nav.*TomTom)"),
    ("motor/Alfa/Viaje/Comando.lua", {"TomTom", "tomtom"}, "/alfa way acepta el formato de TomTom (convivir con él)"),
    # 1.5.0 (serie de pruebas): «Copiar a TomTom» y «Usar la flecha de TomTom», con su API pública (escrito desde cero).
    ("motor/Alfa/Viaje/Puentes.lua", {"TomTom", "tomtom"}, "copiar el destino a TomTom y usar su flecha (su API pública, convivir con él)"),
    # Las traducciones repiten los textos de arriba (créditos, TomTom, Pawn).
    ("src/Alfa_Nucleo/Idiomas/*.lua", {"Polestar", "Shortest Path Forever", "pfQuest", "GatherLite", "OpenMap", "TerrainWorldMap",
                                        "QuestieDB", "Questie", "questie", "ForeverLevelingBiS", "TomTom", "tomtom", "Pawn"},
     "traducciones de «Créditos y licencias» y de los textos de arriba"),
]

# --- 3. Huellas de lo de terceros -------------------------------------------
# (glob desde la raíz, aviso que debe estar al lado, de qué es)
TERCEROS = [
    ("src/Alfa_Recoleccion/BaseIndice.lua", "src/Alfa_Recoleccion/LICENSE-VMaNGOS.txt", "índice de nodos de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Recoleccion/BaseIndice.lua", "src/Alfa_Recoleccion/LICENSE-CMaNGOS.md", "índice de nodos de Alfa desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Recoleccion_Nodos/*.lua", "src/Alfa_Recoleccion_Nodos/LICENSE-VMaNGOS.txt", "base de nodos de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Recoleccion_Nodos/*.lua", "src/Alfa_Recoleccion_Nodos/LICENSE-CMaNGOS.md", "base de nodos de Alfa desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Mundo/ServiciosDatos.lua", "src/Alfa_Mundo/LICENSE-VMaNGOS.txt", "servicios del mapa de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Mundo/NivelesDatos.lua", "src/Alfa_Mundo/LICENSE-VMaNGOS.txt", "niveles de zona de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Mundo/NivelesDatos.lua", "src/Alfa_Mundo/LICENSE-CMaNGOS.md", "niveles de zona de Alfa desde CMaNGOS (GPL-3.0)"),
    # 1.5.0: la tabla de mosaicos del terreno (TerrainWorldMap, MIT; tools/terreno.py la revisa)
    ("src/Alfa_Mundo/TerrenoDatos.lua", "src/Alfa_Mundo/LICENSE-TerrainWorldMap.txt", "tabla de mosaicos del terreno desde TerrainWorldMap (MIT)"),
    ("src/Alfa_Datos/*.lua", "src/Alfa_Datos/LICENSE-CMaNGOS.md", "datos propios de Alfa desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Datos/*.lua", "src/Alfa_Datos/LICENSE-VMaNGOS.txt", "datos propios de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Datos_Objetos/*.lua", "src/Alfa_Datos_Objetos/LICENSE-CMaNGOS.md", "catálogo de objetos de Alfa desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Datos_Objetos/*.lua", "src/Alfa_Datos_Objetos/LICENSE-VMaNGOS.txt", "catálogo de objetos de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Datos_Botin/*.lua", "src/Alfa_Datos_Botin/LICENSE-CMaNGOS.md", "botín de cada criatura desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Datos_Botin/*.lua", "src/Alfa_Datos_Botin/LICENSE-VMaNGOS.txt", "botín de cada criatura desde VMaNGOS (GPL-2.0 o posterior)"),
    *[(f"src/Alfa_Enciclopedia/{a}.lua", f"src/Alfa_Enciclopedia/{lic}", f"{que} desde {base}")
      for a, que in (("ObjetosPrueba", "objetos de prueba de la Enciclopedia"), ("OtrasFormas", "otras formas de conseguir un objeto"))
      for lic, base in (("LICENSE-CMaNGOS.md", "CMaNGOS (GPL-3.0)"), ("LICENSE-VMaNGOS.txt", "VMaNGOS (GPL-2.0 o posterior)"))],
    ("src/Alfa_Viajes/*.lua", "src/Alfa_Viajes/LICENSE-CMaNGOS.md", "red de viaje propia de Alfa desde CMaNGOS (GPL-3.0)"),
    ("src/Alfa_Viajes/*.lua", "src/Alfa_Viajes/LICENSE-VMaNGOS.txt", "red de viaje propia de Alfa desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Este/*.lua", "src/Alfa_Senderos_Este/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa: elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor/*.lua", "src/Alfa_Senderos_Kalimdor/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa: elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    # 1.5.7 (navegación, H1): las franjas de Senderos (cada una con su licencia de VMaNGOS).
    ("src/Alfa_Senderos_Este_2/*.lua", "src/Alfa_Senderos_Este_2/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Reinos del Este, parte 2): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Este_3/*.lua", "src/Alfa_Senderos_Este_3/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Reinos del Este, parte 3): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Este_4/*.lua", "src/Alfa_Senderos_Este_4/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Reinos del Este, parte 4): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor_2/*.lua", "src/Alfa_Senderos_Kalimdor_2/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Kalimdor, parte 2): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor_3/*.lua", "src/Alfa_Senderos_Kalimdor_3/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Kalimdor, parte 3): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor_4/*.lua", "src/Alfa_Senderos_Kalimdor_4/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Kalimdor, parte 4): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor_5/*.lua", "src/Alfa_Senderos_Kalimdor_5/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa (Kalimdor, parte 5): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    # -- 1.5.8 (senderos): el grafo de puertas y CMaNGOS en los paquetes del mapa a pie de los continentes.
    ("src/Alfa_Senderos_Este_Puertas/*.lua", "src/Alfa_Senderos_Este_Puertas/LICENSE-VMaNGOS.txt", "grafo de puertas del mapa a pie (Reinos del Este): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/Alfa_Senderos_Kalimdor_Puertas/*.lua", "src/Alfa_Senderos_Kalimdor_Puertas/LICENSE-VMaNGOS.txt", "grafo de puertas del mapa a pie (Kalimdor): elevadores desde VMaNGOS (GPL-2.0 o posterior)"),
    *[(f"src/{p}/*.lua", f"src/{p}/LICENSE-CMaNGOS.md", f"mapa a pie de Alfa ({p}): zonas que no se pisan y pendiente con CMaNGOS Classic-DB (GPL-3.0)")
      for p in SENDEROS_CONTINENTES],

    # 1.5.0 (oleada 2): las guías propias (tools/guias.py)
    *[(f"src/{p}/*.lua", f"src/{p}/{lic}", f"guías de Alfa ({p}) desde {base}")
      for p in GUIAS for lic, base in (("LICENSE-CMaNGOS.md", "CMaNGOS (GPL-3.0)"), ("LICENSE-VMaNGOS.txt", "VMaNGOS (GPL-2.0 o posterior)"))],
    # 1.5.0 (oleada 3): las letras (SIL OFL 1.1), ya en motor/ y no en upstream/
    ("motor/Alfa/Media/Fonts/Inter-*.ttf", "motor/Alfa/Media/Fonts/Inter-OFL.txt", "la letra Inter (OFL)"),
    ("motor/Alfa/Media/Fonts/FiraSans-*.ttf", "motor/Alfa/Media/Fonts/FiraSans-OFL.txt", "la letra Fira Sans (OFL)"),
    ("motor/Alfa/Media/Fonts/OpenSans-*.ttf", "motor/Alfa/Media/Fonts/OpenSans-OFL.txt", "la letra Open Sans (OFL)"),
    ("motor/Alfa/Media/Fonts/*-OFL.txt", None, "las licencias de las letras"),
    ("src/Alfa_Builds/Builds/*.lua", "src/Alfa_Builds/LICENSE-VMaNGOS.txt", "talentos de los builds desde VMaNGOS (GPL-2.0 o posterior)"),
    ("src/**/LICENSE-*.txt", None, "avisos de licencia de terceros"),
    ("LICENSE", None, "la GPL-3.0 de Alfa"),
]


def _archivos(patron: str) -> list:
    if patron.endswith("/**"):
        base = RAIZ / patron[:-3]
        return sorted(p for p in base.rglob("*") if p.is_file()) if base.is_dir() else []
    return sorted(p for p in RAIZ.glob(patron) if p.is_file())


def huellas_actuales() -> dict:
    out = {}
    for patron, _, _ in TERCEROS:
        for p in _archivos(patron):
            out[p.relative_to(RAIZ).as_posix()] = hashlib.sha256(p.read_bytes()).hexdigest()
    return dict(sorted(out.items()))


def revisar_huellas() -> list:
    faltan = []
    for patron, aviso, que in TERCEROS:
        if aviso and _archivos(patron) and not (RAIZ / aviso).exists():
            faltan.append(f"falta {aviso}: {que} no puede viajar sin su aviso")
        if not _archivos(patron):
            faltan.append(f"no encontré {patron} ({que}); si se quitó a propósito, quitarlo de TERCEROS en tools/legal.py")
    try:
        guardadas = json.loads(HUELLAS.read_text(encoding="utf-8")).get("archivos", {})
    except (OSError, ValueError):
        return faltan + ["falta tools/huellas.json (python -I tools/legal.py --huellas)"]
    ahora = huellas_actuales()
    for ruta in sorted(set(guardadas) | set(ahora)):
        if ruta not in ahora:
            faltan.append(f"huella: {ruta} ya no está (si se quitó a propósito: python -I tools/legal.py --huellas)")
        elif ruta not in guardadas:
            faltan.append(f"huella: {ruta} es nuevo de terceros: revisar su licencia y correr python -I tools/legal.py --huellas")
        elif guardadas[ruta] != ahora[ruta]:
            faltan.append(f"huella: {ruta} cambió desde que se revisó: confirmar que conserva su aviso y correr python -I tools/legal.py --huellas")
    return faltan


def anotar_huellas() -> int:
    datos = {"_leeme": "Huellas sha256 de los archivos de terceros con licencia (tools/legal.py, docs/LEGAL.md). "
                       "Si uno cambia, revisar que conserva su aviso y volver a anotar con: python -I tools/legal.py --huellas",
             "archivos": huellas_actuales()}
    tmp = HUELLAS.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(datos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    os.replace(tmp, HUELLAS)
    print(f"HUELLAS: {len(datos['archivos'])} archivos de terceros anotados en {HUELLAS.relative_to(RAIZ)}")
    return 0


# --- 2. El escaneo -----------------------------------------------------------
def _permitidos(rel: str) -> tuple:
    nombres, todos = set(), False
    for patron, que, _ in PERMITIDOS:
        if fnmatch.fnmatch(rel, patron):
            if que == "*":
                todos = True
            else:
                nombres |= set(que)
    return todos, nombres


def revisar_nombres() -> list:
    problemas = []
    for base in ("src", "motor"):
        for ruta in sorted((RAIZ / base).rglob("*")):
            if ruta.suffix.lower() not in (".lua", ".xml", ".toc") or not ruta.is_file():
                continue
            rel = ruta.relative_to(RAIZ).as_posix()
            todos, nombres = _permitidos(rel)
            vistos = set()
            for n, linea in enumerate(ruta.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                for m in SITIOS.finditer(linea):
                    clave = ("sitio", m.group(1).lower())
                    if clave not in vistos:
                        vistos.add(clave)
                        problemas.append(f"{rel}:{n} nombra el sitio de datos «{m.group(1)}» (regla 3: ningún dato de sitios web)")
                for m in URL.finditer(linea):
                    host = m.group(1).lower()
                    if host not in HOSTS_PERMITIDOS and not host.endswith(".blizzard.com") and ("url", host) not in vistos:
                        vistos.add(("url", host))
                        problemas.append(f"{rel}:{n} tiene la dirección {host} (solo van las de Alfa: {', '.join(sorted(HOSTS_PERMITIDOS))})")
                if todos:
                    continue
                for m in PATRON_ADDON.finditer(linea):
                    nombre = next(g for g in m.groups() if g)
                    if nombre in nombres or ("addon", nombre) in vistos:
                        continue
                    vistos.add(("addon", nombre))
                    problemas.append(f"{rel}:{n} nombra el addon «{nombre}» fuera de lo declarado "
                                     "(detectarlo para convivir o darle crédito: anotarlo en PERMITIDOS de tools/legal.py)")
    return problemas


# --- 4. CREDITOS.md ------------------------------------------------------------
def _textos_creditos() -> list:
    """Los textos de «Créditos y licencias», en orden, como los arma Options.lua."""
    fuente = (RAIZ / "motor" / "Alfa" / "UI" / "Options.lua").read_text(encoding="utf-8", errors="replace")
    # 1.5.0 (oleada 3): A reescribió Options.lua («bloque» en vez de «block»; lo que sigue ya no es maintH).
    i = fuente.find('bloque(T("Créditos y licencias")')
    if i < 0:
        i = fuente.find('block(T("Créditos y licencias")')
    if i < 0:
        return []
    fin = min((f for f in (fuente.find("local maintH", i), fuente.find("local mantenimiento", i)) if f > 0), default=-1)
    trozo = fuente[i:fin if fin > 0 else i + 6000]
    return [m.group(1).replace('\\"', '"') for m in re.finditer(r'T\("((?:[^"\\]|\\.)*)"\)', trozo)]


def _ingles() -> dict:
    # 1.5.0 (oleada 3): el inglés de Options.lua puede estar en cualquier Interfaz/Textos*.lua
    # (TextosAjustes.lua, del agente A); Textos.lua va al final y manda si se repite.
    carpeta = RAIZ / "motor" / "Alfa" / "Interfaz"
    archivos = sorted(carpeta.glob("Textos*.lua"), key=lambda f: f.name == "Textos.lua")
    fuente = "\n".join(f.read_text(encoding="utf-8", errors="replace") for f in archivos)
    return {m.group(1).replace('\\"', '"'): m.group(2).replace('\\"', '"')
            for m in re.finditer(r'\["((?:[^"\\]|\\.)*)"\]\s*=\s*"((?:[^"\\]|\\.)*)"', fuente)}


def armar_creditos() -> str:
    textos = _textos_creditos()
    if not textos:
        return ""
    en = _ingles()
    titulo, cuerpo = textos[0], textos[1:]

    def seccion(lista, traducir):
        out = []
        for t in lista:
            t = traducir(t)
            out.append(("- " + t[2:]) if t.startswith("• ") else t)
        # Un renglón en blanco entre párrafos; las viñetas juntas.
        texto = ""
        for j, t in enumerate(out):
            if j and not (t.startswith("- ") and out[j - 1].startswith("- ")):
                texto += "\n"
            texto += t + "\n"
        return texto

    avisos = "\n".join(f"| `{r}` | {q} |" for r, q in AVISOS)
    return (
        "<!-- Generado por tools/legal.py --creditos desde «Acerca de» > Créditos y licencias "
        "(motor/Alfa/UI/Options.lua y su inglés en motor/Alfa/Interfaz/Textos.lua). No editar a mano: "
        "tools/prueba.py falla si no dice lo mismo que el juego. -->\n\n"
        f"# {titulo} / {en.get(titulo, 'Credits and licenses')}\n\n"
        "Esta es la misma página que ves en el juego en **Alfa > Acerca de > Créditos y licencias**. "
        "This is the same page you see in game under **Alfa > About > Credits and licenses**.\n\n"
        "## Español\n\n" + seccion(cuerpo, lambda t: t) + "\n"
        "## English\n\n" + seccion(cuerpo, lambda t: en.get(t, t)) + "\n"
        "## Avisos de licencia en el paquete / License notices in the package\n\n"
        "| Archivo / File | Qué cubre (en español) |\n|---|---|\n" + avisos + "\n\n"
        "Las reglas que sigue Alfa con lo de terceros están en [docs/LEGAL.md](docs/LEGAL.md); "
        "la fuente de cada tabla de datos, en [LICENSE-DATA.txt](LICENSE-DATA.txt).\n"
        "The rules Alfa follows for third-party work are in docs/LEGAL.md; the source of each data table, in LICENSE-DATA.txt.\n"
    )


def revisar_creditos() -> list:
    esperado = armar_creditos()
    if not esperado:
        return ["no encontré «Créditos y licencias» en motor/Alfa/UI/Options.lua"]
    actual = CREDITOS_MD.read_text(encoding="utf-8").replace("\r\n", "\n") if CREDITOS_MD.exists() else ""
    if actual != esperado:
        return ["CREDITOS.md no dice lo mismo que la página del juego (python -I tools/legal.py --creditos)"]
    return []


def escribir_creditos() -> int:
    texto = armar_creditos()
    if not texto:
        print("LEGAL: no encontré «Créditos y licencias» en motor/Alfa/UI/Options.lua")
        return 1
    tmp = CREDITOS_MD.with_suffix(".md.tmp")
    tmp.write_bytes(texto.encode("utf-8"))
    os.replace(tmp, CREDITOS_MD)
    print(f"LEGAL: {CREDITOS_MD.name} escrito desde la página del juego")
    return 0


# --- Todo junto ----------------------------------------------------------------
def revisar_datos() -> list:
    """(1.4.3, mejora 94) Cada tabla del Codex que va en el paquete tiene su fuente en LICENSE-DATA.txt."""
    raiz = RAIZ / "LICENSE-DATA.txt"
    if not raiz.exists():
        return ["falta LICENSE-DATA.txt en la raíz (la fuente de cada tabla de datos)"]
    texto = raiz.read_text(encoding="utf-8", errors="replace")
    faltan = []
    for carpeta in sorted(DIST.glob("Alfa_Codex*")):
        for lua in sorted(carpeta.glob("*.lua")):
            if lua.name not in texto:
                faltan.append(f"LICENSE-DATA.txt no dice de dónde sale {carpeta.name}/{lua.name}")
    return faltan


def derivados() -> tuple:
    """-> (archivos de DERIVADOS_POLESTAR que todavía están, entradas que ya no encuentran nada)."""
    hay, sobran = [], []
    for patron, _ in DERIVADOS_POLESTAR:
        archivos = _archivos(patron)
        if archivos:
            hay += [a.relative_to(RAIZ).as_posix() for a in archivos]
        else:
            sobran.append(patron)
    return hay, sobran


def avisos_sin_polestar() -> list:
    """(1.5.0) Lo que «Créditos y licencias» todavía nombra y ya no viaja. No es falla (un
    crédito de más no hace daño), pero docs/LEGAL.md pide pasarlo a «inspirado en» o quitarlo."""
    opciones = DIST / "Alfa" / "UI" / "Options.lua"
    texto = opciones.read_text(encoding="utf-8", errors="replace") if opciones.exists() else ""
    # Una línea que lo nombra como inspiración («Inspirado en …») está bien.
    lineas = [l for l in texto.splitlines() if "nspirad" not in l]
    return [f"«Créditos y licencias» nombra a {n}, que ya no viaja en Alfa: pasarlo a «inspirado en» o quitarlo"
            for n in SOLO_CON_POLESTAR if any(n in l for l in lineas)]


def requeridos() -> list:
    """Los nombres que «Créditos y licencias» tiene que decir con este build."""
    hay_derivados, _ = derivados()
    out = list(CREDITOS_SIN_POLESTAR) + (["Polestar"] if hay_derivados else []) + [HISTORIA_POLESTAR]
    if (DIST / "Alfa_Manada" / "LICENSE-OpenMap.txt").exists():
        out.append("OpenMap")
    if (DIST / "Alfa_Mundo" / "LICENSE-TerrainWorldMap.txt").exists():
        out.append("TerrainWorldMap")
    return out


# --- 7. Las texturas propias (1.5.0, oleada 3, E) -----------------------------------
def revisar_texturas_propias() -> list:
    """Las texturas que antes traía Polestar (Media/Map, Nav, UI) las dibuja Alfa
    (tools/texturas_alfa.py, docs/LEGAL.md): cada una está en motor/ y en el build,
    y ninguna es igual, pixel por pixel, a un archivo de Polestar (si upstream/ está)."""
    if str(RAIZ / "tools") not in sys.path:
        sys.path.insert(0, str(RAIZ / "tools"))
    import texturas_alfa
    from PIL import Image
    faltan = []
    media = RAIZ / "motor" / "Alfa" / "Media"
    upstream = RAIZ / "upstream" / "polestar-0.3.7.2" / "Polestar" / "Media"
    ajenas = {}
    if upstream.is_dir():
        for q in upstream.rglob("*.tga"):
            with Image.open(q) as im:
                ajenas[hashlib.sha256(im.convert("RGBA").tobytes()).hexdigest()] = q.relative_to(upstream).as_posix()
    for rel in texturas_alfa.nombres():
        propia = media / rel
        if not propia.exists():
            faltan.append(f"textura propia: falta motor/Alfa/Media/{rel} (python -I tools/texturas_alfa.py)")
            continue
        if (DIST / "Alfa").is_dir() and not (DIST / "Alfa" / "Media" / rel).exists():
            faltan.append(f"textura propia: Alfa/Media/{rel} no viaja en el build")
        if ajenas:
            with Image.open(propia) as im:
                im = im.convert("RGBA")
                # (un cuadro de un solo color, como UI/white, no es dibujo de nadie)
                lisa = len(im.getcolors(2) or ()) == 1
                igual = None if lisa else ajenas.get(hashlib.sha256(im.tobytes()).hexdigest())
            if igual:
                faltan.append(f"textura propia: motor/Alfa/Media/{rel} es igual a la de Polestar ({igual}): se dibuja, no se copia")
    return faltan


CARTELES = RAIZ / "marca"


def revisar_carteles() -> list:
    """1.7.0: las letras y los fondos de los carteles (tools/cartel.py), con su licencia, su origen y su crédito."""
    faltan = []
    legal_md = (RAIZ / "docs" / "LEGAL.md").read_text(encoding="utf-8")
    letras = CARTELES / "letras"
    if letras.is_dir():
        fuentes = sorted(f for f in letras.iterdir() if f.suffix.lower() in (".ttf", ".otf", ".woff", ".woff2"))
        licencias = {f.name for f in letras.iterdir() if f.name.endswith(("-OFL.txt", "-LICENSE.txt"))}
        usadas = set()
        for f in fuentes:
            familia = f.stem.split("-")[0]
            lic = f"{familia}-OFL.txt"
            if lic not in licencias:
                faltan.append(f"marca/letras/{f.name} no tiene su licencia ({lic})")
                continue
            usadas.add(lic)
            texto = (letras / lic).read_text(encoding="utf-8", errors="replace")
            if "Open Font License" not in texto or "Copyright" not in texto:
                faltan.append(f"marca/letras/{lic} no es la licencia OFL completa (con su copyright)")
            nombre = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", familia)   # CormorantGaramond -> Cormorant Garamond
            if nombre not in legal_md:
                faltan.append(f"docs/LEGAL.md no da el crédito de la letra «{nombre}»")
        faltan += [f"marca/letras/{s}: licencia sin su letra" for s in sorted(licencias - usadas)]
    fondos = CARTELES / "fondos"
    if fondos.is_dir():
        indice = fondos / "fondos.json"
        datos = json.loads(indice.read_text(encoding="utf-8")) if indice.exists() else {}
        for f in sorted(fondos.iterdir()):
            if f.suffix.lower() not in (".jpg", ".jpeg", ".png"):
                continue
            d = datos.get(f.stem)
            if not d:
                faltan.append(f"marca/fondos/{f.name} no está en fondos.json (de qué captura sale y quién la revisó)")
            elif not re.fullmatch(r"WoWScrnShot_\d{6}_\d{6}\.(jpg|png|tga)", d.get("captura", "")):
                faltan.append(f"marca/fondos/{f.name}: «{d.get('captura')}» no es una captura propia del juego")
            elif not d.get("revisado"):
                faltan.append(f"marca/fondos/{f.name} sin su revisión a mano (nombres, chat, reino): «revisado» en fondos.json")
        faltan += [f"fondos.json nombra «{n}» y no está en marca/fondos/" for n in datos if not (fondos / f"{n}.jpg").exists()]
    if "## Los carteles (1.7.0)" not in legal_md or "son marcas de Blizzard Entertainment" not in legal_md:
        faltan.append("docs/LEGAL.md perdió la sección «Los carteles (1.7.0)» o su aviso de marcas")
    for carpeta in ("letras", "fondos"):
        if (DIST / carpeta).exists():
            faltan.append(f"{DIST.name}/{carpeta} viaja en el addon: los carteles no van en el paquete (tools/build.py)")
    return faltan


def revisar() -> list:
    faltan = []
    avisos = list(AVISOS)
    for ruta, que in avisos:
        if not (DIST / ruta).exists():
            faltan.append(f"falta {ruta} ({que})")
    opciones = DIST / "Alfa" / "UI" / "Options.lua"
    texto = opciones.read_text(encoding="utf-8", errors="replace") if opciones.exists() else ""
    _, sobran = derivados()
    faltan += [f"DERIVADOS_POLESTAR: {p} ya no encuentra nada (se reescribió o se quitó: quitarlo de la lista)" for p in sobran]
    for nombre in requeridos():
        if nombre not in texto:
            faltan.append(f"«Créditos y licencias» ya no nombra a {nombre}")
    faltan += revisar_nombres()
    faltan += revisar_huellas()
    faltan += revisar_creditos()
    faltan += revisar_datos()
    faltan += revisar_texturas_propias()
    faltan += revisar_carteles()
    return faltan


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--huellas" in sys.argv:
        return anotar_huellas()
    if "--creditos" in sys.argv:
        return escribir_creditos()
    faltan = revisar()
    for f in faltan:
        print("LEGAL", f)
    for a in avisos_sin_polestar():
        print("LEGAL AVISO", a)
    print(f"LEGAL: {len(faltan)} avisos o créditos que faltan")
    return 1 if faltan else 0


if __name__ == "__main__":
    sys.exit(main())

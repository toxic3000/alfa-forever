"""Parches de Alfa sobre el codigo ya renombrado.

Cada parche es (archivo, texto_original, texto_nuevo). El texto original debe
aparecer exactamente una vez; si no, la construccion se detiene para revisar a
mano que cambio en Polestar.
"""
import pathlib
import re


def _creditos(cfg):
    return (
        '"Alfa: toxic3000 - La Jauría. Basado en Polestar de The Polestar authors '
        f'({cfg["urls"]["repo"]}), GPL-3.0, con la navegación de Shortest Path '
        'Forever de Cillian Berragan (GPL-3.0-or-later)." .. "\\n"\n\t\t.. '
        '"Recolección usa la base de nodos de GatherLite de Wuild (MIT). Mundo usa la lógica '
        'y las máscaras de territorio de OpenMap de OpenMap contributors (MIT); el arte del '
        'mapa es de Blizzard." .. "\\n"\n\t\t.. '
    )


# Pagina "Acerca de": la historia de Alfa en lugar de la de Polestar.
# (clave en ingles del codigo, texto nuevo en ingles, texto en espanol)
ACERCA = [
    ("Leveling guides have become a business: the best routes sit behind subscriptions and paywalls. "
     "Alfa goes the other way. It is free, open source under the GPL-3.0, and built by the community that plays it.",
     "Alfa is La Jauría's all-in-one for WoW Forever: guides, map, bags, builds, fishing, trading and "
     "your pack, in one place and with one look.",
     "Alfa es el todo en uno de La Jauría para WoW Forever: guías, mapa, bolsas, builds, pesca, comercio "
     "y tu manada, en un solo lugar y con un solo estilo."),
    ("Alfa doesn't claim to be the fastest guide, or the smoothest. It is a free alternative, and it gets better with time.",
     "Alfa is free and open source, under the GPL-3.0. The free projects it builds on are credited below, "
     "in Credits and licenses.",
     "Alfa es libre y de código abierto, bajo la GPL-3.0. Los proyectos libres en los que se apoya tienen "
     "su crédito abajo, en Créditos y licencias."),
    ("Anyone can read the code, fix a step, sharpen a route or write a new guide, and contributions are welcome. "
     "The GPL keeps it that way: every copy and every fork stays open.",
     "Made by toxic3000 and La Jauría. Come play with the pack: our Discord is open to everyone.",
     "Hecho por toxic3000 y La Jauría. Ven a jugar con la manada: nuestro Discord está abierto para todos."),
    ("Open source and free is the future.", "Lead your pack.", "Guía a tu manada."),
]

PARCHES = [
    # 1.3.9 (mejora 42): el título de un paso que su guía no traduce, por su
    # forma («Into X» -> «Hacia X»; motor/Alfa/Interfaz/TitulosGuia.lua).
    ("Alfa/Core/GuideTexts.lua",
     "\treturn fill(g and g[en] or en, entry.names, live)",
     lambda c: "\treturn fill(g and g[en] or (not english and ns.TituloDeGuia and ns.TituloDeGuia(en, locale)) or en, entry.names, live)"),
    # 1.3.9 (mejora 40): la ruta en los mapas con sus propios colores, que el
    # modo para daltonismo cambia (motor/Alfa/Theme/Theme.lua, RUTA_DE).
    ("Alfa/Maps/RouteLines.lua",
     'local TOKEN = { walk = "arrow", flight = "success", boat = "npc", zeppelin = "place", tram = "object", lift = "object" }',
     lambda c: 'local TOKEN = { walk = "routeWalk", flight = "routeFlight", boat = "routeBoat", zeppelin = "routeZeppelin", tram = "routeTram", lift = "routeTram" }'),
    ("Alfa/Maps/TravelPins.lua",
     'boat = { label = L["Boat to %s"], color = "npc", icon = "map:boat" },',
     lambda c: 'boat = { label = L["Boat to %s"], color = "routeBoat", icon = "map:boat" },'),
    ("Alfa/Maps/TravelPins.lua",
     'zeppelin = { label = L["Zeppelin to %s"], color = "place", icon = "map:zeppelin" },',
     lambda c: 'zeppelin = { label = L["Zeppelin to %s"], color = "routeZeppelin", icon = "map:zeppelin" },'),
    ("Alfa/Maps/TravelPins.lua",
     'tram = { label = L["Deeprun Tram to %s"], color = "object", icon = "map:tram" },',
     lambda c: 'tram = { label = L["Deeprun Tram to %s"], color = "routeTram", icon = "map:tram" },'),
    # 1.3.9 (mejora 60): en Clasico WoW la placa del titulo de la ventana
    # principal tapaba la tarjeta de tu personaje (la ventana ya lleva su marca).
    ("Alfa/Theme/GameSkins.lua",
     "\t\ttitle(f, o, \"TOP\", plate, 0, -14)\n",
     lambda c: "\t\ttitle(f, o, \"TOP\", plate, 0, -14)\n\t\t-- Alfa (1.3.9): sin la placa en la ventana principal (tapaba tu personaje).\n\t\tplate:SetShown(not f.psTop)\n\t\tif f.psTop and store(f).title then store(f).title:Hide() end\n"),
    # Reportes y versiones nuevas van a la pagina de Alfa, no a la de Polestar.
    ("Alfa/Core/Init.lua",
     'ns.IssueURL = "https://github.com/fitzforge/polestar/issues/new"',
     lambda c: f'ns.IssueURL = "{c["urls"]["issues"]}"'),
    ("Alfa/Core/Update.lua",
     'local base = "https://github.com/fitzforge/polestar/releases"',
     lambda c: f'local base = "{c["urls"]["releases"]}"'),
    # Alfa no es beta: sin la etiqueta junto a la version (ns.stage = nil).
    ("Alfa/Core/Init.lua",
     'ns.stage = "Beta"',
     lambda c: 'ns.stage = nil -- Alfa: version estable, sin etiqueta de etapa'),
    # Reglas de Blizzard (no saturar el chat de otros): escribir tu avance de
    # misiones en el chat del grupo viene apagado; la bienvenida lo pregunta.
    ("Alfa/Quests/Party.lua",
     'panelPos = false, chat = true,',
     lambda c: 'panelPos = false, chat = false,'),
    # Los puntos de vuelo y los de viaje (barcos, zepelines, tranvia) se ven en
    # el mapa de fabrica: son como se llega a los destinos (Toxic, 1.1.4).
    ("Alfa/Maps/Maps.lua",
     'taxiPins = false,       -- flight masters',
     lambda c: 'taxiPins = true,        -- flight masters (Alfa: a la vista de fabrica)'),
    ("Alfa/Maps/Maps.lua",
     'dockPins = false,       -- boats, zeppelins, tram',
     lambda c: 'dockPins = true,        -- boats, zeppelins, tram (Alfa: a la vista de fabrica)'),
    # El Discord de Alfa es el de La Jauria.
    ("Alfa/Core/Init.lua",
     'ns.DiscordURL = "https://discord.gg/polestar"',
     lambda c: f'ns.DiscordURL = "{c["urls"]["discord"] or c["urls"]["releases"]}"'),
    # Color de Alfa en el chat.
    ("Alfa/Core/Init.lua",
     'local PREFIX = "|cff4fd1c5Alfa|r: "',
     lambda c: f'local PREFIX = "|cff{c["color"]}Alfa|r: "'),
    # Creditos visibles en Opciones > Acerca de.
    ("Alfa/UI/Options.lua",
     'local credH, credText = block(L["Credits"], ',
     lambda c: 'local credH, credText = block(L["Credits"], ' + _creditos(c)),
    # Menu del boton del minimapa: un acceso por cada modulo de Alfa cargado.
    ("Alfa/Maps/MinimapButton.lua",
     '\titems[#items + 1] = { text = L["Options"], icon = "sliders", onClick = open("SHOW_OPTIONS") }\n',
     lambda c: (
         '\titems[#items + 1] = { text = L["Options"], icon = "sliders", onClick = open("SHOW_OPTIONS") }\n'
         '\tlocal mods = AlfaNucleo and AlfaNucleo.modulos\n'
         '\tif mods and #mods > 0 then\n'
         '\t\tlocal lista = {}\n'
         '\t\tfor i = 1, #mods do lista[i] = mods[i] end\n'
         '\t\ttable.sort(lista, function(a, b) return (a.orden or 99) < (b.orden or 99) end)\n'
         '\t\titems[#items + 1] = { separator = true }\n'
         '\t\tfor _, m in ipairs(lista) do\n'
         '\t\t\tlocal id = m.id\n'
         '\t\t\titems[#items + 1] = { text = m.nombre, icon = m.icono,\n'
         '\t\t\t\tonClick = function() ns.SetHidden(false) ns.Fire("SHOW_OPTIONS", id) end }\n'
         '\t\tend\n'
         '\tend\n')),
    # 1.3.2: el boton flotante hace lo mismo que el del minimapa: clic abre
    # la ventana de Alfa (Maps.OpenAlfa) y su cuadro dice eso.
    ("Alfa/UI/Launcher.lua",
     '\t\t\tns.ToggleHidden()\n\t\t\tif GameTooltip and GameTooltip:GetOwner() == self then showTip(self) end',
     lambda c: '\t\t\tns.Maps.OpenAlfa()\n\t\t\tif GameTooltip and GameTooltip:GetOwner() == self then showTip(self) end'),
    ("Alfa/UI/Launcher.lua",
     'L["Shift-drag: move it"] or L["Drag: move it"]) end',
     lambda c: 'L["Shift-drag: move it"] or L["Drag: move it"], true) end'),
    # 1.1.6: Alfa es independiente: sin el comando corto de Polestar ni su
    # sitio como pagina del modulo de navegacion.
    ("Alfa/Core/Init.lua",
     '\tSLASH_ALFA2 = "/pole"',
     lambda c: '\t-- Alfa: solo /alfa (sin el comando corto de Polestar)'),
    ("Alfa_Nav/Alfa_Nav.toc",
     '## X-Website: https://github.com/fitzforge/polestar',
     lambda c: '## X-Website: ' + c["urls"]["issues"].rsplit("/issues", 1)[0]),
    # 1.1.6: un destino "persistente" (Seguir de La Jauria) no se suelta
    # cuando la guia cambia de paso; Nav.KeepTarget lo marca.
    ("Alfa/Nav/Nav.lua",
     'function Nav.IsHeld()',
     lambda c: (
         '-- Alfa: el destino puesto sigue aunque la guia cambie de paso (Seguir de La Jauria).\r\n'
         'function Nav.KeepTarget(t)\r\n'
         '\tif t == nil or t ~= override then return false end\r\n'
         '\tt.persistent = true\r\n'
         '\treturn true\r\n'
         'end\r\n'
         '\r\n'
         'function Nav.IsHeld()')),
    ("Alfa/Nav/Nav.lua",
     '\tif override == nil and not dismissed then return end',
     lambda c: (
         '\tif override and override.persistent then return end -- Alfa: Nav.KeepTarget\r\n'
         '\tif override == nil and not dismissed then return end')),
    # 1.1.6: cuando otro modulo de Alfa acaba de pedir algo en la ventana
    # (Comodidades toma una diaria), "cerrar lo que la guia no toma" espera.
    ("Alfa/Core/Automation.lua",
     'local function mayClose()',
     lambda c: (
         '-- Alfa: otro modulo acaba de pedir algo en esta ventana; no se cierra un rato.\r\n'
         'local keepUntil = 0\r\n'
         'function Automation.Keep(seconds)\r\n'
         '\tkeepUntil = (GetTime and GetTime() or 0) + (tonumber(seconds) or 2)\r\n'
         'end\r\n'
         'local function kept() return GetTime ~= nil and GetTime() < keepUntil end\r\n'
         '\r\n'
         'local function mayClose()')),
    ("Alfa/Core/Automation.lua",
     '\treturn ns.Get("behavior.closeSkipped") and not suppressed() and not ns.Compat.InCombat()',
     lambda c: '\treturn ns.Get("behavior.closeSkipped") and not suppressed() and not ns.Compat.InCombat() and not kept()'),
    # 1.1.6: la barra de vuelo para otros modulos, sin depender del global ni
    # del orden de los OnLogin.
    ("Alfa/Maps/FlightTimer.lua",
     '-- Current state for other modules: toName, secondsLeft (nil when unknown), source.',
     lambda c: (
         '-- Alfa: el marco de la barra de vuelo (lo crea si aun no existe).\r\n'
         'function Maps.GetFlightFrame()\r\n'
         '\tbuildFrame()\r\n'
         '\treturn frame\r\n'
         'end\r\n'
         '\r\n'
         '-- Current state for other modules: toName, secondsLeft (nil when unknown), source.')),
] + [
    ("Alfa/UI/Options.lua", f'L["{viejo}"]', (lambda n: lambda c: f'L["{n}"]')(nuevo))
    for viejo, nuevo, _ in ACERCA
]

# Interfaz propia (docs/INTERFAZ.md). Los textos nuevos de la interfaz son
# claves en espanol de motor/Alfa/Interfaz/Textos.lua: ese archivo se carga
# antes del tema, y ns.T(texto) da el del idioma del cliente.
_CARGADO = 'function() return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("{}") and true or false end'


def _fijo(texto):
    return lambda c: texto


INTERFAZ = [
    ("Alfa/Alfa.toc", "Theme\\Theme.xml\n",
     _fijo("Interfaz\\Textos.lua\nInterfaz\\TextosGuia.lua\nInterfaz\\TextosVentanas.lua\nInterfaz\\TitulosGuia.lua\nTheme\\Theme.xml\n")),
    # Sin nombrar addons de terceros: las opciones de los que Alfa reemplaza
    # solo se ven con ese addon cargado, y los demas textos van en neutro.
    # Los textos en espanol de las opciones los traduce la ventana al dibujarlos.
    ("Alfa/Gear/Options.lua",
     'help = L["Import a Pawn scale string, and use, rename, export or delete the scales you have."],',
     _fijo('help = "Importa una cadena de escala de estadísticas y usa, renombra, exporta o borra las escalas que tienes.",')),
    ("Alfa/Gear/Options.lua",
     'help = L["A green arrow on each item in your bags that is an upgrade for your spec, in the game\'s bags and in Baganator."] },',
     _fijo('help = "Una flecha verde en cada objeto de tus bolsas que es una mejora para tu especialización." },')),
    ("Alfa/Gear/Options.lua",
     'needs = function() return ns.Compat.AddOnPresent("Pawn") end,',
     _fijo("needs = " + _CARGADO.format("Pawn") + ",")),
    ("Alfa/UI/QuestieTurnIns.lua",
     'needs = function() return ns.Compat.AddOnPresent("Questie") end },',
     _fijo("needs = " + _CARGADO.format("Questie") + " },")),
    ("Alfa/Gear/Pawn.lua", 'local base = L["Pawn scale"]', _fijo('local base = ns.T("Escala de estadísticas")')),
    ("Alfa/Gear/Pawn.lua", 'empty = L["Paste a Pawn scale string first."],',
     _fijo('empty = "Pega primero una cadena de escala de estadísticas.",')),
    ("Alfa/Gear/Pawn.lua", 'toolong = L["That text is too long for a Pawn string."],',
     _fijo('toolong = "Ese texto es demasiado largo para una cadena de escala.",')),
    ("Alfa/Gear/Pawn.lua", 'notpawn = L["That is not a Pawn string. It starts with ( Pawn: v1: \\"Name\\": ..."],',
     _fijo('notpawn = "Eso no es una cadena de escala de estadísticas. Empieza con ( Pawn: v1: \\"Nombre\\": ...",')),
    ("Alfa/Gear/Pawn.lua", 'version = L["Only Pawn string version 1 is supported."],',
     _fijo('version = "Solo se admite la versión 1 de la cadena de escala.",')),
    ("Alfa/Gear/Pawn.lua", 'nostats = L["That Pawn string has no stat Alfa scores."],',
     _fijo('nostats = "Esa cadena no trae ninguna estadística que Alfa puntúe.",')),
    ("Alfa/Gear/Pawn.lua", "return ERRORS[err] or tostring(err)",
     _fijo("return ERRORS[err] and ns.T(ERRORS[err]) or tostring(err)")),
    ("Alfa/UI/GearScales.lua",
     'L["Paste a Pawn scale string (Ctrl+V). In Pawn, open a scale\'s Scale tab and use Share, Copy."]',
     _fijo('ns.T("Pega una cadena de escala de estadísticas (Ctrl+V), la que copiaste desde donde la compartieron.")')),
    ("Alfa/UI/GearScales.lua",
     'L["Selected for you: copy it with Ctrl+C (Cmd+C on a Mac), then paste it into Pawn\'s import box or share it."]',
     _fijo('ns.T("Ya está seleccionada: cópiala con Ctrl+C (Cmd+C en Mac) y pégala donde importes escalas, o compártela.")')),
    ("Alfa/UI/GearScales.lua", 'L["No custom scales yet. Paste a Pawn string above."]',
     _fijo('ns.T("Todavía no tienes escalas propias. Pega una cadena de escala arriba.")')),
    ("Alfa/QoL/Options.lua",
     'help = L["Hides the game\'s tracker on the right of the screen, with its quests, achievements and professions, as Questie can. Not with the gamepad interface."],',
     _fijo('help = "Oculta el rastreador del juego a la derecha de la pantalla, con sus misiones, logros y profesiones. No con la interfaz de mando.",')),
    ("Alfa/QoL/Options.lua",
     'help = L["The item the current step uses, or a quest item it collects, glows in your bags (and in Baganator). An item a later step needs gets a lock, so you don\'t sell it."],',
     _fijo('help = "El objeto que usa el paso actual, o el objeto de misión que junta, brilla en tus bolsas. Un objeto que necesita un paso más adelante lleva un candado, para que no lo vendas.",')),
    ("Alfa/Nav/Journey.lua", 'page = L["Integrations"], section = "TomTom",',
     _fijo('page = L["Integrations"], section = "Puntos de ruta",')),
    ("Alfa/Nav/Journey.lua", 'label = L["Let other addons set waypoints"],',
     _fijo('label = "Otros addons pueden poner puntos de ruta",')),
    ("Alfa/Nav/Journey.lua",
     'help = L["Without TomTom installed, waypoints other addons set through TomTom, and /way, point Alfa\'s arrow. Addons that expect TomTom\'s own settings may not work with it on."] }),',
     _fijo('help = "Los puntos de ruta que ponen otros addons, y el comando /way, apuntan la flecha de Alfa. Un addon que espere los ajustes de otro addon de puntos de ruta puede no funcionar con esto encendido." }),')),
    ("Alfa/Nav/Journey.lua", "disabled = function() return TomTom == nil or TomTom == shim end },",
     _fijo("disabled = function() return TomTom == nil or TomTom == shim end,\n\t\t\t\tneeds = "
           + _CARGADO.format("TomTom") + " },")),
    ("Alfa/UI/UpdateCard.lua",
     'L["Polestar Client can update it for you: open it, press Update, then restart the game or /reload."]',
     _fijo('ns.T("Actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego o usa /reload.")')),
    ("Alfa/UI/UpdateCard.lua",
     'L["Update it with the CurseForge app or Polestar Client (or the zip from GitHub), then restart the game or /reload."]',
     _fijo('ns.T("Actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego o usa /reload.")')),
    ("Alfa/Core/Update.lua",
     'L["No newer Alfa is known. Polestar Client, the CurseForge app or the releases page say for sure."]',
     _fijo('ns.T("No se conoce ningún Alfa más reciente. La app de CurseForge o la página de versiones lo dicen con seguridad.")')),
    ("Alfa/Core/Data.lua",
     'ns.L["Your install is mixed or incomplete (%s). Close the game, delete every Alfa folder in Interface/AddOns and install Alfa again: with the Polestar Client, the CurseForge app, or the latest zip from GitHub Releases (not \\"Source code\\")."]',
     _fijo('ns.T("Tu instalación está mezclada o incompleta (%s). Cierra el juego, borra todas las carpetas de Alfa en Interface/AddOns e instala Alfa de nuevo con la app de CurseForge o el zip más reciente (no \\"Source code\\").")')),
]
PARCHES += INTERFAZ

# Reemplazos (docs/KIT.md): una ventana o un aviso del motor que un modulo de
# Alfa tomo (Alfa.Reemplazar, motor/Alfa/Core/Reemplazos.lua) no se dibuja; el
# motor llama a la ventana de Alfa en el mismo punto donde dibujaba la suya.
# Sin reemplazo todo sigue igual.
_AQUI = "-- Alfa: con esta ventana reemplazada (Core/Reemplazos.lua) se muestra la de Alfa.\n"
REEMPLAZOS = [
    # El registro, justo despues del bus de mensajes.
    ("Alfa/Core/Core.xml", '\t<Script file="Init.lua"/>\n',
     _fijo('\t<Script file="Init.lua"/>\n\t<Script file="..\\Base\\Puente.lua"/>\n\t<Script file="Reemplazos.lua"/>\n')),
    # Un mensaje que abre una ventana reemplazada va primero a la de Alfa.
    ("Alfa/Core/Init.lua", "function ns.Fire(msg, ...)\n\tlocal list = listeners[msg]\n",
     _fijo("-- Alfa: un mensaje que abre una ventana reemplazada (Core/Reemplazos.lua) va a la\n"
           "-- ventana de Alfa que la tomo; si no la atiende, sigue a los oyentes del motor.\n"
           "ns.DesviosDeMensajes = ns.DesviosDeMensajes or {}\n\n"
           "-- Alfa: la puerta (ns.Puerta, la pone Alfa_Nucleo) puede detener un mensaje que\n"
           "-- abre una ventana: mientras falte terminar la bienvenida, abre la bienvenida.\n"
           "local function cerrada(msg)\n\tlocal puerta = ns.Puerta\n"
           "\tif not puerta or type(msg) ~= \"string\" or msg == \"SHOW_WELCOME\" then return false end\n"
           "\tif not (msg:find(\"^SHOW_\") or msg:find(\"^TOGGLE_\")) then return false end\n"
           "\tlocal ok, si = pcall(puerta, msg)\n\treturn ok and si == true\nend\n\n"
           "function ns.Fire(msg, ...)\n\tif cerrada(msg) then return end\n"
           "\tlocal desvio = ns.DesviosDeMensajes[msg]\n"
           "\tif desvio and desvio(...) then return end\n\tlocal list = listeners[msg]\n")),
    # Las secciones del centro abren el centro del motor sin pasar por el
    # reemplazo del selector (UI.AbrirCentro, motor/Alfa/UI/Picker.lua).
] + [
    (archivo, "\tif UI.ShowPicker then UI.ShowPicker() end\n",
     _fijo("\tif UI.AbrirCentro then UI.AbrirCentro() elseif UI.ShowPicker then UI.ShowPicker() end\n"))
    for archivo in ("Alfa/Talents/View.lua", "Alfa/Rares/View.lua", "Alfa/Alts/View.lua", "Alfa/UI/Import.lua")
] + [
    # La tarjeta de avisos (mision de clase, hechizos, rangos, mazmorra, version).
    ("Alfa/UI/ClassToast.lua", "function CT.ShowCard(m)\n\tif not (m and window()) then return false end\n",
     _fijo("function CT.ShowCard(m)\n\t" + _AQUI.replace("\n", "\n\t")
           + "if m and ns.Reemplazos and ns.Reemplazos.Aviso(m) then\n\t\tif f then f:Hide() end\n\t\treturn true\n\tend\n"
           "\tif not (m and window()) then return false end\n")),
    ("Alfa/UI/ClassToast.lua", "function CT.Place(animate)\n\tlocal w = window()\n",
     _fijo("function CT.Place(animate)\n\tlocal w = window()\n"
           "\tif CT.current and CT.current.alfaReemplazo then\n\t\tif f then f:Hide() end\n\t\treturn\n\tend\n")),
    ("Alfa/UI/ClassToast.lua", "\tCT.current = nil\n\tif f then f:Hide() end\n\tif was and ns.Fire then",
     _fijo("\tCT.current = nil\n\tif f then f:Hide() end\n"
           "\tif was and ns.Reemplazos then ns.Reemplazos.AvisoFuera(was) end\n\tif was and ns.Fire then")),
    # El fin de una guia.
    ("Alfa/UI/GuideEnd.lua", "\tshown = m\n\tlayout(m)\n",
     _fijo("\tshown = m\n\t" + _AQUI.replace("\n", "\n\t")
           + 'if ns.Reemplazos and ns.Reemplazos.Llamar("GUIDE_END", { accion = "mostrar", info = info, modelo = m,\n'
           "\t\tEmpezar = GE.Start, Despues = GE.Later, Cerrar = GE.Hide }) then\n\t\tF:Hide()\n\t\treturn true\n\tend\n"
           "\tlayout(m)\n")),
    ("Alfa/UI/GuideEnd.lua", "\tshown = nil\n\tif F then F:Hide() end\n",
     _fijo("\tshown = nil\n\tif F then F:Hide() end\n"
           '\tif ns.Reemplazos then ns.Reemplazos.Llamar("GUIDE_END", { accion = "ocultar" }) end\n')),
    ("Alfa/UI/GuideEnd.lua", "function GE.IsShown()\n\treturn F ~= nil and F:IsShown()\n",
     _fijo('function GE.IsShown()\n\treturn (F ~= nil and F:IsShown()) or ns.ReemplazoVisible("GUIDE_END") == true\n')),
    ("Alfa/UI/GuideEnd.lua", "\tif shown and F and F:IsShown() and E and E.GetTabs then\n",
     _fijo("\tif shown and GE.IsShown() and E and E.GetTabs then\n")),
    # Elegir el camino.
    ("Alfa/UI/RouteChoice.lua",
     "\tchoice.offeredAgain = E.PendingRouteChoice and E.PendingRouteChoice() ~= id or false\n\tlayout(choice)\n",
     _fijo("\tchoice.offeredAgain = E.PendingRouteChoice and E.PendingRouteChoice() ~= id or false\n\t"
           + _AQUI.replace("\n", "\n\t")
           + 'if ns.Reemplazos and ns.Reemplazos.Llamar("ROUTE_CHOICE", { accion = "mostrar", desde = id, eleccion = choice,\n'
           "\t\tsolo = byItself and true or false, Elegir = RC.Choose, Despues = RC.Hide }) then\n"
           "\t\tF:Hide()\n\t\treturn true\n\tend\n\tlayout(choice)\n")),
    ("Alfa/UI/RouteChoice.lua", "function RC.Hide()\n\twaiting = nil\n\tif F then F:Hide() end\nend\n",
     _fijo("function RC.Hide()\n\twaiting = nil\n\tif F then F:Hide() end\n"
           '\tif ns.Reemplazo and ns.Reemplazo("ROUTE_CHOICE") then\n'
           '\t\tns.Reemplazos.Llamar("ROUTE_CHOICE", { accion = "ocultar" })\n'
           '\t\tns.Fire("ROUTE_CHOICE_HIDDEN")\n\tend\nend\n')),
    ("Alfa/UI/RouteChoice.lua", "function RC.IsShown()\n\treturn F ~= nil and F:IsShown()\n",
     _fijo('function RC.IsShown()\n\treturn (F ~= nil and F:IsShown()) or ns.ReemplazoVisible("ROUTE_CHOICE") == true\n')),
    ("Alfa/UI/RouteChoice.lua", 'ns.On("ROUTE_CHOSEN", function()\n\tif F and F:IsShown() then F:Hide() end\n',
     _fijo('ns.On("ROUTE_CHOSEN", function()\n\tif F and F:IsShown() then F:Hide() end\n'
           '\tif ns.Reemplazos then ns.Reemplazos.Llamar("ROUTE_CHOICE", { accion = "ocultar" }) end\n')),
    # "Mientras estas aqui" con la ventana de guia oculta.
    ("Alfa/UI/WhileHere.lua", "function T.Show(v)\n\tif not f then build() end\n",
     _fijo("function T.Show(v)\n\t" + _AQUI.replace("\n", "\n\t")
           + 'if ns.Reemplazos and ns.Reemplazos.Llamar("WHILE_HERE", { accion = "mostrar", linea = v, texto = text(v),\n'
           "\t\tGuiar = function() local E = ns.Engine if E and E.AimWhileHere then E.AimWhileHere(shownIndex()) end end,\n"
           "\t\tDescartar = function() local E = ns.Engine if E and E.DismissWhileHere then E.DismissWhileHere(shownIndex()) end end,\n"
           "\t}) then\n\t\tif f then f:Hide() end\n\t\treturn\n\tend\n\tif not f then build() end\n")),
    ("Alfa/UI/WhileHere.lua", "function T.Hide()\n\tif not (f and f:IsShown()) then return end\n",
     _fijo('function T.Hide()\n\tif ns.Reemplazos then ns.Reemplazos.Llamar("WHILE_HERE", { accion = "ocultar" }) end\n'
           "\tif not (f and f:IsShown()) then return end\n")),
    ("Alfa/UI/WhileHere.lua", "\t\t\tif f and f:IsShown() then f.Text:SetText(text(cur)) end\n",
     _fijo("\t\t\tif f and f:IsShown() then f.Text:SetText(text(cur)) end\n"
           '\t\t\tif ns.Reemplazos then ns.Reemplazos.Llamar("WHILE_HERE", { accion = "actualizar", linea = cur, texto = text(cur) }) end\n')),
    # El panel de niveles de una ruta.
    ("Alfa/UI/LevelTip.lua", "function LevelTip.Show(chip)\n\tif not (chip and chip.psXP) then return end\n",
     _fijo("function LevelTip.Show(chip)\n\tif not (chip and chip.psXP) then return end\n"
           '\tif ns.Reemplazos and ns.Reemplazos.Llamar("LEVEL_TIP", { accion = "mostrar", chip = chip, resumen = chip.psXP, textos = chip.psTexts }) then return end\n')),
    ("Alfa/UI/LevelTip.lua", "function LevelTip.Hide()\n\towner = nil\n",
     _fijo('function LevelTip.Hide()\n\towner = nil\n\tif ns.Reemplazos then ns.Reemplazos.Llamar("LEVEL_TIP", { accion = "ocultar" }) end\n')),
    # La tarjeta de mision de clase de la ventana de guia: su modelo sin
    # dibujar (CC.Modelo) y, reemplazada, la ventana de Alfa la dibuja.
    ("Alfa/UI/ClassCard.lua", "function CC.Fill(guide, index, view)\n\tshown = nil\n\tCC.shown = nil\n",
     _fijo("function CC.Fill(guide, index, view)\n\tshown = nil\n\tCC.shown = nil\n\t" + _AQUI.replace("\n", "\n\t")
           + 'if ns.Reemplazo and ns.Reemplazo("CLASS_CARD") then\n'
           "\t\tif F then F:Hide() end\n"
           "\t\tlocal m = CC.Modelo(guide, index, view)\n"
           "\t\tif m then\n"
           '\t\t\tshown = { key = tostring(guide.id) .. ":" .. tostring(chainOf(m.mision)), class = m.clase, quest = m.mision, reward = m.recompensa, slim = m.tomada }\n'
           "\t\t\tCC.shown = shown\n\t\tend\n"
           '\t\tif ns.Reemplazos.Llamar("CLASS_CARD", { modelo = m, guia = guide, indice = index, vista = view }) then return m and m.hex or nil end\n'
           "\t\tshown = nil\n\t\tCC.shown = nil\n\tend\n")),
    ("Alfa/UI/ClassCard.lua", "function CC.Layout(width)\n",
     _fijo("-- Alfa (docs/KIT.md, CLASS_CARD): lo que dice la tarjeta para el paso `index`\n"
           "-- de `guide`, sin dibujarla, para una ventana de Alfa. -> modelo | nil\n"
           "--   { clase, nombreClase, nivel, mision, meta (indice de la meta), titulo,\n"
           "--     recompensa, nombreRecompensa, linea (\"Aprende ...\"), insignia, icono,\n"
           "--     hex (color de la clase para texto), zonas, pasos, aceptar (meta que\n"
           "--     se pliega en la tarjeta), tomada, entregaA, entregaLuego }\n"
           "function CC.Modelo(guide, index, view)\n"
           "\tlocal step = guide and index and guide.steps and guide.steps[index]\n"
           "\tlocal p = player()\n"
           "\tlocal gi = step and view and p and p.class and cardGoal(step, view, p)\n"
           "\tif not gi then return nil end\n"
           "\tlocal goal, gv = step.goals[gi], view.goals[gi]\n"
           "\tlocal e = entry(goal.quest)\n"
           "\tlocal d = ns.ClassRewards\n"
           "\tlocal reward = e and e[3] and e[3] > 0 and d.rewards[e[3]] or nil\n"
           "\tlocal hex = hexOf(textColor(p.class))\n"
           "\tlocal chain = chainOf(goal.quest)\n"
           "\tlocal zones, n = trip(guide, index, chain, goal.quest, p)\n"
           "\tlocal fold = CC.Fold(guide, view)\n"
           "\tlocal m = {\n"
           "\t\tclase = p.class, nombreClase = UI.ClassName(p.class), nivel = goal.minLevel or goal.qlvl,\n"
           "\t\tmision = goal.quest, meta = gi, titulo = (gv and gv.subject) or goal.title or \"\",\n"
           "\t\trecompensa = reward, nombreRecompensa = (CC.RewardName(reward)), linea = CC.RewardLine(reward, hex),\n"
           "\t\tinsignia = CC.BadgeText(reward), icono = CC.Icon(reward, p.class), hex = hex,\n"
           "\t\tzonas = zones, pasos = n, aceptar = fold, tomada = fold ~= nil and gv and gv.status == \"done\" or false,\n"
           "\t}\n"
           "\tif m.tomada then m.entregaA, m.entregaLuego = handIn(guide, index, view, goal.quest, chain, p) end\n"
           "\treturn m\n"
           "end\n\n"
           "function CC.Layout(width)\n")),
]
PARCHES += REEMPLAZOS

# Requisitos de una mision (src/Alfa_Rutas/Disponible.lua llena ns.Requisitos):
# la ruta no manda a una mision que este personaje no puede hacer. Lo que no se
# arregla haciendo algo (otra clase, raza o faccion, una excluyente ya hecha,
# una profesion que no tiene, una reputacion que no alcanza) deja la aceptacion
# fuera sin preguntar, con su motivo (noDisponible en la vista de la meta); una
# previa que ninguna guia anterior da entra como paso de alimentacion armado
# por Alfa (Own.feederPlan, con las mismas reglas: en las zonas de la guia y
# barata), y la mision que la pide dice que se agrego (antes).
_REQ_DEF = (
    "-- Alfa: lo que la ruta de Alfa sabe de una misión y el motor no (Alfa_Rutas,\n"
    "-- Disponible.lua, llena ns.Requisitos):\n"
    "--   Bloqueo(questID) -> texto | nil: este personaje no puede tomarla ahora ni\n"
    "--     haciendo otras misiones (otra clase, raza o facción, una excluyente ya\n"
    "--     hecha, una profesión que no tiene, una reputación que no alcanza): la\n"
    "--     aceptación y sus metas quedan fuera (marca \"alfa\"), sin preguntar.\n"
    "--   Cadena(questID) -> { { quest, title, step, preAll }, ... } | nil: los\n"
    "--     pasos en orden de la cadena que trae esa misión cuando ninguna guía\n"
    "--     anterior la da (Own.feederPlan los pone como los de una guía previa).\n"
    "-- La palabra del PNJ (Own.offered) gana: si la ofreció, se puede.\n"
    "ns.Requisitos = ns.Requisitos or {}\n"
    "Own.alfaMarks = setmetatable({}, { __mode = \"k\" })\n"
    "\n"
    "function Own.alfaBloqueo(goal, own, list)\n"
    "\tlocal fn = ns.Requisitos.Bloqueo\n"
    "\tlocal q = goal.quest\n"
    "\tif type(fn) ~= \"function\" or not q or Own.offered[q] then return nil end\n"
    "\tlocal a = own and goal or (list[1] and list[1].goal)\n"
    "\tif not a then return nil end\n"
    "\tlocal ok, texto = pcall(fn, q)\n"
    "\tif not (ok and type(texto) == \"string\" and texto ~= \"\") then return nil end\n"
    "\tlocal m = Own.alfaMarks[a]\n"
    "\tif not m then\n"
    "\t\tm = { reason = \"alfa\", accept = a }\n"
    "\t\tOwn.alfaMarks[a] = m\n"
    "\tend\n"
    "\tm.texto = texto\n"
    "\treturn m\n"
    "end\n"
    "\n"
    "-- Alfa: lo que la ruta agregó antes de esta meta (texto), de la meta o del plan\n"
    "-- de la guía (guide.antes: misión -> texto, Own.alfaAntesDe).\n"
    "function Own.alfaAntes(goal)\n"
    "\tif type(goal.antes) == \"string\" and goal.antes ~= \"\" then return goal.antes end\n"
    "\tlocal byQuest = goal.t == \"accept\" and goal.quest and guide and rawget(guide, \"antes\")\n"
    "\treturn type(byQuest) == \"table\" and byQuest[goal.quest] or nil\n"
    "end\n"
    "\n"
    "-- Alfa: la cadena de Alfa para la previa p, como la de Own.feederChain: cada\n"
    "-- misión es de la guía \"alfa\" (distancia 0: va justo antes de la aceptación\n"
    "-- que abre), en orden. -> cadena | nil\n"
    "function Own.alfaFeeder(p, idx)\n"
    "\tlocal fn = ns.Requisitos.Cadena\n"
    "\tif type(fn) ~= \"function\" then return nil end\n"
    "\tlocal ok, list = pcall(fn, p)\n"
    "\tif not (ok and type(list) == \"table\" and #list > 0) then return nil end\n"
    "\tlocal skips = ns.CharState().feedSkips\n"
    "\tfor _, e in ipairs(list) do\n"
    "\t\tif not (e.quest and type(e.step) == \"table\" and type(e.step.goals) == \"table\") then return nil end\n"
    "\t\tif Own.questSkipped(e.quest) or (type(skips) == \"table\" and skips[e.quest]) then\n"
    "\t\t\treturn { p = p, from = { id = \"alfa\", guide = \"Alfa\", title = list[#list].title }, ok = false, skipped = true, quests = {}, deps = {} }\n"
    "\t\tend\n"
    "\tend\n"
    "\tlocal C = Compat()\n"
    "\tlocal ch = { p = p, ok = true, quests = {}, deps = {}, orden = {} }\n"
    "\tfor _, e in ipairs(list) do\n"
    "\t\tlocal q = e.quest\n"
    "\t\tidx.alfaN = (idx.alfaN or 0) + 1\n"
    "\t\tlocal s = idx.alfaN\n"
    "\t\tidx.first[q] = { id = \"alfa\", guide = \"Alfa\", title = e.title, d = 0, s = s, preAll = e.preAll }\n"
    "\t\tlocal goals = {}\n"
    "\t\tfor _, goal in ipairs(e.step.goals) do\n"
    "\t\t\tgoals[#goals + 1] = { id = \"alfa\", d = 0, s = s, step = e.step, goal = goal }\n"
    "\t\tend\n"
    "\t\tidx.goals[q] = goals\n"
    "\t\tch.quests[q] = C.IsOnQuest(q) and \"turnin\" or true\n"
    "\t\tch.orden[#ch.orden + 1] = q\n"
    "\tend\n"
    "\tch.from = idx.first[p]\n"
    "\tif not ch.from then return nil end\n"
    "\treturn ch\n"
    "end\n"
    "\n"
    "-- Alfa: de cada cadena que el plan metió, sus misiones por nombre para las\n"
    "-- aceptaciones que abre. -> { [quest] = texto } | nil\n"
    "function Own.alfaAntesDe(list, idx)\n"
    "\tlocal out\n"
    "\tlocal N = ns.Names\n"
    "\tfor _, ch in ipairs(list or NONE) do\n"
    "\t\tif ch.inserted then\n"
    "\t\t\tlocal orden = ch.orden\n"
    "\t\t\tif not orden then\n"
    "\t\t\t\torden = {}\n"
    "\t\t\t\tfor q in pairs(ch.quests) do orden[#orden + 1] = q end\n"
    "\t\t\t\ttable.sort(orden)\n"
    "\t\t\tend\n"
    "\t\t\tlocal t = {}\n"
    "\t\t\tfor _, q in ipairs(orden) do\n"
    "\t\t\t\tlocal e = idx and idx.first[q]\n"
    "\t\t\t\tt[#t + 1] = (N and N.Quest and N.Quest(q)) or (e and e.title) or Compat().GetQuestTitle(q) or tostring(q)\n"
    "\t\t\tend\n"
    "\t\t\tif #t > 0 then\n"
    "\t\t\t\tlocal s = table.concat(t, \", \")\n"
    "\t\t\t\tout = out or {}\n"
    "\t\t\t\tfor _, d in ipairs(ch.deps) do out[d.q] = out[d.q] and (out[d.q] .. \", \" .. s) or s end\n"
    "\t\t\tend\n"
    "\t\tend\n"
    "\tend\n"
    "\treturn out\n"
    "end\n"
    "\n"
)

REQUISITOS = [
    ("Alfa/Core/Engine.lua",
     "-- Per quest, a goal's unavailable mark or nil. First, a quest the player\n",
     _fijo(_REQ_DEF + "-- Per quest, a goal's unavailable mark or nil. First, a quest the player\n")),
    ("Alfa/Core/Engine.lua",
     "\tlocal u = unavailable[q]\n\tif u and u.reason == \"closed\" then\n",
     _fijo("\t-- Alfa: lo que la ruta de Alfa sabe que la cierra (Own.alfaBloqueo).\n"
           "\tlocal alfa = Own.alfaBloqueo(goal, own, list)\n"
           "\tif alfa then return alfa end\n"
           "\tlocal u = unavailable[q]\n\tif u and u.reason == \"closed\" then\n")),
    ("Alfa/Core/Engine.lua",
     "\tif u.reason == \"skipped\" then return L[\"You skipped this quest\"] end\n",
     _fijo("\tif u.reason == \"skipped\" then return L[\"You skipped this quest\"] end\n"
           "\tif u.reason == \"alfa\" then return u.texto end\n")),
    ("Alfa/Core/Engine.lua",
     "\t\tunavailableText = unavail and unavailableText(unavail) or nil,\n",
     _fijo("\t\tunavailableText = unavail and unavailableText(unavail) or nil,\n"
           "\t\t-- Alfa: por qué no se puede (Own.alfaBloqueo) y lo que la ruta agregó antes.\n"
           "\t\tnoDisponible = unavail and unavail.reason == \"alfa\" and unavail.texto or nil,\n"
           "\t\tantes = Own.alfaAntes(goal),\n")),
    ("Alfa/Core/Engine.lua",
     "\t\t\t\t\t\t\t\tch = Own.feederChain(p, idx) or false\n",
     _fijo("\t\t\t\t\t\t\t\tch = Own.feederChain(p, idx)\n"
           "\t\t\t\t\t\t\t\t-- Alfa: sin guía previa que la dé, la cadena de Alfa (Own.alfaFeeder).\n"
           "\t\t\t\t\t\t\t\tif not (ch and (ch.ok or ch.skipped)) then ch = Own.alfaFeeder(p, idx) or ch end\n"
           "\t\t\t\t\t\t\t\tch = ch or false\n")),
    ("Alfa/Core/Engine.lua",
     "\treturn { steps = steps, feeders = feeders, hidden = hidden, cost = cost, fromBase = fromBase, legs = legs, onWay = onWay }\n",
     _fijo("\treturn { steps = steps, feeders = feeders, hidden = hidden, cost = cost, fromBase = fromBase, legs = legs, onWay = onWay,\n"
           "\t\tantes = Own.alfaAntesDe(list, idx) }\n")),
    ("Alfa/Core/Engine.lua",
     "\tg2.onWay = next(plan.onWay) and plan.onWay or nil\n",
     _fijo("\tg2.onWay = next(plan.onWay) and plan.onWay or nil\n\tg2.antes = plan.antes\n")),
    # Guiame a una mision: la aceptacion de la buscada dice que previas se agregaron.
    ("Alfa/Lookup/Guide.lua",
     "\treturn steps\nend\nLookup.QuestChain = questChain\n",
     _fijo("\t-- Alfa: la misión buscada dice qué se agregó antes (sus previas, en orden).\n"
           "\tif #chain > 1 then\n"
           "\t\tlocal N, t = ns.Names, {}\n"
           "\t\tfor i = 1, #chain - 1 do\n"
           "\t\t\tif i > 3 then\n"
           "\t\t\t\tt[#t] = t[#t] .. \"...\"\n"
           "\t\t\t\tbreak\n"
           "\t\t\tend\n"
           "\t\t\tt[#t + 1] = (N and N.Quest and N.Quest(chain[i].id)) or chain[i].title or tostring(chain[i].id)\n"
           "\t\tend\n"
           "\t\tlocal last = steps[#steps]\n"
           "\t\tlocal a = last and last.goals and last.goals[1]\n"
           "\t\tif a and a.t == \"accept\" and a.quest == questId then a.antes = table.concat(t, \", \") end\n"
           "\tend\n"
           "\treturn steps\nend\nLookup.QuestChain = questChain\n")),
]
PARCHES += REQUISITOS

# 1.4.3 (taint.log de Toxic, 24/11): la velocidad de carrera llega secreta en
# combate y mazmorras; sumarle algo contaminaba el plan del viaje. Secreta =
# la velocidad de fábrica.
PARCHES += [
    # 1.4.3: el botón «Reponer» no nace dentro de la ventana del comerciante
    # (crear marcos en una ventana abierta del juego la contamina): cuelga de
    # UIParent y solo se ancla a ella, como la barra de la subasta.
    ("Alfa/QoL/Restock.lua",
     '\tlocal parent = MerchantFrame or UIParent\n',
     lambda cfg: '\tlocal anchor = MerchantFrame or UIParent -- Alfa 1.4.3\n\tlocal parent = UIParent\n'),
    ("Alfa/QoL/Restock.lua",
     '\tbutton:SetPoint("TOPRIGHT", parent, "BOTTOMRIGHT", 0, -4)',
     lambda cfg: '\tbutton:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -4)'),
    ("Alfa/Nav/Travel.lua",
     '\t\t\tif type(run) ~= "number" then return nil end\n\t\t\treturn run + 0',
     lambda cfg: '\t\t\tif type(run) ~= "number" or (issecretvalue and issecretvalue(run)) then return nil end\n\t\t\treturn run + 0'),
    ("Alfa/Nav/Travel.lua",
     '\tif not ok or type(s) ~= "number" or s < MIN_SPEED then return RUN_SPEED end',
     lambda cfg: '\tif not ok or type(s) ~= "number" or (issecretvalue and issecretvalue(s)) or s < MIN_SPEED then return RUN_SPEED end'),
]

# Seguir a alguien de La Jauria sin soltarse (1.2.6): un viaje "follow" no
# termina al llegar; si la persona se mueve, la flecha vuelve a llevarte.
PARCHES += [
    ("Alfa/Nav/Nav.lua", 'ends = ends == "instance" and "instance" or "arrive"',
     lambda cfg: 'ends = (ends == "instance" or ends == "follow") and ends or "arrive"'),
    ("Alfa/Nav/Nav.lua", "\tt.map, t.x, t.y = map, x, y\n",
     lambda cfg: "\tt.map, t.x, t.y = map, x, y\n\tlocal tr = Nav.Trip and Nav.Trip()\n\tif tr and tr.target == t and tr.ends == \"follow\" then arrived = false end -- Alfa: seguir sin soltarse\n"),
]

# 1.2.9: el paso de nivel en palabras llanas. En español decía «Alcanza el
# nivel nivel y porcentaje del mismo: 30 (80%)» (la traducción del motor trae
# la clave con su contexto adentro); ahora «Sube al nivel 30 (80% de la
# barra)», con los textos propios del motor (ns.T, motor/Alfa/Interfaz/Textos.lua).
PARCHES += [
    ("Alfa/Core/Engine.lua",
     '\t\tif goal.frac then return L["Reach level"], ns.LC("level and share of it", "%d (%d%%)"):format(goal.level, math.floor(goal.frac * 100 + 0.5)), "level", nil end\n'
     '\t\treturn L["Reach level"], tostring(goal.level), "level", nil\n',
     _fijo('\t\t-- Alfa 1.2.9: «Sube al nivel 30 (80% de la barra)».\n'
           '\t\tif goal.frac then return ns.T("Sube al nivel"), ns.T("%d (%d%% de la barra)"):format(goal.level, math.floor(goal.frac * 100 + 0.5)), "level", nil end\n'
           '\t\treturn ns.T("Sube al nivel"), tostring(goal.level), "level", nil\n')),
]

# El aviso de misiones en el chat (1.2.5): tus propias líneas te salen siempre
# a ti (motor/Alfa/Quests/PartyChat.lua); mandarlas al chat del grupo sigue
# apagado de fábrica (REGLAS-BLIZZARD.md, regla 3: el parche de arriba) y la
# bienvenida lo pregunta. Su ayuda lo explica.
PARCHES += [
    ("Alfa/Quests/Party.lua", "chatLoot = true, chatEcho = false,", lambda cfg: "chatLoot = true, chatEcho = true,"),
    ("Alfa/Quests/Party.lua",
     'help = L["A party chat line with the quest\'s link when you finish its objectives, and one when the quest is ready to turn in. Everyone in the party sees it, Alfa or not. Never solo or in a raid."] },',
     lambda cfg: 'help = ns.T("Manda al chat del grupo una línea con el enlace de la misión cuando completas sus objetivos, otra cuando está lista para entregar y otra al entregarla; todo el grupo la ve, con o sin Alfa. Apagado, esas líneas solo te salen a ti. Nunca en banda.") },'),
]

# El fundador de Alfa (1.2.4): el aviso de "el fundador anda cerca" buscaba al
# de Polestar, y el cambio de nombre lo dejo en "Fitz Alfa", que no existe.
# Ahora es Toxic, con su nombre y apellido como los da Compat.UnitFullName.
PARCHES += [
    ("Alfa/Rares/Rares.lua", 'Rares.FOUNDER = "Fitz Alfa"\n',
     lambda cfg: 'Rares.FOUNDER = "Toxic Darunia" -- Alfa: el fundador de Alfa y de La Jauria\n'),
]

# 1.2.8, carga ligera: la línea de ritmo de la ventana de guía (Levels.Pace)
# ya no carga el Codex (7 MB) al entrar; lo usa cuando otra cosa lo carga (la
# Enciclopedia, el buscador, el mapa) y la ventana se repinta con
# CODEX_LOADED (motor/Alfa/UI/GuideFrame.lua). El selector de guías y los
# demás que piden niveles lo siguen cargando como siempre.
PARCHES += [
    ("Alfa/Core/Levels.lua",
     'if not (ns.Get("lookup.enabled") and Cx.Load and Cx.Load()) then return nil end',
     lambda cfg: 'if Levels.ligero or not (ns.Get("lookup.enabled") and Cx.Load and Cx.Load()) then return nil end -- Alfa: carga ligera'),
    ("Alfa/Core/Levels.lua",
     '\tlocal s = Levels.ForGuide(g.id, p, live, kind == "goal" and step or nil)\n',
     lambda cfg: '\tLevels.ligero = true -- Alfa (1.2.8): el ritmo no carga el Codex\n'
                 '\tlocal okL, s = pcall(Levels.ForGuide, g.id, p, live, kind == "goal" and step or nil)\n'
                 '\tLevels.ligero = nil\n'
                 '\tif not okL then error(s, 0) end\n'),
]

# 1.2.8: la página Estrellas guía nombra a quienes apoyan y construyen
# Polestar (Core/Credits.lua es la lista de Polestar): son créditos de Polestar,
# no de Alfa, y así lo dice. Textos en motor/Alfa/Interfaz/Textos.lua.
PARCHES += [
    ("Alfa/UI/Thanks.lua", 'b.psTipLines = { L["Everyone who supports Alfa and helps build it."] }',
     lambda cfg: 'b.psTipLines = { ns.T("Quienes apoyan y construyen Polestar, el motor en el que se basa Alfa.") }'),
    ("Alfa/UI/Thanks.lua", 'lead:SetText(L["Thank you to everyone who supports Alfa and helps build it"])',
     lambda cfg: 'lead:SetText(ns.T("Gracias a quienes apoyan y construyen Polestar, el motor de Alfa"))'),
    ("Alfa/UI/Thanks.lua", 'join:SetText(L["Alfa is open source:"])',
     lambda cfg: 'join:SetText(ns.T("Polestar es de código abierto:"))'),
    ("Alfa/UI/Thanks.lua", 'closing:SetText(L["Thank you for making Alfa possible."])',
     lambda cfg: 'closing:SetText(ns.T("Gracias por hacer posible el motor de Alfa."))'),
    # 1.4.0 (83): la flecha decía «Ve a Ve al lugar 1»: un punto sin lugar
    # conocido cuyo texto ya empieza con un verbo («Ve al…», «Habla con…»,
    # «Vuelve a…», «Go to…», en cualquier idioma) se dice tal cual.
    ("Alfa/Core/Engine.lua", "function Own.onThroughZone(s, goal)\n",
     _fijo("-- Alfa 1.4.0: ¿el texto de un punto ya empieza con un verbo? (la primera\n"
           "-- palabra de una acción del idioma, o una de las de siempre).\n"
           "local VERBOS_FIJOS = { go = true, head = true, ['return'] = true, run = true, walk = true, travel = true,\n"
           "\tfollow = true, take = true, use = true, ride = true, fly = true, enter = true, talk = true, speak = true,\n"
           "\tve = true, vuelve = true, regresa = true, habla = true, entra = true, sigue = true, camina = true, corre = true,\n"
           "\tusa = true, toma = true, vuela = true, cruza = true, sube = true, baja = true, busca = true,\n"
           "\tva = true, ['rends-toi'] = true, retourne = true, parle = true, entre = true, prends = true, utilise = true, suis = true,\n"
           "\tgeh = true, gehe = true, sprich = true, kehre = true, betritt = true, reise = true, fliege = true, folge = true, benutze = true,\n"
           "\t['vá'] = true, volte = true, fale = true, siga = true, pegue = true, ir = true,\n"
           "\t['Иди'] = true, ['Идите'] = true, ['Отправляйтесь'] = true, ['Поговорите'] = true, ['Вернитесь'] = true }\n"
           "-- 1.4.0: también la acción traducida entera como prefijo: en chino,\n"
           "-- japonés o coreano no hay espacios («前往暴风城») y en francés «Aller à»\n"
           "-- son dos palabras. Tras el prefijo no sigue una letra (ASCII) más: así\n"
           "-- «Entrada» no cuenta como «Entra».\n"
           "function Own.conPrefijo(text, v)\n"
           "\tv = v:match('^%s*(.-)%s*$')\n"
           "\tif v == '' then return false end\n"
           "\tlocal t = text:match('^%s*(.*)$')\n"
           "\tif t:sub(1, #v) ~= v and t:sub(1, #v):lower() ~= v:lower() then return false end\n"
           "\tlocal c = t:byte(#v + 1)\n"
           "\treturn not c or c >= 128 or not string.char(c):match('%w')\n"
           "end\n"
           "function Own.empiezaConVerbo(text)\n"
           "\tif type(text) ~= 'string' then return false end\n"
           "\tlocal w = text:match('^%s*([^%s,.:;]+)')\n"
           "\tif not w then return false end\n"
           "\tif VERBOS_FIJOS[w] or VERBOS_FIJOS[w:lower()] then return true end\n"
           "\tw = w:lower()\n"
           "\tfor _, k in ipairs({ 'Go to', 'Talk to', 'Enter', 'Fly to', 'Click', 'Kill', 'Collect', 'Turn in', 'Accept', 'Wait', 'Use' }) do\n"
           "\t\tlocal v = rawget(L, k)\n"
           "\t\tlocal p = type(v) == 'string' and v:match('^%s*([^%s,.:;]+)')\n"
           "\t\tif p and p:lower() == w then return true end\n"
           "\t\tif type(v) == 'string' and Own.conPrefijo(text, v) then return true end\n"
           "\tend\n"
           "\treturn false\n"
           "end\n"
           "ns.EmpiezaConVerbo = Own.empiezaConVerbo -- (para el banco)\n\n"
           "function Own.onThroughZone(s, goal)\n")),
    ("Alfa/Core/Engine.lua",
     "\t\tif place or goal.text then return L[\"Go to\"], place or goal.text, \"place\", mapName end\n",
     _fijo("\t\tif not place and Own.empiezaConVerbo(goal.text) then return \"\", goal.text, \"text\", mapName end\n"
           "\t\tif place or goal.text then return L[\"Go to\"], place or goal.text, \"place\", mapName end\n")),
    # 1.4.0 (83): Comodidades > Rastreadores > «Reiniciar sesión» no decía nada
    # al tocarlo (prueba_botones: «sin efecto»): ahora confirma.
    ("Alfa/QoL/Options.lua", 'onClick = function() if QoL.XP then QoL.XP.ResetSession() end end },',
     lambda cfg: 'onClick = function() if QoL.XP then QoL.XP.ResetSession() ns.Print(ns.T("Listo: tus PE por hora empiezan de cero.")) end end },'),
    # 1.4.0 (83): con letra grande el número («40») salía «…»: se medía antes
    # de que la letra creciera. Sin ancho fijo, el número siempre cabe entero.
    ("Alfa/UI/Thanks.lua", 'r.Count:SetWidth(e[2] and W.TextWidth(r.Count) or 0)',
     lambda cfg: 'r.Count:SetWidth(0)'),
    ("Alfa/UI/Thanks.lua", 'r.Name:SetWidth(inner - 22 - 10 - (e[2] and r.Count:GetWidth() + 8 or 0))',
     lambda cfg: 'r.Name:SetWidth(inner - 22 - 10 - (e[2] and W.TextWidth(r.Count) * 1.25 + 10 or 0))'),
]

# 1.3.3: «Usa tu piedra de hogar». El tramo de la piedra guarda a dónde te
# lleva (leg.place) y cuánto te ahorras (leg.saved, en segundos) para la placa
# de la flecha (motor/Alfa/Nav/Arrow.lua, pintarPiedra); y el botón seguro de
# la piedra (AlfaHearthButton) también sale con ese tramo de la ruta, no solo
# con una meta `hearth` de la guía. Sus atributos los pone QoL.Secure, que
# espera a salir de combate. Se pone al día al cambiar la ruta.
PARCHES += [
    ("Alfa/Nav/Travel.lua",
     'leg.label = format(L["Hearth to %s"], p.hearthName or Travel.PlaceName(vref[to]))',
     lambda cfg: 'leg.place = p.hearthName or Travel.PlaceName(vref[to]) -- Alfa 1.3.3: la placa de la piedra\n'
                 '\t\t\tleg.label = format(L["Hearth to %s"], leg.place)'),
    ("Alfa/Nav/Travel.lua",
     'first.label = format(L["%s: saves %d min"], first.label, floor(saved / 60))',
     lambda cfg: 'first.label = format(L["%s: saves %d min"], first.label, floor(saved / 60))\n'
                 '\t\t\tfirst.saved = saved -- Alfa 1.3.3: la placa de la piedra'),
    ("Alfa/QoL/Buttons.lua",
     'function Buttons.WantsHearth(view)\n\tif not view then view = QoL.CurrentStep() end\n',
     lambda cfg: 'function Buttons.WantsHearth(view)\n'
                 '\t-- Alfa 1.3.3: la ruta va por la piedra (un tramo `hearth`): el boton tambien sale.\n'
                 '\tlocal T = ns.Nav and ns.Nav.travel\n'
                 '\tlocal okL, leg = false, nil\n'
                 '\tif T and T.CurrentLeg then okL, leg = pcall(T.CurrentLeg) end\n'
                 '\tif okL and type(leg) == "table" and leg.kind == "hearth" then return canHearth() end\n'
                 '\tif not view then view = QoL.CurrentStep() end\n'),
    ("Alfa/QoL/Buttons.lua",
     'applyItem(hearthButton, QoL.On("hearthButton") and guideShown and view and Buttons.WantsHearth(view) and Client.HEARTHSTONE or nil)',
     lambda cfg: 'applyItem(hearthButton, QoL.On("hearthButton") and guideShown and Buttons.WantsHearth(view) and Client.HEARTHSTONE or nil) -- Alfa 1.3.3'),
    ("Alfa/QoL/Buttons.lua", 'ns.On("WAYPOINT_CHANGED", refreshSoon)\n',
     lambda cfg: 'ns.On("WAYPOINT_CHANGED", refreshSoon)\nns.On("ROUTE_CHANGED", refreshSoon) -- Alfa 1.3.3: el tramo de la piedra\n'),
]

# 1.3.7 (arreglos): IsInInstance puede dar un valor secreto; un secreto no se
# prueba en un if (`if not inside`). Se lee con readable primero: secreto o no
# legible cuenta como «afuera», igual que sin la función.
PARCHES += [
    ("Alfa/Core/Compat.lua",
     '\tlocal inside, kind = IsInInstance()\n\tif not inside then return false end\n\treturn true, kind\n',
     lambda cfg: '\tlocal inside, kind = IsInInstance()\n'
                 '\tif isSecret(inside) or not inside then return false end -- Alfa 1.3.7: secretos\n'
                 '\treturn true, readable(kind)\n'),
]

# Textos que se agregan al final de un archivo: las traducciones de lo nuevo.
# Textos del motor que el paquete de idioma de Polestar deja en inglés.
SIN_TRADUCIR_ES = {"Recorder": "Grabadora"}
# 1.4.1 (Toxic: «el mensaje del elevador sigue siendo el de Polestar»): los
# textos del motor que se leen al viajar, con la voz de Alfa (se agregan al
# final del idioma: el último L[...] manda).
VOZ_ALFA_ES = {
    "Walk to the lift in %s": "Ve al elevador en %s",
    "Walk to the lift": "Ve al elevador",
    "Ride the elevator up": "Sube en el elevador",
    "Ride the elevator down": "Baja en el elevador",
    "Ride the elevator": "Toma el elevador",
    "Lift here, leaves in %s": "¡El elevador ya está aquí! Sale en %s",
    "Next lift in %s": "El próximo elevador sale en %s",
    "%s, north lift": "%s, elevador norte",
    "%s, south lift": "%s, elevador sur",
    "%s, east lift": "%s, elevador este",
    "%s, west lift": "%s, elevador oeste",
    "Lift: average wait %s": "Elevador: sueles esperar %s",
    "Lift to %s": "Elevador a %s",
}

AGREGADOS = [
    (f"Alfa_{loc}/Interface.lua",
     "\n-- Alfa: pagina Acerca de\n" + "".join(f'L["{n}"] = "{es}"\n' for _, n, es in ACERCA)
     + "-- Alfa: textos que el paquete dejaba en ingles\n"
     + "".join(f'L["{en}"] = "{es}"\n' for en, es in SIN_TRADUCIR_ES.items())
     + "-- Alfa 1.4.1: los viajes con la voz de Alfa\n"
     + "".join(f'L["{en}"] = "{es}"\n' for en, es in VOZ_ALFA_ES.items()))
    for loc in ("esMX", "esES")
]



# 1.3.4 (la manada ligera): guías con pasos diferidos (tools/diferir.py,
# docs/DISENO-GUIAS-DIFERIDAS.md). Lo que antes recorría los pasos de TODAS
# las guías pregunta primero qué guías tocan una misión (Guides.QuestGuides,
# desde la ficha `qref`) y abre solo esas.
PARCHES += [
    ("Alfa/Core/Guides.lua",
     "function Guides.List()\n",
     lambda c: '''-- Alfa (1.3.4): which guides may touch quest q, from their headers' `qref`
-- (tools/diferir.py writes it: q any `quest = N`, p the `pre`/`preAll`, c the
-- `closedBy`), so a lookup over every guide reads the steps of a few only. A
-- guide without one (imported, or not deferred) is read once to fill it.
-- Candidates: one may touch q only in a way the caller then skips; none that
-- touches it is left out. Ids in registration order; nil for none.
local questIndex
function Guides.QuestGuides(kind, q)
	if not questIndex then
		local idx = { q = {}, p = {}, c = {} }
		local function add(k, n, id)
			if type(n) ~= "number" then return end
			local list = idx[k][n]
			if not list then
				idx[k][n] = { id }
			elseif list[#list] ~= id then
				list[#list + 1] = id
			end
		end
		for i = 1, #order do
			local id = order[i]
			local g = guides[id]
			local ref = g and rawget(g, "qref")
			if type(ref) == "table" then
				for _, k in ipairs({ "q", "p", "c" }) do
					for _, n in ipairs(type(ref[k]) == "table" and ref[k] or {}) do add(k, n, id) end
				end
			elseif g then
				for _, step in ipairs(g.steps or {}) do
					for _, goal in ipairs(step.goals or {}) do
						add("q", goal.quest, id)
						for _, n in ipairs(type(goal.pre) == "table" and goal.pre or {}) do add("p", n, id) end
						for _, n in ipairs(type(goal.preAll) == "table" and goal.preAll or {}) do add("p", n, id) end
						for _, n in ipairs(type(goal.closedBy) == "table" and goal.closedBy or {}) do add("c", n, id) end
					end
				end
			end
		end
		questIndex = idx
	end
	local by = questIndex[kind]
	return by and by[q] or nil
end
ns.On("GUIDES_REGISTERED", function() questIndex = nil end)
ns.On("PACKS_CHANGED", function() questIndex = nil end)

function Guides.List()
'''),
    # Soltar pasos en combate es trabajo de más: espera a que termine.
    ("Alfa/Core/Guides.lua",
     "function Own.sweep()\n\tlocal E = ns.Engine\n",
     lambda c: "function Own.sweep()\n\tif InCombatLockdown and InCombatLockdown() then Own.sweepAfter = true return end\n\tlocal E = ns.Engine\n"),
    ("Alfa/Core/Guides.lua",
     "ns.On(\"TABS_CHANGED\", Own.sweep)\n",
     lambda c: "ns.On(\"TABS_CHANGED\", Own.sweep)\nns.RegisterEvent(\"PLAYER_REGEN_ENABLED\", function()\n\tif Own.sweepAfter then Own.sweepAfter = nil; Own.sweep() end\nend)\n"),
    # Closes: el índice por misión se arma al preguntar, con las guías candidatas.
    ("Alfa/Core/Closes.lua",
     '''local function guideIndex()
	if index then return index end
	index = {}
	local Guides = ns.Guides
	for _, h in ipairs(Guides.List()) do
		local g = Guides.Get(h.id)
		for _, step in ipairs(g and g.steps or {}) do
			for _, goal in ipairs(step.goals) do
				if goal.t == "accept" and type(goal.closedBy) == "table" then
					for _, by in ipairs(goal.closedBy) do
						local list = index[by]
						if not list then
							list = {}
							index[by] = list
						end
						list[#list + 1] = { goal = goal, step = step, guide = g }
					end
				end
			end
		end
	end
	return index
end''',
     lambda c: '''-- Alfa (1.3.4): built per quest when asked, from the guides that may name
-- it in a `closedBy` (Guides.QuestGuides), not from every guide's steps.
local function guideIndex()
	if index then return index end
	index = setmetatable({}, { __index = function(t, by)
		local Guides, list = ns.Guides, false
		for _, id in ipairs(Guides.QuestGuides("c", by) or {}) do
			local g = Guides.Get(id)
			for _, step in ipairs(g and g.steps or {}) do
				for _, goal in ipairs(step.goals) do
					if goal.t == "accept" and type(goal.closedBy) == "table" then
						for _, b in ipairs(goal.closedBy) do
							if b == by then
								list = list or {}
								list[#list + 1] = { goal = goal, step = step, guide = g }
							end
						end
					end
				end
			end
		end
		rawset(t, by, list)
		return list
	end })
	return index
end'''),
    # Unlocks: igual, tres índices que se llenan por misión.
    ("Alfa/Core/Unlocks.lua",
     '''local function guideIndex()
	if index then return index end
	local follow, accepts, turnins = {}, {}, {}
	local Guides = ns.Guides
	for _, h in ipairs(Guides.List()) do
		local g = Guides.Get(h.id)
		for _, step in ipairs(g and g.steps or NONE) do
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if q and goal.t == "accept" then
					local e = { goal = goal, step = step, guide = g }
					push(accepts, q, e)
					for _, p in ipairs(type(goal.pre) == "table" and goal.pre or NONE) do push(follow, p, e) end
					for _, p in ipairs(type(goal.preAll) == "table" and goal.preAll or NONE) do push(follow, p, e) end
				elseif q and goal.t == "turnin" then
					push(turnins, q, { goal = goal, step = step, guide = g })
				end
			end
		end
	end
	index = { follow = follow, accepts = accepts, turnins = turnins }
	return index
end''',
     lambda c: '''-- Alfa (1.3.4): each map fills per quest when asked, from the guides that
-- may touch it (Guides.QuestGuides), not from every guide's steps. Same
-- entries in the same order as reading them all.
local function lazy(kind, collect)
	return setmetatable({}, { __index = function(t, q)
		local Guides, list = ns.Guides, {}
		for _, id in ipairs(Guides.QuestGuides(kind, q) or NONE) do
			local g = Guides.Get(id)
			for _, step in ipairs(g and g.steps or NONE) do
				for _, goal in ipairs(step.goals) do collect(list, q, goal, step, g) end
			end
		end
		list = #list > 0 and list or false
		rawset(t, q, list)
		return list
	end })
end

local function guideIndex()
	if index then return index end
	index = {
		accepts = lazy("q", function(list, q, goal, step, g)
			if goal.quest == q and goal.t == "accept" then list[#list + 1] = { goal = goal, step = step, guide = g } end
		end),
		turnins = lazy("q", function(list, q, goal, step, g)
			if goal.quest == q and goal.t == "turnin" then list[#list + 1] = { goal = goal, step = step, guide = g } end
		end),
		follow = lazy("p", function(list, p, goal, step, g)
			if goal.quest and goal.t == "accept" then
				for _, x in ipairs(type(goal.pre) == "table" and goal.pre or NONE) do
					if x == p then list[#list + 1] = { goal = goal, step = step, guide = g } end
				end
				for _, x in ipairs(type(goal.preAll) == "table" and goal.preAll or NONE) do
					if x == p then list[#list + 1] = { goal = goal, step = step, guide = g } end
				end
			end
		end),
	}
	return index
end'''),
]



# 1.3.5: ClassToast y FollowLog miran la ficha (qref) antes de armar una guía.
PARCHES += [
    ("Alfa/UI/ClassToast.lua",
     '''	local chain, other = C.ChainOf(q), nil
	for _, h in ipairs(G.List()) do
		if h.category == "Class" and (not G.GuideMatches or G.GuideMatches(h, p)) then
			local g = G.Get(h.id)
			for _, step in ipairs(g and g.steps or {}) do''',
     lambda c: '''	local chain, other = C.ChainOf(q), nil
	-- Alfa (1.3.5): a guide whose header (qref, tools/diferir.py) names no
	-- quest of q's chain can't be the answer; its steps stay unread.
	local function puede(g)
		local ref = g and rawget(g, "qref")
		if type(ref) ~= "table" or type(ref.q) ~= "table" then return true end
		for _, n in ipairs(ref.q) do
			if n == q or (C.Entry(n) ~= nil and C.ChainOf(n) == chain) then return true end
		end
		return false
	end
	for _, h in ipairs(G.List()) do
		if h.category == "Class" and (not G.GuideMatches or G.GuideMatches(h, p)) and puede(G.Get(h.id)) then
			local g = G.Get(h.id)
			for _, step in ipairs(g and g.steps or {}) do'''),
    ("Alfa/Core/Guides.lua",
     '''	local own, best, bestN = score(g), nil, 0
	for _, other in ipairs(r.guides) do
		local o = other ~= id and Guides.Get(other)
		if o and (o.category == nil or o.category == "Leveling") and guideMatches(o, player) then
			local n = score(o)''',
     lambda c: '''	-- Alfa (1.3.5): the most a guide can score, from its header (qref):
	-- one that can't beat the best so far (or the tab's own) is not read.
	local function bound(guide)
		-- A tab's guide with steps put in from other guides (Own.rebuilt:
		-- feeders) holds quests its header doesn't list: read it.
		if rawget(guide, "feeders") ~= nil or rawget(guide, "fromBase") ~= nil then return math.huge end
		local ref = rawget(guide, "qref")
		if type(ref) ~= "table" or type(ref.q) ~= "table" then return math.huge end
		local n = 0
		for _, q in ipairs(ref.q) do if log[q] then n = n + 1 end end
		return n
	end
	local own, best, bestN = score(g), nil, 0
	for _, other in ipairs(r.guides) do
		local o = other ~= id and Guides.Get(other)
		if o and (o.category == nil or o.category == "Leveling") and guideMatches(o, player) and bound(o) > math.max(bestN, own) then
			local n = score(o)'''),
]



# 1.3.5: eventos más baratos en el motor.
PARCHES += [
    # Un ayudante: fn una sola vez por cuadro aunque la llamen varias veces.
    ("Alfa/Core/Init.lua",
     "function ns.NewTimer(seconds, fn) return C_Timer.NewTimer(seconds, ns.Safe(fn)) end\n",
     lambda c: '''function ns.NewTimer(seconds, fn) return C_Timer.NewTimer(seconds, ns.Safe(fn)) end

-- Alfa (1.3.5): g(...) any number of times in a frame runs fn once, on the
-- next frame, with the last call's arguments (events that come in bursts:
-- a zone change fires two or three at once).
function ns.Coalesced(fn)
	local pending, args, n = false, {}, 0
	local function run()
		pending = false
		call(fn, unpack(args, 1, n))
	end
	return function(...)
		n = select("#", ...)
		for i = 1, n do args[i] = select(i, ...) end
		if pending then return end
		pending = true
		C_Timer.After(0, run)
	end
end

-- Alfa (1.3.5): a unit event for these units only (the client filters the
-- rest: in a raid, UNIT_SPELLCAST_* and UNIT_AURA come hundreds of times a
-- second from everyone). fn(event, ...) like ns.RegisterEvent's.
function ns.RegisterUnitOnly(event, units, fn)
	local f = CreateFrame("Frame")
	if not pcall(f.RegisterUnitEvent, f, event, units[1], units[2]) then
		if not pcall(f.RegisterEvent, f, event) then return nil end
	end
	f:SetScript("OnEvent", function(_, ev, ...) call(fn, ev, ...) end)
	return f
end
'''),
    ("Alfa/Core/Engine.lua",
     'ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)',
     lambda c: 'ns.RegisterUnitOnly("UNIT_SPELLCAST_SUCCEEDED", { "player" }, function(_, unit, _, spellID)'),
    ("Alfa/Nav/Nav.lua",
     '''	"PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
}) do
	ns.RegisterEvent(event, situationChanged)
end''',
     lambda c: '''	"PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
}) do
	ns.RegisterEvent(event, Nav.situationOnce)
end'''),
    ("Alfa/Nav/Nav.lua",
     "local function situationChanged()\n",
     lambda c: "local situationChanged\n-- Alfa (1.3.5): the zone events of one change come together: once a frame.\nNav.situationOnce = ns.Coalesced(function() situationChanged() end)\nfunction situationChanged()\n"),
    ("Alfa/Nav/Travel.lua",
     '''for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do
	ns.RegisterEvent(event, onZone)
end''',
     lambda c: '''-- Alfa (1.3.5): the zone events of one change come together: once a frame.
local onZoneOnce = ns.Coalesced(onZone)
for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do
	ns.RegisterEvent(event, onZoneOnce)
end'''),
]



# 1.3.5: Names.Learn recuerda los GUID ya vistos (placas, ratón, objetivo).
PARCHES += [
    ("Alfa/Core/Names.lua",
     """	local guid = C.Readable(UnitGUID(unit))
	if type(guid) ~= "string" then return nil end
	local gk, _, _, _, _, sid = strsplit("-", guid)""",
     lambda c: """	local guid = C.Readable(UnitGUID(unit))
	if type(guid) ~= "string" then return nil end
	-- Alfa (1.3.5): a creature seen a moment ago (its plate, the mouse, the
	-- target) was learned then: no split, no lookups.
	local seen = Names.seenGuids
	if not seen or Names.seenCount > 400 or Names.seenStore ~= mine then
		seen = {}
		Names.seenGuids, Names.seenCount, Names.seenStore = seen, 0, mine
	end
	local was = seen[guid]
	if was then return was end
	local learned = Names.learnGuid(unit, guid, mine, C)
	-- Only a name learned is kept: one not loaded yet is asked again.
	if learned then
		seen[guid] = learned
		Names.seenCount = Names.seenCount + 1
	end
	return learned
end

function Names.learnGuid(unit, guid, mine, C)
	local gk, _, _, _, _, sid = strsplit("-", guid)"""),
    ("Alfa/Core/Names.lua",
     "\t\t\tif #order > LEARN_CAP then prune(mine) end\n",
     lambda c: "\t\t\t-- Alfa (1.3.5): what the GUID cache remembers may be pruned now.\n\t\t\tif #order > LEARN_CAP then prune(mine) Names.seenGuids = nil end\n"),
]




# 1.3.5: el reloj de la carga (/alfa rendimiento) y la siguiente guía armada.
PARCHES += [
    ("Alfa/Core/Init.lua",
     "local ADDON, ns = ...\nAlfa = ns\n",
     lambda c: '''local ADDON, ns = ...
Alfa = ns
-- Alfa (1.3.5): how long Alfa takes to load and start (/alfa rendimiento):
-- start (its first file), last (the last Alfa addon loaded before login),
-- login (the login callbacks, the guides they load included). In ms.
ns.loadClock = { start = debugprofilestop and debugprofilestop() or nil }
'''),
    ("Alfa/Core/Init.lua",
     '''local function onLogin()
	ns.UnregisterEvent("PLAYER_LOGIN", onLogin)
	loggedIn = true
	local queue = loginQueue
	loginQueue = nil
	for i = 1, #queue do call(queue[i]) end
end''',
     lambda c: '''local function onLogin()
	ns.UnregisterEvent("PLAYER_LOGIN", onLogin)
	loggedIn = true
	local t0 = debugprofilestop and debugprofilestop()
	local queue = loginQueue
	loginQueue = nil
	for i = 1, #queue do call(queue[i]) end
	if t0 then ns.loadClock.login = debugprofilestop() - t0 end
end
-- Alfa (1.3.5): the last of Alfa's addons loaded before login.
ns.RegisterEvent("ADDON_LOADED", function(_, name)
	if loggedIn or type(name) ~= "string" or name:sub(1, 4) ~= "Alfa" then return end
	if debugprofilestop then ns.loadClock.last = debugprofilestop() end
end)'''),
    ("Alfa/Core/Guides.lua",
     '''function Guides.Release(id)
	local def = guides[id]
	if not (def and Own.live[id] and type(rawget(def, "stepsSrc")) == "string") then return false end''',
     lambda c: '''-- Alfa (1.3.5): the guides an open tab's route goes to next (`next` and
-- every `nextChoices`) stay read: Alfa_Rutas/Siguiente.lua reads them ahead,
-- so moving on to one has no wait. Whoever releases (the sweep, a plan) asks.
function Own.aheadOfTabs()
	local E = ns.Engine
	local out = {}
	if not (E and E.TabIds) then return out end
	for tid in pairs(E.TabIds()) do
		local g = guides[tid]
		local nx = g and rawget(g, "next")
		if type(nx) == "string" then out[nx] = true end
		local ch = g and rawget(g, "nextChoices")
		if type(ch) == "table" then
			for _, c in ipairs(ch) do
				local cid = type(c) == "table" and (c.id or c.guide) or c
				if type(cid) == "string" then out[cid] = true end
			end
		end
	end
	return out
end

function Guides.Release(id)
	local def = guides[id]
	if not (def and Own.live[id] and type(rawget(def, "stepsSrc")) == "string") then return false end
	if Own.aheadOfTabs()[id] then return false end'''),
]

# 1.3.7: con la bitácora llena, aceptar sola una misión de la guía daba el
# error rojo del juego. Alfa_Comodidades/Misiones.lua (ns.LogFullHold) la deja
# y avisa una vez; las que el juego ya aceptó solo (QuestGetAutoAccept) siguen.
PARCHES += [
    ("Alfa/Core/Automation.lua",
     '\tnoteActed()\n\tif QuestGetAutoAccept and QuestGetAutoAccept() then',
     lambda c: '\tif ns.LogFullHold and ns.LogFullHold(q) then return false end -- Alfa 1.3.7: bitacora llena\n'
               '\tnoteActed()\n'
               '\tif QuestGetAutoAccept and QuestGetAutoAccept() then'),
]

# 1.3.7: hasta 12 guías a la vez (antes 6). El tope es un local del motor que
# usan abrir, reabrir una cerrada, guardar/restaurar al entrar y la ficha de
# tus personajes: se cambia de raíz. Lleno, abrir otra no se bloquea: Alfa
# quita sola la más vieja que no sigues ni fijaste (Engine.HacerLugar, de
# Alfa_Rutas/EnCurso.lua). Solo lo que abre el jugador (no lo automático).
PARCHES += [
    ("Alfa/Core/Engine.lua",
     "local MAX_TABS = 6\nEngine.MAX_TABS = MAX_TABS\n",
     _fijo("local MAX_TABS = 12 -- Alfa 1.3.7: 12 guías a la vez (Polestar: 6)\nEngine.MAX_TABS = MAX_TABS\n")),
    # Las cerradas que se recuerdan (Reabrir, Deshacer de «Quitar todas»): más que las abiertas.
    ("Alfa/Core/Engine.lua",
     "Own.MAX_CLOSED = 10\n",
     _fijo("Own.MAX_CLOSED = 24 -- Alfa 1.3.7: más que las 12 abiertas (Polestar: 10)\n")),
    ("Alfa/Core/Engine.lua",
     "\tif #tabs >= MAX_TABS then return nil end\n\tlocal tab = { guide = g, passedUpTo = 0,",
     _fijo("\t-- Alfa 1.3.7: lleno, Alfa hace lugar (quita la más vieja que no sigues ni fijaste).\n"
           "\tif #tabs >= MAX_TABS and not auto and type(Engine.HacerLugar) == \"function\" then pcall(Engine.HacerLugar, id) end\n"
           "\tif #tabs >= MAX_TABS then return nil end\n\tlocal tab = { guide = g, passedUpTo = 0,")),
    ("Alfa/Alts/Snapshot.lua",
     "local MAX_TABS = 6\nlocal RIDING = 762\n",
     _fijo("local MAX_TABS = 12 -- Alfa 1.3.7: las mismas 12 del motor\nlocal RIDING = 762\n")),
]

# 1.3.8 (Facciones): la Horda y la Alianza, cada una por su lado. Lo que el
# motor oye de otros (el avance de misiones del grupo, los barcos de la
# hermandad, el grupo o la banda) se ignora si el juego dice que quien lo
# manda es de la otra facción (un grupo de facciones mezcladas). Estos
# mensajes no llevan marca de facción para que los Alfa viejos los sigan
# entendiendo; solo viajan por PARTY, RAID y GUILD (Alfa_Nucleo/Faccion.lua).
_AJENA = ("local FA = rawget(_G, \"AlfaNucleo\") if type(FA) == \"table\" and type(FA.FaccionAjena) == \"function\" "
          "and FA.FaccionAjena(sender) then return end -- Alfa 1.3.8: la otra facción, no")
PARCHES += [
    ("Alfa/Quests/Party.lua",
     '\tif prefix ~= Party.PREFIX or channel ~= "PARTY" or type(sender) ~= "string" then return end\n'
     '\tlocal key = C.SenderName(sender)\n',
     _fijo('\tif prefix ~= Party.PREFIX or channel ~= "PARTY" or type(sender) ~= "string" then return end\n'
           f'\t{_AJENA}\n'
           '\tlocal key = C.SenderName(sender)\n')),
    ("Alfa/Nav/Transit.lua",
     "\tif not fromThisRealm(sender) then return end\n\tlocal now = Transit.Now()\n",
     _fijo(f"\tif not fromThisRealm(sender) then return end\n\t{_AJENA}\n\tlocal now = Transit.Now()\n")),
    # Las guías de clase de niveles lejanos (más de 10 por encima o 10 por
    # debajo de su último nivel) no se arman al entrar para ver si se ofrecen:
    # sus pasos se leen solo cuando las pides (la Biblioteca, la búsqueda y
    # «Planes» las siguen viendo por su ficha).
    ("Alfa/QoL/ClassQuests.lua",
     "function ClassQuests.Ready()\n",
     _fijo("-- Alfa 1.3.8: una guía de clase lejos de tu nivel no se arma al entrar.\n"
           "ClassQuests.LEJOS = 10\n"
           "function ClassQuests.Lejana(g, level)\n"
           "\tlocal lo, hi = tonumber(g and rawget(g, \"minLevel\")), tonumber(g and rawget(g, \"maxLevel\"))\n"
           "\tif lo and lo > level + ClassQuests.LEJOS then return true end\n"
           "\treturn hi ~= nil and hi < level - ClassQuests.LEJOS\n"
           "end\n\n"
           "function ClassQuests.Ready()\n")),
    ("Alfa/QoL/ClassQuests.lua",
     '\t\tif h.category == "Class" and due and G.GuideMatches(h, player) and E.GetGuideState(h.id) == "new" then\n',
     _fijo('\t\tif h.category == "Class" and due and G.GuideMatches(h, player) and E.GetGuideState(h.id) == "new"\n'
           '\t\t\tand not ClassQuests.Lejana(G.Get(h.id), level) then -- Alfa 1.3.8\n')),
]

# 1.3.9: la tarjeta del viaje de la flecha (motor/Alfa/Nav/Arrow.lua) sabe,
# mientras caminas al muelle, qué tramo sigue (el barco, el zepelín...).
PARCHES += [
    ("Alfa/Nav/Travel.lua",
     "function Travel.CurrentLeg()\n",
     _fijo("-- Alfa 1.3.9: el tramo que sigue al de ahora (o nil).\n"
           "function Travel.NextLeg()\n"
           "\treturn legs and legs[ci + 1]\n"
           "end\n\n"
           "function Travel.CurrentLeg()\n")),
]

# 1.4.0 (la manada firme, plan 4): guías por tramo de nivel (tools/tramos.py).
# Los pasos de cada guía (su stepsSrc) viven en un paquete a pedido por tramo
# (Alfa_Guides_Horde_Pasos1...); la ficha dice cuál (`stepsPart`). La primera
# lectura de sus pasos carga ese paquete: fuera de combate con Data.Pack; en
# combate solo si hacen falta ya (una guía abierta, su plan o la que el jugador
# acaba de pedir), directo; las demás esperan al fin del combate (revisión).
PARCHES += [
    ("Alfa/Core/Guides.lua",
     '\tlocal deferred = rawget(def, "steps") == nil and isStr(def.stepsSrc)\n',
     lambda c: '\tlocal deferred = rawget(def, "steps") == nil and (isStr(def.stepsSrc) or isStr(rawget(def, "stepsPart"))) -- Alfa 1.4.0\n'),
    ("Alfa/Core/Guides.lua",
     'function Guides.Steps(def)\n\tlocal steps = rawget(def, "steps")\n\tif steps or type(rawget(def, "stepsSrc")) ~= "string" then return steps end\n',
     lambda c: '''-- Alfa (1.4.0): a guide's steps may sit in the addon of its level range
-- (tools/tramos.py: `stepsPart` in the header, the source handed in by
-- Polestar.RegisterGuideSteps). The first read of its steps loads that addon:
-- out of combat through Data.Pack; in combat only when the steps are wanted
-- right then (Own.wantedNow), straight from the client.
Own.stepSources = {} -- guide id -> steps source from its range's addon
Own.partReported = {} -- steps addon -> true once its failure is told
-- Alfa (1.4.0, revisión): steps addons whose load in combat failed: not
-- tried again on every read while the fight lasts (again once it ends).
Own.combatFailed = {}
-- A part named with "*" (a class guide of both factions, in each faction's
-- range addon) is the player's faction's. Alfa (1.4.0, revisión): never the
-- other faction's once the player's is known (that one needs the other
-- faction's whole guide pack): a missing part is told instead (Data.CheckInstall).
function Own.partsOf(part)
	if not part:find("*", 1, true) then return { part } end
	local mine = ns.Compat and ns.Compat.GetPlayerFaction and ns.Compat.GetPlayerFaction()
	if mine == "Horde" or mine == "Alliance" then return { (part:gsub("%*", mine)) } end
	return { (part:gsub("%*", "Horde")), (part:gsub("%*", "Alliance")) }
end

-- Alfa (1.4.0, revisión): in combat a steps addon (0.7 to 2 MB) is read in
-- only for a guide wanted right then: one an open tab shows (or the plan of
-- one being made, Engine.PlanningTab), or the one the player just asked for.
function Own.wantedNow(def)
	local E = ns.Engine
	if E and E.TabIds and E.TabIds()[def.id] then return true end
	if E and E.PlanningTab and E.PlanningTab() then return true end
	local N = rawget(_G, "AlfaNucleo")
	return type(N) == "table" and type(N.PidioJugador) == "function" and N.PidioJugador() == true
end

function Own.partSource(def)
	local part = rawget(def, "stepsPart")
	if type(part) ~= "string" then return nil end
	local src = Own.stepSources[def.id]
	Own.held = nil
	for _, name in ipairs(type(src) ~= "string" and Own.partsOf(part) or {}) do
		local ok, reason = ns.Data.Pack(name)
		if not ok and reason == "combat" then
			if Own.combatFailed[name] or not Own.wantedNow(def) then
				Own.held = true
			elseif C_AddOns and C_AddOns.LoadAddOn then
				pcall(C_AddOns.LoadAddOn, name)
				if type(Own.stepSources[def.id]) ~= "string" then Own.combatFailed[name] = true end
			end
		end
		src = Own.stepSources[def.id]
		if type(src) == "string" then break end
	end
	if type(src) ~= "string" then return nil end
	Own.held = nil
	rawset(def, "stepsSrc", src)
	return src
end
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if next(Own.combatFailed) then Own.combatFailed = {} end
end)

-- A guide whose range's addon is missing or turned off: one step that says
-- so, not kept (a later read tries the addon again), and the pack's problem
-- told once per addon. Alfa (1.4.0, revisión): the stand-in is marked
-- (`steps.alfaFalta`, "falta" or "combate", through a metatable so pairs and
-- rawget never see it): the Engine matches, maps and stores nothing of a
-- save against it (Own.falta), so the guide's progress stays as it was
-- until its steps are in. Held in combat it says so, and nothing is told.
Own.FALTA = { __index = { alfaFalta = "falta" } }
Own.EN_COMBATE = { __index = { alfaFalta = "combate" } }
function Own.partMissing(def)
	local part = rawget(def, "stepsPart")
	if type(part) ~= "string" then return nil end
	if Own.held then
		return setmetatable({ { title = def.title, goals = { { t = "note", text = ns.T("Los pasos de esta guía se leen al salir de combate.") } } } }, Own.EN_COMBATE)
	end
	local r = packs[def.pack]
	if r and not Own.partReported[part] then
		Own.partReported[part] = true
		problem(r, "guide-refused", (L["Guide %s was refused: %s."]):format(escape(def.id), escape("its steps' addon " .. part .. " is not loaded")), def.id)
	end
	return setmetatable({ { title = def.title, goals = { { t = "note", text = L["This guide could not be read."] } } } }, Own.FALTA)
end

-- Alfa (1.4.0, revisión): "falta" | "combate" when guide g (or the guide a
-- plan was made from) shows the stand-in step of Own.partMissing, else nil.
function Guides.FaltanPasos(g)
	local st = type(g) == "table" and g.steps
	return type(st) == "table" and st.alfaFalta or nil
end

function Guides.Steps(def)
	local steps = rawget(def, "steps")
	if steps then return steps end
	if type(rawget(def, "stepsSrc")) ~= "string" and not Own.partSource(def) then return Own.partMissing(def) end
'''),
    ("Alfa/Core/Guides.lua",
     '-- Guide id -> its baked legs (step -> string) from a race part, or nil.\n',
     lambda c: '''-- Alfa (1.4.0): a steps addon (tools/tramos.py) hands in the steps source of
-- its guides: { [guideId] = "return { ... }" }. Kept per id (a guide read in
-- again finds it), given to the guide on the first read of its steps
-- (Own.partSource). Strings only, never run here.
function ns.RegisterGuideSteps(packId, list)
	if type(packId) ~= "string" or type(list) ~= "table" or not packs[packId] then return end
	for id, src in pairs(list) do
		if type(id) == "string" and type(src) == "string" and ownsId(packId, id) then
			Own.stepSources[id] = src
		end
	end
end

-- Guide id -> its baked legs (step -> string) from a race part, or nil.
'''),
    ("Alfa/Core/Engine.lua",
     '\t\tlocal src = g and rawget(g, "steps") == nil and rawget(g, "stepsSrc")\n'
     '\t\tif g and Guides.GuideMatches(g, player) and type(src) == "string" then\n',
     lambda c: '''		local src = g and rawget(g, "steps") == nil and rawget(g, "stepsSrc")
		-- Alfa (1.4.0): a guide whose range's addon is not read in yet lists
		-- them in its header (`dungeonMaps`, tools/diferir.py and tramos.py).
		local dm = g and rawget(g, "steps") == nil and type(src) ~= "string" and type(rawget(g, "stepsPart")) == "string"
			and (type(rawget(g, "dungeonMaps")) == "table" and rawget(g, "dungeonMaps") or NONE)
		if dm and Guides.GuideMatches(g, player) then
			for _, map in ipairs(dm) do
				if type(map) == "number" then out[map] = true end
			end
		elseif g and Guides.GuideMatches(g, player) and type(src) == "string" then
'''),
    ("Alfa/Core/Engine.lua",
     '\t\tif g and Guides.GuideMatches(g, player) and rawget(g, "steps") == nil and type(rawget(g, "stepsSrc")) == "string" then\n',
     lambda c: '\t\tif g and Guides.GuideMatches(g, player) and rawget(g, "steps") == nil and (type(rawget(g, "stepsSrc")) == "string" or type(rawget(g, "stepsPart")) == "string") then -- Alfa 1.4.0\n'),
]


# 1.4.0 (plan 15): la pasada de valores secretos por el motor. Lo que el juego
# puede dar en secreto en combate y en mazmorras (combate, muerto, instancia,
# taxi, el hechizo que lanzas, el nombre/clase/nivel de un compañero, una aura)
# ya no se prueba en un if ni se compara crudo: pasa por Compat.Readable /
# Compat.InCombat / Compat.IsInInstance (un secreto cuenta como «no sé»).
# Prueba: tools/banco/prueba_140_secretos.lua.
SECRETOS_140 = [
    ("Alfa/Core/Engine.lua",
     '\tif UnitAffectingCombat and UnitAffectingCombat("player") then return true end',
     _fijo('\tif Compat().InCombat() then return true end -- Alfa 1.4.0: secretos')),
    ("Alfa/Core/Engine.lua",
     'if (UnitAffectingCombat and UnitAffectingCombat("player")) or st.sign ~= sign then',
     _fijo('if Compat().InCombat() or st.sign ~= sign then -- Alfa 1.4.0: secretos')),
    ("Alfa/Core/Engine.lua",
     'local fighting = UnitAffectingCombat and UnitAffectingCombat("player")',
     _fijo('local fighting = Compat().InCombat() -- Alfa 1.4.0: secretos')),
    ("Alfa/Core/Engine.lua",
     'if t == "die" then return not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) end',
     _fijo('if t == "die" then return not Compat().Readable(UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) end')),
    ("Alfa/Core/Engine.lua",
     'if UnitAffectingCombat and UnitAffectingCombat("player") then Spots.noteWork(c, px, py, GetTime()) end',
     _fijo('if Compat().InCombat() then Spots.noteWork(c, px, py, GetTime()) end -- Alfa 1.4.0: secretos')),
    ("Alfa/Core/Engine.lua",
     '\tif UnitIsDead and UnitIsDead(unit) then return nil end\n\treturn Compat().GetNpcID(unit)',
     _fijo('\tif UnitIsDead and Compat().Readable(UnitIsDead(unit)) then return nil end\n\treturn Compat().GetNpcID(unit)')),
    ("Alfa/Core/Engine.lua",
     'if IsInInstance and IsInInstance() then return "instance" end\n\tif UnitOnTaxi and UnitOnTaxi("player") then return "flight" end',
     _fijo('if Compat().IsInInstance() then return "instance" end -- Alfa 1.4.0: secretos\n'
           '\tif Compat().IsOnTaxi() then return "flight" end')),
    ("Alfa/Core/Engine.lua",
     'local spell = select(9, UnitCastingInfo("player"))',
     _fijo('local spell = Compat().Readable((select(9, UnitCastingInfo("player")))) -- Alfa 1.4.0: ni de índice')),
    ("Alfa/Core/Engine.lua",
     'if UnitAffectingCombat and UnitAffectingCombat("player") then return parked end',
     _fijo('if Compat().InCombat() then return parked end -- Alfa 1.4.0: secretos')),
    ("Alfa/Core/Engine.lua",
     'elseif UnitAffectingCombat and UnitAffectingCombat("player") then',
     _fijo('elseif Compat().InCombat() then -- Alfa 1.4.0: secretos')),
    ("Alfa/Nav/Travel.lua",
     'return UnitIsGhost ~= nil and UnitIsGhost("player") == true',
     _fijo('return UnitIsGhost ~= nil and ns.Compat.Readable(UnitIsGhost("player")) == true -- Alfa 1.4.0')),
    ("Alfa/QoL/Buttons.lua",
     'if UnitIsDead and UnitIsDead("target") then',
     _fijo('if UnitIsDead and ns.Compat.Readable(UnitIsDead("target")) then -- Alfa 1.4.0: secretos')),
    ("Alfa/QoL/Buttons.lua",
     'if UnitCanAttack and UnitCanAttack("player", "target") then return nil end',
     _fijo('if UnitCanAttack and ns.Compat.Readable(UnitCanAttack("player", "target")) then return nil end')),
    ("Alfa/QoL/Social.lua",
     'return UnitAffectingCombat and UnitAffectingCombat(unit) and true or false',
     _fijo('return readable(UnitAffectingCombat and UnitAffectingCombat(unit)) and true or false -- Alfa 1.4.0')),
    ("Alfa/Quests/Party.lua",
     'local concat = table.concat\n',
     _fijo('local concat = table.concat\n'
           '-- Alfa 1.4.0: conectado y caído de un compañero; un secreto es «no sé»\n'
           '-- (conectado, de pie). Leen la función del juego al llamarla.\n'
           'local function UnitIsConnected(u)\n'
           '\tlocal f = _G.UnitIsConnected\n'
           '\tif not f then return true end\n'
           '\tlocal v = f(u)\n'
           '\tif ns.Compat.IsSecret(v) then return true end\n'
           '\treturn v\n'
           'end\n'
           'local function UnitIsDeadOrGhost(u)\n'
           '\tlocal f = _G.UnitIsDeadOrGhost\n'
           '\tif not f then return false end\n'
           '\treturn ns.Compat.Readable(f(u)) and true or false\n'
           'end\n')),
    ("Alfa/Quests/Party.lua",
     '\t\tlevel = UnitLevel(unit)\n',
     _fijo('\t\tlevel = ns.Compat.Readable(UnitLevel(unit)) -- Alfa 1.4.0: secretos\n')),
    ("Alfa/Quests/Party.lua",
     'if unit and UnitClass then class = select(2, UnitClass(unit)) end',
     _fijo('if unit and UnitClass then class = ns.Compat.Readable((select(2, UnitClass(unit)))) end')),
    ("Alfa/Quests/Party.lua",
     'if unit and UnitRace then race = select(2, UnitRace(unit)) end',
     _fijo('if unit and UnitRace then race = ns.Compat.Readable((select(2, UnitRace(unit)))) end')),
    ("Alfa/Quests/Party.lua",
     'local sex = e.unit and UnitSex and UnitSex(e.unit)',
     _fijo('local sex = e.unit and UnitSex and ns.Compat.Readable(UnitSex(e.unit)) -- Alfa 1.4.0')),
    ("Alfa/UI/UI.lua",
     'if IsInInstance and IsInInstance() then return nil end',
     _fijo('if ns.Compat.IsInInstance() then return nil end -- Alfa 1.4.0: secretos')),
    ("Alfa/Nav/Transit.lua",
     'return inside and (kind == "pvp" or kind == "arena") or false',
     _fijo('if ns.Compat.IsSecret(inside) or ns.Compat.IsSecret(kind) then return false end -- Alfa 1.4.0\n'
           '\treturn inside and (kind == "pvp" or kind == "arena") or false')),
    ("Alfa/Maps/Maps.lua",
     '\tif not inside then return nil end\n\tlocal name, itype, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()\n'
     '\treturn name, itype or kind, difficultyID, instanceID\n',
     _fijo('\tif not readable(inside) then return nil end -- Alfa 1.4.0: secretos\n'
           '\tlocal name, itype, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()\n'
           '\treturn readable(name), readable(itype) or readable(kind), readable(difficultyID), readable(instanceID)\n')),
    ("Alfa/QoL/Death.lua",
     'local seconds = ok and type(aura) == "table" and readable(aura.duration)',
     _fijo('local seconds = ok and type(readable(aura)) == "table" and readable(aura.duration) -- Alfa 1.4.0')),
    ("Alfa/QoL/Rest.lua",
     'if not ok or type(aura) ~= "table" then return nil end',
     _fijo('if not ok or type(readable(aura)) ~= "table" then return nil end -- Alfa 1.4.0: secretos')),
]
PARCHES += SECRETOS_140

# 1.4.0 (plan 5): el Codex por partes (tools/tramos.py, partir_codex). Cada
# grupo de un paquete aparte se carga la primera vez que alguien pregunta por
# él; si el grupo ya está (un Codex sin partir), no se carga nada.
PARCHES += [
    ("Alfa/Lookup/Codex.lua",
     "-- group, id -> name, record string | nil (nil, nil when absent)\nlocal function entryOf(group, id)\n",
     lambda c: '''-- Alfa (1.4.0): the Codex in parts (tools/tramos.py): items in one
-- load-on-demand addon, NPCs and quests in another, read in the first time one of its groups is
-- asked for (the core, with the meta and the search index, as before). Out
-- of combat through Data.Pack; in combat never (see partWanted). A group
-- already in (a Codex not split) loads nothing.
local PART_OF = {
	item = "Alfa_Codex_Objetos", mount = "Alfa_Codex_Objetos", pet = "Alfa_Codex_Objetos", recipe = "Alfa_Codex_Objetos", tabard = "Alfa_Codex_Objetos",
	npc = "Alfa_Codex_Mundo", rare = "Alfa_Codex_Mundo", role = "Alfa_Codex_Mundo", object = "Alfa_Codex_Mundo", treasure = "Alfa_Codex_Mundo",
	quest = "Alfa_Codex_Mundo",
}
local partIn = {} -- part addon -> true once read in
-- Alfa (1.4.0, revisión): in combat no part is read in (1.8 and 3.4 MB, a
-- hitch mid-fight): "not there" for now (nothing kept), and the parts asked
-- for are read in once the fight ends (CODEX_LOADED again, so what showed
-- without them fills in).
local partWanted = {} -- part addon -> true: asked for in combat
local function need(group)
	local part = PART_OF[group]
	if not part or partIn[part] or chunks[group] then return true end
	local Data = ns.Data
	local ok, reason = false, nil
	if Data and Data.Pack then ok, reason = Data.Pack(part) end
	if not ok and reason == "combat" then partWanted[part] = true end
	if ok then partIn[part] = true end
	return ok
end
Codex.NeedGroup = need

-- The parts a window is about to use (Lookup, Dungeons, the Encyclopedia),
-- read in out of combat; in combat, once it ends. -> true when all are in.
function Codex.Preload(groups)
	local all = true
	for _, group in ipairs(type(groups) == "table" and groups or { "item", "npc" }) do
		if not need(group) then all = false end
	end
	return all
end

function Codex.PartsWanted()
	local out = {}
	for part in pairs(partWanted) do out[#out + 1] = part end
	table.sort(out)
	return out
end

local function partsAfterCombat()
	if not next(partWanted) then return end
	local list = partWanted
	partWanted = {}
	local function readIn()
		local any = false
		for part in pairs(list) do
			if not partIn[part] then
				local ok, reason = ns.Data.Pack(part)
				if ok then partIn[part], any = true, true elseif reason == "combat" then partWanted[part] = true end
			end
		end
		if any and meta and ns.Fire then ns.Fire("CODEX_LOADED", meta) end
	end
	local N = rawget(_G, "AlfaNucleo")
	if type(N) == "table" and type(N.AlLibre) == "function" then
		N.AlLibre("codex.partes", readIn, 3, { tipo = "pesado" })
	else
		readIn()
	end
end
ns.RegisterEvent("PLAYER_REGEN_ENABLED", partsAfterCombat)

-- group, id -> name, record string | nil (nil, nil when absent)
local function entryOf(group, id)
'''),
    ("Alfa/Lookup/Codex.lua",
     "local function nameOf(group, id)\n\treturn (entryOf(group, id))\nend\n",
     lambda c: "local function nameOf(group, id)\n\tif not need(group) then return nil end -- Alfa 1.4.0\n\treturn (entryOf(group, id))\nend\n"),
    ("Alfa/Lookup/Codex.lua",
     "\tif id == nil then return nil end\n\tif not c then\n",
     lambda c: "\tif id == nil then return nil end\n\tif not need(group) then return nil end -- Alfa 1.4.0: its part not in (combat): nothing kept\n\tif not c then\n"),
    ("Alfa/Lookup/Codex.lua",
     "\tif not (id and ready()) then return {} end\n\tlocal ids = followUps[id]\n",
     lambda c: "\tif not (id and ready() and need(\"quest\")) then return {} end\n\tlocal ids = followUps[id]\n"),
    ("Alfa/Lookup/Codex.lua",
     "\tif role == nil or not ready() then return {} end\n",
     lambda c: "\tif role == nil or not ready() or not need(\"role\") then return {} end\n"),
    ("Alfa/Lookup/Codex.lua",
     "\tif not ready() then return end\n\tlocal list = chunks[kind]\n",
     lambda c: "\tif not ready() or not need(kind) then return end\n\tlocal list = chunks[kind]\n"),
]

# 1.4.0 (plan 4, segunda vuelta): dónde empieza una guía sin leer sus pasos
# (`alfaStart` en la ficha, tools/tramos.py), para las sugerencias al entrar.
PARCHES += [
    ("Alfa/Core/Guides.lua",
     "\tlocal p = startOf[g]\n\tif p == nil then\n\t\tp = false\n",
     lambda c: '''	local p = startOf[g]
	-- Alfa (1.4.0): a guide whose steps are not read in says where it starts in
	-- its header (`alfaStart`, tools/tramos.py: the same first goal with map
	-- and coordinates), so ranking suggestions reads no steps.
	if p == nil and rawget(g, "steps") == nil then
		local known = rawget(g, "alfaStart")
		if type(known) == "table" then
			p = { map = known.map, x = known.x, y = known.y, f = known.f }
		elseif known == false then
			p = false
		end
		if p ~= nil then startOf[g] = p end
	end
	if p == nil then
		p = false
'''),
]


# 1.4.0 (revisión, arreglo 1): una guía cuyo paquete de pasos falta (o está
# apagado, o se aguantó en combate) enseña un paso de relleno marcado
# (`alfaFalta`, Guides.FaltanPasos). Con él no se calcula ni se guarda la forma,
# no se remapea ni se borra nada del avance guardado (palomitas, omitidos,
# `when`, la vista), y las cachés por guía no se quedan con el relleno: al
# volver el paquete todo sigue como estaba. Prueba: prueba_140_revision.lua.
PARCHES += [
    ("Alfa/Core/Engine.lua",
     "function Own.stepParts(g)\n",
     _fijo("-- Alfa (1.4.0, revisión): guide g shows the stand-in step of a missing\n"
           "-- steps addon (Guides.FaltanPasos): nothing of the save goes by it.\n"
           "function Own.falta(g)\n"
           "\treturn Guides.FaltanPasos and Guides.FaltanPasos(g) ~= nil or false\n"
           "end\n\n"
           "function Own.stepParts(g)\n")),
    ("Alfa/Core/Engine.lua", "\tOwn.partsCache[g] = parts\n",
     _fijo("\tif not Own.falta(g) then Own.partsCache[g] = parts end -- Alfa 1.4.0: never the stand-in\n")),
    ("Alfa/Core/Engine.lua", "\tOwn.shapeCache[g] = h\n",
     _fijo("\tif not Own.falta(g) then Own.shapeCache[g] = h end -- Alfa 1.4.0: never the stand-in\n")),
    ("Alfa/Core/Engine.lua", "\tOwn.keysCache[g] = keys\n",
     _fijo("\tif not Own.falta(g) then Own.keysCache[g] = keys end -- Alfa 1.4.0: never the stand-in\n")),
    ("Alfa/Core/Engine.lua", "local function checkShape(g)\n",
     _fijo("local function checkShape(g)\n"
           "\tif Own.falta(g) then return end -- Alfa 1.4.0: its steps not in, the save stays as it is\n")),
    ("Alfa/Core/Engine.lua", "function Own.reworked(g)\n",
     _fijo("function Own.reworked(g)\n"
           "\tif Own.falta(g) then return false end -- Alfa 1.4.0: its steps not in\n")),
    ("Alfa/Core/Engine.lua", "function Own.savePin()\n\tif not guide then return end\n",
     _fijo("function Own.savePin()\n"
           "\tif not guide or Own.falta(guide) then return end -- Alfa 1.4.0: the stand-in moves no saved view\n")),
    ("Alfa/Core/Engine.lua", "\tg2.onWay = next(plan.onWay) and plan.onWay or nil\n",
     _fijo("\tg2.onWay = next(plan.onWay) and plan.onWay or nil\n"
           "\t-- Alfa (1.4.0): planned from a stand-in, the plan is one too.\n"
           "\tlocal falta = Guides.FaltanPasos and Guides.FaltanPasos(g)\n"
           "\tif falta and getmetatable(plan.steps) == nil then setmetatable(plan.steps, { __index = { alfaFalta = falta } }) end\n")),
]

# Arreglo 2: el chequeo de la instalación conoce las carpetas de la 1.4.0
# (los pasos por facción y tramo, Alfa_Guides_Pasos y las dos partes del
# Codex): a quien le falte una, «Faltan partes» lo dice al entrar.
PARCHES += [
    ("Alfa/Core/Data.lua",
     'local COMPANIONS = { "Alfa_Guides", "Alfa_Codex", "Alfa_Nav", "Alfa_QuestDB", "Alfa_ItemDB" }\n'
     'local REQUIRED = { Alfa_Guides = true, Alfa_Codex = true }\n',
     _fijo('-- Alfa (1.4.0): and the Codex\'s two parts (tools/tramos.py), never missing either.\n'
           'local COMPANIONS = { "Alfa_Guides", "Alfa_Codex", "Alfa_Codex_Objetos", "Alfa_Codex_Mundo", "Alfa_Nav", "Alfa_QuestDB", "Alfa_ItemDB" }\n'
           'local REQUIRED = { Alfa_Guides = true, Alfa_Codex = true, Alfa_Codex_Objetos = true, Alfa_Codex_Mundo = true }\n')),
    ("Alfa/Core/Data.lua",
     "\tfor _, name in ipairs(listed()) do check(name, s) end\n\treturn s.missing, s.stale, retiredLocales()\n",
     _fijo('''	-- Alfa (1.4.0): the guides' steps live in addons of their own
	-- (tools/tramos.py): the player's faction's three level ranges, the one of
	-- any level, and every part a registered guide names. Without one, its
	-- guides show a stand-in step: never missing either.
	if installed("Alfa_Guides") then
		local parts = { "Alfa_Guides_Pasos" }
		local f = (faction == "Horde" or faction == "Alliance") and faction or nil
		if f then
			for i = 1, 3 do parts[#parts + 1] = "Alfa_Guides_" .. f .. "_Pasos" .. i end
		end
		local G = ns.Guides
		if G and G.List and G.Get then
			for _, h in ipairs(G.List() or {}) do
				local g = G.Get(h.id)
				local p = g and rawget(g, "stepsPart")
				if type(p) == "string" and p:find("*", 1, true) then p = f and (p:gsub("%*", f)) or nil end
				if type(p) == "string" then parts[#parts + 1] = p end
			end
		end
		for _, part in ipairs(parts) do
			if not s.seen[part] and not installed(part) then
				s.seen[part] = true
				s.missing[#s.missing + 1] = part
			else
				check(part, s)
			end
		end
	end
	for _, name in ipairs(listed()) do check(name, s) end
	return s.missing, s.stale, retiredLocales()
''')),
]

PARCHES += [
    # Arreglo 3: el plan de una pestaña (sus guías de antes) puede leer pasos
    # en combate (Guides.lua, Own.wantedNow); nada más.
    ("Alfa/Core/Engine.lua", "\tlocal plan = Own.feederPlan(g)\n",
     _fijo("\tOwn.planning = true -- Alfa 1.4.0: Engine.PlanningTab\n"
           "\tlocal okPlan, plan = pcall(Own.feederPlan, g)\n"
           "\tOwn.planning = nil\n"
           "\tif not okPlan then error(plan, 0) end\n")),
    ("Alfa/Core/Engine.lua", "function Own.withFeeders(id, again)\n",
     _fijo("-- Alfa (1.4.0): true while a tab's guide is being planned (its feeders read).\n"
           "function Engine.PlanningTab()\n"
           "\treturn Own.planning == true\n"
           "end\n\n"
           "function Own.withFeeders(id, again)\n")),
]

# 1.4.3 (optimización): Engine.GetStepView arma la vista de un paso desde cero
# en cada llamada (todas sus metas, ~0,2 ms y ~5 KB de basura en el banco), y
# la ventana de guía, el rastreador, la flecha, los botones, las bolsas y Rutas
# la piden una y otra vez en el mismo cuadro: al entrar, 58 vistas para 6
# pasos distintos. Ahora la vista se guarda mientras nada pudo cambiarla: el
# mismo cuadro (GetTime), la misma guía, la misma evaluación (generation) y la
# misma «época». La época sube con cada evento del juego que reparte el motor
# (antes de sus manejadores: el motor se registra primero, así que llega antes
# que los marcos de los módulos), con cada mensaje ns.Fire, con el vigía de
# llegada del motor y antes y después de cada función de Engine que puede
# cambiar algo (todas menos las que solo leen: Get*, Is*, Step* y la lista
# LEEN). Lo que cambia la guía pasa por ahí o pide una evaluación (generation
# nueva y sus mensajes): en el peor caso, una vista de hace un instante dura
# hasta el fin de ese cuadro. No sube con cada tarea de N.Cada ni con cada
# OnUpdate (solo leen; con eso casi no se compartía nada: 10 de 58 al entrar).
# La vista es de solo lectura (como la de N.VistaPaso desde la 1.3.9).
#   Engine.GetMemoVistas() -> aciertos, armadas   (para el banco)
#   Engine.MemoVistas(false|true)                 apaga/prende la memoria (pruebas)
#   ns.epocaVista                                 el contador de la época
PARCHES += [
    ("Alfa/Core/Init.lua",
     "local function call(fn, ...)\n\tlocal ok, err = pcall(fn, ...)\n\tif not ok then\n",
     _fijo("-- Alfa (1.4.3): la época de las vistas de pasos (Engine.GetStepView): sube\n"
           "-- con cada evento del juego que reparte el motor y cada mensaje (tools/parches.py).\n"
           "ns.epocaVista = 0\n"
           "local function call(fn, ...)\n"
           "\tlocal ok, err = pcall(fn, ...)\n"
           "\tif not ok then\n")),
    ("Alfa/Core/Init.lua",
     "function ns.Fire(msg, ...)\n\tif cerrada(msg) then return end\n",
     _fijo("function ns.Fire(msg, ...)\n"
           "\tif cerrada(msg) then return end\n"
           "\tns.epocaVista = ns.epocaVista + 1 -- Alfa 1.4.3: un mensaje, otra época\n")),
    ("Alfa/Core/Init.lua",
     'eventFrame:SetScript("OnEvent", function(_, event, ...)\n\tlocal list = gameHandlers[event]\n\tif not list then return end\n',
     _fijo('eventFrame:SetScript("OnEvent", function(_, event, ...)\n'
           "\tlocal list = gameHandlers[event]\n"
           "\tif not list then return end\n"
           "\tns.epocaVista = ns.epocaVista + 1 -- Alfa 1.4.3: un evento del juego, otra época\n")),
    # El vigía de llegada del motor cambia la meta elegida (Spots, el más cercano)
    # sin pasar por un mensaje: su propia época.
    ("Alfa/Core/Engine.lua",
     "ticker = ns.NewTicker(ARRIVAL_POLL, checkArrival)",
     _fijo("ticker = ns.NewTicker(ARRIVAL_POLL, function()\n"
           "\t\t\tns.epocaVista = ns.epocaVista + 1 -- Alfa 1.4.3\n"
           "\t\t\tcheckArrival()\n"
           "\t\t\tns.epocaVista = ns.epocaVista + 1\n"
           "\t\tend)")),
    ("Alfa/Core/Engine.lua",
     'function Engine.GetStepView(i)\n\tif not guide or type(i) ~= "number" then return nil end\n\tlocal step = guide.steps[i]\n',
     _fijo("-- Alfa (1.4.3, optimización): la misma vista para quien la pida en el mismo\n"
           "-- cuadro, con la misma guía, evaluación y época (tools/parches.py). De solo lectura.\n"
           "Own.memoVistas = { aciertos = 0, armadas = 0, on = true }\n"
           "function Engine.GetStepView(i)\n"
           '\tif not guide or type(i) ~= "number" then return nil end\n'
           "\tlocal memo = Own.memoVistas\n"
           "\tif not memo.on then return Own.freshStepView(i) end\n"
           "\tlocal now, m = GetTime(), memo.actual\n"
           "\tif not (m and m.guide == guide and m.gen == generation and m.t == now and m.epoca == ns.epocaVista) then\n"
           "\t\tm = { guide = guide, gen = generation, t = now, epoca = ns.epocaVista }\n"
           "\t\tmemo.actual = m\n"
           "\tend\n"
           "\tlocal v = m[i]\n"
           "\tif v ~= nil then\n"
           "\t\tmemo.aciertos = memo.aciertos + 1\n"
           "\t\treturn v or nil\n"
           "\tend\n"
           "\tv = Own.freshStepView(i)\n"
           "\tmemo.armadas = memo.armadas + 1\n"
           "\tm[i] = v or false\n"
           "\treturn v\n"
           "end\n\n"
           "function Engine.GetMemoVistas() return Own.memoVistas.aciertos, Own.memoVistas.armadas end\n"
           "function Engine.MemoVistas(on) Own.memoVistas.on = on ~= false; Own.memoVistas.actual = nil end\n\n"
           "function Own.freshStepView(i)\n"
           '\tif not guide or type(i) ~= "number" then return nil end\n'
           "\tlocal step = guide.steps[i]\n")),
]
AGREGADOS += [
    # Al final de Engine.lua (el bloque principal ya va en 200 locales: todo
    # dentro de una función): cada función de Engine que puede cambiar algo
    # sube la época antes y después.
    ("Alfa/Core/Engine.lua",
     "\n-- Alfa (1.4.3, optimización): las funciones de Engine que pueden cambiar la guía\n"
     "-- suben la época de las vistas (Engine.GetStepView) antes y después.\n"
     "do (function()\n"
     "\tlocal LEEN = { TabIds = true, TabLiveSteps = true, Applies = true, LevelTarget = true,\n"
     "\t\tObjectiveLine = true, KeptItems = true, GreyLeftOut = true, MemoVistas = true,\n"
     "\t\tLostQuestion = true, GroupQuestion = true, GuideEnded = true, StartGate = true, AwayStart = true,\n"
     "\t\tStartingGuide = true, NextGuide = true, GuideFocus = true, PendingRouteChoice = true,\n"
     "\t\tGroupQuests = true, GuideDungeons = true, CarriedQuests = true, ClosedTabs = true,\n"
     "\t\tRouteOffered = true, WantsQuest = true, WhileHereState = true, SpotIndexOf = true,\n"
     "\t\tAcceptGate = true, TrainingAdvice = true, NearestClassTrainer = true, GuideTrainStop = true,\n"
     "\t\tPlanningTab = true }\n"
     "\tlocal function tras(...)\n"
     "\t\tns.epocaVista = ns.epocaVista + 1\n"
     "\t\treturn ...\n"
     "\tend\n"
     "\tlocal cambian = {}\n"
     "\tfor k, fn in pairs(Engine) do\n"
     '\t\tif type(fn) == "function" and type(k) == "string" and not LEEN[k]\n'
     '\t\t\tand not k:find("^Get") and not k:find("^Is") and not k:find("^Step") then\n'
     "\t\t\tcambian[k] = fn\n"
     "\t\tend\n"
     "\tend\n"
     "\tfor k, fn in pairs(cambian) do\n"
     "\t\tEngine[k] = function(...)\n"
     "\t\t\tns.epocaVista = ns.epocaVista + 1\n"
     "\t\t\treturn tras(fn(...))\n"
     "\t\tend\n"
     "\tend\n"
     "end)() end\n"),
]


def aplicar(dist: pathlib.Path, cfg: dict) -> list:
    errores = []
    for rel, viejo, nuevo in PARCHES:
        ruta = dist / rel
        if not ruta.exists():
            errores.append(f"{rel}: no existe")
            continue
        texto = ruta.read_bytes().decode("latin-1")
        veces = texto.count(viejo)
        if veces != 1:
            errores.append(f"{rel}: '{viejo[:60]}' aparece {veces} veces")
            continue
        # el texto nuevo puede traer acentos: va en UTF-8, como el resto del juego
        cambio = nuevo(cfg).encode("utf-8").decode("latin-1")
        ruta.write_bytes(texto.replace(viejo, cambio).encode("latin-1"))
    for rel, extra in AGREGADOS:
        ruta = dist / rel
        if not ruta.exists():
            errores.append(f"{rel}: no existe")
            continue
        ruta.write_bytes(ruta.read_bytes() + extra.encode("utf-8"))
    errores += limpiar(dist, cfg)
    return errores


# 1.1.6: Alfa es independiente. Los paquetes de idioma traen traducciones que
# el codigo de Alfa ya no usa y que nombran a Polestar o a su programa
# (Polestar Client): las comentadas ("-- L[...]") y las de Polestar Client.
# Los avisos de autor y de licencia (LICENSE*, CREDITS, NOTICE-ALFA.txt,
# Acerca de) se quedan: la GPL pide conservarlos.
_SOBRANTE = re.compile(
    r'^[ \t]*(?:--[ \t]*L\[[^\n]*(?:[Pp]olestar|/pole\b)[^\n]*|L\["[^\n]*Polestar Client[^\n]*)\r?\n', re.M)

_README = """Alfa {version}
El todo en uno de La Jauria para World of Warcraft: Forever. Hecho por toxic3000.

Instalar
- Lo facil: Instalar-Alfa.exe ({web}/releases/latest/download/Instalar-Alfa.exe).
- A mano: con el juego cerrado, copia todas las carpetas Alfa* del zip en
  World of Warcraft/_forever_/Interface/AddOns/ y vuelve a abrir el juego
  (un /reload no carga carpetas nuevas).

Codigo, reportes y versiones: {web}
Discord de La Jauria: {discord}

Licencia
Alfa es software libre bajo la GNU General Public License, version 3 (LICENSE).
Los creditos y avisos de autor de todo lo que usa estan en NOTICE-ALFA.txt,
en la pagina "Acerca de" del juego y en los archivos LICENSE* y CREDITOS.md
de cada carpeta.
"""


# 1.1.9: un solo termino. El paquete esMX del motor dice "Calabozos" y Alfa
# dice "Mazmorras" (decision de Toxic, 18/11/2026). Se cambia con su genero:
# "el calabozo" -> "la mazmorra". En orden: lo largo antes que lo corto.
_MAZMORRAS = [
    ("Todos los calabozos", "Todas las mazmorras"), ("todos los calabozos", "todas las mazmorras"),
    ("Los calabozos están desactivados", "Las mazmorras están desactivadas"),
    ("Calabozos desactivados", "Mazmorras desactivadas"),
    ("Ningún calabozo", "Ninguna mazmorra"), ("ningún calabozo", "ninguna mazmorra"),
    ("Los calabozos", "Las mazmorras"), ("los calabozos", "las mazmorras"),
    ("del calabozo", "de la mazmorra"), ("El calabozo", "La mazmorra"), ("el calabozo", "la mazmorra"),
    ("Un calabozo", "Una mazmorra"), ("un calabozo", "una mazmorra"),
    ("Este calabozo", "Esta mazmorra"), ("este calabozo", "esta mazmorra"),
    ("CALABOZOS", "MAZMORRAS"), ("CALABOZO", "MAZMORRA"),
    ("Calabozos", "Mazmorras"), ("calabozos", "mazmorras"), ("Calabozo", "Mazmorra"), ("calabozo", "mazmorra"),
    # 1.4.0 (83): dos ayudas decían «Mantén Shift»; las demás, «Mayús».
    ("Mantén Shift para", "Mantén presionado Mayús para"),
    # y «deathskips» en inglés: el texto de abajo explica qué es.
    ('"Usar deathskips"', '"Morir a propósito para atajar"'),
]


# 1.2.0: Calidad de vida vive dentro de Comodidades (motor/Alfa/UI/Options.lua).
# Los avisos del motor que mandaban a "Quality of Life > ..." dicen ahora el
# nombre de Comodidades en cada idioma (las pestañas siguen con su nombre).
_FRASES_QOL = [
    "Classic limits; Forever may differ (set them under Quality of Life, Trackers).",
    "The XP tracker is off (Options > Quality of Life > Trackers).",
    "Level-up spell cards are off. Turn them back on under Options > Quality of Life > Vendors > Trainers.",
    "Old rank cards are off. Turn them back on under Options > Quality of Life > Vendors > Trainers.",
]
_COMODIDADES = {"esMX": "Comodidades", "esES": "Comodidades", "deDE": "Komfort", "frFR": "Confort de jeu",
                "ptBR": "Comodidades", "ruRU": "Удобства", "koKR": "편의 기능", "zhCN": "便利功能", "zhTW": "便利功能"}


def comodidades(dist: pathlib.Path) -> list:
    errores = []
    nuevas = {f: f.replace("Quality of Life", "Conveniences") for f in _FRASES_QOL}
    for ruta in sorted(dist.glob("Alfa*/**/*.lua")):
        try:
            texto = ruta.read_bytes().decode("utf-8")
        except UnicodeDecodeError:
            continue  # un archivo de datos en otra codificación: no tiene estos avisos
        if "Quality of Life" not in texto:
            continue
        nuevo = texto
        for vieja, buena in nuevas.items():
            nuevo = nuevo.replace(vieja, buena)
        loc = ruta.parent.name[5:] if ruta.parent.name.startswith("Alfa_") else ""
        if loc in _COMODIDADES and ruta.name == "Interface.lua":
            m = re.search(r'^L\["Quality of Life"\] = "([^"\n]*)"', nuevo, re.M)
            if m:
                qol, com = m.group(1), _COMODIDADES[loc]
                lineas = nuevo.split("\n")
                for i, linea in enumerate(lineas):
                    if any(linea.startswith(f'L["{b}"]') for b in nuevas.values()):
                        clave, _, valor = linea.partition("] = ")
                        lineas[i] = clave + "] = " + valor.replace(qol, com)
                nuevo = "\n".join(lineas)
        if nuevo != texto:
            ruta.write_bytes(nuevo.encode("utf-8"))
    return errores


def mazmorras(dist: pathlib.Path) -> list:
    rutas = sorted((dist / "Alfa_esMX").glob("*.lua")) + [dist / "Alfa_Codex" / "Alfa_Codex.toc"]
    for ruta in rutas:
        if not ruta.exists():
            continue
        texto = ruta.read_bytes().decode("utf-8")
        nuevo = texto
        for viejo, bueno in _MAZMORRAS:
            nuevo = nuevo.replace(viejo, bueno)
        if nuevo != texto:
            ruta.write_bytes(nuevo.encode("utf-8"))
    return []


def limpiar(dist: pathlib.Path, cfg: dict) -> list:
    errores = []
    for ruta in sorted(dist.glob("Alfa_????/Interface.lua")):
        texto = ruta.read_bytes().decode("latin-1")
        nuevo = _SOBRANTE.sub("", texto)
        if nuevo != texto:
            ruta.write_bytes(nuevo.encode("latin-1"))
    errores += mazmorras(dist)
    errores += comodidades(dist)
    readme = dist / "Alfa" / "README.txt"
    if readme.exists():
        web = cfg["urls"]["issues"].rsplit("/issues", 1)[0]
        readme.write_text(_README.format(version=cfg["version"], web=web, discord=cfg["urls"]["discord"]),
                          encoding="utf-8", newline="\r\n")
    else:
        errores.append("Alfa/README.txt: no existe")
    return errores

-- Prueba de la 1.5.0 (oleada 3, A): la interfaz de la guía sin Polestar.
--
-- 1. Los valores de fábrica de siempre (ui.*, update.*, behavior.*) sin el motor.
-- 2. Las teclas: Alfa.Bindings.* (las 11 de Bindings.xml) y su nombre en
--    Opciones > Atajos (las 18), con el motor de guías de Alfa.
-- 3. TOGGLE_FRAME / SHOW_FRAME: el rastreador se muestra y se oculta; con Alfa
--    oculto, lo trae de vuelta.
-- 4. La ventana de Alfa sin los textos del motor: claves en español, y un
--    módulo que registra con el nombre viejo («Quests») cae en la misma pestaña.
-- 5. El botón flotante (ui.launcher): se crea, abre la ventana, se esconde en
--    combate con ui.combat «hide».
-- 6. El rastreador: mirar el paso anterior (botón y rueda), reabrir la pestaña
--    cerrada en su menú y fijar una misión (AlfaGuia.Fijar).
PRUEBA_AREA("1.5.0 interfaz de la guía (o3a)")
PRUEBA_ENTRAR()
local B = AlfaBase
local N = AlfaNucleo
local K = N.Kit

---------------------------------------------------------------------------
PASO("los valores de fábrica de siempre, sin el motor", function()
  local esperados = {
    ["ui.shown"] = true, ["ui.combat"] = "show", ["ui.instance"] = "hide", ["ui.compact"] = false,
    ["ui.skin"] = "alfa", ["ui.scheme"] = "dusk", ["ui.bgOpacity"] = 0.94, ["ui.menuScale"] = 1,
    ["ui.launcher"] = false, ["ui.upcoming"] = 2, ["ui.width"] = 340, ["ui.newInForever"] = true,
    ["update.card"] = true, ["behavior.whileHere"] = true, ["behavior.whileHereRadius"] = 180,
    ["behavior.trainReminder"] = "2", ["behavior.autoAccept"] = true, ["behavior.suggestFrom"] = "guides",
  }
  for ruta, v in pairs(esperados) do
    REVISA(B.AjusteDeFabrica(ruta) == v, ruta .. " de fábrica es " .. tostring(B.AjusteDeFabrica(ruta)) .. ", no " .. tostring(v))
  end
end)

---------------------------------------------------------------------------
PASO("las teclas de siempre: Alfa.Bindings y sus nombres", function()
  local A = rawget(_G, "Alfa")
  local Te = type(A) == "table" and A.Bindings or nil
  REVISA(type(Te) == "table", "no hay Alfa.Bindings (UI/Teclas.lua)")
  if type(Te) ~= "table" then return end
  for _, k in ipairs({ "Toggle", "Hide", "Next", "Prev", "Focus", "Menu", "Options", "Report", "NextWaypoint", "PrevWaypoint", "ReopenTab" }) do
    REVISA(type(Te[k]) == "function", "falta Alfa.Bindings." .. k)
  end
  for _, nombre in ipairs({ "ALFA_TOGGLE", "ALFA_NEXT", "ALFA_PREV", "ALFA_REOPEN_TAB", "ALFA_NEXT_WAYPOINT",
      "CLICK AlfaQuestItemButton:LeftButton", "CLICK AlfaBagButton:LeftButton" }) do
    local v = rawget(_G, "BINDING_NAME_" .. nombre)
    REVISA(type(v) == "string" and v ~= "" and not v:find("POLESTAR"), "BINDING_NAME_" .. nombre .. " = " .. tostring(v))
  end
  -- Con el motor de guías de Alfa (uno de mentira que anota).
  local G = GUIA_FALSA({ id = "prueba", titulo = "Prueba", vivo = 2, total = 4,
    pasos = { { texto = "uno" }, { texto = "dos", metas = {
      { tipo = "ir", texto = "a", estado = "abierta" }, { tipo = "ir", texto = "b", estado = "abierta" } }, actual = 1 },
      { texto = "tres" }, { texto = "cuatro" } } })
  local hizo = {}
  G.Siguiente = function() hizo.sig = true return true end
  G.Anterior = function() hizo.ant = true return true end
  G.ReabrirCerrada = function() hizo.reabrir = true return 1 end
  G.ApuntarMeta = function(i, j) hizo.meta = { i, j } return true end
  CON(_G, { AlfaGuia = G }, function()
    Te.Next(); Te.Prev(); Te.ReopenTab(); Te.NextWaypoint()
  end)
  REVISA(hizo.sig, "ALFA_NEXT no movió la guía al siguiente paso")
  REVISA(hizo.ant, "ALFA_PREV no movió la guía al paso anterior")
  REVISA(hizo.reabrir, "ALFA_REOPEN_TAB no reabrió la pestaña cerrada")
  REVISA(hizo.meta and hizo.meta[1] == 2 and hizo.meta[2] == 2, "ALFA_NEXT_WAYPOINT no llevó la flecha a la meta siguiente del paso")
end)

---------------------------------------------------------------------------
PASO("TOGGLE_FRAME muestra y oculta la guía; con Alfa oculto, lo trae", function()
  REVISA(type(B.Guia) == "table" and type(B.Guia.Alternar) == "function", "no hay AlfaBase.Guia (UI/Interfaz.lua)")
  if type(B.Guia) ~= "table" then return end
  B.PonerAjuste("ui.shown", true)
  RUN_TIMERS(2)
  local antes = B.Guia.Visible()
  B.Emitir("TOGGLE_FRAME")
  RUN_TIMERS(2)
  if antes then REVISA(B.Ajuste("ui.shown") == false, "TOGGLE_FRAME con la guía a la vista no la ocultó") end
  B.Emitir("SHOW_FRAME")
  RUN_TIMERS(2)
  REVISA(B.Ajuste("ui.shown") ~= false, "SHOW_FRAME no prendió la guía")
  B.Ocultar(true)
  B.Emitir("TOGGLE_FRAME")
  RUN_TIMERS(2)
  REVISA(not B.Oculto(), "TOGGLE_FRAME con Alfa oculto no lo trajo de vuelta")
end)

---------------------------------------------------------------------------
PASO("la ventana de Alfa con sus propios textos", function()
  local O = B.Ventana
  REVISA(type(O) == "table" and type(O.Nombre) == "function", "la ventana no trae O.Nombre (nombres propios)")
  if not (type(O) == "table" and O.Nombre) then return end
  REVISA(O.Nombre("Quests") == B.T("Misiones"), "«Quests» no llega a la pestaña «Misiones»: " .. tostring(O.Nombre("Quests")))
  REVISA(O.Nombre("Faster questing") == B.T("Misiones más rápidas"), "«Faster questing» no llega a su sección")
  -- Un módulo que registra con el nombre viejo cae en la misma pestaña.
  local ok = B.Pagina({ page = "questing", key = "questing", tab = "Quests", section = "Faster questing",
    controls = { { kind = "toggle", key = "ui.compact", label = "Prueba o3a", help = "" } } })
  REVISA(ok, "no se pudo registrar con el nombre viejo")
  B.Emitir("SHOW_OPTIONS", "questing")
  RUN_TIMERS(3)
  local win = O.Marco()
  REVISA(win and win:IsShown(), "la ventana no abrió en Misiones")
  -- En español, las páginas de siempre se llaman en español.
  local nombres = {}
  for _, p in ipairs(O.Paginas() or {}) do nombres[p.name] = true end
  for _, n in ipairs({ "Apariencia", "Acerca de", "Tu guía" }) do
    REVISA(nombres[n], "no hay página «" .. n .. "» en la ventana")
  end
  REVISA(not nombres["Recorder"] and not nombres["Grabadora"], "la página de la grabadora del motor sigue en la ventana")
  -- El buscador de ajustes encuentra por inglés también en español.
  local res = O.Buscar("minimap") or {}
  local n = 0
  for _, g in ipairs(res) do n = n + #(g.controls or {}) end
  REVISA(n > 0, "buscar «minimap» no encuentra ningún ajuste")
  if win then win:Hide() end
end)

---------------------------------------------------------------------------
PASO("el botón flotante", function()
  B.PonerAjuste("ui.launcher", true)
  RUN_TIMERS(2)
  local b = rawget(_G, "AlfaLauncher")
  REVISA(b and b:IsShown(), "con ui.launcher prendido no hay botón flotante a la vista")
  if not b then return end
  local pedido
  local Mm = B.Minimapa
  CON(Mm, { AbrirAlfa = function() pedido = true end }, function() FIRE(b, "OnClick", "LeftButton") end)
  REVISA(pedido, "el clic del botón flotante no abre la ventana de Alfa")
  B.PonerAjuste("ui.combat", "hide")
  CON(_G, { InCombatLockdown = function() return true end }, function()
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    RUN_TIMERS(2)
    REVISA(not b:IsShown(), "en combate con «Ocultar» el botón flotante sigue a la vista")
  end)
  B.PonerAjuste("ui.combat", nil)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(b:IsShown(), "al salir de combate el botón flotante no volvió")
  B.PonerAjuste("ui.launcher", nil)
  RUN_TIMERS(2)
  REVISA(not b:IsShown(), "con ui.launcher apagado el botón flotante sigue")
end)

---------------------------------------------------------------------------
PASO("el rastreador: el paso anterior, la rueda, reabrir y fijar", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Rs = Ru and Ru.Rastreador
  REVISA(Rs and type(Rs.Rueda) == "function", "el rastreador no mira pasos con la rueda (Rs.Rueda)")
  REVISA(Rs and type(Rs.ReabrirPestana) == "function", "el rastreador no reabre la pestaña cerrada")
  REVISA(Rs and type(Rs.FijarMision) == "function", "el rastreador no fija misiones")
  if not (Rs and Rs.Rueda and Rs.FijarMision and Rs.ReabrirPestana) then return end
  local G = GUIA_FALSA({ id = "prueba", titulo = "Prueba", vivo = 1, total = 3,
    pasos = { { texto = "uno" }, { texto = "dos" }, { texto = "tres" } } })
  local hizo = {}
  G.Siguiente = function() hizo.sig = (hizo.sig or 0) + 1 return true end
  G.Anterior = function() hizo.ant = (hizo.ant or 0) + 1 return true end
  G.Cerradas = function() return { "otra" } end
  G.ReabrirCerrada = function() hizo.reabrir = true return 2 end
  G.Fijar = function(q, si) hizo.fijar = { q, si } return true end
  G.Fijada = function() return false end
  CON(_G, { AlfaGuia = G }, function()
    Rs.Rueda(nil, 1)
    Rs.Rueda(nil, -1)
    REVISA(Rs.ReabrirPestana(), "Rs.ReabrirPestana no dijo que abrió")
    Rs.FijarMision(783, true)
  end)
  REVISA(hizo.ant == 1 and hizo.sig == 1, "la rueda no mira el anterior (arriba) y el siguiente (abajo)")
  REVISA(hizo.reabrir, "no se reabrió la pestaña cerrada")
  REVISA(hizo.fijar and hizo.fijar[1] == 783 and hizo.fijar[2] == true, "no se fijó la misión con AlfaGuia.Fijar")
end)

PRUEBA_FIN()

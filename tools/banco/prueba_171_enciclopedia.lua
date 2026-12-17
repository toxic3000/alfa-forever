-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1: la Enciclopedia, otra vez en el menú.
--
-- Toxic, 11/12/2026, con la 1.7.0: «¿en dónde quedó lo de enciclopedia? No lo veo». La 1.5.9 la sacó del menú y
-- prometió «un enlace en Mis misiones» que nunca se puso: solo quedaban el comando, el buscador y una tecla sin
-- asignar. Regresa como tercera pestaña de Misiones; los siete nombres del menú no cambian.
PRUEBA_AREA("1.7.1 Enciclopedia en el menú")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana

local function clave() local p = O.Pagina() return type(p) == "table" and p.key or p end
local function pestana(k)
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.psKey == k and f.GetScript and f:GetScript("OnClick") then return f end
  end
end
local function porElMenu(cual)
  N.Emitir("SHOW_OPTIONS", "inicio") RUN_TIMERS(3)
  local seccion
  for _, b in ipairs(O.frame.sectionButtons or {}) do if b:IsShown() and b.psKey == "aventura" then seccion = b end end
  if not REVISA(seccion, cual .. ": no hay «Misiones» en el menú") then return false end
  FIRE(seccion, "OnClick", "LeftButton") RUN_TIMERS(3)
  local p = pestana("enciclopedia")
  if not REVISA(p, cual .. ": en Misiones no hay pestaña de la Enciclopedia") then return false end
  FIRE(p, "OnClick", "LeftButton") RUN_TIMERS(3)
  return REVISA(clave() == "enciclopedia", cual .. ": la pestaña abrió «" .. tostring(clave()) .. "»")
end

PASO("del menú a la Enciclopedia, con dos clics", function()
  if not porElMenu("completo") then return end
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    local fs = f:IsVisible() and f.alfaBoton and f.Texto
    if fs and fs.GetText and fs:GetText() == "Abrir la enciclopedia" then boton = f end
  end
  if not REVISA(boton, "su página no trae «Abrir la enciclopedia»") then return end
  FIRE(boton, "OnClick", "LeftButton") RUN_TIMERS(3)
  REVISA(rawget(_G, "AlfaEnciclopediaVentana") and AlfaEnciclopediaVentana:IsShown(), "el botón no abrió la Enciclopedia")
  if rawget(_G, "AlfaEnciclopediaVentana") then AlfaEnciclopediaVentana:Hide() end
end)

PASO("también con Alfa sencillo, y «Mis misiones» sigue siendo la primera", function()
  N.PonerAjuste("bienvenida.modo", "sencillo")
  porElMenu("sencillo")
  N.PonerAjuste("bienvenida.modo", "completo")
  local t = {}
  for _, p in ipairs(O.PaginasDe("aventura")) do t[#t + 1] = O.PageLabel(p) end
  REVISA(table.concat(t, ", ") == "Mis misiones, Para ti, Mazmorras, Enciclopedia", "Misiones trae: " .. table.concat(t, ", "))
  REVISA(#O.SECCIONES == 7, "el menú ya no trae siete nombres: " .. #O.SECCIONES)
end)

PASO("el comando la sigue abriendo", function()
  SlashCmdList.ALFA("enciclopedia") RUN_TIMERS(3)
  REVISA(rawget(_G, "AlfaEnciclopediaVentana") and AlfaEnciclopediaVentana:IsShown(), "«/alfa enciclopedia» no la abrió")
  if rawget(_G, "AlfaEnciclopediaVentana") then AlfaEnciclopediaVentana:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() O.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

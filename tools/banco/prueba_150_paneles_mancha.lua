-- Prueba de la 1.5.0: las ventanas del juego, sin la mancha de Alfa.
--
-- Revisión de la mancha (taint) tras el bug de las bolsas: Alfa cerraba el menú Esc
-- (botón «Alfa» y las filas de su menú) y la ventana de Ajustes del juego («Abrir la
-- ventana de Alfa») con HideUIPanel desde su código. El administrador de ventanas
-- del juego anota ahí qué ventana ocupa el centro, y lo anotaba con la mancha de
-- Alfa: la siguiente ventana protegida que el juego abre (el libro de hechizos en
-- plena pelea) lee ese estado y el juego la prohíbe. Ahora el clic lo hace el botón
-- del propio juego («Volver al juego», «Cerrar») con el botón seguro del Kit
-- (K.Seguro) y después sigue lo de Alfa. El banco trae la mancha (mancha.lua).
PRUEBA_AREA("1.5.0 ventanas del juego sin mancha")
assert(loadfile("tools/banco/mancha.lua"))()
local Mn = MANCHA

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

local function textoDe(f)
  if f.GetText then
    local ok, t = pcall(f.GetText, f)
    if ok and type(t) == "string" then return t end
  end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if rawget(c, "_kind") == "FontString" and c.GetText then
      local t = c:GetText()
      if type(t) == "string" then return t end
    end
  end
  return nil
end
local function botonCon(texto)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "Button" and textoDe(f) == texto then return f end
  end
  return nil
end
local function seguroDe(b)
  local s = rawget(_G, "AlfaKitSeguro")
  return s and s:IsShown() and s.dueno == b and s or nil
end
-- Lo que hace el jugador: el ratón encima y el clic (en el seguro del Kit si cubre
-- al botón; si no, en el botón mismo).
local function clicJugador(b, raton)
  FIRE(b, "OnEnter")
  local s = seguroDe(b)
  if s then Mn.ClicSeguro(s, raton) else FIRE(b, "OnClick", raton or "LeftButton") end
  TIEMPO(1)
end
local function ventanaAlfa()
  local O = A.UI and A.UI.Options
  local f = O and O.frame
  return f and f:IsShown() or false
end

PASO("1. el botón Alfa del menú Esc: el menú lo cierra el juego", function()
  local n0 = #Mn.prohibidos
  ShowUIPanel(Mn.GameMenu) -- (Esc: el juego)
  TIEMPO(1)
  local b = rawget(_G, "AlfaGameMenuButton")
  REVISA(b and b:IsVisible(), "no salió el botón Alfa en el menú Esc")
  if not b then return end
  clicJugador(b, "LeftButton")
  REVISA(not Mn.GameMenu:IsShown(), "el menú Esc no se cerró")
  REVISA(ventanaAlfa(), "no se abrió la ventana de Alfa")
  REVISA(Mn.Mancha(Mn.Paneles, "centro") ~= "Alfa", "Alfa cerró el menú Esc con su código (HideUIPanel desde Alfa)")
  -- Después, en plena pelea, el juego abre una ventana protegida.
  REVISA(Mn.PanelSeguro() == "abierto", "tras el botón Alfa del Esc, el juego prohibiría su siguiente ventana")
  REVISA(#Mn.prohibidos == n0, "el juego prohibió algo: " .. tostring(Mn.prohibidos[n0 + 1] and Mn.prohibidos[n0 + 1].por))
  if A.UI and A.UI.Options and A.UI.Options.frame then A.UI.Options.frame:Hide() end
end)

PASO("2. clic derecho en el botón Alfa del Esc: el menú de Alfa, sin tocar el del juego", function()
  local n0 = #Mn.prohibidos
  ShowUIPanel(Mn.GameMenu)
  TIEMPO(1)
  local b = rawget(_G, "AlfaGameMenuButton")
  if not b then return end
  clicJugador(b, "RightButton")
  -- Una fila del menú de Alfa con el Esc abierto (en la 1.4.x las filas lo cerraban
  -- con HideUIPanel desde Alfa).
  if not Mn.GameMenu:IsShown() then ShowUIPanel(Mn.GameMenu) TIEMPO(1) end
  local O = A.UI and A.UI.Options
  local items = O and O.SalirDelEsc and O.SalirDelEsc({ { text = "x", onClick = function() end } })
  if items and items[1] and items[1].onClick then items[1].onClick() end
  REVISA(Mn.Mancha(Mn.Paneles, "centro") ~= "Alfa", "el menú de Alfa cerró el Esc con su código")
  REVISA(Mn.PanelSeguro() == "abierto", "tras el menú de Alfa del Esc, el juego prohibiría su siguiente ventana")
  REVISA(#Mn.prohibidos == n0, "el juego prohibió algo")
  if Mn.GameMenu:IsShown() then HideUIPanel(Mn.GameMenu) end -- (Esc del jugador)
  if N.Kit and N.Kit.CerrarMenu then N.Kit.CerrarMenu() end
  if A.UI and A.UI.Options and A.UI.Options.frame then A.UI.Options.frame:Hide() end
  TIEMPO(1)
end)

PASO("3. «Abrir la ventana de Alfa» desde los Ajustes del juego", function()
  local n0 = #Mn.prohibidos
  local O = A.UI and A.UI.Options
  local b = (O and O.BotonAjustesJuego) or botonCon("Abrir la ventana de Alfa")
  REVISA(b, "no está el botón «Abrir la ventana de Alfa» de los Ajustes del juego")
  if not b then return end
  ShowUIPanel(Mn.Ajustes) -- (el jugador abre los Ajustes: el juego)
  local lienzo = b:GetParent()
  if lienzo then lienzo:SetParent(Mn.Ajustes) lienzo:SetAllPoints(Mn.Ajustes) lienzo:Show() end
  FIRE(b, "OnShow")
  TIEMPO(1)
  clicJugador(b, "LeftButton")
  REVISA(not Mn.Ajustes:IsShown(), "los Ajustes del juego no se cerraron")
  REVISA(ventanaAlfa(), "no se abrió la ventana de Alfa")
  REVISA(Mn.Mancha(Mn.Paneles, "centro") ~= "Alfa", "Alfa cerró los Ajustes del juego con su código (HideUIPanel desde Alfa)")
  REVISA(Mn.PanelSeguro() == "abierto", "tras «Abrir la ventana de Alfa», el juego prohibiría su siguiente ventana")
  REVISA(#Mn.prohibidos == n0, "el juego prohibió algo")
  if A.UI and A.UI.Options and A.UI.Options.frame then A.UI.Options.frame:Hide() end
end)

PASO("4. en plena pelea: el botón Alfa del Esc abre Alfa sin tocar el menú", function()
  local n0 = #Mn.prohibidos
  ShowUIPanel(Mn.GameMenu)
  TIEMPO(1)
  local pelea = true
  local ic = InCombatLockdown
  InCombatLockdown = function() return pelea end
  local b = rawget(_G, "AlfaGameMenuButton")
  if b then clicJugador(b, "LeftButton") end
  InCombatLockdown = ic
  REVISA(Mn.Mancha(Mn.Paneles, "centro") ~= "Alfa", "en pelea, Alfa cerró el menú Esc con su código")
  REVISA(#Mn.prohibidos == n0, "el juego prohibió algo en pelea")
  if Mn.GameMenu:IsShown() then HideUIPanel(Mn.GameMenu) end
  if A.UI and A.UI.Options and A.UI.Options.frame then A.UI.Options.frame:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

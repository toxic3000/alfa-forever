-- banco: BANCO_FIEL=1
-- 1.7.2 (4 y 11): ninguna página de Alfa se arma de un jalón. Con un clic en la barra, cada una se reparte en varios cuadros
-- (la primera vez eran de 100 a 386 marcos en uno solo: de 25 a 62 ms). El vigilante: mira TODAS las páginas y pestañas,
-- también las que vengan; si una pasa de su tope en un cuadro, falla.
--   El reloj de la prueba no es el de la máquina: cada marco, textura y texto que se crea cuesta siempre lo mismo.
PRUEBA_AREA("1.7.2 páginas")
local TOPE_MS = 25 -- lo más que puede hacer un cuadro (la meta)
local fmt = string.format
local gasto = 0
debugprofilestop = function() return gasto end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (como en el juego: la pila de verdad)
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 60)
-- (un marco del juego con lo suyo, ~0.12 ms: lo que sale de dividir lo que tardan las páginas entre lo que crean)
local cf = CreateFrame
CreateFrame = function(...) gasto = gasto + 0.12 return cf(...) end
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local N = AlfaNucleo
AlfaNucleo.PonerAjuste("bienvenida.modo", "completo")
Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(1, 60)

local claves = {}
for _, p in ipairs(O.Pages()) do claves[#claves + 1] = p.key end

-- Lo que se ve de una página: cada marco con su lugar, su tamaño y sus textos.
local function huella(v)
  local n, l = 0, {}
  local function ver(f, hondo)
    if hondo > 40 then return end
    for _, r in ipairs({ f:GetRegions() }) do
      local t = r.GetText and r:GetText()
      if type(t) == "string" and t ~= "" and r:IsShown() then l[#l + 1] = t .. "@" .. math.floor((r:GetWidth() or 0) + 0.5) end
    end
    for _, h in ipairs({ f:GetChildren() }) do
      n = n + 1
      if h:IsShown() then
        l[#l + 1] = fmt("%d:%dx%d", hondo, math.floor((h:GetWidth() or 0) + 0.5), math.floor((h:GetHeight() or 0) + 0.5))
        ver(h, hondo + 1)
      end
    end
  end
  ver(v, 0)
  return table.concat(l, "|"), n
end

local lentas, total, peor, vistas, partidas = {}, 0, 0, 0, 0
PASO("cada página, con un clic, sin pasar del tope en ningún cuadro", function()
  REVISA(#claves >= 21, "solo encontró " .. #claves .. " páginas")
  for _, k in ipairs(claves) do
    local g0 = gasto
    O.Select(k, nil, true)
    local cuadros, mas = 1, gasto - g0
    while O.ArmandoPagina and O.ArmandoPagina() and cuadros < 200 do
      local g1 = gasto
      CUADROS_JUEGO(1 / 60, 60)
      cuadros, mas = cuadros + 1, math.max(mas, gasto - g1)
    end
    vistas = vistas + 1
    if cuadros > 1 then partidas = partidas + 1 end
    total = total + gasto - g0
    peor = math.max(peor, mas)
    if mas > TOPE_MS then lentas[#lentas + 1] = fmt("%s (%.0f ms)", k, mas) end
    REVISA(cuadros < 12, fmt("%s tardó %d cuadros en salir", k, cuadros))
    local v = O.view
    REVISA(v and v:IsShown() and O.page and O.page.key, k .. ": no quedó a la vista")
    REVISA(v and (v:GetHeight() or 0) > 1, k .. ": sin alto")
  end
  print(fmt("PAGINAS: %d miradas, %d por partes; el cuadro más largo, %.0f ms (tope %d)", vistas, partidas, peor, TOPE_MS))
  REVISA(#lentas == 0, fmt("%d de %d páginas se arman de un jalón: %s", #lentas, vistas, table.concat(lentas, ", ")))
  REVISA(partidas >= 5, "la prueba no está viendo ninguna por partes: solo " .. partidas)
end)

-- Todo lo que el juego puede avisar mientras una página va a medias.
local SUCESOS = { { "BAG_UPDATE", 0 }, { "BAG_UPDATE_DELAYED" }, { "QUEST_LOG_UPDATE" }, { "UNIT_AURA", "player" }, { "PLAYER_MONEY" },
  { "UNIT_INVENTORY_CHANGED", "player" }, { "PLAYER_EQUIPMENT_CHANGED", 1 }, { "SKILL_LINES_CHANGED" }, { "SPELLS_CHANGED" },
  { "GROUP_ROSTER_UPDATE" }, { "GUILD_ROSTER_UPDATE" }, { "ZONE_CHANGED" }, { "ZONE_CHANGED_NEW_AREA" }, { "PLAYER_XP_UPDATE", "player" },
  { "UNIT_QUEST_LOG_CHANGED", "player" }, { "GET_ITEM_INFO_RECEIVED", 2589, true }, { "PLAYER_REGEN_DISABLED" }, { "PLAYER_REGEN_ENABLED" },
  { "PLAYER_TARGET_CHANGED" }, { "UPDATE_FACTION" }, { "UNIT_HEALTH", "player" }, { "CURSOR_CHANGED" } }
local function olvidar(k)
  -- (la página, como si nunca se hubiera abierto)
  for _, p in ipairs(O._paginas()) do if p.key == k then p.views = nil end end
end
PASO("a medio armar, pase lo que pase en el juego, queda igual que de un jalón y sin un error", function()
  if not O.ArmandoPagina then REVISA(false, "las páginas no se arman por partes") return end
  for _, k in ipairs(claves) do
    local errores = #ERRORS
    local otra = k == "guia" and "inicio" or "guia"
    olvidar(k)
    O.Select(otra)
    -- por partes: un respiro en cada pieza, y entre una y otra, de todo
    local tope = O._topePagina(-1)
    O.Select(k, nil, true)
    local i, s = 0, 0
    while O.ArmandoPagina() and i < 4000 do
      i = i + 1
      s = s % #SUCESOS + 1
      FIRE_EVENT(unpack(SUCESOS[s]))
      if i % 7 == 0 then CUADROS_JUEGO(0.2, 10) else CUADROS_JUEGO(1 / 60, 60) end
    end
    O._topePagina(tope)
    local function asentar()
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      CUADROS_JUEGO(0.5, 60)
      O.view.alfaSucio = true
      O.Select(k)
      CUADROS_JUEGO(0.5, 60)
    end
    asentar()
    local dos, n2 = huella(O.view)
    local alto2, alfa2, fin = O.view:GetHeight() or 0, O.view:GetAlpha() or 1, not O.ArmandoPagina()
    -- y otra vez, de un jalón (como la abre el código)
    olvidar(k)
    O.Select(otra)
    O.Select(k)
    asentar()
    local una, n1 = huella(O.view)
    local alto1 = O.view:GetHeight()
    REVISA(fin, k .. ": nunca acabó")
    REVISA(O.page and O.page.key, k .. ": quedó sin página")
    REVISA(math.abs(alto2 - alto1) <= 1, fmt("%s: quedó de %d de alto y era de %d", k, alto2, alto1))
    if os.getenv("ALFA_VER") and una ~= dos then
      local a, b = {}, {}
      for x in una:gmatch("[^|]+") do a[#a + 1] = x end
      for x in dos:gmatch("[^|]+") do b[#b + 1] = x end
      for j = 1, math.max(#a, #b) do if a[j] ~= b[j] then print("   DISTINTO", k, j, table.concat(a, " ", math.max(1, j - 3), math.min(#a, j + 12)), "  ===  ", table.concat(b, " ", math.max(1, j - 3), math.min(#b, j + 12))) break end end
    end
    REVISA(n1 == n2, fmt("%s: quedó con %d marcos y eran %d", k, n2, n1))
    REVISA(alfa2 > 0.99, k .. ": quedó transparente")
    REVISA(#ERRORS == errores, k .. ": " .. (#ERRORS - errores) .. " errores a medio armar")
  end
end)

PASO("otro clic antes de que acabe: la primera no se pierde ni se encima", function()
  if not O.ArmandoPagina then return end
  olvidar("bolsas") olvidar("pesca")
  O.Select("guia")
  O.Select("bolsas", nil, true)
  REVISA(O.ArmandoPagina(), "Bolsas salió de un jalón")
  O.Select("pesca", nil, true)
  local b
  for _, p in ipairs(O._paginas()) do if p.key == "bolsas" then for _, v in pairs(p.views or {}) do b = v end end end
  REVISA(b and not b:IsShown(), "Bolsas se perdió o sigue a la vista")
  CUADROS_JUEGO(1, 60)
  REVISA(O.page.key == "pesca" and O.view:IsShown(), "Pesca no quedó a la vista")
  -- buscar a medio armar: se ven los resultados, no la página
  olvidar("bolsas")
  O.Select("bolsas", nil, true)
  O.SetQuery("minimapa")
  CUADROS_JUEGO(1, 60)
  local tapa = false
  for _, p in ipairs(O._paginas()) do for _, v in pairs(p.views or {}) do tapa = tapa or v:IsShown() end end
  REVISA(not tapa, "una página tapa lo que buscaste")
  O.SetQuery("")
end)
PRUEBA_FIN()

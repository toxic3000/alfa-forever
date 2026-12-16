-- Banco 1.7.9 (la banda por rol): lo que dofile("tools/banco/banda179.lua") deja listo ANTES de PRUEBA_ENTRAR().
--
-- Una cabecera de grupo simulada, escrita para estas pruebas: hace con los botones lo que hace la del juego en lo
-- que aquí importa (se rehace con cada atributo si está a la vista y no hay «_ignore», ordena con groupBy /
-- groupingOrder / sortMethod, y pone las anclas SIN quitar las de antes: solo limpia las de los botones que sobran).
--   B179.Entrar()              los colores de clase, entrar al juego y Curación lista
--   B179.Banda(lista)          BANDA (banda.lua) con op.banda; cada persona puede traer rol = "TANK" y mt = true
--   B179.Visibles()            los botones a la vista: { { b, unidad, nombre, izquierda, abajo, ancho, alto }, ... }
--   B179.Encimados()           texto con los que se pisan o llevan anclas de más | nil
--   B179.pelea = true          en combate
--   B179.vueltas               cuántas veces se rehizo la cabecera principal
B179 = { vueltas = 0, pelea = false, cabeceras = {}, rolSecreto = false }
local R = B179

InCombatLockdown = function() return R.pelea end
local function persona(u) return R.B and R.B:_de(u) or nil end
UnitGroupRolesAssigned = function(u)
  local p = persona(u)
  local r = p and p.rol or "NONE"
  if R.rolSecreto and p then return SECRETO(r) end
  return r
end
GetPartyAssignment = function(que, u)
  local p = persona(u)
  return que == "MAINTANK" and p and p.mt and true or false
end

local function gente(h)
  if not (R.B and #R.B.miembros > 1) then return {} end
  local out, filtro = {}, tonumber(h:GetAttribute("groupFilter") or "")
  for i, u in ipairs(R.B:Unidades()) do
    local p = R.B.miembros[i]
    if not filtro or (R.B:EnBanda() and p.grupo == filtro) then out[#out + 1] = { u = u, p = p, i = i } end
  end
  local por = h:GetAttribute("groupBy")
  local lugar, k = {}, 0
  for x in (h:GetAttribute("groupingOrder") or ""):gmatch("[^,]+") do k = k + 1 lugar[x] = k end
  local function de(x)
    if por == "ASSIGNEDROLE" then return lugar[x.p.rol or "NONE"] or 99 end
    if por == "GROUP" then return lugar[tostring(x.p.grupo)] or 99 end
    if por == "CLASS" then return lugar[x.p.clase] or 99 end
    return 0
  end
  local porNombre = h:GetAttribute("sortMethod") == "NAME"
  table.sort(out, function(a, b)
    local x, y = de(a), de(b)
    if x ~= y then return x < y end
    if porNombre then return a.p.nombre < b.p.nombre end
    return a.i < b.i
  end)
  return out
end

local OPUESTO = { TOP = "BOTTOM", LEFT = "RIGHT" }
local function rehacer(h, crear, poner)
  if h.alfaGrupo == nil then R.vueltas = R.vueltas + 1 end
  local lista = gente(h)
  local punto, porCol = h:GetAttribute("point") or "TOP", h:GetAttribute("unitsPerColumn") or 40
  local puntoCol = #lista > porCol and h:GetAttribute("columnAnchorPoint") or nil
  local dx, dy, hueco = h:GetAttribute("xOffset") or 0, h:GetAttribute("yOffset") or 0, h:GetAttribute("columnSpacing") or 0
  local function boton(i)
    local b = h:GetAttribute("child" .. i)
    if b then return b end
    b = crear("Button", h:GetName() .. "UnitButton" .. i, h, "SecureActionButtonTemplate")
    b:SetSize(h:GetAttribute("alfa-ancho") or 84, h:GetAttribute("alfa-alto") or 32)
    poner(h, "child" .. i, b)
    h:alfaNuevoBoton(b:GetName())
    return b
  end
  for i, x in ipairs(lista) do
    local b = boton(i)
    local enCol = (i - 1) % porCol
    if i == 1 then
      b:SetPoint(punto, h, punto, 0, 0)
      if puntoCol then b:SetPoint(puntoCol, h, puntoCol, 0, 0) end
    elseif enCol == 0 then
      local otra = boton(i - porCol)
      b:SetPoint(puntoCol, otra, OPUESTO[puntoCol], puntoCol == "LEFT" and hueco or 0, puntoCol == "TOP" and -hueco or 0)
    else
      b:SetPoint(punto, boton(i - 1), OPUESTO[punto], punto == "LEFT" and dx or 0, punto == "TOP" and dy or 0)
    end
    b:SetAttribute("unit", x.u)
    FIRE(b, "OnAttributeChanged", "unit", x.u)
    b:Show()
  end
  local i = #lista + 1
  while h:GetAttribute("child" .. i) do
    local b = h:GetAttribute("child" .. i)
    b:Hide()
    b:ClearAllPoints()
    b:SetAttribute("unit", nil)
    FIRE(b, "OnAttributeChanged", "unit", nil)
    i = i + 1
  end
end

do
  local crear = CreateFrame
  CreateFrame = function(tipo, nombre, padre, plantilla, ...)
    local h = crear(tipo, nombre, padre, plantilla, ...)
    if plantilla ~= "SecureGroupHeaderTemplate" then return h end
    local poner, dentro = h.SetAttribute, false
    h.Rehacer = function()
      if dentro or poner == nil or h:GetAttribute("_ignore") or not h:IsVisible() then return end
      dentro = true
      rehacer(h, crear, poner)
      dentro = false
    end
    h.SetAttribute = function(self, k, v)
      poner(self, k, v)
      if k ~= "_ignore" and k ~= "startingIndex" then h.Rehacer() end
    end
    h:SetSize(1, 1)
    h:HookScript("OnShow", function() h.Rehacer() end)
    R.cabeceras[#R.cabeceras + 1] = h
    return h
  end
end
-- «[group:raid] hide; show», al momento y también en pelea
local conEstado = {}
local function aplicarEstado(h) h:SetShown(not IsInRaid()) end
RegisterStateDriver = function(h) conEstado[h] = true aplicarEstado(h) end
UnregisterStateDriver = function(h) conEstado[h] = nil end
local function cambioGente()
  for h in pairs(conEstado) do aplicarEstado(h) end
  for _, h in ipairs(R.cabeceras) do h.Rehacer() end
end

function R.Entrar()
  BANDA_COLORES()
  PRUEBA_ENTRAR()
  R.Cu = NS_OF("Alfa_Curacion")
  TIEMPO(3)
end

local function poner(lista)
  for i, p in ipairs(lista) do R.B.miembros[i].rol, R.B.miembros[i].mt = p.rol, p.mt end
end
-- (lista nueva = grupo nuevo; nil o {} = solo)
function R.Banda(lista, op)
  if R.B then R.B:Quitar() R.B = nil end
  if lista and #lista > 0 then
    R.B = BANDA(lista, op or { banda = true })
    poner(lista)
  end
  cambioGente()
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  TIEMPO(1)
end

local CLASES = { "WARRIOR", "PRIEST", "MAGE", "ROGUE", "DRUID", "PALADIN", "HUNTER", "SHAMAN", "WARLOCK" }
-- n personas: los 2 primeros de cada 8 son tanques y el 3.º y el 4.º sanan; el resto pega
function R.Gente(n, sinRol)
  local t = {}
  for i = 1, n do
    local k = (i - 1) % 8
    t[i] = { ("%s%02d"):format(i == 1 and "Yo" or "Lobo", i), CLASES[(i - 1) % 9 + 1], grupo = math.floor((i - 1) / 5) + 1,
      rol = not sinRol and ((k < 1 and "TANK") or (k < 3 and "HEALER") or "DAMAGER") or nil }
  end
  return t
end

function R.Visibles()
  local out = {}
  for _, h in ipairs(R.cabeceras) do
    if h:IsVisible() then
      for i = 1, 40 do
        local b = h:GetAttribute("child" .. i)
        if b and b:IsVisible() and b:GetAttribute("unit") then
          local l, ab, w, al = b:GetRect()
          out[#out + 1] = { b = b, unidad = b:GetAttribute("unit"), nombre = UnitName(b:GetAttribute("unit")), l = l, ab = ab, w = w, al = al }
        end
      end
    end
  end
  return out
end

function R.Encimados()
  local v = R.Visibles()
  for i, x in ipairs(v) do
    -- (la primera del grupo lleva dos: la de su fila y la de su columna, las dos en la misma esquina)
    local tope = x.b:GetNumPoints()
    if tope > 1 and x.b ~= x.b:GetParent():GetAttribute("child1") then return ("%s lleva %d anclas"):format(tostring(x.nombre), tope) end
    if not (x.l and x.w) then return tostring(x.nombre) .. " no tiene lugar" end
    for j = i + 1, #v do
      local y = v[j]
      if x.l < y.l + y.w - 0.5 and y.l < x.l + x.w - 0.5 and x.ab < y.ab + y.al - 0.5 and y.ab < x.ab + x.al - 0.5 then
        return ("%s y %s se enciman (%.0f,%.0f y %.0f,%.0f)"):format(tostring(x.nombre), tostring(y.nombre), x.l, x.ab, y.l, y.ab)
      end
    end
  end
end
-- cuántas filas y columnas se ven
function R.Forma()
  local xs, ys, nx, ny = {}, {}, 0, 0
  for _, x in ipairs(R.Visibles()) do
    local a, b = math.floor(x.l + 0.5), math.floor(x.ab + 0.5)
    if not xs[a] then xs[a] = true nx = nx + 1 end
    if not ys[b] then ys[b] = true ny = ny + 1 end
  end
  return nx, ny
end
-- los nombres como se leen: de arriba abajo y de izquierda a derecha
function R.Leidos()
  local v = R.Visibles()
  table.sort(v, function(a, b) if math.abs(a.ab - b.ab) > 2 then return a.ab > b.ab end return a.l < b.l end)
  local t = {}
  for i, x in ipairs(v) do t[i] = x.nombre end
  return t
end

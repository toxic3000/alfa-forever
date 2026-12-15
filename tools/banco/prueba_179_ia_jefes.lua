-- Prueba de la 1.7.9 (equipo ia): Lya y la tarjeta del jefe dicen el mismo papel (71), y yendo solo
-- los consejos son para uno (72).
--
-- 71: Lya (Lya/Jefes.lua) decidía tu papel sin mirar tu forma: un guerrero en postura defensiva salía
--     «daño» y la tarjeta del jefe (Mazmorras/EnVivo.lua) decía «Tanqueas». Ahora Lya le pregunta a
--     Mazmorras (AlfaMazmorras.Papel) y lo suyo queda de respaldo.
-- 72: Toxic va solo a las mazmorras (guerrero 37) y Lya le decía «Deja que el tanque lo tome…». Sin
--     grupo (pasado el instante de entrar) el papel es «solo»: nada de tanque ni de grupo.
PRUEBA_AREA("1.7.9 ia jefes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
local Mz = NS_OF("Alfa_Mazmorras")
local Je, Ce = Ly.Jefes, Ly.Cerebro
local Aj = Mz.AntesDelJefe
N.Set("lya", "frecuencia", "muchos")

local dichos = {}
local function conLya(fn)
  local activa, visible, decir = Ce.Activa, Ly.UI.Visible, Ce.Decir
  Ce.Activa = function() return true end
  Ly.UI.Visible = function() return true end
  Ce.Decir = function(c) dichos[#dichos + 1] = c return true end
  local ok, e = pcall(fn)
  Ce.Activa, Ly.UI.Visible, Ce.Decir = activa, visible, decir
  if not ok then error(e) end
end

local grupo, clase, postura, formaId = true, "WARRIOR", 0, nil
local orig = { IsInGroup = IsInGroup, GetNumGroupMembers = GetNumGroupMembers, UnitClass = UnitClass,
  GetShapeshiftForm = GetShapeshiftForm, GetShapeshiftFormID = GetShapeshiftFormID, IsInInstance = IsInInstance,
  UnitGroupRolesAssigned = UnitGroupRolesAssigned }
IsInGroup = function() return grupo end
GetNumGroupMembers = function() return grupo and 5 or 0 end
UnitClass = function(u) if u == "player" then return clase, clase end return orig.UnitClass and orig.UnitClass(u) end
GetShapeshiftForm = function() return postura end
GetShapeshiftFormID = function() return formaId end
UnitGroupRolesAssigned = function() return "NONE" end
IsInInstance = function() return true, "party" end

PASO("71: Lya y la tarjeta del jefe dicen el mismo papel", function()
  REVISA(type(AlfaMazmorras) == "table" and type(AlfaMazmorras.Papel) == "function", "Mazmorras no dice tu papel a Lya (AlfaMazmorras.Papel)")
  local casos = {
    { "guerrero en postura defensiva", "WARRIOR", 2, nil },
    { "guerrero en postura de batalla", "WARRIOR", 1, nil },
    { "druida oso", "DRUID", 1, 5 },
    { "sacerdote", "PRIEST", 0, nil },
  }
  local distintos = 0
  for _, c in ipairs(casos) do
    clase, postura, formaId = c[2], c[3], c[4]
    local lya = Je.Papel()
    local tarjeta = AlfaMazmorras.Papel and AlfaMazmorras.Papel() or Mz.EnVivo.Papel()
    print("PRUEBA: " .. c[1] .. ": Lya " .. tostring(lya) .. ", tarjeta " .. tostring(tarjeta))
    if lya ~= tarjeta then distintos = distintos + 1 end
  end
  REVISA(distintos == 0, distintos .. " de 4 casos con papeles distintos entre Lya y la tarjeta del jefe")
  clase, postura, formaId = "WARRIOR", 2, nil
  REVISA(Je.Papel() == "tanque", "un guerrero en postura defensiva, para Lya, no tanquea: " .. tostring(Je.Papel()))
end)

local jefe = { id = "644", nombre = "Rhahk'Zor", n = 1, consejos = {
  { "Ponlo de espaldas al grupo y aguanta: la pelea es corta.", "Turn it away from the group.", rol = "tanque" },
  { "Deja que el tanque lo tome unos segundos antes de pegarle.", "Let the tank take it.", rol = "dano" },
  { "Pega fuerte pero no tiene trucos: es un buen jefe para aprender.", "Hits hard, no tricks." },
} }

PASO("72: recién entrando no cuenta como solo", function()
  grupo = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  REVISA(Je.Solo() == false, "Lya te cuenta como solo en el instante de entrar (la lista del grupo llega después)")
  REVISA(Aj.Solo() == false, "Antes del jefe te cuenta como solo en el instante de entrar")
  NOW = NOW + 15
  REVISA(Je.Solo() == true, "pasado el instante de entrar, sin grupo, Lya no sabe que vas solo")
end)

PASO("72: yendo solo, consejos para uno", function()
  grupo = false
  REVISA(Je.Papel() == "solo", "sin grupo el papel no es «solo»: " .. tostring(Je.Papel()))
  -- El consejo de Mazmorras para uno: ni tanque ni grupo.
  local c = Aj.ConsejoJefe("prueba", jefe, "solo")
  REVISA(c and not c:lower():find("tanque") and not c:lower():find("grupo"), "el consejo para uno habla de tanque o de grupo: " .. tostring(c))
  REVISA(c and c:find("Pega fuerte", 1, true), "yendo solo no eligió el consejo de todos: " .. tostring(c))
  REVISA(Aj.Consejo(jefe, "solo") ~= nil, "Antes del jefe no tiene consejo para uno")
  -- Lya con sus consejos de siempre (sin los de Mazmorras): tres jefes, ninguno nombra tanque ni grupo.
  local mz, dentro, consejo = AlfaMazmorras, AlfaMazmorras.Dentro, AlfaMazmorras.ConsejoJefe
  AlfaMazmorras.ConsejoJefe = nil
  local malos, n0 = 0, #dichos
  for i = 1, 3 do
    AlfaMazmorras.Dentro = function() return { key = "prueba", jefe = { nombre = "Jefe " .. i, n = i, total = 5 }, total = 5 } end
    Je.Olvidar()
    conLya(function() Je.Revisar() end)
    local d = dichos[#dichos]
    local t = d and d.texto and d.texto:lower() or ""
    print("PRUEBA: Lya: " .. t)
    if t:find("tanque") or t:find("grupo") then malos = malos + 1 end
  end
  REVISA(#dichos - n0 == 3, "Lya no dio el consejo de cada jefe: " .. (#dichos - n0))
  REVISA(malos == 0, malos .. " de 3 consejos de Lya nombran tanque o grupo yendo solo")
  AlfaMazmorras.Dentro, AlfaMazmorras.ConsejoJefe = dentro, consejo
  -- En grupo, el de siempre.
  grupo = true
  REVISA(Je.Papel() == "tanque", "en grupo, el papel ya no es el de la tarjeta: " .. tostring(Je.Papel()))
end)

for k, v in pairs(orig) do _G[k] = v end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

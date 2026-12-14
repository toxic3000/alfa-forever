-- Foto de la 1.7.7 (Cada cosa en su lugar) para el cartel: aprendes Golpe mortal y no está en ninguna de tus barras;
-- Alfa te ofrece «Ponerla en mi barra» (prueba_177_talentos_barra). Un guerrero de nivel 30. Solo toma la foto
-- «177-barra».
PRUEBA_AREA("foto de la habilidad nueva 1.7.7")
JUGADOR({ clase = "WARRIOR", nivel = 30 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Hc = NS_OF("Alfa_Builds").Hechizos
SNAPSHOTS = SNAPSHOTS or {}
K.PorLya = function() return false end -- (el aviso con sus botones, no el globo de Lya)
if N.Entrando then N.Entrando = function() return false end end

local MORTAL, HEROICO = 12294, 78
local NOMBRE = { [MORTAL] = "Golpe mortal", [HEROICO] = "Golpe heroico" }
local barras = { [1] = 6603, [2] = HEROICO, [4] = 100 }
local aviso
local avisoReal = K.Aviso
K.Aviso = function(o)
  o.lya = false
  local f = avisoReal(o)
  if tostring(o.titulo):find("Golpe mortal", 1, true) then aviso = f end
  return f
end
CON(_G, {
  C_Spell = setmetatable({ GetSpellName = function(id) return NOMBRE[id] end, GetSpellSubtext = function() return nil end,
    IsSpellPassive = function() return false end, PickupSpell = function() end,
    GetSpellTexture = function() return "Interface\\AddOns\\Alfa\\Media\\UI\\ic-talentos" end }, { __index = C_Spell }),
  HasAction = function(c) return barras[c] ~= nil end,
  C_ActionBar = { HasAction = function(c) return barras[c] ~= nil end },
  GetActionInfo = function(c) if barras[c] then return "spell", barras[c] end end,
  GetBonusBarOffset = function() return 0 end,
}, function()
  Hc.Aprendidos({ MORTAL })
  TIEMPO(4)
end)
K.Aviso = avisoReal
REVISA(type(aviso) == "table", "no salió el aviso de Golpe mortal")
if type(aviso) == "table" then
  if not aviso:IsShown() then aviso:Show() end
  aviso:SetAlpha(1)
  local entries, l, b, w, h = DUMP(aviso)
  SNAPSHOTS["177-barra"] = { entries = entries, l = l, b = b, w = w, h = h }
end
PRUEBA_FIN("foto de la habilidad nueva 1.7.7")

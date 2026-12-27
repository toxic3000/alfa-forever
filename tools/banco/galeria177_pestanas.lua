-- banco: BANCO_CHAT=1
-- Fotos de la 1.7.7 (Cada cosa en su lugar) para el cartel: las pestañas del chat.
--   177-pestana-grupo   el aviso de la primera vez que entras a un grupo: «Una pestaña para tu grupo» [Ábrela]
--   177-pestana-menu    el clic derecho de una pestaña → «Alfa: nueva pestaña»: el menú de Alfa
-- La misma idea de prueba_177_pestanas. Solo toma fotos.
PRUEBA_AREA("fotos de las pestañas 1.7.7")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Pt = NS_OF("Alfa_Comodidades").Pestanas
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root, extra)
  if not (root and root:IsShown()) then NOTE("galeria177", "no salió «" .. nombre .. "»") return end
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
K.PorLya = function() return false end -- (el aviso con sus botones, no el globo de Lya)
if N.Entrando then N.Entrando = function() return false end end

local oferta
local avisoReal = K.Aviso
K.Aviso = function(o)
  o.lya = false
  local f = avisoReal(o)
  if tostring(o.titulo):find("Una pestaña para tu grupo", 1, true) then oferta = f end
  return f
end

PASO("la oferta de «Grupo»", function()
  IsInGroup = function() return true end
  FIRE_EVENT("GROUP_ROSTER_UPDATE") RUN_TIMERS(2)
  REVISA(type(oferta) == "table", "no salió la oferta de la pestaña de tu grupo")
  if type(oferta) == "table" then
    if not oferta:IsShown() then oferta:Show() end
    oferta:SetAlpha(1)
    SNAP("177-pestana-grupo", oferta)
  end
end)

PASO("el menú «Alfa: nueva pestaña»", function()
  K.Aviso = avisoReal
  Pt.Menu(ChatFrame1Tab)
  local m = rawget(_G, "AlfaKitMenu")
  REVISA(m and m:IsShown(), "no abrió el menú de pestañas")
  SNAP("177-pestana-menu", m)
  N.Kit.CerrarMenu() -- (tomada la foto se cierra: abierto, el menú toma el clic de toda la pantalla para cerrarse)
end)
PRUEBA_FIN("fotos de las pestañas 1.7.7")

-- Prueba de la 1.7.7 (mejora 13): la red vacía no promete (src/Alfa_Manada/Red.lua, Llamado.lua, Plano.lua,
-- Pagina.lua, Manada.lua y src/Alfa_Lya/EnGrupo.lua).
--
-- Antes, con el canal abierto y nadie más con Alfa cerca, «Llamar a la manada» decía «te aviso quién viene», Lya
-- te sugería cambiar de plano (necesita a otro Alfa que abra su guarida) y tu Lya platicaba con una que no estaba.
-- «Hay canal» no es «hay quien oiga». Ahora:
--   1. sin mensajes de otro Alfa de tu zona: AlfaManada.HayQuienCerca() dice que no y «Llamar» no llama: lo dice
--   2. «Cambiar de plano» tampoco; la página los deja en gris y dice por qué
--   3. tu Lya no platica sola en grupo
--   4. al oír a alguien de tu zona (su posición), todo vuelve; de otra zona no cuenta; a los 10 min se olvida
PRUEBA_AREA("1.7.7 social red vacía")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
dofile("tools/banco/manada170.lua")
local T = M170
local MN = T.MN
local Ll, Pl, R = MN.Llamado, MN.Plano, MN.Red
local Ly = NS_OF("Alfa_Lya")
local Gr = Ly and Ly.EnGrupo
T.Compartir(true)
RUN_TIMERS(3)
if Ll.Olvidar then Ll.Olvidar() end
if R.OlvidarCerca then R.OlvidarCerca() end

local function dijo(trozo) for i = #T.dichos, 1, -1 do if T.dichos[i]:find(trozo, 1, true) then return true end end end

PASO("1. nadie con Alfa te oye: «Llamar a la manada» no llama", function()
  REVISA(type(AlfaManada.HayQuienCerca) == "function", "nadie puede preguntar si alguien con Alfa te oye")
  REVISA(AlfaManada.HayQuienCerca and AlfaManada.HayQuienCerca() == false, "dice que alguien te oye sin haber oído a nadie")
  T.salidos, T.dichos = {}, {}
  local ok, por = Ll.LlamarYDecir()
  T.vaciar()
  REVISA(not ok, "llamó a una manada que no está")
  REVISA(T.salio("^1A") == nil, "mandó el llamado (1A) sin nadie que lo oiga")
  REVISA(dijo("Nadie con Alfa te oye ahora"), "no dice por qué no llamó: " .. table.concat(T.dichos, " | "))
end)

PASO("2. «Cambiar de plano» tampoco, y la página lo dice", function()
  T.dichos = {}
  local ok = Pl.CambiarYDecir()
  REVISA(not ok, "intentó cambiar de plano sin nadie que abra su guarida")
  REVISA(dijo("Nadie con Alfa te oye ahora"), "no dice por qué: " .. table.concat(T.dichos, " | "))
  A.Fire("SHOW_OPTIONS", "manada")
  RUN_TIMERS(3)
  local ui = MN.Pagina.ui
  if not REVISA(ui and ui.guaridas and ui.guaridas.Llamar, "la página de la manada no se armó") then return end
  ui.guaridas:Llenar()
  REVISA(not ui.guaridas.Llamar:IsEnabled(), "«Llamar a la manada» se puede tocar sin nadie que te oiga")
  REVISA(not ui.guaridas.Plano:IsEnabled(), "«Cambiar de plano» se puede tocar sin nadie que te oiga")
  REVISA((ui.guaridas.LlamarNota:GetText() or ""):find("Nadie con Alfa te oye", 1, true), "la página no dice por qué: " .. tostring(ui.guaridas.LlamarNota:GetText()))
end)

PASO("3. tu Lya no platica sola", function()
  if not REVISA(Gr and Gr.HayOtraLya, "Lya no sabe si hay otra Lya en tu grupo") then return end
  local ig, uip = IsInGroup, UnitInParty
  IsInGroup = function() return true end
  UnitInParty = function(n) return n == "Luz" end
  REVISA(not Gr.HayOtraLya(), "cree que hay otra Lya sin haberla oído")
  REVISA(not Gr.Platicar(), "tu Lya platicó con una Lya que no está")
  IsInGroup, UnitInParty = ig, uip
end)

PASO("4. al oír a alguien de tu zona, todo vuelve", function()
  T.lobo("Beto Ruiz", 0.5, 0.5, 12, "MAGE", 1436) -- (de otra zona: no te oye)
  RUN_TIMERS(1)
  REVISA(not AlfaManada.HayQuienCerca(), "uno de otra zona cuenta como que te oye")
  T.lobo("Beto Ruiz", 0.4, 0.6, 12, "MAGE", 1429)
  RUN_TIMERS(1)
  REVISA(AlfaManada.HayQuienCerca(), "oíste a alguien de tu zona y sigue diciendo que nadie")
  T.salidos = {}
  local ok = Ll.Llamar()
  T.vaciar()
  REVISA(ok and T.salio("^1A"), "con alguien que te oye, no llamó")
  local ui = MN.Pagina.ui
  if ui and ui.guaridas then
    ui.guaridas:Llenar()
    REVISA(ui.guaridas.Llamar:IsEnabled(), "con alguien que te oye, «Llamar» sigue en gris")
  end
  TIEMPO((R.CERCA_VALE or 600) + 5)
  REVISA(not AlfaManada.HayQuienCerca(), "10 minutos sin oír a nadie y sigue diciendo que alguien te oye")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (punto 24, en la ficha del jefe): cuando otros lobos sumaron lo que vieron, la línea dice
-- «tu hermandad: 12 de 42» y no «tú: 12 de 42» (tú solo abriste 4). Con lo tuyo nada más, sigue «tú».
PRUEBA_AREA("1.7.2 ficha del jefe con tu hermandad")
local adentro = false
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Pj = Mz.D, Mz.MapaDentro, Mz.PinJefe
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
C_Map.GetBestMapForUnit = function() return nil end
C_Map.GetPlayerMapPosition = function() return nil end
C_Map.GetMapGroupID = function() return nil end
GetSubZoneText = function() return "" end
N.Set(D.ID, "historia", false)
SNAPSHOTS = SNAPSHOTS or {}

-- Lo que se abrió de cada jefe: `lobos` personas más que tú.
local lobos = 0
N.Aprende.BotinJunto = function(ref)
  local n = {}
  for _, o in ipairs(AD.SueltaDe(ref) and AD.SueltaDe(ref).objetos or {}) do n[o.id] = 12 end
  return { k = 42, propio = 4, lobos = lobos, n = n, solo = {} }
end
local function lineas()
  adentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(1)
  Md.Abrir()
  local pl = Md.Plano()
  for _, m in ipairs(pl.jefes) do
    if m:IsShown() and m.pin.jefe and m.pin.jefe.npc == 639 then
      if Pj.Panel() and Pj.Panel():IsShown() then Pj.Panel():Hide() end
      Pj.Alternar(pl, m.pin)
      TIEMPO(1)
      local out, cortadas = {}, 0
      for _, f in ipairs(Pj.Panel().filas) do
        if f:IsShown() and f.Sub:IsShown() then
          out[#out + 1] = f.Sub:GetText()
          if f.Sub:IsTruncated() then cortadas = cortadas + 1 end
        end
      end
      return table.concat(out, "\n"), cortadas
    end
  end
  return "", 0
end

PASO("solo tú: dice «tú»", function()
  lobos = 0
  local t = lineas()
  REVISA(t:find("tú: 12 de 42", 1, true), "no dice lo que viste tú: " .. t:sub(1, 120))
  REVISA(not t:find("hermandad", 1, true), "dice «hermandad» sin nadie más")
end)
PASO("con tres lobos más: dice «tu hermandad», sin cortarse", function()
  lobos = 3
  local t, cortadas = lineas()
  REVISA(t:find("tu hermandad: 12 de 42", 1, true), "no dice que es de tu hermandad: " .. t:sub(1, 120))
  REVISA(not t:find("tú: ", 1, true), "sigue diciendo «tú» con lo de otros")
  REVISA(cortadas == 0, "líneas cortadas: " .. cortadas)
end)
PASO("el ratón sigue siendo del jugador", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()

-- Prueba de la 1.8.8 (mazmorras, 8 y 9): el consejo del jefe donde lo miras, y salir a la mitad.
--
-- Los consejos de cada jefe (AlfaMazmorras.ConsejoJefe) solo salían en la brújula y cuando Lya los decía; en la ficha
-- del jefe, en el plano, no. Y el aviso al salir de una mazmorra ofrecía «reiníciala» aunque salieras a la mitad, con
-- jefes ya vencidos que reiniciar borra.
--   C1  la ficha del jefe en el plano trae su consejo («Consejo: ...»); un jefe sin consejos no trae nada
--   C2  KPI: jefes de las mazmorras con consejo y ficha que lo enseña: 0 de N antes, N de N ahora
--   C3  al salir a la mitad, el aviso dice tu avance («Tu vuelta sigue abierta: 2 de 5 jefes») y no el «reiníciala» de
--       siempre; con todo vencido o sin ningún jefe, queda el de siempre
PRUEBA_AREA("1.8.8 consejo del jefe y salir a la mitad")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Pj, Re, Vu = Mz.D, Mz.PinJefe, Mz.Reiniciar, Mz.Vuelta
local fmt = string.format

PASO("C1 y C2: la ficha del jefe trae su consejo", function()
  REVISA(Pj and type(Pj.Consejo) == "function", "falta la ficha con consejo (PinJefe: Pj.Consejo)")
  if not (Pj and Pj.Consejo) then return end
  local con, total, sin = 0, 0, 0
  for _, d in ipairs(D.Lista() or {}) do
    for _, j in ipairs(D.Jefes(d.key) or {}) do
      -- (los que tienen un consejo para tu papel; los que solo traen consejos de otro papel no dicen nada)
      local hay = not j.rol and AlfaMazmorras.ConsejoJefe(nil, j)
      if hay then
        total = total + 1
        local t = Pj.Consejo({ jefe = j })
        if type(t) == "string" and t:find("^Consejo: ") then con = con + 1 end
      elseif not j.rol and Pj.Consejo({ jefe = j }) then sin = sin + 1 end
    end
  end
  print(fmt("MEDIDA JEFES CON CONSEJO EN SU FICHA %d de %d", con, total))
  REVISA(total > 20, "los datos traen muy pocos jefes con consejo: " .. total)
  REVISA(con == total, fmt("%d de %d jefes con consejo no lo enseñan en su ficha", total - con, total))
  REVISA(sin == 0, sin .. " jefes sin consejo muestran uno")
  REVISA(Pj.Consejo({}) == nil and Pj.Consejo({ jefe = {} }) == nil, "un pin sin jefe trae consejo")
end)

PASO("C3: salir a la mitad dice tu avance", function()
  REVISA(Re and type(Re.TextoAMedias) == "function", "falta Re.TextoAMedias")
  if not (Re and Re.TextoAMedias) then return end
  -- una vuelta de verdad: entrar a las Minas de la Muerte, vencer a 2 jefes, salir
  local AD = AlfaDatos
  AD.Cargar()
  local key = AD.ClaveMazmorra(36)
  local jefes = {}
  for _, j in ipairs(D.Jefes(key) or {}) do if not j.rol and j.encuentro then jefes[#jefes + 1] = j end end
  REVISA(#jefes >= 3, "la mazmorra no trae 3 jefes con encuentro: " .. #jefes)
  local adentro = true
  IsInInstance = function() if adentro then return true, "party" end return false, "none" end
  GetInstanceInfo = function()
    if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
    return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
  end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(5)
  REVISA(Re.TextoAMedias() == nil, "sin jefes vencidos, ya dice que sigue abierta")
  for i = 1, 2 do
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    FIRE_EVENT("ENCOUNTER_START", jefes[i].encuentro, "Jefe", 1, 5)
    TIEMPO(3)
    FIRE_EVENT("ENCOUNTER_END", jefes[i].encuentro, "Jefe", 1, 5, 1)
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    TIEMPO(3)
  end
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(1)
  local t = Re.TextoAMedias()
  local n, total = Vu.Cuenta(key)
  print(fmt("MEDIDA VUELTA %s de %s -> %s", tostring(n), tostring(total), tostring(t)))
  REVISA(type(t) == "string" and t:find("Tu vuelta sigue abierta: 2 de " .. tostring(total) .. " jefes", 1, true), "el aviso de salir a la mitad dice: " .. tostring(t))
end)
PRUEBA_FIN()

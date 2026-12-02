-- Análisis 1.5.6 (economía y mundo): ¿Recolección duerme sin oficios de recolección?
--
-- Nodos.lua (1.4.3, plan 19) dice que sin Minería, Herboristería ni Pesca Recolección duerme del todo
-- (minimapa sin vigía, detección sin escuchar) «solo si además no hay a la vista nada que no pida oficio
-- (los tesoros)». Los tesoros vienen prendidos de fábrica: ¿duerme alguna vez? Mide el costo del minimapa
-- de Recolección en un minuto quieto, sin oficios.
-- banco: BANCO_PERFIL=1
PRUEBA_AREA("1.5.6 análisis recolección dormida")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R = M and M.R

PASO("sin oficios de recolección, Recolección duerme", function()
  REVISA(R ~= nil, "falta Recolección")
  if not R then return end
  -- El jugador sin oficios: el juego responde que no tiene ninguno.
  GetProfessions = function() return nil end
  C_SkillInfo = C_SkillInfo or {}
  C_SkillInfo.GetNumSkillLines = function() return 12 end -- el juego ya dio tus habilidades
  C_SkillInfo.GetSkillLineInfoByID = function() return { rank = 0, maxRank = 0 } end
  FIRE_EVENT("SKILL_LINES_CHANGED")
  R.LeerHabilidades()
  TIEMPO(2)
  print("MEDIDA listas=" .. tostring(R.HabilidadesListas()) .. " mineria=" .. tostring(R.Habilidad("mineria"))
    .. " tesoros activos=" .. tostring(R.TipoActivo("tesoros")) .. " dormido=" .. tostring(R.Dormido()))
  REVISA(R.Dormido(), "sin oficios sigue despierta (los tesoros, prendidos de fábrica, la mantienen)")
  -- Lo que cuesta un minuto quieto (el vigía cada 0,5 s).
  collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), os.clock()
  collectgarbage("stop")
  for _ = 1, 120 do RUN_TIMERS(0.5) TIEMPO_CORTO(0.5) end
  local kb, ms = collectgarbage("count") - m0, (os.clock() - t0) * 1000
  collectgarbage("restart")
  print(string.format("MEDIDA un minuto quieto con todo Alfa: %.0f KB de basura, %.0f ms", kb, ms))
  local t = PERFIL_T or {}
  for k, v in pairs(PERFIL_KB or {}) do
    if tostring(k):find("recoleccion", 1, true) or tostring(k):find("Recoleccion", 1, true) then
      print(string.format("MEDIDA %s: %.0f KB, %.2f ms, x%d", k, v, (t[k] or 0) * 1000, (PERFIL_N or {})[k] or 0))
    end
  end
  N.Set("recoleccion", "tesoros", false)
  R.Refiltrar()
  TIEMPO(1)
  print("MEDIDA sin tesoros: dormido=" .. tostring(R.Dormido()))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

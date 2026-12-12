-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Foto de la 1.7.1 para el cartel (tools/cartel.py): el recuadro cuando alguien de tu grupo lleva una misión que aún no
-- puedes tomar. Solo toma fotos, con nombres inventados.
--   171-plan    «Luna lleva “…” y aún no la puedes tomar», con «Hacer lo que falta»
PRUEBA_AREA("foto del plan 1.7.1")
dofile("tools/banco/ruta170.lua")
local T = R170
for q, t in pairs({ [642] = "La dama de piedra", [651] = "Piedras de la ruina", [652] = "La llave rota", [653] = "El pacto del cañón",
  [691] = "Cabezas de ogro", [303] = "Un recado", [1275] = "La carta del vigía" }) do T.TITULOS[q] = t end
T.hechas[642] = true
local pide = C_QuestLog.GetQuestObjectives
C_QuestLog.GetQuestObjectives = function(q)
  local l = pide(q)
  for _, o in ipairs(l or {}) do o.text = o.text:gsub("^Algo", "Cartas entregadas") end
  return l
end
T.Poner({ 1275, 303 })
local N = T.Entrar({ ajustes = false })
N.PonerAjuste("ui.compact", true)
local Ru = T.Ru
local Rs = Ru.Rastreador
Rs.Mostrar()
IsInGroup = function() return true end
IsInRaid = function() return false end
local un, ue = UnitName, UnitExists
UnitExists = function(u) if u == "party1" then return true end return ue(u) end
UnitName = function(u) if u == "party1" then return "Luna" end return un(u) end
AlfaGrupo.Miembros = function() return { { name = "Luna", quests = { [653] = { { 1, 5 } } } } } end
AlfaGrupo.Progreso = function() return {} end
PASO("el recuadro, con el plan que te ofrece", function()
  Ru.IrMision.Ir(303)
  for _ = 1, 3 do RUN_TIMERS(3) T.Correr() Rs.Pintar() end
  local b = Rs.Piezas().aviso
  REVISA(b:IsVisible() and T.Dice(b, "Hacer lo que falta"), "no sale la sugerencia")
  T.Foto("171-plan")
end)
PRUEBA_FIN()

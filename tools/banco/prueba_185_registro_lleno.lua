-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 2 y batería «el registro lleno»): 25 misiones en el registro.
--
-- Antes Alfa avisaba «tu registro va X de Y» al TOMAR una misión, pero no cuando el juego no te dejaba tomar otra
-- («Tu registro de misiones está lleno»): justo ahí no decía nada. Ahora, en ese momento, dice cuál soltar y por qué.
-- Y con el registro entero lleno (25) nada se rompe: «La misión más cerca», «Misiones cerca» y la lista de Mis
-- misiones siguen respondiendo, y las sugerencias nunca incluyen una lista para entregar.
PRUEBA_AREA("1.8.5 el registro lleno")
dofile("tools/banco/ruta170.lua")
local T = R170
ERR_QUEST_LOG_FULL = "Tu registro de misiones está lleno."
local N0 = {}
local VIVAS = {}
for q = 7001, 7025 do VIVAS[#VIVAS + 1] = q end
VIVAS[1] = { 7001, true } -- (una lista para entregar: nunca se sugiere soltarla)
for i = 2, #VIVAS do N0[#N0 + 1] = VIVAS[i] end
T.Poner(VIVAS)
for q = 7001, 7025 do T.TITULOS[q] = "Encargo " .. q end
local N = T.Entrar()
local Ru = T.Ru
local QL = C_QuestLog
QL.GetMaxNumQuestsCanAccept = function() return 25 end
QL.IsFailed = function(q) return q == 7013 end
local avisos = {}
local K = N.Kit
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function luego() RUN_TIMERS(3) T.Correr() end
local function conTitulo(trozo)
  for i = #avisos, 1, -1 do
    if tostring(avisos[i].titulo):find(trozo, 1, true) then return avisos[i] end
  end
end

PASO("con 25 de 25, intentar tomar otra dice cuál soltar", function()
  luego()
  REVISA(#T.Vivas() == 25, "el registro de mentira no tiene 25: " .. #T.Vivas())
  REVISA(Ru.Diario.Tope() == 25 and Ru.Diario.Cuantas() == 25, "Diario no cuenta 25 de 25")
  avisos = {}
  FIRE_EVENT("UI_ERROR_MESSAGE", 0, ERR_QUEST_LOG_FULL)
  FIRE_EVENT("UI_ERROR_MESSAGE", 0, ERR_QUEST_LOG_FULL) -- (el segundo intento seguido)
  luego()
  local cuantos = 0
  for _, o in ipairs(avisos) do if tostring(o.titulo):find("Tu registro va 25 de 25", 1, true) then cuantos = cuantos + 1 end end
  REVISA(cuantos == 1, "dos intentos seguidos dieron " .. cuantos .. " avisos")
  local a = conTitulo("Tu registro va 25 de 25")
  REVISA(a ~= nil, "el juego dijo «registro lleno» y Alfa no avisó")
  REVISA(a and a.accion and a.accion.texto == "Ver cuáles", "el aviso no trae «Ver cuáles»")
  REVISA(a and tostring(a.texto):find("Encargo 7013", 1, true), "no nombra la fallida como la que conviene soltar: " .. tostring(a and a.texto))
  -- otro mensaje del juego no dispara nada
  RUN_TIMERS(30)
  local m = #avisos
  FIRE_EVENT("UI_ERROR_MESSAGE", 0, "No puedes hacer eso ahora.")
  luego()
  REVISA(#avisos == m, "un error cualquiera disparó el aviso de registro lleno")
end)

PASO("con 25 nada se rompe: sugerencias, la más cerca y la lista", function()
  local lista
  Ru.Diario.Sugerencias(function(l) lista = l end)
  luego()
  REVISA(type(lista) == "table", "las sugerencias no respondieron")
  for _, d in ipairs(lista or {}) do REVISA(d.qid ~= 7001, "sugirió soltar una lista para entregar") end
  local ok = pcall(AlfaRuta.MisionMasCerca)
  luego()
  REVISA(ok, "«La misión más cerca» falló con el registro lleno")
  local li, fa = nil, nil
  local Cp = N.Cliente
  REVISA(#(Cp.MisionesDelDiario() or {}) == 25, "el cliente no ve las 25")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

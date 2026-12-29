-- Prueba de la 1.9.6 (3): la vuelta a medias en Mis misiones, solo si vale volver.
--
-- Salías a la mitad y Alfa lo decía una vez, al salir; después nada recordaba que tu vuelta seguía abierta media hora.
--   P1  sin nada que te sirva (los jefes que faltan no sueltan nada mejor y no llevas misiones de ahí): no sale
--   P2  con un jefe que falta y te deja algo mejor, o una misión por acabar: un renglón, con cuánto queda; el clic pone la flecha
--   P3  lo que ya hiciste no cuenta (el jefe vencido, la misión lista); sin avisos nuevos
--   P4  al cerrarse la vuelta, el renglón se va; adentro no sale; abrir la página no hace la cuenta
dofile("tools/banco/vueltas196.lua")
PRUEBA_AREA("1.9.6 vuelta a medias")
local V = V196
V.Listo()
local M, N, KEY = V.M, V.N, V.KEY
local Ru = NS_OF("Alfa_Rutas")
local sirve = {} -- jid -> true: suelta algo mejor para ti
local contadas = 0
M.ParaMi.Lista = function(key)
  if key == KEY then contadas = contadas + 1 end
  local out = {}
  for _, j in ipairs(V.jefes) do if sirve[j.id] then out[#out + 1] = { jefe = j, objetos = { { id = 1, mejora = true } } } end end
  return out
end
local function renglon()
  N.Emitir("SHOW_OPTIONS", "rutas")
  V.A.Seg(5)
  for _, e in ipairs(Ru.PaginaUI and Ru.PaginaUI.dentro.elementos or {}) do
    if e:IsVisible() and tostring(e.Titulo:GetText()):find("Tu vuelta a medias", 1, true) then return e, tostring(e.Texto:GetText()) end
  end
  return nil, ""
end
local function dice(t, x) return t:find(x, 1, true) ~= nil end

PASO("P1: si no vale volver, no sale", function()
  V.Entrar()
  V.Pelea(200, 100)
  V.Vencer(1)
  V.Salir()
  REVISA(M.Vuelta.Actual() ~= nil and M.Vuelta.Cuenta(KEY) == 1, "la vuelta no quedó abierta")
  REVISA(not renglon(), "salió sin nada que te sirva")
end)

PASO("P2: un jefe que falta y una misión por acabar", function()
  sirve[V.jefes[1].id], sirve[V.jefes[3].id] = true, true
  V.log = { [V.misiones[1]] = false, [V.misiones[2]] = false }
  FIRE_EVENT("QUEST_LOG_UPDATE")
  V.Entrar()
  V.log[V.misiones[2]] = true
  local avisos = #V.A.avisos
  V.Salir()
  local e, t = renglon()
  if not REVISA(e, "no sale en Mis misiones") then return end
  REVISA(dice(t, "falta 1 jefe con algo mejor para ti") and dice(t, "1 misión por acabar") and dice(t, "sigue abierta"), "no dice qué falta: " .. t)
  for i = avisos + 1, #V.A.avisos do REVISA(not dice(tostring(V.A.avisos[i].texto), "algo mejor para ti"), "sacó un aviso nuevo") end
  local a
  local entrada = M.P.Entrada
  M.P.Entrada = function(k) a = k return true end
  e.alfaDatos.alClic()
  M.P.Entrada = entrada
  REVISA(a == KEY, "el clic no pone la flecha a su entrada")
end)

PASO("P4: abrir la página no hace la cuenta", function()
  local n = contadas
  for _ = 1, 3 do Ru.Rehacer() V.A.Seg(2) end
  REVISA(renglon() and contadas == n, "cada vez que se pinta la página vuelve a contar el botín")
end)

PASO("P3: lo que ya hiciste no cuenta", function()
  V.log[V.misiones[1]] = true
  FIRE_EVENT("QUEST_LOG_UPDATE")
  V.Entrar()
  REVISA(not renglon(), "salió adentro de la mazmorra")
  V.Vencer(3)
  V.Salir()
  local e, t = renglon()
  REVISA(not e, "ya venciste al que te servía y acabaste la misión, y sigue ahí: " .. t)
end)

PASO("P4: al cerrarse, se va", function()
  sirve[V.jefes[4].id] = true
  V.Entrar() V.Salir()
  REVISA(renglon(), "no volvió a salir")
  V.A.Seg(1900)
  REVISA(not renglon(), "la vuelta ya se cerró y sigue en la página")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
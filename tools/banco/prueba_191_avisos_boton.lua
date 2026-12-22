-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (38): los avisos importantes que no decían qué hacer traen su botón, y el botón hace algo.
--   escolta y con tiempo → «Seguirla» (y si aún no la tomas, en cuanto la tomes) · lo del banco → «Llévame al banco»,
--   al buzón si lo tiene otro personaje · «Saca del banco» → «Sacarlo», o cede si Bolsas ya lo dice · «Llévame a…»
--   sin lugar → «Elegir otro lugar» · qué recompensa → «Seguirla» si la llevas · los de la pesca ya decían dónde.
-- También la 37: el botón que tocas en el globo de Lya cuenta como usado.
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 avisos con botón")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru
local sin, total = {}, 0
local function espia(fn)
  local av, l = K.Aviso, {}
  K.Aviso = function(o) l[#l + 1] = o return true end
  local ok, e = pcall(fn)
  K.Aviso = av
  REVISA(ok, "truena: " .. tostring(e))
  return l
end
local function boton(o) local a = o and (o.accion or (o.acciones and o.acciones[1])) return a and a.texto, a end
local function pide(que, l, texto)
  total = total + 1
  local t = boton(l[1])
  if not l[1] then REVISA(false, que .. ": no salió el aviso") end
  if not t then sin[#sin + 1] = que end
  REVISA(t == texto, que .. ": su botón es " .. tostring(t) .. ", no «" .. texto .. "»")
end
local seguidas = {}
local seguir0 = Ru.Seguida.Seguir
Ru.Seguida.Seguir = function(q) if R170.log[q] == nil then return false, "noEsta" end seguidas[#seguidas + 1] = q return true end
local idas = {}
local ir0 = Ru.Cerca.Ir

PASO("la escolta y la que tiene tiempo: «Seguirla», también si la tomas después", function()
  Ru.Escolta.Olvidar()
  local l = espia(function() Ru.Escolta.Revisar(660, "Escolta a Kinelory hasta el refugio") end)
  pide("escolta", l, "Seguirla")
  local _, a = boton(l[1])
  if a then
    a.alClic()
    REVISA(#seguidas == 0, "siguió una misión que aún no tomas")
    R170.log[660], R170.orden[#R170.orden + 1] = false, 660
    FIRE_EVENT("QUEST_ACCEPTED", 1, 660)
    RUN_TIMERS(3)
    REVISA(seguidas[1] == 660, "al tomarla no quedó seguida")
  end
end)

PASO("lo que ya tienes guardado: al banco, o al buzón", function()
  local Eb = Ru.EnBanco
  local B = AlfaBolsas
  local cu, qt, eb, pide0 = B.Cuantos, B.QuienTiene, B.EnBanco, Eb.Pide
  local AD = AlfaDatos
  local m0 = AD.Mision
  AD.Mision = function(q) if q == 990101 or q == 990102 then return nil end return m0(q) end
  local QL = C_QuestLog
  local q0 = QL.GetQuestObjectives
  Ru.Cerca.Ir = function(t) idas[#idas + 1] = t return true end
  B.EnBanco = false
  B.Cuantos = function(id) if id == 723 then return 4, 0, 4, 4 end return 0, 0, 0, 0 end
  B.QuienTiene = function(id) if id == 730 then return { { nombre = "Lunanegra", bolsas = 1, banco = 3 } } end return {} end
  Eb.Olvidar()
  local metas = { [990101] = { 723, 6 }, [990102] = { 730, 4 } }
  QL.GetQuestObjectives = function(q) local m = metas[q] if m then return { { type = "item", objectID = m[1], numRequired = m[2], text = "x" } } end return q0(q) end
  local l1 = espia(function() Eb.Revisar(990101) end)
  local l2 = espia(function() Eb.Revisar(990102) end)
  pide("en tu banco", l1, "Llévame al banco")
  pide("con otro personaje", l2, "Llévame al buzón")
  for _, l in ipairs({ l1, l2 }) do local _, a = boton(l[1]) if a then a.alClic() end end
  REVISA(idas[1] == "bank" and idas[2] == "mailbox", "los botones no llevan al banco y al buzón: " .. table.concat(idas, ", "))
  QL.GetQuestObjectives = q0
  AD.Mision = m0
  B.Cuantos, B.QuienTiene, B.EnBanco, Eb.Pide = cu, qt, eb, pide0
end)

PASO("al abrir el banco: «Sacarlo», y si Bolsas ya lo dice, Rutas calla; qué recompensa: «Seguirla»", function()
  local Eb, B, QL = Ru.EnBanco, AlfaBolsas, C_QuestLog
  local cu, eb, av0, sa0, q0 = B.Cuantos, B.EnBanco, B.AvisaMisiones, B.SacarDeMisiones, QL.GetQuestObjectives
  local m0 = AlfaDatos.Mision
  AlfaDatos.Mision = function(q) if q == 990101 then return nil end return m0(q) end
  R170.log[990101], R170.orden[#R170.orden + 1] = false, 990101
  QL.GetQuestObjectives = function(q) if q == 990101 then return { { type = "item", objectID = 723, numRequired = 6, text = "x" } } end return q0(q) end
  B.EnBanco = false
  B.Cuantos = function(id) if id == 723 then return 4, 0, 4, 4 end return 0, 0, 0, 0 end
  local saco = 0
  B.SacarDeMisiones = function() saco = saco + 1 end
  B.AvisaMisiones = function() return true end
  local l = espia(function() Eb.AlBanco() end)
  REVISA(#l == 0, "Rutas repite lo que Bolsas ya dice")
  B.AvisaMisiones = function() return false end
  l = espia(function() Eb.AlBanco() end)
  pide("saca del banco", l, "Sacarlo")
  local _, a = boton(l[1])
  if a then a.alClic() end
  REVISA(saco == 1, "«Sacarlo» no saca nada")
  B.Cuantos, B.EnBanco, B.AvisaMisiones, B.SacarDeMisiones, QL.GetQuestObjectives, AlfaDatos.Mision = cu, eb, av0, sa0, q0, m0
  local Rc = Ru.Recompensa
  local co = Rc.Comparar
  Rc.Comparar = function() return { opciones = { { id = 723, nombre = "Peto", mejora = true, venta = 100 } }, mejor = 1, valiosa = 1 } end
  l = espia(function() Rc.Decir(660) end)
  pide("qué recompensa", l, "Seguirla")
  Rc.Comparar = co
end)

PASO("«Llévame a…» algo que no hay: a dónde sí", function()
  Ru.Cerca.Ir = ir0
  local l = espia(function() Ru.Cerca.Ir("esto no existe") end)
  pide("llévame", l, "Elegir otro lugar")
end)

PASO("ninguno quedó sin botón", function()
  print("KPI importantes sin botón: " .. #sin .. " de " .. total)
  REVISA(#sin == 0, "sin botón: " .. table.concat(sin, ", "))
end)

PASO("el botón del globo de Lya cuenta como usado; sin tocarlo, a la tercera se queda en la campanita y vuelve en una semana", function()
  local base, mas = time(), 0
  local t0, s0, p0 = time, GetServerTime, K.AvisoPorLya
  time = function(t) if t then return os.time(t) end return base + mas end
  GetServerTime = function() return base + mas end
  local ultimo
  K.AvisoPorLya = function(o) ultimo = o return true end
  local function vez(n, toca)
    mas = mas + 86400
    ultimo = nil
    K.Aviso({ id = "prueba.lya", titulo = "Prueba de Lya", texto = "Vez " .. n .. " " .. mas, accion = { texto = "Ver", alClic = function() end } })
    if toca and ultimo and ultimo.alfaTocoLya then ultimo.alfaTocoLya() end
    TIEMPO(70)
    return ultimo ~= nil
  end
  N.ReactivarTodos()
  local n = 0
  for i = 1, 3 do if vez(i, true) then n = n + 1 end end
  REVISA(n == 3, "tocándolo siempre, salió " .. n .. " de 3")
  N.ReactivarTodos()
  REVISA(vez(11) and vez(12), "las dos primeras tenían que salir")
  REVISA(not vez(13), "sin tocarlo dos veces, la tercera volvió a salir")
  mas = mas + 8 * 86400
  REVISA(vez(14), "pasada la semana no volvió a decirlo")
  N.ReactivarTodos()
  time, GetServerTime, K.AvisoPorLya = t0, s0, p0
end)

Ru.Seguida.Seguir = seguir0
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (6): perseguir una pieza de mazmorra.
--
-- Una meta de objeto de Planes no sabía qué jefe la suelta, con qué probabilidad ni cuántas veces lo intentaste.
--   P1  en Botín, un clic en una pieza que te mejora la pone en sus Planes, en su propio plan; el que sigue no cambia
--   P2  el plan dice el jefe, la mazmorra, la probabilidad aproximada de los datos y que no hay intentos
--   P3  cada vuelta en que cae ese jefe cuenta un intento, una sola vez; otro jefe no cuenta
--   P4  Llévame va a la entrada de su mazmorra
--   P5  la tarjeta de la tirada dice que es la que busca; otra pieza, no
--   P6  se cierra al ponerse algo mejor (con sus talentos de siempre), y al tenerla
-- Con el código de antes el clic no hace nada: falla.
PRUEBA_AREA("1.9.9 perseguir una pieza")
dofile("tools/banco/vueltas196.lua")
local V = V196
V.Listo()
AlfaDatos.CargarObjetos()
local N, K, M, D = V.N, AlfaNucleo.Kit, V.M, V.D
local Ru = NS_OF("Alfa_Rutas")
local Pl, Pg = Ru.Planes, M.Perseguir
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
local miPlan = Pl.Nuevo("Mi montura", { { tipo = "nota", texto = "Ahorrar" } })
Pl.Seguir(miPlan.id)

-- Una pieza con probabilidad de un jefe de verdad, y otra del mismo botín.
local jefe, n, pieza, otra
for i, j in ipairs(V.jefes) do
  for _, e in ipairs((D.BotinDe(V.KEY, j))) do
    if not e.mision and e.chance and e.chance >= 1 then
      if not pieza then jefe, n, pieza = j, i, e elseif e.id ~= pieza.id then otra = otra or e end
    end
  end
end
if jefe then jefe.nombre = jefe.nombre or "Rhahk'Zor" end -- (el banco no trae los nombres de los PNJ)
N.Set("mazmorras", "historia", false)
local E = N.Equipo
local delta = 10
E.Activo = function() return true end
E.QueMejora = function(l)
  local id = tonumber(l) or tonumber(tostring(l):match("item:(%d+)"))
  if id ~= pieza.id then return { id = id, usable = true, delta = -5, mejora = false } end
  return { id = id, usable = true, delta = delta, pct = delta, mejora = delta > 0, gana = delta > 0, ahora = true }
end
local tengo = {}
local cuantos = N.Cliente.CuantosObjetos
N.Cliente.CuantosObjetos = function(id) return tengo[id] or 0 end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return true end

local function celda(id)
  M.V.AbrirMazmorra(V.KEY, "botin") RUN_TIMERS(2)
  local hallada
  local function ver(f)
    for _, c in ipairs({ f:GetChildren() }) do
      if c:IsVisible() then
        if type(c.alfaDatos) == "table" and c.alfaDatos.id == id and c.Chance then hallada = c end
        ver(c)
      end
    end
  end
  ver(Alfa.UI.Options.frame)
  return hallada
end
local function mia() local pl, m = Pl.Perseguido(pieza.id) return pl, m end

PASO("P1: un clic la pone en sus Planes", function()
  if not REVISA(pieza and jefe, "no hay una pieza con probabilidad en los datos") then return end
  local c = celda(pieza.id)
  if not REVISA(c, "la pieza no sale en Botín") then return end
  local antes = #Pl.Lista()
  FIRE(c, "OnMouseUp", "LeftButton") RUN_TIMERS(2)
  REVISA(#Pl.Lista() == antes + 1, "el clic no la puso en sus Planes")
  REVISA(Pl.Activo() and Pl.Activo().id == miPlan.id, "cambió el plan que sigue")
  local a = avisos[#avisos]
  print("AVISO P1: " .. tostring(a and a.titulo) .. " | " .. tostring(a and a.texto))
  local c2 = celda(pieza.id)
  REVISA(c2 and c2.alfaDatos.marca == "busca", "la celda no dice que la busca")
  FIRE(c2, "OnMouseUp", "LeftButton") RUN_TIMERS(2)
  REVISA(#Pl.Lista() == antes + 1, "otro clic la puso dos veces")
  REVISA(otra == nil or not (celda(otra.id) and celda(otra.id).alfaDatos.alClic), "una que no le mejora también se persigue")
end)
if not (Pg and mia()) then K.Aviso = av return PRUEBA_FIN() end

PASO("P2: qué dice su plan", function()
  local _, m = mia()
  local hecha, _, _, t = Pl.Estado(m)
  print("META P2: " .. Pl.Titulo(m) .. " | " .. t)
  REVISA(not hecha, "sale cumplida sin tenerla")
  REVISA(t:find(jefe.nombre, 1, true) and t:find(D.Nombre(V.KEY), 1, true), "no dice el jefe y la mazmorra: " .. t)
  REVISA(t:find("unas " .. math.floor(pieza.chance + 0.5) .. " de cada 100", 1, true), "no dice la probabilidad de los datos: " .. t)
  REVISA(t:find("todavía sin intentos", 1, true), "ya cuenta intentos: " .. t)
end)

PASO("P3: los intentos", function()
  V.Entrar()
  local otroJefe = n == 1 and 2 or 1
  V.Vencer(otroJefe)
  REVISA(Pg.De(pieza.id).n == 0, "contó otro jefe")
  V.Vencer(n)
  REVISA(Pg.De(pieza.id).n == 1, "no contó el jefe: " .. tostring(Pg.De(pieza.id).n))
  V.Vencer(n)
  REVISA(Pg.De(pieza.id).n == 1, "contó dos veces la misma vuelta: " .. tostring(Pg.De(pieza.id).n))
  V.Salir()
  V.zona = 2
  V.A.Seg(2000)
  V.Entrar()
  V.Vencer(n)
  V.Salir()
  local _, m = mia()
  local t = select(4, Pl.Estado(m))
  print("META P3: " .. t)
  REVISA(t:find("llevas 2 intentos", 1, true), "no lleva 2 intentos: " .. t)
end)

PASO("P4: Llévame va a su entrada", function()
  local a
  local g = D.GuiarEntrada
  D.GuiarEntrada = function(k) a = k return true end
  local _, m = mia()
  REVISA(Pl.TextoIr(m) == "Llévame", "su botón dice " .. tostring(Pl.TextoIr(m)))
  REVISA(Pl.Ir(m) and a == V.KEY, "no lleva a su mazmorra: " .. tostring(a))
  D.GuiarEntrada = g
end)

PASO("P5: la tirada", function()
  local solo = IsInGroup
  IsInGroup = function() return true end
  local function tirada(r, id)
    local link = ("|cnIQ3:|Hitem:%d::::::::20:1491:::::::::|h[Pieza %d]|h|r"):format(id, id)
    GetLootRollItemLink = function(x) return x == r and link or nil end
    GetLootRollTimeLeft = function() return 60000 end
    GetActiveLootRollIDs = function() return { r } end
    FIRE_EVENT("START_LOOT_ROLL", r, 60000) RUN_TIMERS(1) V.A.Seg(2) RUN_TIMERS(1)
    for _, c in ipairs(M.TarjetaTirada.Tarjetas()) do
      if c.alfaE and c.alfaE.id == id then
        for _, fs in ipairs(c.lineas) do if fs:IsShown() and tostring(fs:GetText()):find("Es la que buscas", 1, true) then return true, true end end
        return true, false
      end
    end
    return false
  end
  local hay, dice = tirada(71, pieza.id)
  REVISA(hay, "no salió la tarjeta de la tirada")
  REVISA(dice, "la tirada no dice que es la que busca")
  local hay2, dice2 = tirada(72, 2589)
  REVISA(hay2 and not dice2, "otra pieza también dice que la busca")
  IsInGroup = solo
end)

PASO("P6: se cierra sola", function()
  local pl = mia()
  local rama = E.Rama
  delta = -3
  E.Rama = function() return "otra" end
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false) V.A.Seg(4)
  REVISA(mia(), "se cerró al probar otros talentos")
  E.Rama = rama
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false) V.A.Seg(4)
  REVISA(not mia(), "con algo mejor puesto la sigue buscando")
  REVISA(Pl.Terminado(pl), "su plan se queda en espera ya cumplido")
  -- otra vez, y ahora le cae
  delta = 10
  local nuevo = Pg.Empezar(pieza.id, V.KEY, jefe, pieza.chance)
  REVISA(nuevo and mia() and Pg.De(pieza.id).n == 0, "no se puede volver a buscar")
  tengo[pieza.id] = 1
  FIRE_EVENT("BAG_UPDATE_DELAYED") V.A.Seg(3)
  REVISA(not mia() and Pl.Terminado(nuevo), "al tenerla no se cerró")
  REVISA(Pl.Activo() and Pl.Activo().id == miPlan.id, "el plan que sigue cambió")
end)

PASO("el ratón sigue siendo del jugador", function() N.Cliente.CuantosObjetos, K.Aviso = cuantos, av TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

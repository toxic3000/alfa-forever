-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9: tu mejor arma a tu alcance, una sola, con lo que cuesta y cómo llegar.
--
-- Hasta la 1.9.8 Alfa hallaba la pieza más floja, y tu arma (lo que más pesa en tu daño) solo salía si era ella; de la subasta, nunca.
--   W1  con armas de hace diez niveles y todo lo demás al día, dice una arma, sola, que le mejora y puede llevar
--   W2  con Furia (dos armas) y con una de dos manos, la compara con lo que de verdad cambia
--   W3  si la mejor está en la subasta a un precio de hoy que le alcanza, sale esa, con su precio y su hora
--   W4  un precio de hace días, uno que no le alcanza o el oro de la montura: no sale de la subasta
PRUEBA_AREA("1.9.9 tu mejor arma")
MONTA = 75
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39, oficios = {} })
do
  local antes = C_SkillInfo.GetSkillLineInfoByID
  C_SkillInfo.GetSkillLineInfoByID = function(id, ...) if id == 762 then return { rank = MONTA, maxRank = 75, isHeader = false, name = "Equitación" } end return antes(id, ...) end
end
GetMoney = function() return 680000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N, AD, E = AlfaNucleo, AlfaDatos, AlfaNucleo.Equipo
local Fl, Co = NS_OF("Alfa_Builds").Floja, NS_OF("Alfa_Comercio")
local function buscar()
  local todo, listo
  Fl.Buscar(function(_, t) todo, listo = t, true end)
  for _ = 1, 4000 do if listo then break end TIEMPO(0.03) end
  return todo or {}
end
local function deNivel(inv, nivel)
  local mejor, d
  AD.CadaObjeto(function(id)
    local o = AD.Objeto(id)
    if o and o.inv == inv and o.clase == 2 and o.calidad == 2 and (o.req or 0) > 0 then
      local x = math.abs(o.req - nivel)
      if not d or x < d then local i = E.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, calidad = 2, stats = o.stats, allow = o.clases, velocidad = o.velocidad }, id) if i and E.Usable(i) and E.Puntuar(i) > 0 then mejor, d = id, x end end
    end
  end)
  return mejor
end
local function vestir(m, s) F172.Vestir({ atras = 1 }) F172.Poner(16, m) F172.Poner(17, s) E.Invalidar() end
local vieja = deNivel(13, 27)

local arma
PASO("W1 y W2: una sola, y le mejora de verdad", function()
  for _, c in ipairs({ { "dos de una mano", vieja, deNivel(13, 28) }, { "una de dos manos", deNivel(17, 27) } }) do
    vestir(c[2], c[3])
    arma = buscar().arma
    if REVISA(type(arma) == "table", c[1] .. ": no dice ninguna arma") then
      local o = AD.Objeto(arma.id)
      local r = E.QueMejora(arma.id, { catalogo = "solo" })
      print("   " .. c[1] .. " -> " .. arma.id .. " (" .. arma.tipo .. ", +" .. arma.mejora .. " %)")
      REVISA(o.clase == 2, c[1] .. ": no es un arma")
      REVISA(r and r.usable and r.gana, c[1] .. ": no le mejora: " .. tostring(r and r.delta))
      REVISA(o.req <= 42, "pide nivel " .. o.req)
      REVISA(AlfaBuilds.OrigenPieza(arma), "no dice de dónde sale")
    end
  end
end)

PASO("W3: en la subasta, a un precio de hoy", function()
  vestir(vieja, deNivel(13, 28))
  -- la que más le da de las que puede usar ya y no se ligan
  local id, d
  AD.CadaObjeto(function(x)
    local o = AD.Objeto(x)
    if o and o.clase == 2 and o.liga ~= 1 and (o.req or 0) <= 39 and (o.calidad or 0) >= 2 and (o.calidad or 0) <= 4 then
      local r = E.QueMejora(x, { catalogo = "solo" })
      if r and r.mejora and (not d or r.delta > d) then id, d = x, r.delta end
    end
  end)
  W3 = id
  if not REVISA(id, "la prueba no halló su arma") then return end
  Co.Anotar(id, 150000, 1, 1)
  local a = buscar().arma
  REVISA(a and a.id == id and a.tipo == "subasta" and a.precio == 150000, "no sale la de la subasta: " .. tostring(a and a.id) .. " " .. tostring(a and a.tipo) .. ", era " .. id)
  local t = a and tostring(AlfaBuilds.OrigenPieza(a)) or ""
  print("   " .. t)
  REVISA(t:find("en la subasta", 1, true) and t:find(N.Dinero(150000, true), 1, true) and t:find("hace", 1, true), "no dice su precio y su hora: " .. t)
end)

PASO("W4: ni viejo, ni caro, ni con el oro de la montura", function()
  if not W3 then return end
  local function sale() local a = buscar().arma return a and a.tipo == "subasta" end
  local r = Co.Reino()
  r.p[W3] = nil Co.Anotar(W3, 150000, 1, 1, Co.Ahora() - 30 * 86400)
  REVISA(not sale(), "sale con un precio de hace un mes")
  r.p[W3] = nil Co.Anotar(W3, 900000, 1, 1)
  REVISA(not sale(), "sale una que no le alcanza")
  r.p[W3] = nil Co.Anotar(W3, 150000, 1, 1)
  REVISA(sale(), "con precio bueno no sale (el caso no vale)")
  MONTA = 0
  REVISA(not sale(), "se come el oro de la montura")
  MONTA = 75
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()

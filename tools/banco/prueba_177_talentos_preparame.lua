-- Prueba de la 1.7.7 (talentos, 34): «Prepárame» pasa por tu instructor si queda de paso.
--
-- Vas a una mazmorra con hechizos sin entrenar: «Prepárame» recoge las misiones y te lleva a la entrada, pero
-- no al instructor. Ahora, si Alfa ya vio a tu instructor (sabe qué te falta y cuánto cuesta), te alcanza,
-- está en tu continente y el rodeo es de 3 minutos o menos, el plan empieza con «Entrenar con …». Si no te
-- alcanza, está lejos u otro continente, el plan es el de siempre. Nunca entrena solo: es una parada.
PRUEBA_AREA("1.7.7 talentos: Prepárame pasa por tu instructor")
JUGADOR({ clase = "WARRIOR", nivel = 22 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local P, D = Mz.P, Mz.D

-- Un mundo de mentira: puntos { map, x, y } y segundos entre ellos.
local AQUI, INSTRUCTOR, DADOR, LEJOS = { map = 1, x = 0, y = 0 }, { map = 1, x = 1, y = 0 }, { map = 1, x = 2, y = 0 }, { map = 2, x = 0, y = 0 }
local function seg(a, b)
  if a.map ~= b.map then return D.OTRO_CONTINENTE end
  return math.abs(a.x - b.x) * 60
end
local instructor = { npc = 1, map = 1, x = 1, y = 0, nombre = "Instructor de guerreros" }
local porAprender = { 3, 2000, true }
local dinero = 10000

local metas
local function conMundo(fn)
  CON(D, { Aqui = function() return AQUI end, Lejania = seg }, function()
    CON(N, { PorAprender = function() return porAprender[1], porAprender[2], porAprender[3] end }, function()
      CON(_G, { GetMoney = function() return dinero end,
        AlfaBuilds = setmetatable({ InstructorCerca = function() return instructor end }, { __index = AlfaBuilds }),
        AlfaPlanes = { Recibir = function(nombre, m) metas = m return { id = "p1" } end, Seguir = function() end } }, fn)
    end)
  end)
end

PASO("de paso, con dinero y qué aprender: el plan empieza con el instructor", function()
  REVISA(P.Entrenar, "falta P.Entrenar (Plan.lua)") if not P.Entrenar then return end
  conMundo(function()
    local x = P.Entrenar(DADOR)
    REVISA(x and x.n == 3 and x.punto.map == 1, "con el instructor de paso no lo propone")
    -- Prepárame de una mazmorra cualquiera: con o sin misiones, la primera meta es entrenar
    local key = "deadmines"
    CON(P, { Estado = function() return { recoger = {}, esperan = {}, listas = 0, llevas = 0, lista = {} } end, Olvidar = function() end }, function()
      CON(D, { Entrada = function() return { map = 1, x = 3, y = 0 } end, Nombre = function() return "Las Minas de la Muerte" end }, function()
        metas = nil
        P.Preparar(key)
      end)
    end)
    REVISA(metas and metas[1] and (metas[1].nombre or ""):find("Entrenar con", 1, true), "el plan de «Prepárame» no empieza con el instructor")
    REVISA(metas and metas[#metas] and metas[#metas].mazmorra, "el plan ya no termina en la entrada")
    REVISA(metas and metas[1] and (metas[1].nombre or ""):find("3 cosas", 1, true), "la parada del instructor no dice cuánto aprendes ni lo que cuesta: " .. tostring(metas and metas[1] and metas[1].nombre))
  end)
end)

PASO("sin dinero, lejos, en otro continente o sin nada que aprender: el plan de siempre", function()
  conMundo(function()
    dinero = 100
    REVISA(P.Entrenar(DADOR) == nil, "lo propone sin que te alcance")
    dinero = 10000
    instructor = { npc = 1, map = 1, x = 9, y = 0, nombre = "Lejos" }
    REVISA(P.Entrenar(DADOR) == nil, "lo propone con un rodeo de 7 minutos")
    instructor = { npc = 1, map = 2, x = 0, y = 0, nombre = "Otro continente" }
    REVISA(P.Entrenar(DADOR) == nil, "lo propone en otro continente")
    instructor = { npc = 1, map = 1, x = 1, y = 0, nombre = "Cerca" }
    porAprender = { 0, 0, true }
    REVISA(P.Entrenar(DADOR) == nil, "lo propone sin nada que aprender")
    porAprender = { 3, 2000, false }
    REVISA(P.Entrenar(DADOR) == nil, "lo propone sin que Alfa haya visto a tu instructor")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

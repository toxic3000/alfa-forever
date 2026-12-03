-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.8, equipo 5 («destinos»): que el destino al que va la flecha sea el correcto.
-- Con un guerrero humano de la Alianza de nivel 35 (el de Toxic) y datos de verdad (Alfa_Datos, Alfa_Viajes):
--   1. «Entrena tu clase» manda con un instructor de tu bando (analisis-coordenadas.md, C1: desde 5 de 9
--      maestros de vuelo de la Alianza mandaba con uno de la Horda), y lo mismo para un orco de la Horda.
--   2. «Completa» de la Sorpresa de almejate (6610, Cocina Artesano) busca el Huevo gigante de tu nivel y cerca
--      de quien la recibe (antes: desde Ventormenta, las Sombras celestes de nivel 55), y nada sale de matar a
--      un PNJ de tu bando (el Queso suizo de Alterac lo «soltaba» un general de Ventormenta).
--   3. La altura de los destinos en las ciudades (analisis-caminos.md, C5): AlfaDatos.Altura da la del instructor
--      de Cocina de Ventormenta, Forjaz y Entrañas (nil sobre el terreno, Dirge en Gadgetzan) y la flecha de la
--      guía se la pasa al buscador (N.Viaje.Destino z).
--   4. La zona de cada lugar es la del terreno del juego (C4: el Campamento Rebelde «en Bosque del Ocaso», Cima del
--      Trueno «en Mulgore», Darnassus «en Teldrassil», la estación de Algaz «en Los Humedales»).
--   5. La sonda del instructor de oficio (S4, /alfa datos instructor): qué rangos enseña de verdad.
-- Falla con HEAD (la 1.5.7) en los cinco. Corre:
--   ALFA_DIST=dist158-destinos python -I tools/escena.py prueba_158_destinos.lua
PRUEBA_AREA("1.5.8 destinos: a quién y a dónde manda la flecha")

local lado = "Alliance"
UnitFactionGroup = function() return lado, lado end
UnitRace = function() if lado == "Horde" then return "Orco", "Orc", 2 end return "Humano", "Human", 1 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitLevel = function() return 35 end
UnitEffectiveLevel = UnitLevel
PRUEBA_ENTRAR()

local N = AlfaNucleo
local AD = AlfaDatos
local V = N.Viaje
local Ru = NS_OF("Alfa_Rutas")
local GP = Ru.GuiaP
local format, sqrt = string.format, math.sqrt
REVISA(AD and AD.Cargar and AD.Cargar() ~= false, "no cargó Alfa_Datos")
if V and V.Cargar then V.Cargar() end
local LADO = { A = "Alianza", H = "Horda" }

local function ponerEn(c, wx, wy)
  if FIEL_POSICION then FIEL_POSICION(c, wx, wy) end -- (elegir mide el camino desde el jugador)
  if N.Cliente.OlvidarPosicion then N.Cliente.OlvidarPosicion() end
  if GP.OlvidarLugares then GP.OlvidarLugares() end
end
local function yd(a, c, wx, wy) return a and a.c == c and sqrt((a.wx - wx) ^ 2 + (a.wy - wy) ^ 2) or math.huge end

-- 1. El instructor de clase, de tu bando ------------------------------------------------------------------
local ALIANZA = {
  { "Ventormenta (2)", 0, -8840.6, 489.7 }, { "Villa del Lago (5)", 0, -9429.1, -2231.4 },
  { "Costasur (14)", 0, -711.5, -515.5 }, { "Menethil (7)", 0, -3792.3, -783.3 },
  { "Astranaar (28)", 1, 2827.3, -289.2 }, { "Punta de Nijel (37)", 1, 139.2, 1325.8 },
  { "Theramore (32)", 1, -3825.4, -4516.6 }, { "Trinquete (80)", 1, -894.6, -3773.0 }, { "Gadgetzan (39)", 1, -7048.9, -3780.4 },
}
local function instructores(lista, otro)
  local malos = {}
  for _, d in ipairs(lista) do
    local nombre, c, wx, wy = d[1], d[2], d[3], d[4]
    ponerEn(c, wx, wy)
    if GP.OlvidarEntrenadores then GP.OlvidarEntrenadores() end
    local p = GP.Lugar({ tipo = "entrenar" }, c, wx, wy)
    local i = p and p.pnj and AD.Info(p.pnj)
    local l = i and i.lado
    print(format("MIDE %s desde %-22s -> instructor %s (%s) a %.0f yd", LADO[otro == "H" and "A" or "H"], nombre,
      tostring(p and p.pnj), LADO[l] or "de los dos", p and yd(p, c, wx, wy) or -1))
    if not p then malos[#malos + 1] = nombre .. " (sin instructor)"
    elseif l == otro then malos[#malos + 1] = format("%s -> %d (%s)", nombre, p.pnj, LADO[otro]) end
  end
  return malos
end

PASO("1a. «entrena tu clase»: un guerrero de la Alianza va con un instructor de la Alianza", function()
  local malos = instructores(ALIANZA, "H")
  REVISA(#malos == 0, format("%d de %d lugares de la Alianza mandan con un instructor de la Horda: %s", #malos, #ALIANZA,
    table.concat(malos, "; ")))
end)

PASO("1b. un orco guerrero de la Horda va con uno de la Horda", function()
  lado = "Horde"
  local lista = {}
  for _, id in ipairs({ 11, 13, 17, 20, 21, 22, 23, 25, 29, 38, 40, 42, 56 }) do
    local nd = V.Nodo and V.Nodo(id)
    if nd and nd.c then lista[#lista + 1] = { "nodo " .. id, nd.c, nd.wx, nd.wy } end
  end
  REVISA(#lista >= 10, "faltan maestros de vuelo de la Horda en Alfa_Viajes: " .. #lista)
  local malos = instructores(lista, "A")
  lado = "Alliance"
  if GP.OlvidarEntrenadores then GP.OlvidarEntrenadores() end
  REVISA(#malos == 0, format("%d de %d lugares de la Horda mandan con un instructor de la Alianza: %s", #malos, #lista,
    table.concat(malos, "; ")))
end)

-- 2. «Completa» de la Sorpresa de almejate ------------------------------------------------------------------
local DIRGE = { c = 1, wx = -7168.3, wy = -3850.3 }
PASO("2. «Completa» de la Sorpresa de almejate: el Huevo gigante de tu nivel, cerca de Dirge", function()
  REVISA(AD.Mision(6610) ~= nil, "Alfa_Datos no trae la misión 6610")
  if GP.juego then GP.juego.nivel = 35 end
  if GP.OlvidarFuentes then GP.OlvidarFuentes() end
  for _, d in ipairs({ { "Ventormenta", 0, -8840.6, 489.7 }, { "Gadgetzan", 1, -7048.9, -3780.4 }, { "Theramore", 1, -3825.4, -4516.6 } }) do
    local nombre, c, wx, wy = d[1], d[2], d[3], d[4]
    ponerEn(c, wx, wy)
    local p = GP.Lugar({ tipo = "hacer", mision = 6610 }, c, wx, wy)
    local i = p and p.pnj and AD.Info(p.pnj)
    print(format("MIDE Completa desde %-11s -> %s %s nivel %s-%s, a %.0f yd de Dirge", nombre, p and (p.pnj and "PNJ" or "objeto") or "nada",
      tostring(p and (p.pnj or p.objeto)), tostring(i and i.nivelMin), tostring(i and i.nivelMax), yd(p, DIRGE.c, DIRGE.wx, DIRGE.wy)))
    REVISA(p ~= nil, "Completa desde " .. nombre .. ": sin lugar")
    REVISA(not i or (i.nivelMin or 0) <= 35 + 8, format("Completa desde %s manda a una criatura de nivel %s (vas en 35): %s",
      nombre, tostring(i and i.nivelMin), tostring(p and p.pnj)))
    REVISA(yd(p, DIRGE.c, DIRGE.wx, DIRGE.wy) <= 2500, format("Completa desde %s manda lejos de Dirge, quien la recibe: %.0f yd (c=%s)",
      nombre, yd(p, DIRGE.c, DIRGE.wx, DIRGE.wy), tostring(p and p.c)))
  end
  -- el Queso suizo de Alterac (3.er objetivo): nunca de matar a un PNJ de tu bando
  ponerEn(0, -8840.6, 489.7)
  local q = GP.Lugar({ tipo = "hacer", mision = 6610, partes = { 3 } }, 0, -8840.6, 489.7)
  local iq = q and q.pnj and AD.Info(q.pnj)
  print(format("MIDE Queso desde Ventormenta -> %s %s (%s)%s", q and (q.vende and "comerciante" or "PNJ") or "nada", tostring(q and q.pnj),
    LADO[iq and iq.lado] or "de los dos", q and q.vende and "" or " de quien sale"))
  REVISA(q ~= nil, "el queso no tiene lugar")
  REVISA(not (q and q.pnj and not q.vende and iq and iq.lado == "A"), "el queso sale de matar a un PNJ de la Alianza: " .. tostring(q and q.pnj))
end)

-- 3. La altura de los destinos en las ciudades -----------------------------------------------------------
PASO("3a. AlfaDatos.Altura: el piso de los instructores de Cocina en las ciudades (nil sobre el terreno)", function()
  REVISA(type(AD.Altura) == "function", "no hay AlfaDatos.Altura")
  if type(AD.Altura) ~= "function" then return end
  local casos = { { "Ventormenta (5482)", 5482, 0 }, { "Forjaz (5159)", 5159, 0 }, { "Entrañas (4552)", 4552, 0 } }
  for _, k in ipairs(casos) do
    local w = AD.Mundo(k[2])[1]
    local h = w and AD.Altura(k[2], w.c, w.wx, w.wy)
    print(format("MIDE altura %-20s %s", k[1], tostring(h)))
    REVISA(type(h) == "number", "sin altura: " .. k[1])
  end
  local e = AD.Altura(4552)
  REVISA(type(e) == "number" and e < 0, "Entrañas está bajo tierra (z < 0): " .. tostring(e))
  local w = AD.Mundo(8125)[1]
  REVISA(w and AD.Altura(8125, w.c, w.wx, w.wy) == nil, "Dirge (Gadgetzan, sobre el terreno) no debe traer altura")
  REVISA(#AD.Lugares(4552) > 0 and AD.Lugares(4552)[1].z == nil, "en un continente la altura va en alt, no en z (z es de las instancias)")
end)

PASO("3b. la flecha de la guía le da al buscador la altura del destino", function()
  local G = rawget(_G, "AlfaGuia")
  REVISA(G and G.Registrar, "no hay AlfaGuia")
  if not (G and G.Registrar) then return end
  ponerEn(0, -8840.6, 489.7)
  while G.Pestanas and #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
  REVISA(G.Registrar({ id = "prueba/destinos", esquema = 1, categoria = "prueba", niveles = { 1, 60 }, zona = 1453,
    pasos = "C2678@5482\n" }), "no se registró la guía de prueba")
  G.Abrir("prueba/destinos")
  RUN_TIMERS(2)
  GP.Pedir(true)
  local t = V.DestinoActual and V.DestinoActual()
  local z = select(4, V.MundoDestino())
  print(format("MIDE flecha de la guía: %s z=%s (AlfaDatos.Altura %s)", tostring(t and t.label), tostring(z), tostring(AD.Altura and AD.Altura(5482))))
  REVISA(t and G.EsMiDestino and G.EsMiDestino(t), "la flecha no tiene el destino de la guía")
  REVISA(type(z) == "number" and AD.Altura and math.abs(z - (AD.Altura(5482) or 0)) < 1,
    "la flecha no le da al buscador la altura del instructor de Ventormenta: " .. tostring(z))
  while G.Pestanas and #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
end)

-- 4. La zona de cada lugar -------------------------------------------------------------------------------
PASO("4. la zona de cada lugar es la del terreno del juego", function()
  local casos = {
    { "Sargento del Campamento Rebelde (733)", 733, 1434 }, { "instructor de Cima del Trueno (3030)", 3030, 1456 },
    { "la estación de Algaz (1342)", 1342, 1432 }, { "instructor de Darnassus (4138)", 4138, 1457 },
    { "Dirge (8125)", 8125, 1446 }, { "Cocina de Entrañas (4552)", 4552, 1458 }, { "Cocina de Forjaz (5159)", 5159, 1455 },
  }
  local malos = {}
  for _, k in ipairs(casos) do
    local l = AD.Lugares(k[2])[1]
    print(format("MIDE zona %-38s %s (esperada %d)", k[1], tostring(l and l.map), k[3]))
    if not (l and l.map == k[3]) then malos[#malos + 1] = format("%s en %s", k[1], tostring(l and l.map)) end
  end
  REVISA(#malos == 0, "zonas que no son las del juego: " .. table.concat(malos, "; "))
end)

-- 5. La sonda del instructor de oficio (S4) ---------------------------------------------------------------
PASO("5. la sonda del instructor de oficio anota qué rangos enseña (/alfa datos instructor)", function()
  REVISA(type(AD.SondaInstructor) == "function" and type(AD.LineasInstructor) == "function", "no hay sonda del instructor")
  if type(AD.SondaInstructor) ~= "function" then return end
  local SERV = { { "Cocina", "Aprendiz", "used", "Cocina", 0 }, { "Cocina", "Oficial", "used", "Cocina", 50 },
    { "Cocina", "Experto", "used", "Cocina", 125 }, { "Pan de especias", "", "available", "Cocina", 1 } }
  CON(_G, {
    IsTradeskillTrainer = function() return true end,
    UnitGUID = function(u) if u == "npc" then return "Creature-0-1-0-1-5482-0000000001" end return nil end,
    GetNumTrainerServices = function() return #SERV end,
    GetTrainerServiceInfo = function(i) local s = SERV[i] return s[1], s[2], s[3] end,
    GetTrainerServiceSkillReq = function(i) local s = SERV[i] return s[4], s[5], true end,
    GetTrainerServiceLevelReq = function() return 5 end,
  }, function()
    FIRE_EVENT("TRAINER_SHOW")
    RUN_TIMERS(1)
  end)
  local s = AlfaNucleoDB and AlfaNucleoDB.sondas and AlfaNucleoDB.sondas.instructores
  local r = s and s[5482]
  REVISA(r and #r.rangos == 3, "la sonda no anotó los 3 rangos de Cocina del instructor 5482: " .. tostring(r and #r.rangos))
  local lineas = AD.LineasInstructor()
  print("MIDE /alfa datos instructor: " .. tostring(lineas[1]))
  REVISA(lineas[1] and lineas[1]:find("5482", 1, true) and lineas[1]:find("125", 1, true), "/alfa datos instructor no dice lo de 5482: " .. tostring(lineas[1]))
  local p
  for _, x in ipairs(N.PuntosConfirmar and N.PuntosConfirmar() or {}) do if x.id == "nucleo.instructorOficio" then p = x end end
  REVISA(p ~= nil, "no está el punto de /alfa confirmar del instructor de oficio")
end)

PRUEBA_FIN()

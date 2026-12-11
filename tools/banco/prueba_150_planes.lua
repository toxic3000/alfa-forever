-- Prueba de la 1.5.0 (paquete 1, guías): los planes de Rutas sobre el motor propio.
--
--   U47  cada «plan» con su nombre: «Cerrar mis misiones» arma tu ruta de
--        entregas (no «el plan»), y Lya explica en qué se distinguen una guía,
--        Mis rutas, Mis planes y la ruta de entregas.
--   U50  cada paso de un plan dice por qué va ahí (Junto por PNJ, lo más
--        cerca, el nivel que pide lo que sigue), y AlfaGuia lo muestra.
--   O26  la meta «ir a un lugar» de Mis planes cuenta «llegaste» según el
--        lugar (un PNJ de cerca, la entrada de una mazmorra con margen) y
--        nunca mientras vas en un vuelo.
--   y los pasos que arma Rutas pasan al formato de AlfaGuia (Guias.AGuia).
-- Falla con HEAD: no hay AlfaGuia, Guias.AGuia, Plan.PorQue ni Planes.RadioLlegar.
PRUEBA_AREA("1.5.0 planes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ru = NS_OF("Alfa_Rutas")
local G = rawget(_G, "AlfaGuia")

local function con(t, cambios, fn)
  local viejo = {}
  for k, v in pairs(cambios) do viejo[k] = { v = rawget(t, k) } t[k] = v end
  local ok, e = pcall(fn)
  for k, v in pairs(viejo) do t[k] = v.v end
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
PASO("los pasos de Rutas pasan al formato de AlfaGuia", function()
  local Gs = Ru.Guias
  REVISA(Gs and type(Gs.AGuia) == "function", "no hay Guias.AGuia (los pasos de Rutas no saben ir al motor propio)")
  if not (Gs and Gs.AGuia) then return end
  local p = Gs.AGuia({ title = "Shael'dryn", note = "Una nota", por = "Porque sí", goals = {
    { t = "accept", quest = 1026, npc = 3916, map = 1440, x = 53.5, y = 46.2 },
    { t = "kill", quest = 1026, oi = 1, npc = 3925, count = 6 },
    { t = "collect", item = 2589, count = 10 },
    { t = "collect", quest = 1026, oi = 2, item = 5386, count = 1 },
    { t = "turnin", quest = 1026, npc = 3916 },
    { t = "level", level = 24 },
    { t = "skill", skillLine = 186, level = 75 },
    { t = "train", skillLine = 186, rank = 2, candidates = { { map = 1440, x = 30, y = 30, npc = 777 } } },
    { t = "note", text = "Mira el mapa" },
  } })
  local tipos = {}
  for i, o in ipairs(p.objetivos) do tipos[i] = o.tipo end
  local esperado = { "aceptar", "hacer", "juntar", "hacer", "entregar", "subir", "oficio", "entrenar", "nota" }
  REVISA(table.concat(tipos, ",") == table.concat(esperado, ","), "tipos: " .. table.concat(tipos, ","))
  REVISA(p.titulo == "Shael'dryn" and p.nota == "Una nota" and p.por == "Porque sí", "no pasó título, nota y por qué")
  REVISA(p.objetivos[1].mision == 1026 and p.objetivos[1].pnj == 3916 and p.objetivos[1].mapa == 1440, "la toma perdió misión, PNJ o lugar")
  REVISA(p.objetivos[2].parte == 1 and p.objetivos[2].cuantos == 6, "matar perdió su objetivo o su cuenta")
  REVISA(p.objetivos[3].objeto == 2589 and p.objetivos[3].cuantos == 10, "juntar sin misión perdió el objeto")
  -- 1.5.5 (NAV7, equipo F2): los candidatos ya no se congelan en un punto al armar el paso: la
  -- meta los lleva y el motor elige el más cercano cada vez que la mira (MotorPasos.lua).
  local c8 = p.objetivos[8].candidatos
  REVISA(p.objetivos[8].oficio == 186 and type(c8) == "table" and c8[1] and c8[1].npc == 777 and c8[1].map == 1440
    and p.objetivos[8].pnj == nil, "el instructor no lleva sus candidatos (el motor no puede elegir el más cercano)")
end)

---------------------------------------------------------------------------
PASO("U50: cada paso del plan dice por qué va ahí", function()
  local Pl = Ru.Plan
  REVISA(Pl and type(Pl.PorQue) == "function", "Plan.PorQue no existe")
  if not (Pl and Pl.PorQue) then return end
  local dos = { goals = { { t = "turnin", quest = 1 }, { t = "turnin", quest = 2 } } }
  REVISA(Pl.PorQue(dos, 3) == "Junto por PNJ: entregas 2 aquí.", "dos entregas juntas: " .. tostring(Pl.PorQue(dos, 3)))
  local mezcla = { goals = { { t = "turnin", quest = 1 }, { t = "accept", quest = 2 } } }
  REVISA(Pl.PorQue(mezcla, 4) == "Junto por PNJ: entregas 1 y tomas 1 aquí.", "entrega y toma: " .. tostring(Pl.PorQue(mezcla, 4)))
  local uno = { goals = { { t = "accept", quest = 3 } } }
  REVISA(Pl.PorQue(uno, 1) == "Por aquí empieza el camino más corto.", "el primero: " .. tostring(Pl.PorQue(uno, 1)))
  local obj = { goals = { { t = "kill", quest = 3 } } }
  REVISA(Pl.PorQue(obj, 2) == "Sus objetivos te quedan de camino a la entrega.", "objetivos: " .. tostring(Pl.PorQue(obj, 2)))
  local n = Pl.PasoNivel and Pl.PasoNivel(12)
  REVISA(n and n.por == "Lo que sigue pide nivel 12: estas misiones te lo dan.", "el paso de nivel no dice por qué")
end)

PASO("U50: el por qué llega a la vista de AlfaGuia", function()
  REVISA(type(G) == "table" and G.Vista, "no hay AlfaGuia")
  if not (G and Ru.Guias and Ru.Guias.Instalar) then return end
  local id = Ru.Guias.IdRuta("prueba150")
  local def = Ru.Guias.Def(id, "Ruta de prueba", {
    { title = "Primera", por = "Es lo más cerca de donde estás.", goals = { { t = "level", level = 99 } } },
  })
  REVISA(Ru.Guias.Instalar(def), "no se instaló la ruta")
  REVISA(Ru.Guias.Abrir(id) ~= nil, "no se abrió la ruta")
  local v = G.Vista(1)
  REVISA(v and v.por == "Es lo más cerca de donde estás.", "la vista no trae el por qué: " .. tostring(v and v.por))
  REVISA(G.Actual() and G.Actual().id == id, "la ruta no quedó activa")
  REVISA(Ru.Guias.Activa() == "prueba150", "Guias.Activa no reconoce la ruta")
  -- borrarla la quita del motor y de sus pestañas
  Ru.Guias.Retirar("prueba150")
  REVISA(not G.Hay(id) and not Ru.Guias.Abierta(id), "la ruta borrada sigue en el motor o en una pestaña")
end)

---------------------------------------------------------------------------
PASO("U47: «Cerrar mis misiones» arma tu ruta de entregas, no «el plan»", function()
  local Cr = Ru.Cerrar
  local avisos = {}
  con(K, { Aviso = function(o) avisos[#avisos + 1] = o end }, function()
    con(Ru.Guias, { Instalar = function() return false end, Olvidar = function() end }, function()
      Cr.Instalar(Ru.Guias.Def(Ru.Guias.IdLiberar(), "Cerrar mis misiones", { { title = "x", goals = { { t = "note", text = "x" } } } }), {}, {}, true)
    end)
  end)
  local t = avisos[1] and (avisos[1].titulo or avisos[1].title) or ""
  REVISA(t == "No armé la ruta de entregas", "el aviso dice: " .. tostring(t))
end)

PASO("U47: Lya explica la diferencia entre guía, Mis rutas, Mis planes y la ruta de entregas", function()
  local Gi = NS_OF("Alfa_Lya").Guia
  local p = Gi and Gi.Pregunta and Gi.Pregunta("rutas.nombres")
  REVISA(p ~= nil, "Lya no sabe la diferencia (rutas.nombres)")
  local r = p and p.respuesta or ""
  REVISA(r:find("Mis rutas", 1, true) and r:find("Mis planes", 1, true) and r:find("ruta de entregas", 1, true),
    "la respuesta no nombra los tres: " .. r)
end)

---------------------------------------------------------------------------
PASO("O26: «llegaste» según el lugar y nunca en un vuelo", function()
  local Pl = Ru.Planes
  REVISA(Pl and type(Pl.RadioLlegar) == "function", "Planes.RadioLlegar no existe")
  if not (Pl and Pl.RadioLlegar) then return end
  REVISA(Pl.RadioLlegar({ modo = "servicio" }) == 15, "un PNJ de servicio no se pide de cerca")
  REVISA(Pl.RadioLlegar({ modo = "punto", mazmorra = "rfc" }) == 40, "la entrada de una mazmorra no tiene margen")
  REVISA(Pl.RadioLlegar({ modo = "punto" }) == 25, "un punto cualquiera")
  REVISA(Pl.RadioLlegar({ modo = "punto", uid = "o26" }, 3000) == 35, "un punto que empezó muy lejos no tiene más margen")
  local Cl = N.Cliente
  local meta = { tipo = "lugar", modo = "punto", mapa = 1440, x = 50, y = 50, uid = "o26b" }
  local volando = false
  con(Cl, { MapaAMundo = function() return 1, 100, 100 end, PosicionJugador = function() return 1, 110, 100 end,
    EnVuelo = function() return volando end }, function()
    REVISA(Pl.Estado(meta) == true, "a 10 yardas no contó como llegaste")
    volando = true
    REVISA(Pl.Estado(meta) == false, "en un vuelo contó como llegaste")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

-- Prueba de la 1.5.0, paquete 3 (datos): la Enciclopedia sin el motor.
--
-- Toda la Enciclopedia sale de los datos propios de Alfa (AlfaDatos: Alfa_Datos y,
-- a pedido, Alfa_Datos_Objetos) y del juego, que da los nombres en tu idioma:
-- nada del Codex, la base de objetos, el buscador, las guías, los niveles ni los
-- raros del motor (aquí se borran para probarlo).
--   O73   nada se carga al entrar: el catálogo de objetos, solo al abrirla.
--   Nombres  el del juego; lo que aún no sabe se le pide y llega a su fila; mientras
--         tanto, «Objeto n.º 1234» o lo que es (un cofre, una veta).
--   Fichas  objetos con sus fuentes (quién lo suelta, vende, pesca, recompensa),
--         misiones con recompensas, PNJ y objetos del mundo.
--   C8    «visto por ti: 3 de 40» junto al % de la base.
--   C21   «Sale uno de estos» (pools de las bases).
--   R31   «Se pesca» en la ficha del objeto (AlfaDatos.Pesca).
--   R60   la ficha corta del PNJ en su globo: misiones, lo que vende, lo que suelta.
--   Guíame  la flecha a la mejor fuente, sin guías del motor.
PRUEBA_AREA("1.5.0 datos: la Enciclopedia sin el motor")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")

PASO("O73: al entrar no se carga nada de la Enciclopedia", function()
  REVISA(not (AD.ObjetosListos and AD.ObjetosListos()), "el catálogo de objetos ya está cargado al entrar")
  REVISA(next(E.tareas) == nil, "la Enciclopedia ya trabaja al entrar")
  REVISA(E.Cat.Col("objeto") == nil, "el catálogo de objetos ya está armado al entrar")
end)

-- Sin el motor: si algo de la Enciclopedia lo pide, truena aquí.
local Alfa_ = rawget(_G, "Alfa") or {}
local quitadas = {}
for _, k in ipairs({ "Codex", "Lookup", "ItemDB", "Search", "Engine", "Guides", "Levels", "Rares", "QoL", "Pins" }) do
  quitadas[k] = rawget(Alfa_, k)
  Alfa_[k] = nil
end

-- El juego simulado: los nombres que su caché ya tiene, el mundo en un mapa (Páramos
-- de Poniente) y los globos de las criaturas.
local NOMBRES = { [4306] = "Paño de seda", [10399] = "Armadura de los Defias tiznada", [6256] = "Caña de pescar" }
local nombreReal = C_Item.GetItemNameByID
C_Item.GetItemNameByID = function(id) return NOMBRES[tonumber(id)] or nombreReal(id) end
local posReal = C_Map.GetMapPosFromWorldPos
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
C_Map.GetMapPosFromWorldPos = function(c, p, piso) return 1436, V2(0.5, 0.5) end
local PNJ = { [639] = "Edwin VanCleef", [66] = "Tharynn Bouden" }
C_TooltipInfo = { GetHyperlink = function(l)
  local id = tonumber(l:match("Creature%-0%-0%-0%-0%-(%d+)%-"))
  if PNJ[id] then return { lines = { { leftText = PNJ[id] } } } end
  return { lines = {} }
end }

local function esperar(fn, n)
  for _ = 1, n or 3000 do
    if fn() then return true end
    RUN_TIMERS(1)
  end
  return fn()
end

PASO("al abrirla, los datos de Alfa y el catálogo (sin el motor)", function()
  E.V.Abrir({ tipo = "objeto" })
  esperar(function() return AD.ObjetosListos() end, 50)
  REVISA(AD.ObjetosListos(), "abrir la Enciclopedia no cargó el catálogo de objetos")
  REVISA(esperar(function() return E.Cat.Listo("objeto") end), "el catálogo de objetos no se armó")
  REVISA(E.Cat.Total("objeto") > 15000, "el catálogo trae muy pocos objetos: " .. E.Cat.Total("objeto"))
  REVISA(esperar(function() E.Cat.Pedir("pnj") E.Cat.Pedir("mision") E.Cat.Pedir("raro") E.Cat.Pedir("montura")
    return E.Cat.Listo("pnj") and E.Cat.Listo("mision") and E.Cat.Listo("raro") and E.Cat.Listo("montura") end), "los demás catálogos no se armaron")
end)

PASO("buscar por el nombre del juego (y por número)", function()
  local res = E.Cat.Buscar("objeto", "paño de seda", {}, {})
  local c = E.Cat.Col("objeto")
  REVISA(res[1] and c.id[res[1]] == 4306, "«paño de seda» no encontró el paño de seda")
  res = E.Cat.Buscar("objeto", "pano de SEDA", {}, {})
  REVISA(res[1] and c.id[res[1]] == 4306, "sin acentos ni mayúsculas no lo encontró")
  res = E.Cat.Buscar("objeto", "#10399", {}, {})
  REVISA(res[1] and c.id[res[1]] == 10399, "por su número no lo encontró")
  local m = E.Cat.Col("montura")
  local brida = false
  for i = 1, m.n do if m.id[i] == 2414 and E.Cat.Kind(m, i) == "mount" then brida = true end end
  REVISA(brida, "la brida pinta no está entre las monturas")
end)

PASO("los nombres que faltan se le piden al juego y llegan a su fila", function()
  local id = 2589 -- (el banco no sabe su nombre)
  REVISA(E.Nombre("item", id) == "Objeto n.º 2589", "mientras no lo sabe no dice «Objeto n.º 2589»: " .. tostring(E.Nombre("item", id)))
  local sab, tot = E.Nombres.Avance("objeto")
  REVISA(sab and tot and sab < tot, "no dice cuántos nombres faltan")
  NOMBRES[id] = "Paño de lino"
  FIRE_EVENT("ITEM_DATA_LOAD_RESULT", id, true)
  RUN_TIMERS(20)
  local res = E.Cat.Buscar("objeto", "paño de lino", {}, {})
  local c = E.Cat.Col("objeto")
  REVISA(res[1] and c.id[res[1]] == id, "el nombre que llegó no entró en su fila")
  -- Un objeto del mundo sin nombre dice lo que es.
  REVISA(E.Nombre("object", 1731) == "Veta de mineral", "una veta sin nombre no dice «Veta de mineral»: " .. tostring(E.Nombre("object", 1731)))
  -- Un PNJ: el globo del juego; si no contesta, «Cargando nombre…» y luego su número.
  REVISA(E.Nombre("npc", 639) == "Edwin VanCleef", "el nombre de VanCleef no salió del globo del juego")
  REVISA(E.Nombre("npc", 777001) == "Cargando nombre…", "un PNJ que el juego no conoce no dice «Cargando nombre…»")
  E.ESPERA_NOMBRE = -1
  REVISA(E.Nombre("npc", 777001) == "PNJ n.º 777001", "al rendirse no dice «PNJ n.º 777001»")
  E.ESPERA_NOMBRE = 12
end)

local function seccion(f, clave)
  for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end
end

PASO("la ficha de un objeto: quién lo suelta, con «visto por ti» (C8)", function()
  local d = N.Aprende.Datos()
  d.b[639] = { k = 40, [10399] = 3 }
  local f = E.F.Construir("item", 10399)
  REVISA(f and f.titulo == "Armadura de los Defias tiznada", "la ficha no tiene el nombre del juego")
  local s = seccion(f, "instancia") or seccion(f, "drop")
  local fl = s and s.filas[1]
  REVISA(fl and fl.valor == "20 %" and fl.ir and fl.ir.id == 639, "no dice que la suelta VanCleef al 20 %")
  REVISA(fl and tostring(fl.texto):find("visto por ti: 3 de 40", 1, true), "no dice «visto por ti: 3 de 40»: " .. tostring(fl and fl.texto))
  d.b[639] = nil
end)

PASO("R31: la ficha dice dónde se pesca", function()
  local p = AD.Pesca(40)
  local pez = p and p.objetos[1] and p.objetos[1].id
  local f = pez and E.F.Construir("item", pez)
  local s = seccion(f, "pesca")
  REVISA(s and #s.filas > 0, "la ficha de un pez de Páramos de Poniente no tiene «Se pesca»")
end)

PASO("C21: «Sale uno de estos»", function()
  local f = E.F.Construir("object", 3707)
  local s = seccion(f, "pool")
  local otro = false
  for _, fl in ipairs(s and s.filas or {}) do if fl.ir and fl.ir.id == 3706 then otro = true end end
  REVISA(otro, "el objeto 3707 no dice que sale uno de estos con 3706")
end)

PASO("una misión: quién la da, qué te dan", function()
  local f = E.F.Construir("quest", 214)
  REVISA(f and seccion(f, "elegir") and #seccion(f, "elegir").filas == 3, "los pañuelos no traen las 3 recompensas a elegir")
  REVISA(f and seccion(f, "da"), "la misión no dice quién la da")
end)

PASO("R60: lo que sabe de un PNJ, en su globo", function()
  local l = E.Blanco.Lineas(66)
  REVISA(l and table.concat(l, " "):find("ende", 1, true), "el globo del comerciante no dice lo que vende: " .. tostring(l and table.concat(l, " / ")))
  local globo = { lineas = {}, AddLine = function(self, t) self.lineas[#self.lineas + 1] = t end }
  local guid = UnitGUID
  UnitGUID = function(u) return "Creature-0-1-0-0-66-0000000001" end
  local mostrar = rawget(_G, "UnitIsPlayer")
  UnitIsPlayer = function() return false end
  N.Ajuste(E.ID .. ".fichaBlanco") -- (de fábrica, sí)
  E.Blanco.AlGlobo(globo, "mouseover")
  REVISA(#globo.lineas > 0, "el globo del PNJ no sumó la ficha corta")
  UnitGUID, UnitIsPlayer = guid, mostrar
end)

PASO("«Guíame» pone la flecha en la mejor fuente (sin guías del motor)", function()
  local V = N.Viaje
  if V and V.Borrar then V.Borrar() end
  local ok, msg = E.F.Guiar("item", 6256)
  local d = V and V.DestinoActual and V.DestinoActual()
  REVISA(ok and d and d.map == 1436, "«Guíame» no puso la flecha: " .. tostring(msg))
  if V and V.Borrar then V.Borrar() end
end)

for k, v in pairs(quitadas) do Alfa_[k] = v end
C_Item.GetItemNameByID, C_Map.GetMapPosFromWorldPos, C_TooltipInfo = nombreReal, posReal, nil
local v = rawget(_G, "AlfaEnciclopediaVentana")
if v then v:Hide() end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

-- Prueba de la 1.4.6: los datos propios de Alfa en el juego (fase 3 de
-- docs/PLAN-SIN-POLESTAR.md, primera parte).
--
-- Alfa_Datos (src/Alfa_Datos, de tools/datos.py) se carga la primera vez que
-- algo lo pide, nunca en combate; sus lugares vienen en coordenadas del mundo y
-- el juego los pasa a cada mapa. Rutas/Ligero.lua (a quién se entrega una
-- misión y dónde andan los enemigos que pide) los usa primero, y lo que no
-- traen (lo propio de WoW Forever) sigue saliendo de la base del motor.
PRUEBA_AREA("1.4.6 datos en el juego")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

-- El bosque de Elwynn (uiMapID 1429) en el mundo, como lo da el cliente: así el
-- banco pasa del mundo al mapa como lo hará el juego.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local viejoMundo, viejoMapa = C_Map.GetMapPosFromWorldPos, C_Map.GetWorldPosFromMapPos
C_Map.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = pos:GetXY()
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
C_Map.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = pos:GetXY()
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end

local AD = rawget(_G, "AlfaDatos")

PASO("en combate no se carga el paquete (nada pesado en una pelea)", function()
  REVISA(AD ~= nil, "no existe AlfaDatos (Alfa_Nucleo/DatosPropios.lua)")
  if not AD or AD.Listo() then return end
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(AD.Cargar() == false and not AD.Listo(), "el paquete se cargó en pleno combate")
  InCombatLockdown = real
end)

PASO("fuera de combate se carga y trae lo clásico", function()
  if not AD then return end
  AD.Olvidar()
  REVISA(AD.Cargar(), "no se cargó el paquete Alfa_Datos")
  REVISA(AD.Cuantos("misiones") > 4000, "trae muy pocas misiones: " .. AD.Cuantos("misiones"))
  REVISA(AD.Cuantos("pnj") > 5000, "trae muy pocos PNJ: " .. AD.Cuantos("pnj"))
  -- «Limpieza del campamento kobold» (7): nivel 2, matar 10 alimañas kobold (6), la recibe el alguacil McBride (197).
  local m = AD.Mision(7)
  REVISA(m and m.nivel == 2, "la misión 7 no tiene su nivel")
  REVISA(m and m.objetivos[1] == 1 and m.objetivos[2] == 6 and m.objetivos[3] == 10, "la misión 7 no pide matar 10 del PNJ 6")
  local recibe = false
  for _, r in ipairs(m and m.fin or {}) do if r == 197 then recibe = true end end
  REVISA(recibe, "la misión 7 no se entrega al PNJ 197")
  -- Sin un solo texto de Blizzard en el paquete: ni títulos ni nombres.
  REVISA(m and m.titulo == nil and m.nombre == nil, "la misión trae texto")
end)

PASO("el juego pasa cada lugar a su mapa", function()
  if not AD then return end
  local l = AD.Lugares(197)
  REVISA(#l >= 1, "el PNJ 197 no tiene lugar")
  local p = l[1]
  -- El alguacil McBride está en el Valle de Villanorte, hacia (48, 42) de Elwynn.
  REVISA(p and p.map == 1429 and math.abs(p.x - 48) < 3 and math.abs(p.y - 42) < 3,
    ("el PNJ 197 no cae donde debe: %s %s,%s"):format(tostring(p and p.map), tostring(p and p.x), tostring(p and p.y)))
end)

PASO("Rutas usa los datos de Alfa para entregar y para los enemigos", function()
  local Lg = NS_OF("Alfa_Rutas").Ligero
  REVISA(Lg and Lg.Fuente, "Rutas/Ligero.lua no sabe de los datos de Alfa")
  if not (Lg and Lg.Fuente) then return end
  REVISA(Lg.Listo(), "Ligero no está listo con los datos de Alfa")
  REVISA(Lg.Fuente(7) == "alfa", "la misión 7 no sale de los datos de Alfa: " .. tostring(Lg.Fuente(7)))
  local e = Lg.Entrega(7, { map = 1429, x = 48, y = 44 })
  REVISA(e and e.kind == "npc" and e.id == 197 and e.map == 1429, "la entrega de la misión 7 no es el PNJ 197 en Elwynn")
  local enemigos = Lg.Enemigos(7)
  local seis = false
  for _, x in ipairs(enemigos) do if x.npc == 6 and #x.spawns > 0 then seis = true end end
  REVISA(seis, "los enemigos de la misión 7 no traen al PNJ 6 con su lugar")
  REVISA(Lg.Nivel(7) == 2, "el nivel de la misión 7 no es 2")
  -- Lo propio de WoW Forever no está en las bases: no sale de los datos de Alfa.
  REVISA(Lg.Fuente(98387) ~= "alfa", "una misión propia de Forever salió de los datos de Alfa")
end)

PASO("/alfa datos dice cuántos hay sin romperse", function()
  A.RunCommand("datos")
end)

C_Map.GetMapPosFromWorldPos, C_Map.GetWorldPosFromMapPos = viejoMundo, viejoMapa
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

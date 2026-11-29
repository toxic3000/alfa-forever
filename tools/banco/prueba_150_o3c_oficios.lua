-- Prueba de la 1.5.0 (oleada 3, C): las guías de oficio de Alfa sin Polestar.
--
-- Hasta la oleada 2 las guías de oficio de Alfa (Oficios*.lua) y «Un plan para
-- conseguir…» (Conseguir.lua) leían las guías de oficio de Polestar como datos:
-- los instructores de cada rango, las recetas con sus colores y reactivos, lo que
-- se compra y a quién, y el buscador de objetos del motor. Ahora todo sale de los
-- datos de Alfa (Alfa_Datos_Objetos, de VMaNGOS y CMaNGOS: el tipo «oficios» y
-- las recetas con sus instructores). Aquí se quita el motor (Alfa.Guides y
-- Alfa.Search dan error si alguien los lee) y se revisa que cada guía se arme
-- completa: instructores por rango de tu facción, la herramienta para comprar,
-- recetas de los datos que llegan a 300, el libro de Cocina, Desuello por tramos,
-- y Conseguir con las recetas y los comerciantes de los datos y su buscador.
PRUEBA_AREA("1.5.0 o3c oficios")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, D, Cr, Cs = Ru.OficiosGuia, Ru.OficiosDatos, Ru.OficiosCrear, Ru.Conseguir

-- El motor fuera: leer sus guías o su buscador es un error de esta prueba.
local lecturas = {}
local function trampa(nombre)
  return setmetatable({}, { __index = function(_, k) lecturas[#lecturas + 1] = nombre .. "." .. tostring(k) return nil end })
end
local guidesReal, searchReal = rawget(A, "Guides"), rawget(A, "Search")
rawset(A, "Guides", trampa("Guides"))
rawset(A, "Search", trampa("Search"))

-- Habilidades a mano: línea -> { rank, max }
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
local skillReal = C_SkillInfo.GetSkillLineInfoByID
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false }
end

-- El juego pasa los puntos del mundo a mapas: cada continente, un mapa de
-- 40 000 yardas (así cada PNJ tiene su lugar y «el más cercano» se puede medir).
local mapaReal = C_Map.GetMapPosFromWorldPos
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
C_Map.GetMapPosFromWorldPos = function(c, p)
  local x, y = p:GetXY()
  local ui = c == 0 and 1429 or c == 1 and 1411 or nil
  if not ui then return nil end
  return ui, V2(math.min(1, math.max(0, (y + 20000) / 40000)), math.min(1, math.max(0, (x + 20000) / 40000)))
end
local Cl = N.Cliente
local posReal = Cl.PosicionJugador
Cl.PosicionJugador = function() return 1, 1300, -4400 end -- (cerca de Orgrimmar)
if AD.OlvidarCache then AD.OlvidarCache() end

local fac
PASO("los datos de Alfa traen los oficios: instructores por rango, recetas, libros", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "no cargaron los datos de Alfa: " .. tostring(AD.MotivoObjetos and AD.MotivoObjetos()))
  REVISA(type(AD.Oficio) == "function" and type(AD.RecetasDe) == "function", "AlfaDatos no tiene AD.Oficio ni AD.RecetasDe")
  if type(AD.Oficio) ~= "function" then return end
  for _, linea in ipairs(D.ORDEN) do
    local o = AD.Oficio(linea)
    REVISA(o and #o.rangos[1] > 0 and #o.rangos[2] > 0, "sin instructores de Aprendiz y Oficial: " .. linea)
  end
  local h = AD.Oficio(164)
  REVISA(h and #h.rangos[3] > 0 and #h.rangos[4] > 0, "Herrería sin instructores de Experto y Artesano")
  local co = AD.Oficio(185)
  REVISA(co and co.libros[3] == 16072 and co.libros[4] == 16073, "Cocina sin sus libros de Experto y Artesano")
  REVISA(#AD.RecetasDe(164) > 150 and #AD.RecetasDe(333) > 100, "pocas recetas de Herrería o Encantamiento")
  local r = AD.Receta(2663) -- Brazales de cobre: se saben al aprender Herrería
  REVISA(r and r.oficio == 164 and r.alAprender and r.gris > r.amarillo, "los brazales de cobre no se saben al aprender Herrería")
  local r2 = AD.Receta(3294) -- la enseña un instructor
  REVISA(r2 and r2.instructor and r2.instructor > 0, "una receta de instructor no dice lo que cobra")
  local e = AD.Receta(7418) -- un encantamiento: no fabrica un objeto pero sube el oficio
  REVISA(e and e.oficio == 333 and e.objeto == nil and #e.reactivos > 0, "los encantamientos no están en las recetas")
  local f = AD.Receta(18560) -- la tela lunar tiene recarga
  REVISA(f and (f.recarga or 0) > 0, "la tela lunar no trae su recarga")
  local p = Cl.Jugador and Cl.Jugador() or {}
  fac = p.faction == "Alliance" and "A" or p.faction == "Horde" and "H" or nil
end)

local function deTuLado(npc)
  local i = AD.Info(npc)
  return not (i and i.lado and fac and i.lado ~= fac)
end
local function esta(lista, x) for _, v in ipairs(lista or {}) do if v == x then return true end end return false end
local function llega(def, n)
  local t = D.TRAMOS[n]
  local x = t[1]
  for _, s in ipairs(def.steps) do
    if s.section == n then
      for _, g in ipairs(s.goals) do
        if g.t == "craft" and g.untilSkill then
          REVISA(Cr.Prob(g, x) > 0, "una receta empieza en gris en " .. x .. ": " .. tostring(s.title))
          x = math.max(x, g.untilSkill)
        end
      end
    end
  end
  return x
end

PASO("Herrería: instructores de tu facción en cada rango, el martillo y recetas de los datos hasta 300", function()
  HAB[164] = { 1, 75 }
  local def, ctx = Of.Armar(164)
  REVISA(def ~= nil, "no se armó Herrería: " .. tostring(ctx))
  if not def then return end
  REVISA(ctx.datosOk, "la guía no leyó los datos de Alfa")
  local o = AD.Oficio(164)
  local rangos, martillo = {}, false
  local recetas = {}
  for _, s in ipairs(AD.RecetasDe(164)) do recetas[s] = true end
  for _, s in ipairs(def.steps) do
    for _, g in ipairs(s.goals) do
      if g.t == "train" and g.rank then
        rangos[g.rank] = true
        REVISA(g.npc and esta(o.rangos[g.rank], g.npc), ("el rango %d no va a uno de sus instructores: %s"):format(g.rank, tostring(g.npc)))
        REVISA(g.npc and deTuLado(g.npc), "un instructor de la otra facción: " .. tostring(g.npc))
        REVISA(type(g.candidates) == "table" and #g.candidates > 0, "el instructor sin su lugar: rango " .. g.rank)
      elseif g.t == "buy" and g.item == 5956 then
        martillo = true
        local f = AD.FuentesDe(5956)
        REVISA(g.npc and esta(f and f.vende, g.npc) and deTuLado(g.npc), "el martillo no va a un comerciante tuyo")
      elseif g.t == "craft" then
        REVISA(g.spell and recetas[g.spell], "una receta que no es de Herrería en los datos: " .. tostring(g.spell))
      end
    end
  end
  for r = 1, 4 do REVISA(rangos[r], "falta el paso del rango " .. r) end
  REVISA(martillo, "no pide comprar el martillo de herrero")
  for n = 1, 4 do
    REVISA(ctx.optimizado[n], "el tramo " .. n .. " sin recetas")
    REVISA(llega(def, n) == D.TRAMOS[n][2], "el tramo " .. n .. " no llega a " .. D.TRAMOS[n][2])
  end
  -- Ni la tela lunar ni recetas de banda entre lo «barato».
  for n = 1, 4 do
    for _, g in ipairs(ctx.crafts[n] or {}) do
      for _, r in ipairs(g.reagents or {}) do
        REVISA((ctx.peso[r.item] or 1) < 25, "pide un material de banda o épico: " .. r.item)
      end
    end
  end
end)

PASO("Cocina: el libro de Experto a la venta, y Encantamiento con sus encantamientos", function()
  HAB[185] = { 150, 225 }
  local def, ctx = Of.Armar(185)
  REVISA(def ~= nil, "no se armó Cocina")
  if not def then return end
  local t3 = ctx.trenes[3]
  REVISA(t3 and t3.t == "buy" and t3.item == 16072 and t3.npc, "el Experto de Cocina no sale como «compra el libro»: " .. tostring(t3 and t3.t))
  REVISA(ctx.optimizado[1] and ctx.optimizado[2] and ctx.optimizado[3], "Cocina sin recetas hasta 225")
  HAB[333] = { 1, 75 }
  local def2, ctx2 = Of.Armar(333)
  REVISA(def2 ~= nil, "no se armó Encantamiento")
  if not def2 then return end
  local encanta = 0
  for n = 1, 4 do for _, g in ipairs(ctx2.crafts[n] or {}) do if g.untilSkill and not g.item then encanta = encanta + 1 end end end
  REVISA(encanta >= 2, "Encantamiento no usa encantamientos para subir: " .. encanta)
  REVISA(llega(def2, 4) == 300, "Encantamiento no llega a 300")
end)

PASO("Desuello: por tramos, con sus instructores y el cuchillo", function()
  HAB[393] = { 1, 75 }
  local def = Of.Armar(393)
  REVISA(def ~= nil, "no se armó Desuello")
  if not def then return end
  local hasta, rangos, cuchillo = 0, {}, false
  for _, s in ipairs(def.steps) do
    for _, g in ipairs(s.goals) do
      if g.t == "skill" then hasta = math.max(hasta, g.level or 0) end
      if g.t == "train" and g.npc then rangos[g.rank] = true end
      if g.t == "buy" and g.item == 7005 then cuchillo = true end
    end
  end
  REVISA(hasta == 300, "Desuello no llega a 300: " .. hasta)
  for r = 1, 4 do REVISA(rangos[r], "Desuello sin el instructor del rango " .. r) end
  REVISA(cuchillo, "Desuello no pide el cuchillo")
end)

PASO("Conseguir: recetas y comerciantes de los datos, y su buscador", function()
  local t = Cs.Indice(true)
  local l = t.recetas[2862] -- Piedra de afilar basta
  local alfa = false
  for _, r in ipairs(l or {}) do if r.fuente == "alfa" and r.linea == 164 then alfa = true end end
  REVISA(alfa, "Conseguir no conoce la piedra de afilar basta de los datos")
  local v = Cs.Vendedor(5956)
  REVISA(v and v.npc and deTuLado(v.npc), "Conseguir no sabe quién vende el martillo de herrero")
  -- El buscador: un objeto del catálogo cuyo nombre ya sabe el juego.
  local CI = C_Item
  local real = CI.GetItemNameByID
  CI.GetItemNameByID = function(id) if id == 19019 then return "Trueno furioso" end return real and real(id) end
  local r = Cs.Buscar("trueno furioso", 8)
  CI.GetItemNameByID = real
  local hallado = false
  for _, x in ipairs(r) do if x.id == 19019 and x.por == "buscador" then hallado = true end end
  REVISA(hallado, "el buscador no halla un objeto del catálogo por su nombre del juego")
end)

PASO("nadie leyó las guías ni el buscador del motor", function()
  REVISA(#lecturas == 0, "se leyó el motor: " .. table.concat(lecturas, ", "))
end)

rawset(A, "Guides", guidesReal)
rawset(A, "Search", searchReal)
C_Map.GetMapPosFromWorldPos = mapaReal
Cl.PosicionJugador = posReal
C_SkillInfo.GetSkillLineInfoByID = skillReal
if AD.OlvidarCache then AD.OlvidarCache() end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

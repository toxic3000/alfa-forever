-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9: «Mejorar mi equipo» en Planes, una idea de un clic.
--
-- Hasta la 1.9.8 Alfa decía una sola pieza floja, en tu ficha, y para las demás había que armar la búsqueda ranura por ranura.
--   Q1  abrir Planes no busca nada en ese momento: la búsqueda va en tarea de fondo y luego sale la idea
--   Q2  hasta tres piezas flojas (la vacía primero) y su arma: cada una le mejora de verdad (la cuenta de todo Alfa) y dice de dónde sale
--   Q3  un clic la hace su plan; se ofrece, no se impone: el plan que seguía sigue ahí
--   Q4  «Llévame» va a donde sale cada pieza
--   Q5  al conseguirla, la meta se cumple; al volver a entrar, el plan guarda de dónde sale cada una
--   Q5c si ya entregó la misión que la daba, lo dice y ofrece quitarla; si se pone algo igual o mejor, la meta se cumple
--   Q5d un precio nuevo de la subasta, o bastante más oro libre, hace que se busque otra vez; mientras, sale lo de antes
--   Q6  sin nada mejor a su alcance, la idea no sale; en pelea no busca
PRUEBA_AREA("1.9.9 mejorar mi equipo")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39 })
GetMoney = function() return 680000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N, AD, E = AlfaNucleo, AlfaDatos, AlfaNucleo.Equipo
local B, Ru = NS_OF("Alfa_Builds"), NS_OF("Alfa_Rutas")
local Fl, Pl = B.Floja, Ru.Planes
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
local function idea() for _, p in ipairs(Pl.Plantillas()) do if p.clave == "equipo" then return p end end end
local function esperar(hasta, seg) for _ = 1, (seg or 120) / 0.05 do if hasta() then return true end TIEMPO(0.05) end return hasta() end
local function limpio(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

F172.Vestir({ atras = 9, floja = 7, vacias = { 2 } })
Fl.Olvidar()
local p
PASO("Q1: abrir no busca; luego sale sola", function()
  local n, real = 0, Fl.Buscar
  Fl.Buscar = function(...) n = n + 1 return real(...) end
  N.Emitir("SHOW_OPTIONS", "planes")
  REVISA(n == 0, "abrir Planes busca en ese momento")
  REVISA(idea() == nil, "la idea sale sin haber buscado")
  esperar(function() return n > 0 and not Fl.Buscando() end)
  Fl.Buscar = real
  RUN_TIMERS(2)
  p = idea()
  REVISA(p, "«Mejorar mi equipo» no sale en Planes")
  REVISA(n == 1, "buscó " .. n .. " veces")
end)

PASO("Q2: qué piezas y de dónde salen", function()
  if not p then return end
  print("IDEA: " .. p.nombre .. " | " .. limpio(p.texto))
  local e = AlfaBuilds.MejorarEquipo()
  REVISA(#e.piezas >= 1 and #e.piezas <= 3, "piezas: " .. #e.piezas)
  REVISA(#p.metas >= #e.piezas and #p.metas <= 4, "metas: " .. #p.metas)
  REVISA(e.piezas[1].vacia, "no empieza por la ranura vacía")
  REVISA(e.arma and AD.Objeto(e.arma.id).clase == 2, "sin su mejor arma")
  local grupos = {}
  for _, r in ipairs(e.piezas) do REVISA(not grupos[r.grupo], "dos de la misma ranura") grupos[r.grupo] = true end
  for _, m in ipairs(p.metas) do
    local r = E.QueMejora(m.item, { catalogo = "solo" })
    REVISA(r and r.usable and r.gana, "«" .. m.item .. "» no le mejora")
    REVISA(m.fuente and m.fuente.tipo, "no guarda de dónde sale")
    local t = Ru.MejorarEquipo.Texto(m)
    REVISA(t and t:find("%a"), "no dice de dónde sale: " .. tostring(t))
    REVISA(limpio(p.texto):find("Pieza " .. m.item, 1, true), "la idea no nombra la pieza " .. m.item)
  end
end)

local pl
PASO("Q3: un clic, y lo de antes sigue ahí", function()
  local otro = Pl.Nuevo("Mi ahorro", { { tipo = "oro", cobre = 900000 } })
  Pl.Seguir(otro.id)
  RUN_TIMERS(2)
  REVISA(Pl.Activo().id == otro.id, "Alfa cambió tu plan sola")
  if not p then return end
  pl = Pl.SeguirPlantilla("equipo")
  REVISA(pl and Pl.Activo().id == pl.id and #pl.metas == #p.metas, "un clic no la hace tu plan")
  local sigue
  for _, x in ipairs(Pl.Lista()) do if x.id == otro.id then sigue = true end end
  REVISA(sigue, "perdió el plan que seguías")
  for _, m in ipairs(pl.metas) do
    local _, _, _, de = Pl.Estado(m)
    REVISA(type(de) == "string" and #de > 0, "la meta no dice de dónde sale")
  end
end)

PASO("Q4: «Llévame» va a donde sale", function()
  if not pl then return end
  local Mz, Ec = AlfaMazmorras, AlfaEnciclopedia
  local fue
  CON(AlfaRuta, { IrServicio = function(x) fue = "servicio " .. x return true end }, function()
    CON(Mz, { Entrada = function(c) fue = "entrada " .. tostring(c) return true end }, function()
      CON(Ec, { Guiar = function(t, id) fue = t .. " " .. tostring(id) return true end, Abrir = function(t, id) fue = "ficha " .. t return true end }, function()
        CON(N.Viaje, { Destino = function() fue = "viaje" return true end }, function()
          for _, m in ipairs(pl.metas) do
            fue = nil
            local si = Pl.Ir(m)
            print("   " .. m.fuente.tipo .. " -> " .. tostring(fue))
            REVISA(si and fue, "«Llévame» no va a ningún lado: " .. m.fuente.tipo)
            local quiere = ({ mision = "mision " .. tostring(m.fuente.qid), jefe = "entrada", subasta = "servicio auction", vende = "viaje" })[m.fuente.tipo]
            if quiere then REVISA(tostring(fue):find(quiere, 1, true), m.fuente.tipo .. " lleva a: " .. tostring(fue)) end
            REVISA(Pl.TextoIr(m) == "Llévame", "el botón dice: " .. tostring(Pl.TextoIr(m)))
          end
          -- de la subasta, a la subasta
          fue = nil
          REVISA(AlfaBuilds.IrPieza({ tipo = "subasta", id = pl.metas[1].item, precio = 1 }) and fue == "servicio auction", "la de la subasta lleva a: " .. tostring(fue))
        end)
      end)
    end)
  end)
end)

PASO("Q5: se cumple, y se guarda", function()
  if not pl then return end
  local m = pl.metas[1]
  REVISA(not Pl.Estado(m), "ya salía cumplida")
  F172.BOLSAS[m.item] = 1
  REVISA(Pl.Estado(m), "con la pieza en las bolsas, no se cumple")
  F172.BOLSAS[m.item] = nil
  local otra = Pl.NuevaMeta(m)
  REVISA(otra and otra.fuente and otra.fuente.tipo == m.fuente.tipo and otra.fuente.qid == m.fuente.qid and otra.fuente.npc == m.fuente.npc, "al limpiarla pierde de dónde sale")
  local rara = Pl.NuevaMeta({ tipo = "objeto", item = m.item, fuente = { tipo = "inventado", id = 5 } })
  REVISA(rara and rara.fuente == nil, "acepta un origen que no existe")
end)

PASO("Q5b: si lo quitas, no se vuelve a ofrecer", function()
  if not (p and pl) then return end
  local Rz = NS_OF("Alfa_Rutas").Rechazos
  REVISA(Pl.Ofrece(p), "no se ofrece antes de quitarlo (el caso no vale)")
  Rz.AlQuitar({ tipo = "plan", id = pl.id }, {})
  REVISA(not Pl.Ofrece(p), "lo quitaste y Planes lo ofrece otra vez")
  Rz.Volver("equipo", "equipo")
end)

PASO("Q5c: la que ya no se consigue, y la que ya no hace falta", function()
  if not pl then return end
  local id = pl.metas[1].item
  local x = Pl.Nuevo("Con misión", { { tipo = "objeto", item = id, cantidad = 1, fuente = { tipo = "mision", id = id, qid = 6000001, mejora = 20 } }, { tipo = "nivel", nivel = 60 } })
  Pl.Seguir(x.id)
  local m, C = x.metas[1], N.Cliente
  local real = C.MisionHecha
  REVISA(Pl.TextoIr(m) == "Llévame", "antes de entregarla no lleva")
  C.MisionHecha = function(q) return q == 6000001 or real(q) end
  local hecha, _, _, t = Pl.Estado(m)
  print("   " .. tostring(t))
  REVISA(not hecha and t:find("ya entregaste", 1, true), "no dice que la misión ya se entregó: " .. tostring(t))
  REVISA(Pl.TextoIr(m) == "Quitarla", "no ofrece quitarla: " .. tostring(Pl.TextoIr(m)))
  Pl.Ir(m)
  REVISA(#x.metas == 1 and Pl.Actual(x, true).tipo == "nivel", "su botón no la quita")
  Pl.DeshacerQuitar()
  REVISA(#x.metas == 2, "no se puede deshacer")
  C.MisionHecha = real
  -- recién armado el plan nada se cierra solo
  local r = E.QueMejora(id, { catalogo = "solo" })
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", r.ranura) TIEMPO(5) RUN_TIMERS(3)
  REVISA(not Pl.Estado(x.metas[1]), "se cerró sin ponerse nada mejor")
  -- otra pieza, la mejor de esa ranura
  local mejor, d
  local inv = AD.Objeto(id).inv
  AD.CadaObjeto(function(o)
    local b = AD.Objeto(o)
    if o ~= id and b and b.inv == inv and (b.req or 0) <= 39 then
      local q = E.QueMejora(o, { catalogo = "solo" })
      if q and q.gana and q.delta > r.delta and (not d or q.delta > d) then mejor, d = o, q.delta end
    end
  end)
  if REVISA(mejor, "la prueba no halló una mejor") then
    local antes = F172.PUESTO[r.ranura]
    F172.Poner(r.ranura, mejor) E.Invalidar()
    FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", r.ranura) TIEMPO(5) RUN_TIMERS(3)
    local si, _, _, dice = Pl.Estado(x.metas[1])
    REVISA(si and dice == "Ya traes algo mejor", "trae algo mejor y la meta sigue: " .. tostring(dice))
    REVISA(Pl.EstaHecha(x, x.metas[1]) and Pl.Actual(x, true).tipo == "nivel", "el plan no avanza")
    F172.Poner(r.ranura, antes) E.Invalidar()
  end
  Pl.Dejar() Pl.Borrar(x.id)
end)

PASO("Q5d: llega un precio después de la primera búsqueda", function()
  if not p then return end
  F172.Vestir({ atras = 9, floja = 7, vacias = { 2 } })
  N.DatosPersonaje("rutas").conMontura = true
  local oro, gm = 680000, GetMoney
  GetMoney = function() return oro end
  C_SkillInfo.GetSkillLineInfoByID = function(l) return l == 762 and { rank = 75, maxRank = 75, name = "Equitación" } or nil end
  local rg = N.Cliente.RangoOficio
  N.Cliente.RangoOficio = function(l, ...) if l == 762 then return 75, 75 end return rg(l, ...) end
  for _, x in ipairs(Pl.Lista()) do Pl.Borrar(x.id) end
  Fl.Olvidar()
  AlfaBuilds.MejorarEquipo()
  esperar(function() return AlfaBuilds.MejorarEquipo() ~= nil end)
  local e = AlfaBuilds.MejorarEquipo()
  if not REVISA(e and e.arma, "la primera búsqueda no halló arma") then return end
  local id, d
  AD.CadaObjeto(function(x)
    local o = AD.Objeto(x)
    if o and o.clase == 2 and o.liga ~= 1 and (o.req or 0) <= 39 and (o.calidad or 0) >= 2 and (o.calidad or 0) <= 4 then
      local r = E.QueMejora(x, { catalogo = "solo" })
      if r and r.mejora and (not d or r.delta > d) then id, d = x, r.delta end
    end
  end)
  print("   antes " .. e.arma.id .. " (" .. e.arma.tipo .. "), llega " .. tostring(id))
  local n, real = 0, Fl.Buscar
  Fl.Buscar = function(...) n = n + 1 return real(...) end
  TIEMPO(90)
  REVISA(AlfaBuilds.MejorarEquipo() == e and n == 0, "sin nada nuevo buscó otra vez")
  NS_OF("Alfa_Comercio").Anotar(id, 5000, 1, 1)
  REVISA(AlfaBuilds.MejorarEquipo() == e, "mientras busca no enseña lo de antes")
  esperar(function() local y = AlfaBuilds.MejorarEquipo() return y and y ~= e end)
  local a = AlfaBuilds.MejorarEquipo().arma
  REVISA(a and a.id == id and a.tipo == "subasta" and a.precio == 5000, "sigue diciendo la de antes: " .. tostring(a and a.id) .. " " .. tostring(a and a.tipo))
  REVISA(n == 1, "buscó " .. n .. " veces")
  -- poco más de oro no cuenta; bastante más, sí
  e, n, oro = AlfaBuilds.MejorarEquipo(), 0, 700000
  TIEMPO(90) AlfaBuilds.MejorarEquipo() TIEMPO(90)
  REVISA(n == 0, "buscó otra vez por unas monedas")
  oro = 1500000
  AlfaBuilds.MejorarEquipo()
  esperar(function() return n > 0 and not Fl.Buscando() end)
  REVISA(n == 1, "con el doble de oro libre no buscó otra vez")
  Fl.Buscar, GetMoney = real, gm
end)

PASO("Q6: sin nada mejor no sale; en pelea no busca", function()
  if not p then return end
  local ic, n, real = InCombatLockdown, 0, Fl.Buscar
  Fl.Olvidar()
  InCombatLockdown = function() return true end
  Fl.Buscar = function(...) n = n + 1 return real(...) end
  Pl.ideasViejas = true
  REVISA(idea() == nil, "en pelea sale con lo viejo")
  TIEMPO(2)
  REVISA(n == 0, "en pelea buscó")
  InCombatLockdown, Fl.Buscar = ic, real
  -- lo mejor del juego puesto: nada a su alcance le gana
  local mejores = {}
  AD.CadaObjeto(function(id)
    local o = AD.Objeto(id)
    if o and o.calidad == 4 and (o.req or 0) == 60 then
      local info = E.DeCatalogo(id)
      local r = info and E.Puntuar(F172.Enlace(id)) -- (lo que el juego del banco da de la pieza puesta)
      for _, s in ipairs(r and E.Ranuras(o.inv) or {}) do if not mejores[s] or r > mejores[s][1] then mejores[s] = { r, id } end end
    end
  end)
  for s, x in pairs(mejores) do F172.Poner(s, x[2]) end
  E.Invalidar()
  esperar(function() Pl.ideasViejas = true idea() return AlfaBuilds.MejorarEquipo() == false end, 120)
  local q = AlfaBuilds.MejorarEquipo()
  for _, r in ipairs(q and q.piezas or {}) do print("   aún: " .. r.id .. " " .. r.grupo .. " +" .. r.mejora .. " " .. r.tipo) end
  REVISA(q == false, "con lo mejor puesto, aún ofrece algo")
  REVISA(idea() == nil, "la idea sale vacía")
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()

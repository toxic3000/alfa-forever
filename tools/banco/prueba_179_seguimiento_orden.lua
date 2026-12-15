-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejoras 34, 35 y 38): tus planes en orden y la flecha despierta dentro de una mazmorra.
--
-- 34. Las guías de nivel terminadas o ya muy pasadas de tu nivel se quedaban en tus planes hasta que llenaban el cupo
--     (Toxic las cerraba a mano: 27 cierres). Ahora se guardan solas al entrar y al subir de nivel, como con la X
--     (vuelven desde «Cerradas»); nunca la que sigues ni una fijada, y la que vuelves a abrir tú no se vuelve a guardar.
-- 35. Dentro de una instancia se dormía solo la recolección; «rutas.guia.llegar/moverse» seguían trabajando aunque tu
--     meta estuviera afuera. Ahora duermen adentro (salvo que la meta sea de esa misma instancia) y despiertan al salir.
-- 38. Crear desde una plantilla que ya tienes sumaba otra («Hacer oro» ×2, «Subir rápido» ×2 en lo guardado de Toxic).
--     Ahora la que tenías se renueva (su id y lo hecho se quedan) y las repetidas se van, con «Deshacer».
PRUEBA_AREA("1.7.9 tus planes en orden")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local G = AlfaGuia
local EC = Ru.EnCurso
local nivel = 23
local ul = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return nivel end return ul(u, ...) end

local function abiertas()
  local t = {}
  for i, x in ipairs((G.Pestanas()) or {}) do t[i] = x.id end
  return t
end
local function esta(id) for _, x in ipairs(abiertas()) do if x == id then return true end end return false end
local MISIONES = { 783, 7, 5261, 33 }
local function def(i, desde, hasta)
  return { id = "prueba179s/" .. i, categoria = "nivel", faccion = "H", niveles = { desde, hasta }, zona = 1411,
    pasos = { { objetivos = { { tipo = "aceptar", mision = MISIONES[i] } } }, { objetivos = { { tipo = "entregar", mision = MISIONES[i] } } } } }
end

---------------------------------------------------------------------------
PASO("34. Al subir de nivel, la guía muy pasada de tu nivel se guarda sola; la que sigues y la fijada no", function()
  for i = #abiertas(), 1, -1 do G.CerrarPestana(i, true) end
  G.Registrar(def(1, 10, 18)) -- muy pasada (23 > 18 + 2)
  G.Registrar(def(2, 20, 24)) -- de tu nivel
  G.Registrar(def(3, 8, 12))  -- pasada, pero fijada
  G.Registrar(def(4, 5, 10))  -- pasada, pero es la que sigues
  for i = 1, 4 do G.AbrirPestana("prueba179s/" .. i, i == 4) end
  RUN_TIMERS(2)
  EC.Fijar("prueba179s/3", true)
  REVISA(#abiertas() >= 4, "la escena no abrió las cuatro: " .. table.concat(abiertas(), " "))
  FIRE_EVENT("PLAYER_LEVEL_UP", 23) RUN_TIMERS(4)
  print("PRUEBA: abiertas: " .. table.concat(abiertas(), " "))
  REVISA(not esta("prueba179s/1"), "la guía de 10-18 sigue abierta con nivel 23")
  REVISA(esta("prueba179s/2"), "se guardó la guía de tu nivel")
  REVISA(esta("prueba179s/3"), "se guardó la que fijaste")
  REVISA(esta("prueba179s/4"), "se guardó la que sigues")
  local cerr = {}
  for _, c in ipairs(G.Cerradas() or {}) do cerr[#cerr + 1] = type(c) == "table" and (c.id or c.guideId) or c end
  REVISA(table.concat(cerr, " "):find("prueba179s/1", 1, true), "la guardada no quedó en «Cerradas» (con su avance)")
end)

PASO("34. La que vuelves a abrir tú no se vuelve a guardar sola", function()
  G.AbrirPestana("prueba179s/1", false) RUN_TIMERS(2)
  REVISA(esta("prueba179s/1"), "la escena no pudo reabrirla")
  FIRE_EVENT("PLAYER_LEVEL_UP", 24) RUN_TIMERS(4)
  REVISA(esta("prueba179s/1"), "la volviste a abrir y se guardó otra vez sola")
end)

---------------------------------------------------------------------------
PASO("35. Dentro de una instancia, la flecha de una meta de afuera duerme y despierta al salir", function()
  local corridas = 0
  N.Quitar("prueba179.afuera")
  N.Cada("rutas.guia.llegar", 0.5, function() corridas = corridas + 1 end)
  RUN_TIMERS(2)
  REVISA(corridas > 0, "la escena no corre la tarea afuera")
  local adentro = true
  CON(_G, { IsInInstance = function() return adentro, adentro and "party" or "none" end,
    GetInstanceInfo = function() if adentro then return "Cavernas", "party", 1, "Normal", 5, 0, false, 389 end return "Kalimdor", "none", 0, "", 0, 0, false, 1 end },
    function()
      FIRE_EVENT("PLAYER_ENTERING_WORLD") FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(2)
      corridas = 0
      TIEMPO(5)
      REVISA(corridas == 0, "dentro de la instancia la tarea de la flecha siguió (" .. corridas .. " veces) con la meta afuera")
      -- si tu meta es de esta instancia, sigue despierta
      CON(Ru.GuiaP, { MetaAdentro = function() return true end }, function()
        corridas = 0
        TIEMPO(5)
        REVISA(corridas > 0, "con la meta dentro de la instancia, la flecha se durmió")
      end)
      adentro = false
      corridas = 0
      FIRE_EVENT("PLAYER_ENTERING_WORLD") FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(1)
      TIEMPO(1)
      REVISA(corridas > 0, "al salir de la instancia la flecha no despertó luego luego")
    end)
  N.Quitar("rutas.guia.llegar")
end)

---------------------------------------------------------------------------
PASO("38. Crear «Hacer oro» otra vez renueva la que tenías; las repetidas se van; «Deshacer» las regresa", function()
  local function deOro()
    local t = {}
    for _, r in ipairs(Ru.Rutas()) do if r.plantilla == "oro" then t[#t + 1] = r end end
    return t
  end
  -- (las dos, tal como salieron de la plantilla: una editada a mano no se toca, ver prueba_179_seguimiento_plantillas)
  local pt = Ru.Plantilla("oro")
  local a = Ru.NuevaRuta(pt.nombre, pt.tramos(), "oro")
  local b = Ru.NuevaRuta(pt.nombre, pt.tramos(), "oro")
  b.creada = a.creada + 10
  local uidB = b.tramos[1].uid
  REVISA(#deOro() == 2, "la escena no tiene las dos repetidas de Toxic")
  local antesRutas = #Ru.Rutas()
  local r = Ru.DesdePlantilla("oro")
  RUN_TIMERS(2)
  local l = deOro()
  REVISA(#l == 1, "con «Hacer oro» ya guardada, crearla otra vez dejó " .. #l .. " (debe quedar 1)")
  REVISA(r and r.id == b.id, "no renovó la más nueva que tenías (su id cambió)")
  REVISA(r and #r.tramos > 1, "la renovada no tomó los tramos de ahora")
  REVISA(r and r.tramos[1].uid == uidB, "la renovada perdió sus tramos (y su avance) aunque no cambiaron")
  REVISA(#Ru.Rutas() == antesRutas - 1, "se fueron rutas que no eran repetidas")
  REVISA(Ru.PuedeDeshacerPlantilla(), "no hay «Deshacer»")
  Ru.DeshacerPlantilla() RUN_TIMERS(1)
  l = deOro()
  REVISA(#l == 2, "«Deshacer» no regresó la repetida: " .. #l)
  REVISA(Ru.Ruta(b.id) and Ru.Ruta(b.id).tramos[1].uid == uidB, "«Deshacer» no regresó la ruta como estaba")
  -- sin repetida: crear una nueva sigue igual que antes
  for _, x in ipairs(deOro()) do Ru.BorrarRuta(x.id) end
  local n = Ru.DesdePlantilla("oro")
  REVISA(n and #deOro() == 1, "sin tenerla, crear desde la plantilla ya no la crea")
end)

PASO("38. Un plan de plantilla: el nuevo toma el lugar del que tenías sin terminar", function()
  local Pl = Ru.Planes
  local ps = Pl.Plantillas()
  REVISA(#ps > 0, "la escena no tiene plantillas de planes")
  if #ps == 0 then return end
  local clave = ps[1].clave
  local function deEsa()
    local t = {}
    for _, pl in ipairs(Pl.Lista()) do if pl.plantilla == clave then t[#t + 1] = pl end end
    return t
  end
  for _, pl in ipairs(deEsa()) do Pl.Borrar(pl.id) end
  local p1 = Pl.DesdePlantilla(clave)
  local p2 = Pl.DesdePlantilla(clave)
  print("PRUEBA: plan " .. clave .. ": " .. #deEsa())
  REVISA(#deEsa() == 1, "el mismo plan de plantilla quedó " .. #deEsa() .. " veces")
  REVISA(p1 and p2 and p1.id == p2.id, "el nuevo no tomó el lugar del que tenías")
  REVISA(Pl.PuedeDeshacerPlantilla(), "no hay «Deshacer» del plan")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

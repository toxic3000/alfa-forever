-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (revisión de la mejora 38): una ruta y un plan por plantilla, sin pisar lo tuyo.
--
-- La 38 renovaba la ruta o el plan que ya tenías de esa plantilla. El revisor encontró:
--  a. «Copiar y editar» ya no copiaba: le cambiaba las metas al plan que tenías (aunque lo hubieras editado a mano) y
--     le borraba lo hecho. Lo mismo con una ruta editada (sus tramos).
--  b. Las rutas y los planes son de toda la cuenta y lo que sigues es de cada personaje: borraba las repetidas que
--     seguía otro personaje.
--  c. Renovar la ruta que sigues no rehacía su guía, y el menú de plantillas decía «Nueva ruta» junto a «Tu ruta se
--     renovó».
PRUEBA_AREA("1.7.9 plantillas sin pisar lo tuyo")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local K = N.Kit
local Ru = T.Ru
local Pl = Ru.Planes

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  local r = avisoAntes(o)
  if type(o) == "table" then avisos[#avisos + 1] = o end
  return r
end

local function dePlantilla(lista, clave)
  local t = {}
  for _, x in ipairs(lista) do if x.plantilla == clave then t[#t + 1] = x end end
  return t
end
local function rutasOro() return dePlantilla(Ru.Rutas(), "oro") end
local function limpiarRutas() for _, r in ipairs(rutasOro()) do Ru.BorrarRuta(r.id) end end

-- una plantilla de planes que en la escena queda sin terminar
local clave
for _, p in ipairs(Pl.Plantillas()) do
  for _, x in ipairs(dePlantilla(Pl.Lista(), p.clave)) do Pl.Borrar(x.id) end
  local pl = Pl.DesdePlantilla(p.clave)
  local sin = pl and Pl.Actual(pl, true) ~= nil
  if pl then Pl.Borrar(pl.id) end
  if sin then clave = p.clave break end
end
local function planes() return dePlantilla(Pl.Lista(), clave) end
local function limpiarPlanes() for _, x in ipairs(planes()) do Pl.Borrar(x.id) end end

---------------------------------------------------------------------------
PASO("a. «Copiar y editar» hace una copia aparte; tu plan editado se queda con sus metas y lo hecho", function()
  REVISA(clave ~= nil, "la escena no tiene una plantilla de plan que quede sin terminar")
  if not clave then return end
  print("PRUEBA: plantilla de plan: " .. clave)
  limpiarPlanes()
  local mio = Pl.DesdePlantilla(clave)
  local extra = Pl.AgregarMeta(mio.id, { tipo = "nota", texto = "Mi meta a mano" })
  Pl.MarcarHecha(mio, mio.metas[1], true)
  local n, h = #mio.metas, mio.metas[1].uid
  REVISA(extra and Pl.Actual(mio, true) ~= nil, "la escena no dejó el plan editado sin terminar")
  -- «Copiar y editar» (la tarjeta de la plantilla en Planes)
  local copia = Pl.DesdePlantilla(clave, { copia = true })
  REVISA(copia and copia.id ~= mio.id, "«Copiar y editar» no hizo una copia: tomó tu plan")
  REVISA(#mio.metas == n and mio.metas[#mio.metas].uid == extra.uid, "tu plan editado perdió tus metas")
  REVISA(Pl.EstaHecha(mio, mio.metas[1]) and mio.metas[1].uid == h, "tu plan editado perdió lo que llevabas hecho")
  -- «Empezar» la plantilla otra vez tampoco pisa el tuyo editado (ni la copia)
  local nuevo, renovado = Pl.DesdePlantilla(clave)
  REVISA(nuevo and nuevo.id ~= mio.id and nuevo.id ~= copia.id and not renovado, "«Empezar» renovó un plan tuyo editado o tu copia")
  REVISA(#mio.metas == n and Pl.EstaHecha(mio, mio.metas[1]), "«Empezar» le cambió las metas o lo hecho a tu plan")
  -- y el que salió de la plantilla, sin tocar, sí se renueva (una sola vez por plantilla)
  local otra, ren2 = Pl.DesdePlantilla(clave)
  REVISA(otra and otra.id == nuevo.id and ren2 == true, "el plan sin tocar no se renovó (salió otro repetido)")
  REVISA(#planes() == 3, "quedaron " .. #planes() .. " planes de la plantilla (el tuyo, la copia y uno de la plantilla)")
end)

PASO("a. Renovar guarda lo hecho de las metas que no cambian", function()
  if not clave then return end
  limpiarPlanes()
  local pl = Pl.DesdePlantilla(clave)
  local m1 = pl.metas[1]
  Pl.MarcarHecha(pl, m1, true)
  -- la plantilla cambió desde que lo creaste: tenía una meta más (de otra versión)
  pl.metas[#pl.metas + 1] = Pl.NuevaMeta({ tipo = "nota", texto = "De la plantilla de antes" })
  pl.firmaPlantilla = Pl.FirmaMetas(pl.metas)
  local r, ren = Pl.DesdePlantilla(clave)
  REVISA(r and r.id == pl.id and ren, "no renovó el plan de la plantilla")
  REVISA(r and r.metas[1].uid == m1.uid and Pl.EstaHecha(r, r.metas[1]), "renovar borró lo hecho de una meta que no cambió")
end)

---------------------------------------------------------------------------
PASO("b. Una ruta que sigue otro personaje de tu cuenta no se borra ni se renueva", function()
  limpiarRutas()
  local p = Ru.Plantilla("oro")
  local tramos = p.tramos()
  local a = Ru.NuevaRuta(p.nombre, tramos, "oro")
  local b = Ru.NuevaRuta(p.nombre, tramos, "oro")
  b.creada = a.creada + 10
  REVISA(Ru.Personaje().activa ~= a.id and Ru.Personaje().activa ~= b.id, "la escena sigue una de ellas")
  -- tu alterno sigue A (la más vieja)
  local c = Ru.Cuenta()
  c.siguen = c.siguen or {}
  c.siguen["Alterno-Reino"] = { ruta = a.id }
  local r = Ru.DesdePlantilla("oro")
  RUN_TIMERS(2)
  REVISA(Ru.Ruta(a.id) ~= nil, "se borró la ruta que sigue tu otro personaje")
  REVISA(r and r.id == b.id, "no renovó la que nadie más sigue")
  -- si el alterno sigue la única que hay, se hace otra (como antes) y la suya no cambia
  Ru.BorrarRuta(b.id)
  local antes = Ru.Firma(Ru.Ruta(a.id))
  local n = Ru.DesdePlantilla("oro")
  REVISA(n and n.id ~= a.id, "renovó la ruta que sigue tu otro personaje")
  REVISA(Ru.Firma(Ru.Ruta(a.id)) == antes, "le cambió los tramos a la ruta de tu otro personaje")
  c.siguen["Alterno-Reino"] = nil
end)

PASO("b. Un plan que sigue otro personaje no se borra", function()
  if not clave then return end
  limpiarPlanes()
  local a = Pl.DesdePlantilla(clave)
  local b = Pl.DesdePlantilla(clave, { copia = true })
  b.copia = nil -- (dos iguales de la plantilla, como los de antes)
  b.creado = (a.creado or 0) + 10
  local c = Ru.Cuenta()
  c.siguen["Alterno-Reino"] = { plan = a.id }
  Pl.DesdePlantilla(clave)
  REVISA(Pl.De(a.id) ~= nil, "se borró el plan que sigue tu otro personaje")
  c.siguen["Alterno-Reino"] = nil
end)

PASO("b. Lo que sigue este personaje queda anotado en la cuenta (al entrar, al seguir y al salir)", function()
  local p = Ru.Plantilla("oro")
  local r = Ru.NuevaRuta(p.nombre, p.tramos(), "oro")
  Ru.Personaje().activa = r.id
  FIRE_EVENT("PLAYER_LOGOUT")
  local yo
  for _, v in pairs(Ru.Cuenta().siguen or {}) do if type(v) == "table" and v.ruta == r.id then yo = v end end
  REVISA(yo ~= nil, "al salir no se anotó qué ruta sigues")
  Ru.Personaje().activa = nil
  Ru.AnotarSiguen()
end)

---------------------------------------------------------------------------
PASO("c. Renovar la ruta que sigues rehace su guía (callada) y el menú no dice «Nueva ruta»", function()
  limpiarRutas()
  local p = Ru.Plantilla("oro")
  local tramos = p.tramos()
  REVISA(#tramos >= 2, "la plantilla de oro tiene menos de 2 tramos")
  -- creada con una plantilla de antes (un tramo menos) y la sigues
  local viejos = {}
  for i = 1, #tramos - 1 do viejos[i] = tramos[i] end
  local r = Ru.NuevaRuta(p.nombre, viejos, "oro")
  r.firmaPlantilla = Ru.FirmaTramos(r.tramos)
  local uid1 = r.tramos[1].uid
  Ru.Personaje().activa = r.id
  local seguir = {}
  local n, renovada
  CON(Ru, { Seguir = function(x, s) seguir[#seguir + 1] = { x = x, s = s } end }, function()
    n, renovada = Ru.DesdePlantilla("oro")
  end)
  REVISA(n and n.id == r.id and renovada == true, "no renovó la que sigues (o no dijo que la renovó)")
  REVISA(#r.tramos == #tramos, "no tomó los tramos de ahora")
  REVISA(r.tramos[1].uid == uid1, "el tramo que no cambió perdió su uid (su avance)")
  REVISA(#seguir == 1 and seguir[1].x == r and seguir[1].s == "callado", "la guía en marcha no se rehizo con los tramos nuevos")
  -- sin cambios, la guía ni se toca
  seguir = {}
  CON(Ru, { Seguir = function(x, s) seguir[#seguir + 1] = { x = x, s = s } end }, function() Ru.DesdePlantilla("oro") end)
  REVISA(#seguir == 0, "sin nada nuevo, volvió a armar tu guía")
  -- quien la va a seguir enseguida (el asistente, Conseguir) no la rehace dos veces
  r.tramos[#r.tramos] = nil r.firmaPlantilla = Ru.FirmaTramos(r.tramos)
  seguir = {}
  CON(Ru, { Seguir = function(x, s) seguir[#seguir + 1] = { x = x, s = s } end }, function() Ru.DesdePlantilla("oro", { seguira = true }) end)
  REVISA(#seguir == 0, "con seguira, la rehizo antes que quien la va a seguir")
  Ru.Personaje().activa = nil
end)

PASO("c. El menú de plantillas de tu ruta: un solo aviso al renovar", function()
  local f = io.open("src/Alfa_Rutas/VistaArbol.lua", "rb")
  local s = f and f:read("*a") or ""
  if f then f:close() end
  REVISA(s:find("local n, renovada = M.DesdePlantilla(p.clave)", 1, true) and s:find("if n and not renovada then", 1, true),
    "el menú de plantillas dice «Nueva ruta» también cuando la renovó")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

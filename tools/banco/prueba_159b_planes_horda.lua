-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9, segunda vuelta (equipo planes): los datos de los planes con uno de la Horda (orco
-- cazador 22, Desuello 110, Peletería 90, Cocina 40, Primeros auxilios 80, Pesca 30) en la Encrucijada.
-- Los puntos, en prueba_159b_planes.lua. Falla con la 1.5.9 de antes.
PRUEBA_AREA("1.5.9b planes horda")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "HUNTER", nivel = 22, vuelos = { 22, 23, 25 },
  oficios = { [393] = { 110, 150 }, [165] = { 90, 150 }, [185] = { 40, 75 }, [129] = { 80, 150 }, [356] = { 30, 75 } } })
PRUEBA_ENTRAR()
local N, AD, V = AlfaNucleo, AlfaDatos, AlfaNucleo.Viaje
local Ru = NS_OF("Alfa_Rutas")
local Pl, Cs = Ru.Planes, Ru.Conseguir
C_Item = C_Item or {}
C_Item.GetItemCount = function() return 0 end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then AB.Cuantos = function() return 0, 0, 0, 0 end AB.QuienTiene = function() return {} end end
GetMoney = function() return 50000 end
FIEL_POSICION_MAPA(1413, 0.52, 0.30)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)
AD.Cargar() AD.CargarObjetos()

local ALIANZA = { [1453] = true, [1455] = true, [1457] = true, [1429] = true, [1426] = true, [1438] = true, [1436] = true, [1432] = true, [1439] = true }
local function limpiar()
  while #AlfaGuia.Pestanas() > 0 do AlfaGuia.CerrarPestana(1, true) end
  if V.Soltar then V.Soltar() end
  RUN_TIMERS(2)
end
local function pensar()
  for _ = 1, 20 do
    RUN_TIMERS(1)
    for _, f in ipairs(CON_ONUPDATE or {}) do if f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end end
  end
end
local function textos(l) local t = {} for i, q in ipairs(l) do t[i] = tostring(Cs.TextoPaso(q)) end return table.concat(t, " / ") end
local function ir(x)
  limpiar()
  local m = Pl.NuevaMeta(x)
  Pl.Ir(m)
  pensar()
  return V.DestinoActual and V.DestinoActual(), m
end
local function di(d) return d and ("%s @%s %.1f,%.1f"):format(tostring(d.label), tostring(Ru.Zona(d.map) or d.map), d.x or 0, d.y or 0) or "sin flecha" end
local function tiene(t, que) return tostring(t):find(que, 1, true) ~= nil end

PASO("lino: aquí mismo, con peleas y tiempo", function()
  limpiar()
  local t = textos(Cs.Armar(2589, 40).pasos)
  REVISA(tiene(t, "Los Baldíos") and tiene(t, "peleas"), "dónde y cuántas peleas (" .. t .. ")")
  local d = ir({ tipo = "objeto", item = 2589, cantidad = 40 })
  REVISA(d and d.map == 1413, "la flecha, en Los Baldíos (" .. di(d) .. ")")
end)

PASO("comprar: nunca en tierra del otro bando", function()
  for _, it in ipairs({ 6256, 159, 3371 }) do -- caña, agua, frasco
    local l = Cs.Armar(it, 5).pasos
    local q = l[#l]
    REVISA(q and q.como == "vendedor", it .. ": se compra (" .. textos(l) .. ")")
    local d = ir({ tipo = "objeto", item = it, cantidad = 5 })
    REVISA(d and not ALIANZA[d.map], it .. ": con un comerciante de la Horda (" .. di(d) .. ")")
    REVISA(d and tiene(textos(l), Ru.Zona(d.map) or "?"), it .. ": a donde dice el texto (" .. di(d) .. " / " .. textos(l) .. ")")
  end
end)

PASO("cuero ligero: sabe desollar", function()
  local l = Cs.Armar(2318, 20).pasos
  local t = textos(l)
  REVISA(l[1] and l[1].como == "cuero", "se desuella (" .. tostring(l[1] and l[1].como) .. ")")
  REVISA(tiene(t, "min en total"), "con su tiempo (" .. t .. ")")
  local d = ir({ tipo = "objeto", item = 2318, cantidad = 20 })
  REVISA(d and d.c ~= 0 and not ALIANZA[d.map], "y hay flecha (" .. di(d) .. ")")
end)

PASO("cobre sin Minería: la subasta, dicho", function()
  local l = Cs.Armar(2840, 20).pasos
  local t = textos(l)
  REVISA(#l == 1 and l[1].como == "subasta" and tiene(t, "no la tienes"), "barras de cobre (" .. t .. ")")
end)

PASO("reputación: primero lo de tu nivel", function()
  local d = ir({ tipo = "rep", faccion = 21, rango = 6 }) -- Bahía del Botín
  if d and d.map then
    local pnj
    local i, v = AlfaGuia.PasoVivo()
    local o = v and v.objetivos and v.objetivos[1]
    pnj = o and (o.npc or (o.candidatos and o.candidatos[1] and o.candidatos[1].npc))
    local inf = pnj and AD.Info(pnj)
    REVISA(not (inf and (inf.nivelMin or 0) > 30), "ningún enemigo de más de 30 (" .. tostring(inf and inf.nivelMin) .. ")")
  end
  REVISA(true)
end)

PASO("oro y plantillas", function()
  local r = Cs.Oro(300000)
  local caza
  for _, o in ipairs(r.opciones) do
    if o.porHora then REVISA(o.porHora < 100000, tostring(o.titulo) .. ": " .. tostring(o.porHora) .. " por hora a nivel 22") end
    if o.clave == "cazar" then caza = o end
  end
  REVISA(caza and tiene(caza.titulo, "Baldíos"), "cazar en Los Baldíos (" .. tostring(caza and caza.titulo) .. ")")
  local por = {}
  for _, x in ipairs(Pl.Plantillas()) do por[x.clave] = x end
  REVISA(por.mazmorra and tiene(por.mazmorra.texto, "Cuevas de los Lamentos") and tiene(por.mazmorra.texto, "min"),
    "su mazmorra y a cuánto está (" .. tostring(por.mazmorra and por.mazmorra.texto) .. ")")
  REVISA(por.oficios and tiene(por.oficios.texto, "90 a 150"), "sus oficios, desde donde va (" .. tostring(por.oficios and por.oficios.texto) .. ")")
end)
limpiar()
PRUEBA_FIN()

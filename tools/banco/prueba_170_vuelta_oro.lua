-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (E11): «Hacer oro un rato» (30 o 60 min), la vuelta de oro.
--
-- Antes «Hacer oro» ponía la flecha en un solo lugar y ya: lo demás (los nodos de paso, a quién
-- venderle al acabar) lo hacías tú. Aquí, desde Menethil a nivel 35:
--   1. Una vuelta de 30 min: de 2 a 4 paradas; primero cazar (con lo que más deja y cuánto rato) y al
--      final cerrar con el comerciante o la subasta.
--   2. Si recolectas, una parada de nodos: los que más valen en tu reino (y otra caza con 60 min si
--      alcanza); nunca más de 4 paradas.
--   3. Si lo que sueltan se vende mejor en la subasta, se cierra en la casa de subastas.
--   4. Es la ruta de siempre: el rastreador dice «Parada 1 de N», Saltar pasa a la siguiente y, al
--      cerrar con el comerciante, la vuelta queda lista.
--   5. Con peligro en el camino, primero el aviso (nada se instala hasta que dices que sí).
--   6. Se anota el principio y el fin de cada vuelta, con lo que ganaste.
PRUEBA_AREA("1.7.0 vuelta de oro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
local Ru = NS_OF("Alfa_Rutas")
local CoM = NS_OF("Alfa_Comercio")
local H, Vt, G = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia
if not REVISA(H and type(H.Rato) == "function" and type(H.ArmarRato) == "function", "no hay «Hacer oro un rato» (AlfaRuta.Hacer.Rato)") then return PRUEBA_FIN() end
local format = string.format
local MIA = "mis-rutas/hacer"
local reloj = 1770000000
time = function() return reloj end
CanMerchantRepair = function() return true end

local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  return "Botín " .. id, "|cffffffff|Hitem:" .. id .. "::::::::|h[Botín " .. id .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, 50, 7, 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
local r = CoM.Reino()
local function precio(id, cobre)
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 20, 1) end
end

local function estoy(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end
local marco
local function correr()
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
end
local dichos = {}
do
  local av = K.Aviso
  K.Aviso = function(o, ...) dichos[#dichos + 1] = tostring(o and o.titulo) return av(o, ...) end
end
local function dijo(texto)
  for _, t in ipairs(dichos) do if t:find(texto, 1, true) then return true end end
  return false
end
local function ceder() end
local function cual(s) return s.objetivos[1].mandado == "cerrar" and "cerrar" or s.titulo end
local function dibuja(res)
  local l = {}
  for i, s in ipairs(res.pasos) do l[#l + 1] = format("  %d. %s — %s", i, s.titulo, s.objetivos[1].texto) end
  return table.concat(l, "\n")
end

estoy(1437, 0.10, 0.58)

PASO("30 min sin recolectar: cazar y cerrar", function()
  local res = H.ArmarRato(30, ceder)
  if not REVISA(res.pasos, "no armó la vuelta: " .. tostring(res.porque)) then return end
  print("PRUEBA: " .. res.titulo .. ": " .. res.texto .. "\n" .. dibuja(res))
  REVISA(#res.pasos >= 2 and #res.pasos <= 4, "salen " .. #res.pasos .. " paradas (deben ser de 2 a 4)")
  REVISA(cual(res.pasos[1]) ~= "cerrar" and res.pasos[1].objetivos[1].mapa, "la primera parada no es la caza")
  REVISA(cual(res.pasos[#res.pasos]) == "cerrar", "la última parada no es para cerrar (vender)")
  REVISA(res.pasos[1].nota:find("de caza", 1, true), "la caza no dice cuánto rato: " .. tostring(res.pasos[1].nota))
  REVISA(res.oro and res.oro.minutos == 30, "no guarda los minutos")
end)

PASO("con Minería: los nodos que más valen, y con 60 min hasta 4 paradas", function()
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "ROGUE", nivel = 35, oficios = { [186] = { 225, 225 } } })
  FIRE_EVENT("SKILL_LINES_CHANGED")
  FIRE_EVENT("PLAYER_LEVEL_UP", 35)
  RUN_TIMERS(2)
  local Rc = NS_OF("Alfa_Recoleccion")
  C_SkillInfo.GetNumSkillLines = function() return 6 end
  Rc.R.LeerHabilidades()
  if not REVISA(tonumber(Rc.R.Habilidad("mineria")) == 225, "el banco no da Minería 225") then return end
  -- En este reino el hierro vale mucho más que el estaño y el mitril.
  precio(2772, 9000) -- mena de hierro
  precio(2771, 200)  -- mena de estaño
  precio(3858, 300)  -- mena de mitril
  local n, por = AlfaRecoleccion.ParaOro({ c = 0, wx = -1000, wy = -2000, mapa = 1417, nivel = 35 })
  if REVISA(n, "no encontró nodos para el oro: " .. tostring(por)) then
    print(format("PRUEBA: nodos para el oro: %s en %s (vale %s)", tostring(n.nombre), tostring(n.zona), tostring(n.valor)))
    REVISA(n.item == 2772, "no eligió lo que más vale (hierro), eligió " .. tostring(n.item))
  end
  for _, minutos in ipairs({ 30, 60 }) do
    local res = H.ArmarRato(minutos, ceder)
    if REVISA(res.pasos, minutos .. " min: no armó la vuelta: " .. tostring(res.porque)) then
      print("PRUEBA: " .. res.titulo .. ": " .. res.texto .. "\n" .. dibuja(res))
      REVISA(#res.pasos >= 2 and #res.pasos <= 4, minutos .. " min: salen " .. #res.pasos .. " paradas")
      local recolecta = false
      for _, s in ipairs(res.pasos) do if s.titulo == "Recolectar" then recolecta = true end end
      REVISA(recolecta, minutos .. " min: con Minería 225 no hay parada de nodos")
      REVISA(cual(res.pasos[#res.pasos]) == "cerrar", minutos .. " min: no cierra vendiendo")
    end
  end
  for _, id in ipairs({ 2772, 2771, 3858 }) do precio(id, nil) end
  JUGADOR_TOXIC()
  FIRE_EVENT("SKILL_LINES_CHANGED")
  FIRE_EVENT("PLAYER_LEVEL_UP", 35)
  RUN_TIMERS(2)
end)

PASO("la subasta, solo si se vende mejor ahí y queda a mano", function()
  -- Cerca de Forjaz (Dun Morogh) la casa de subastas queda a mano; desde Arathi, no.
  local p, seg = H.Cierre({ map = 1426, x = 0.53, y = 0.35 }, true, 3600)
  print(format("PRUEBA: cerrar junto a Forjaz: subasta=%s a %d s", tostring(p and p.subasta), seg or -1))
  REVISA(p and p.subasta == true and seg <= 900, "junto a Forjaz no cierra en la subasta")
  p = H.Cierre({ map = 1426, x = 0.53, y = 0.35 }, false, 3600)
  REVISA(p and p.subasta == false, "sin nada para la subasta debía cerrar con el comerciante")
  p, seg = H.Cierre({ map = 1426, x = 0.53, y = 0.35 }, true, 60)
  REVISA(p and p.subasta == false, "con la subasta lejos para el rato debía cerrar con el comerciante")
  -- Y lo dice: lo que vale más en la subasta, guárdalo.
  local o = Ru.Oro.Mejor()
  local caro
  for _, x in ipairs(AD.SueltaDe(o.pnj[1]).objetos) do if not x.mision then caro = x.id break end end
  precio(caro, 20000)
  local res = H.ArmarRato(30, ceder)
  precio(caro, nil)
  if not REVISA(res.pasos, "no armó la vuelta: " .. tostring(res.porque)) then return end
  local ultimo = res.pasos[#res.pasos]
  print("PRUEBA: " .. res.texto .. " | " .. tostring(ultimo.nota))
  local t = ultimo.objetivos[1].texto:lower()
  REVISA(ultimo.objetivos[1].mandado == "cerrar" and (t:find("subasta", 1, true) or tostring(ultimo.nota):find("guárdalo", 1, true)),
    "ni cierra en la subasta ni dice qué hacer con lo que vale más ahí")
end)

PASO("se instala: el rastreador dice Parada 1 de N, Saltar y cerrar", function()
  dichos = {}
  local ok, por = H.Rato(30)
  REVISA(ok, "no empezó: " .. tostring(por))
  correr()
  local a = G.Actual()
  if not REVISA(a and a.id == MIA, "la vuelta no quedó abierta como tu ruta") then return end
  local va = H.Ruta()
  local total = va and va.total or 0
  REVISA(va and va.i == 1 and total >= 2 and va.oro, "la ruta no dice que es una vuelta de oro")
  local av = Ru.Rastreador.AvanceTexto()
  print("PRUEBA: en el rastreador: «" .. tostring(av) .. "», " .. tostring(va and va.titulo))
  REVISA(Vt.Aviso() == nil and tostring(av):find(format("Parada 1 de %d", total), 1, true), "el rastreador no dice la parada: " .. tostring(av))
  local l = H.VueltasOro()
  local v = l[#l]
  REVISA(v and v.i == reloj and v.f == nil and v.p == total and v.m == 30, "no anotó el principio de la vuelta")
  H.Saltar()
  RUN_TIMERS(2)
  va = H.Ruta()
  REVISA(va and va.i == 2, "Saltar no pasó a la parada 2")
  -- Pasan 20 min, vas al comerciante de la última parada y cierras su ventana.
  while H.Ruta() and H.Ruta().i < total do H.Saltar() RUN_TIMERS(1) end
  reloj = reloj + 1200
  FIRE_EVENT("MERCHANT_SHOW")
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(5)
  correr()
  v = l[#l]
  print(format("PRUEBA: registro: i=%s f=%s hecha=%s oro=%s calculo=%s", tostring(v and v.i), tostring(v and v.f), tostring(v and v.hecha), tostring(v and v.oro), tostring(v and v.calculo)))
  REVISA(H.Ruta() == nil, "al cerrar con el comerciante, la vuelta sigue abierta")
  REVISA(v and v.f == reloj and v.hecha == true, "no anotó el fin de la vuelta")
  REVISA(dijo("Acabaste tu vuelta de oro"), "al acabar no dice nada")
end)

PASO("con peligro en el camino, primero el aviso", function()
  local visto, seguir
  CON(AlfaRuta, {
    -- (el lugar de caza ya es seguro: el peligro está en el camino de la vuelta completa)
    Riesgo = function(d) if #d < 2 then return nil end return { razon = "nivel", zona = 1417, texto = "Aquí los enemigos son nivel 60 y eres 35." } end,
    AvisarRiesgo = function(x, op) visto, seguir = x, op.seguir return true end,
  }, function()
    H.Rato(30)
    correr()
  end)
  REVISA(visto ~= nil, "con peligro no avisó antes de salir")
  REVISA(H.Ruta() == nil, "con peligro instaló la vuelta sin esperar tu respuesta")
  if seguir then seguir() correr() end
  REVISA(H.Ruta() ~= nil, "con «Ir de todos modos» no salió la vuelta")
  H.Terminar(true)
  local l = H.VueltasOro()
  REVISA(l[#l] and l[#l].hecha == false, "la que dejaste a medias salió como hecha")
end)

PRUEBA_FIN()

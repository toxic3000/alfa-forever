-- banco: BANCO_FIEL=1
-- banco: BANCO_CHAT=1
-- Prueba de la 1.8.8 (frente grupo, M7): «Pedir grupo» desde Mazmorras con el papel que le falta al grupo.
--   P1  N.PedirGrupo.Falta(): con el papel puesto por el juego manda ese; sin papel, la clase (guerrero tanquea, sacerdote sana)
--   P2  grupo de 5, banda o solo: no falta nada que pedir
--   P3  Mazmorras (Cotejo): «A tu grupo le falta un tanque» con «Pedir un tanque»; queda en TU caja del chat y nunca se manda
--   P4  el texto cabe en 255 letras aunque la zona sea larguísima
PRUEBA_AREA("1.8.8 pedir grupo con papel")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local Pg = N.PedirGrupo
local D = Mz.D

local mandados = 0
local send = rawget(_G, "SendChatMessage")
SendChatMessage = function(...) mandados = mandados + 1 if send then return send(...) end end
local function caja() return tostring(rawget(_G, "CHAT_ABIERTO")) end
local function limpiar() CHAT_ABIERTO = nil if CHAT_ESCRIBIENDO then CHAT_ESCRIBIENDO(nil) end end

-- Un grupo simulado: unidades = { player = {clase, rol}, party1 = ..., }
local function CON_GRUPO(unidades, banda, fn)
  local n = 0
  for u in pairs(unidades) do if u ~= "player" then n = n + 1 end end
  local guardar = {}
  local function poner(k, v) guardar[#guardar + 1] = { k, rawget(_G, k) } rawset(_G, k, v) end
  poner("IsInGroup", function() return n > 0 end)
  poner("IsInRaid", function() return banda and true or false end)
  poner("GetNumSubgroupMembers", function() return n end)
  poner("UnitGroupRolesAssigned", function(u) local x = unidades[u] return x and x[2] or "NONE" end)
  local UC = rawget(_G, "UnitClass")
  poner("UnitClass", function(u) local x = unidades[u] if x then return x[1], x[1], 1 end return UC(u) end)
  local ok, err = pcall(fn)
  for i = #guardar, 1, -1 do rawset(_G, guardar[i][1], guardar[i][2]) end
  if not ok then error(err, 0) end
end

PASO("P1: el papel que falta, por el juego o por la clase", function()
  REVISA(type(Pg) == "table" and Pg.Falta, "no existe N.PedirGrupo.Falta")
  if not (Pg and Pg.Falta) then return end
  -- guerrero (puede tanquear) + mago + pícaro: falta quien sane
  CON_GRUPO({ player = { "WARRIOR" }, party1 = { "MAGE" }, party2 = { "ROGUE" } }, false, function()
    REVISA(Pg.Falta() == "sanador", "guerrero, mago y pícaro: debía faltar un sanador, dice " .. tostring(Pg.Falta()))
  end)
  -- el juego dice los papeles: nadie de tanque aunque haya un paladín (es de daño)
  CON_GRUPO({ player = { "MAGE", "DAMAGER" }, party1 = { "PALADIN", "DAMAGER" }, party2 = { "PRIEST", "HEALER" } }, false, function()
    REVISA(Pg.Falta() == "tanque", "con papeles puestos sin tanque debía faltar un tanque, dice " .. tostring(Pg.Falta()))
  end)
  -- sin tanque ni sanador: primero el tanque
  CON_GRUPO({ player = { "MAGE" }, party1 = { "ROGUE" } }, false, function()
    REVISA(Pg.Falta() == "tanque", "mago y pícaro: debía faltar el tanque, dice " .. tostring(Pg.Falta()))
  end)
  -- completo: tanque y sanador
  CON_GRUPO({ player = { "WARRIOR", "TANK" }, party1 = { "PRIEST", "HEALER" } }, false, function()
    REVISA(Pg.Falta() == nil, "con tanque y sanador no falta nada, dice " .. tostring(Pg.Falta()))
  end)
end)

PASO("P2: grupo de 5, banda o solo, no se pide nada", function()
  if not (Pg and Pg.Falta) then return end
  CON_GRUPO({ player = { "MAGE" }, party1 = { "MAGE" }, party2 = { "MAGE" }, party3 = { "MAGE" }, party4 = { "MAGE" } }, false, function()
    REVISA(Pg.Falta() == nil, "un grupo de 5 pide algo: " .. tostring(Pg.Falta()))
  end)
  CON_GRUPO({ player = { "MAGE" }, party1 = { "MAGE" } }, true, function()
    REVISA(Pg.Falta() == nil, "en banda pide algo: " .. tostring(Pg.Falta()))
  end)
  CON_GRUPO({ player = { "MAGE" } }, false, function()
    REVISA(Pg.Falta() == nil, "solo pide algo: " .. tostring(Pg.Falta()))
  end)
end)

PASO("P3: Mazmorras ofrece «Pedir un tanque» y queda en tu chat", function()
  if not (Pg and Pg.Falta) then return end
  local KEY = (D.Lista()[1] or {}).key
  REVISA(KEY, "el banco no tiene mazmorras")
  if not KEY then return end
  local fila
  CON_GRUPO({ player = { "MAGE" }, party1 = { "ROGUE" }, party2 = { "MAGE" } }, false, function()
    for _, x in ipairs(Mz.Cotejo.Lista(KEY)) do if x.clave == "grupo" then fila = x end end
  end)
  REVISA(fila and not fila.hecho and fila.accion and fila.accion.texto == "Pedir un tanque",
    "Mazmorras no ofrece «Pedir un tanque»: " .. tostring(fila and fila.texto) .. " / " .. tostring(fila and fila.accion and fila.accion.texto))
  if not (fila and fila.accion) then return end
  limpiar()
  fila.accion.alClic()
  print("TEXTO " .. caja())
  REVISA(caja():find("Nos falta un tanque para " .. D.Nombre(KEY), 1, true), "el mensaje no dice el papel y la mazmorra: " .. caja())
  REVISA(caja():find("Susúrrame", 1, true), "el mensaje no dice «¡Susúrrame!»")
  REVISA(mandados == 0, "se mandó solo al chat " .. mandados .. " veces")
  limpiar()
end)

PASO("P4: cabe en 255 letras", function()
  if not (Pg and Pg.Texto) then return end
  local t = Pg.Texto({ mazmorra = "Las Minas de la Muerte", falta = "sanador", zona = string.rep("Muy lejos ", 40) }) or ""
  REVISA(#t > 0 and #t <= Pg.TOPE and t:find("un sanador", 1, true) and not t:find("Muy lejos", 1, true), "el texto largo no soltó la zona: " .. #t)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

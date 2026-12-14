-- banco: BANCO_COMPARA_SECRETOS=1
-- banco: BANCO_AVISOS_REPETIDOS=1
-- Prueba de la 1.7.8 (guardianes, ficha 5): un rato en la mazmorra, como jugó Toxic.
--
-- Los 4 reportes del 14/12 salieron dentro de dos mazmorras de Forever («El Salón de Señores Feudales» y
-- «El Reposo de Yunquemar»), con un guerrero 37 solo: el error de DatosPropios.lua:3646 (el nombre de una
-- criatura llega en secreto), el aviso de «se puede abrir» que no paraba mientras mataba y saqueaba, el
-- borde de los avisos y la M. Ninguna escena juntaba pelea, botín, globos, mapa y salida (prueba_140_dia
-- es al aire libre). Esta sí: FIEL_MAZMORRA (secretos fuera de pelea, sin mapa de instancia), 30 peleas
-- de 20 a 40 s con 3 a 8 s entre una y otra, botín en cada una (algo que se abre, una bolsa, algo mejor),
-- 2 jefes, el ratón por los enemigos, el mapa abierto y cerrado, y salir.
-- Revisa: 0 errores (con BANCO_COMPARA_SECRETOS, comparar un secreto truena como en el juego), 0 bloqueos,
-- ningún aviso más de 3 veces (AVISO REPETIDO, comun.lua), ningún aviso útil entre peleas (la calma de
-- la mazmorra, Momentos.lua), el ratón libre y el tirón más largo (se informa).
-- tools/prueba.py la corre también con BANCO_SECRETOS=azar y BANCO_PELEA=azar.
PRUEBA_AREA("1.7.8 un rato en la mazmorra")
-- La cola de los momentos como en el juego (la calma de la mazmorra solo corre con ella).
BANCO_MOMENTOS = true
JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Alianza", raza = "Enano" })
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local AD = rawget(_G, "AlfaDatos")
local Mz = NS_OF("Alfa_Mazmorras")
local function reloj() return os.clock() * 1000 end -- (el debugprofilestop del banco es de mentira)

-- Las bolsas: lo que se abre (5523), una bolsa (4496) y un arma (804), con su clase como el juego.
local CLASES = { [5523] = { 15, 0 }, [4496] = { 1, 0 }, [804] = { 2, 7 }, [2589] = { 7, 5 } }
local CI = rawget(_G, "C_Item") or {}
local instant = CI.GetItemInfoInstant
CI.GetItemInfoInstant = function(id, ...)
  local c = CLASES[tonumber(id)]
  if c then return id, "", "", "", 134400, c[1], c[2] end
  if instant then return instant(id, ...) end
  return id, "", "", "", 134400, 0, 0
end
local function objeto(id, n, extra)
  local t = { itemID = id, stackCount = n or 1, quality = 1, iconFileID = 134400, isLocked = false,
    hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end
BANCO_TAM[0] = 30

-- Lo que se ve: cada aviso con el momento (¿en pelea?, ¿entre peleas dentro?)
local enPelea, entrePeleas, dentro = false, false, false
local avisos, utilesEntre = {}, {}
N.Escuchar("ALFA_AVISO", function(o)
  if type(o) ~= "table" then return end
  avisos[#avisos + 1] = o
  local prio = tonumber(o.alfaPrioridad) or 3
  if dentro and entrePeleas and prio >= 3 and not (o.pedido or o.alfaPedido) then
    utilesEntre[#utilesEntre + 1] = tostring(o.titulo or o.texto or o.id or "?")
  end
end)

local peorMs, peorQue = 0, ""
local function medir(que, fn, ...)
  local t0 = reloj()
  fn(...)
  local ms = reloj() - t0
  if ms > peorMs then peorMs, peorQue = ms, que end
end

local m
PASO("entrar al Salón de Señores Feudales (guerrero 37, solo)", function()
  m = FIEL_MAZMORRA(3065, { nombre = "El Salón de Señores Feudales", enemigo = "Señor feudal" })
  dentro = true
  TIEMPO(3)
  REVISA(Mz.D.MazmorraActual() == "the-hall-of-thanes", "no sabe en qué mazmorra estás: " .. tostring(Mz.D.MazmorraActual()))
end)

PASO("la M: el mapa de la mazmorra, abierto y cerrado (con sus nombres por pedir)", function()
  local Md = Mz.MapaDentro
  medir("abrir el mapa", function() Md.Abrir() end)
  TIEMPO(2)
  REVISA(Md.Visible(), "dentro de la mazmorra el mapa de Alfa no abre")
  -- los nombres de sus jefes y enemigos se le piden al juego (la cola de PNJ, el camino del error del 14/12)
  for _, j in ipairs(AD and AD.JefesMazmorra and AD.JefesMazmorra(3065) or {}) do
    if j.npc then AD.PedirNombre("pnj", j.npc) end
  end
  for id = 990001, 990010 do AD.PedirNombre("pnj", id) end
  TIEMPO(4)
  if Md.Visible() then Md.Ventana():Cerrar() end
  TIEMPO(1)
  REVISA(#m.secreta.lineas > 0, "nadie le pidió al juego el globo de una criatura (la escena no prueba el camino del error)")
end)

local ranura = 7
local function botin(i)
  -- cada pelea suelta algo que se abre; cada 10, una bolsa; cada 7, un arma
  if ranura <= 30 then
    BANCO_BOLSAS[0][ranura] = objeto(5523, 1, { hasLoot = true })
    ranura = ranura + 1
  else
    local x = BANCO_BOLSAS[0][30]
    if x then x.stackCount = (x.stackCount or 1) + 1 end
  end
  if i % 10 == 0 and ranura <= 30 then BANCO_BOLSAS[0][ranura] = objeto(4496) ranura = ranura + 1 end
  if i % 7 == 0 and ranura <= 30 then BANCO_BOLSAS[0][ranura] = objeto(804) ranura = ranura + 1 end
  FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:5523::::::::|h[Objeto 5523]|h|r.", "", "", "", "")
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("ITEM_PUSH", 0, 134400)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("UNIT_INVENTORY_CHANGED", "player")
end

local function rato(i)
  -- el ratón por un enemigo, su placa y tu blanco (los globos, en secreto)
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate" .. (i % 5 + 1))
  FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
  if GameTooltip and GameTooltip.SetUnit then pcall(GameTooltip.SetUnit, GameTooltip, "mouseover") end
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
end

PASO("30 peleas con su botín y 2 jefes (40 minutos)", function()
  local azar = 178
  local function tirar(a, b)
    azar = (azar * 1103515245 + 12345) % 2147483648
    return a + math.floor(azar / 65536) % (b - a + 1)
  end
  for i = 1, 30 do
    medir("ratón por un enemigo", rato, i)
    entrePeleas = false
    enPelea = true
    local jefe = (i == 12 and 1) or (i == 28 and 2) or nil
    medir("pelea " .. i, m.Pelea, tirar(20, 40), { jefe = jefe, paso = 0.5 })
    enPelea = false
    -- (el botín ya es «entre peleas»: un aviso que sale al saquear tampoco debe salir hasta la calma)
    entrePeleas = true
    medir("botín de la pelea " .. i, botin, i)
    RATON_ADELANTAR(tirar(3, 8), 0.5)
  end
  entrePeleas = false
end)

PASO("salir de la mazmorra", function()
  medir("salir", FIEL_MAZMORRA_SALIR)
  dentro = false
  TIEMPO(20)
end)

PASO("sin bloqueos, sin avisos útiles entre peleas", function()
  local b = rawget(_G, "BLOQUEOS_BANCO") or {}
  REVISA(#b == 0, #b .. " acciones que el juego bloquearía: " .. table.concat(b, " | ", 1, math.min(#b, 5)))
  print(("PRUEBA: dentro, %d avisos; %d útiles entre peleas"):format(#avisos, #utilesEntre))
  REVISA(#utilesEntre == 0, #utilesEntre .. " avisos útiles salieron entre pelea y pelea (deben esperar a la calma): "
    .. table.concat(utilesEntre, " | ", 1, math.min(#utilesEntre, 5)))
  print(("PRUEBA: el paso más pesado del banco, %.1f ms (%s; solo se informa)"):format(peorMs, peorQue))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Fotos de la 1.7.0 (frente R) para el manual, la galería y los carteles: el recuadro de la guía. Solo toma fotos, con
-- el estilo de fábrica y nombres inventados (de misiones, criaturas y objetos).
--   170-recuadro-guia     tu guía con el ratón encima: todo lo que puede traer el recuadro
--   170-recuadro-ruta     «Tu ruta» en marcha: ahora, cómo llegas, lo que sigue y lo que se ofrece con su precio
PRUEBA_AREA("fotos del recuadro 1.7.0")
dofile("tools/banco/ruta170.lua")
local T = R170
local MISIONES = { [322] = "Un recado", [657] = "Manos atadas", [691] = "Cabezas de ogro", [642] = "La dama de piedra",
  [651] = "Piedras de la ruina", [681] = "Arpías del cañón", [663] = "La carta del vigía", [664] = "Hundidas por su oro" }
for q, t in pairs(MISIONES) do T.TITULOS[q] = t end
T.bolsa[3] = { id = 4056, nombre = "Nota chamuscada", mision = 624 }
local N = T.Entrar({ ajustes = false })
N.PonerAjuste("ui.compact", true)
local Ru, AD = T.Ru, AlfaDatos
local H, G, Rs, P = AlfaRuta.Hacer, Ru.Guia, Ru.Rastreador, Ru.GuiaP
local Bt = NS_OF("Alfa_Comodidades").Botones
local PNJ = { [2586] = "Arpía del cañón", [2589] = "Arpía cortaplumas", [2700] = "Capitán Nials", [2788] = "Vigía Torre" }
local nombre = AD.Nombre
AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and PNJ[id] then return PNJ[id] end return nombre(tipo, id, ...) end
-- (su nombre y, en vez del ícono del juego, uno de Alfa)
local nombreItem, iconoItem = C_Item.GetItemNameByID, C_Item.GetItemIconByID
C_Item.GetItemNameByID = function(id, ...) if id == 4056 then return "Nota chamuscada" end return nombreItem and nombreItem(id, ...) end
C_Item.GetItemIconByID = function(id, ...) if id == 4056 then return "Interface\\AddOns\\Alfa\\Media\\UI\\ic-misiones" end return iconoItem and iconoItem(id, ...) end

local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
local function foto(que)
  pintar()
  local l = {}
  for _, x in ipairs(T.Textos(T.Recuadro())) do l[#l + 1] = (x.t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / ")) end
  print("FOTO " .. que .. ": " .. table.concat(l, " | "))
  T.Foto("170-recuadro-" .. que)
end

-- Junto a las arpías: tres de ocho de unas y dos de seis de las otras
T.metas[681] = { { "Arpía del cañón", 3, 8, "monster" }, { "Arpía cortaplumas", 2, 6, "monster" } }
T.Poner({ { 322, true }, { 657, true }, 681, { 642, true } })
local c, wx, wy
for _, s in ipairs(AD.Mundo(2586) or {}) do c, wx, wy = s.c, s.wx, s.wy break end
local _, pos = C_Map.GetMapPosFromWorldPos(c, CreateVector2D(wx - 70, wy + 30), 1417)
T.Ir(1417, pos.x, pos.y)
T.Diario()
Rs.Mostrar()

-- Tu guía
local pasos, seg = { "Z1417 36" }, {}
for _, q in ipairs({ 660, 651, 652, 653, 654 }) do pasos[#pasos + 1] = "A" .. q seg[#seg + 1] = 240 T.hechas[q] = true end
for _, p in ipairs({ "H681", "E681@2700 A691@2788", "H691", "E691@2788", "A663@2788", "E663@2610", "A664@2610", "H664", "E664@2610" }) do pasos[#pasos + 1] = p seg[#seg + 1] = 420 end
G.Registrar({ id = "zz/foto", esquema = 1, niveles = { 30, 40 }, zona = 1417, titulo = "Tierras Altas de Arathi", pasos = table.concat(pasos, "\n") .. "\n",
  segundos = table.concat(seg, ",") })
G.Abrir("zz/foto")
P.OlvidarCompletas() P.Pedir(true) RUN_TIMERS(2)
Rs.Encima(true)
foto("guia")
Rs.Encima(false)

-- Tu ruta
T.bolsa[3] = nil
FIRE_EVENT("BAG_UPDATE_DELAYED") RUN_TIMERS(2)
-- (los caminos se miden de una vez: repartidos en cuadros, con la computadora ocupada la foto salía distinta)
local VP = N.Viaje._p
VP.sincrono = true
H.Elegir("entregar", true) H.Elegir("cerca", true) H.Empezar()
T.Correr()
VP.sincrono = nil
foto("ruta")
PRUEBA_FIN("fotos del recuadro 1.7.0")

-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Foto de la 1.7.7 (Cada cosa en su lugar) para el cartel: el recuadro de tu guía con el objeto que empieza una
-- misión dentro de su fila. Con la × se va con él (prueba_177_recuadro_botones). Nombres inventados.
-- Solo toma la foto «177-recuadro-botones».
PRUEBA_AREA("foto del recuadro 1.7.7")
dofile("tools/banco/ruta170.lua")
local T = R170
local MISIONES = { [322] = "Un recado", [657] = "Manos atadas", [691] = "Cabezas de ogro", [642] = "La dama de piedra",
  [651] = "Piedras de la ruina", [681] = "Arpías del cañón", [663] = "La carta del vigía", [664] = "Hundidas por su oro" }
for q, t in pairs(MISIONES) do T.TITULOS[q] = t end
T.bolsa[3] = { id = 4056, nombre = "Nota chamuscada", mision = 624 }
local N = T.Entrar({ ajustes = false })
N.PonerAjuste("ui.compact", true)
local Ru, AD = T.Ru, AlfaDatos
local G, Rs, P = Ru.Guia, Ru.Rastreador, Ru.GuiaP
local Bt = NS_OF("Alfa_Comodidades").Botones
local PNJ = { [2586] = "Arpía del cañón", [2589] = "Arpía cortaplumas", [2700] = "Capitán Nials", [2788] = "Vigía Torre" }
local nombre = AD.Nombre
AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and PNJ[id] then return PNJ[id] end return nombre(tipo, id, ...) end
local nombreItem, iconoItem = C_Item.GetItemNameByID, C_Item.GetItemIconByID
C_Item.GetItemNameByID = function(id, ...) if id == 4056 then return "Nota chamuscada" end return nombreItem and nombreItem(id, ...) end
C_Item.GetItemIconByID = function(id, ...) if id == 4056 then return "Interface\\AddOns\\Alfa\\Media\\UI\\ic-misiones" end return iconoItem and iconoItem(id, ...) end

T.metas[681] = { { "Arpía del cañón", 3, 8, "monster" }, { "Arpía cortaplumas", 2, 6, "monster" } }
T.Poner({ { 322, true }, { 657, true }, 681, { 642, true } })
local c, wx, wy
for _, s in ipairs(AD.Mundo(2586) or {}) do c, wx, wy = s.c, s.wx, s.wy break end
local _, pos = C_Map.GetMapPosFromWorldPos(c, CreateVector2D(wx - 70, wy + 30), 1417)
T.Ir(1417, pos.x, pos.y)
T.Diario()
Rs.Mostrar()

local pasos, seg = { "Z1417 36" }, {}
for _, q in ipairs({ 660, 651, 652, 653, 654 }) do pasos[#pasos + 1] = "A" .. q seg[#seg + 1] = 240 T.hechas[q] = true end
for _, p in ipairs({ "H681", "E681@2700 A691@2788", "H691", "E691@2788", "A663@2788", "E663@2610", "A664@2610", "H664", "E664@2610" }) do pasos[#pasos + 1] = p seg[#seg + 1] = 420 end
G.Registrar({ id = "zz/foto177", esquema = 1, niveles = { 30, 40 }, zona = 1417, titulo = "Tierras Altas de Arathi", pasos = table.concat(pasos, "\n") .. "\n",
  segundos = table.concat(seg, ",") })
G.Abrir("zz/foto177")
P.OlvidarCompletas() P.Pedir(true) RUN_TIMERS(2)
Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1)
local it = rawget(_G, "AlfaQuestItemButton")
REVISA(it and it:IsShown() and it.alfaDentro, "el objeto no quedó dentro del recuadro")
local l = {}
for _, x in ipairs(T.Textos(T.Recuadro())) do l[#l + 1] = (x.t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / ")) end
print("FOTO recuadro: " .. table.concat(l, " | "))
T.Foto("177-recuadro-botones")
-- (los botones del paso van encima del recuadro, no son sus hijos: se anotan para que el globo los encuentre)
local s = SNAPSHOTS["177-recuadro-botones"]
local lista = s and FOTO_BOTONES and FOTO_BOTONES(s.entries)
if lista then
  for _, n in ipairs(T.BOTONES) do
    local x = rawget(_G, n)
    if x and x:IsShown() then
      local l, b, w, h = RECT_PANTALLA(x)
      lista[#lista + 1] = { nombre = n, l = l, b = b, w = w, h = h }
    end
  end
end
PRUEBA_FIN("foto del recuadro 1.7.7")

-- Prueba de la 1.7.7: «para ti» en la tirada (mejora 36, la parte de N.Equipo) y medir el equipo en tu PC (mejora 40,
-- la parte de N.Equipo y de Bolsas).
--
-- 36: N.Equipo.ParaTi(enlace) da «Para ti: +12 % · Pecho» solo si es mejora que te puedes poner ya; si no, nada. El cuadro
--     de la tirada (Alfa_Manada/GrupoBotin.lua) la pinta al oír START_LOOT_ROLL (pendiente para integrar).
-- 40: N.Equipo.Anotar(que, id) cuenta en N.Uso («equipo.avisos») y deja un registro corto por personaje (tope 30); la
--     oferta «Ponte esto» de Bolsas anota «ofrecida» al salir y «puesta» con tu clic. Nada sale de tu PC.
PRUEBA_AREA("1.7.7 para ti y medir el equipo")
dofile("tools/banco/equipo177.lua")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo
local MB = NS_OF("Alfa_Bolsas").Mejora

Q177.Objeto(97741, "INVTYPE_CHEST", 4, 3, 15, { ITEM_MOD_STRENGTH_SHORT = 5 })
Q177.Objeto(97742, "INVTYPE_CHEST", 4, 3, 20, { ITEM_MOD_STRENGTH_SHORT = 6 })
Q177.Objeto(97743, "INVTYPE_CHEST", 4, 3, 20, { ITEM_MOD_STRENGTH_SHORT = 2 })
Q177.Poner(5, 97741)
Q177.Reiniciar()

PASO("la tirada: «para ti» solo si es mejora", function()
  REVISA(type(E.ParaTi) == "function", "N.Equipo no sabe decir «para ti»")
  if type(E.ParaTi) ~= "function" then return end
  local t = E.ParaTi(Q177.Enlace(97742))
  REVISA(type(t) == "string" and t:find("+20 %", 1, true), "una pieza mejor no dice cuánto gana: " .. tostring(t))
  REVISA(E.ParaTi(Q177.Enlace(97743)) == nil, "una pieza peor dice «para ti»")
  REVISA(t == nil or #t <= 60, "la línea es demasiado larga para el cuadro de la tirada")
  N.PonerAjuste("gear.tooltip", false)
  REVISA(E.ParaTi(Q177.Enlace(97742)) == nil, "con las líneas de mejora apagadas sigue diciendo «para ti»")
  N.PonerAjuste("gear.tooltip", true)
end)

PASO("la tirada pinta «para ti» en su cuadro (Alfa_Manada/GrupoBotin.lua)", function()
  local Gb = NS_OF("Alfa_Manada").GrupoBotin
  REVISA(Gb and type(Gb.ParaTi) == "function", "el cuadro de la tirada no sabe de «para ti»")
  if not (Gb and Gb.ParaTi) then return end
  local enlaces = { [71] = Q177.Enlace(97742), [72] = Q177.Enlace(97743) }
  local viejo = rawget(_G, "GetLootRollItemLink")
  GetLootRollItemLink = function(id) return enlaces[id] end
  FIRE_EVENT("START_LOOT_ROLL", 71, 60000)
  FIRE_EVENT("START_LOOT_ROLL", 72, 60000)
  local t = Gb.ParaTi(71)
  REVISA(type(t) == "string" and t:find("Pieza 97742", 1, true) and t:find("+20 %", 1, true), "la tirada no dice «para ti» con su objeto: " .. tostring(t))
  REVISA(Gb.ParaTi(72) == nil, "una pieza peor sale «para ti» en la tirada")
  local F = Gb.Marco()
  REVISA(F and F:IsShown(), "el cuadro de la tirada no se ve")
  FIRE_EVENT("CANCEL_LOOT_ROLL", 71)
  REVISA(Gb.ParaTi(71) == nil, "la tirada cancelada sigue diciendo «para ti»")
  REVISA(not (F and F:IsShown()), "el cuadro se queda tras cancelar la tirada")
  GetLootRollItemLink = viejo
end)

PASO("el registro se llena y se poda", function()
  REVISA(type(E.Anotar) == "function", "N.Equipo no anota nada")
  if type(E.Anotar) ~= "function" then return end
  for i = 1, 35 do E.Anotar("ofrecida", 97700 + i) end
  E.Anotar("nada-de-esto", 1)
  local d = N.DatosPersonaje("builds").medirEquipo
  REVISA(type(d) == "table" and #d == E.MEDIR_TOPE, "el registro no se poda a " .. tostring(E.MEDIR_TOPE) .. " (" .. tostring(d and #d) .. ")")
  REVISA(d and d[#d].id == 97735, "lo último anotado no va al final")
  local u = N.Uso.Pagina("equipo.avisos")
  local n = u and u.b and u.b.ofrecida and u.b.ofrecida.n
  REVISA(n and n >= 35, "N.Uso no cuenta las ofertas (" .. tostring(n) .. ")")
  REVISA(not (u and u.b and u.b["nada-de-esto"]), "se anotó algo que no es de la lista")
end)

PASO("«Ponte esto» de Bolsas anota la oferta", function()
  if type(E.Anotar) ~= "function" then return end
  local u0 = N.Uso.Pagina("equipo.avisos")
  local antes = u0 and u0.b and u0.b.ofrecida and u0.b.ofrecida.n or 0
  local of = MB.Oferta
  MB.Oferta = function() return { id = 97742, link = Q177.Enlace(97742), slot = 5, pct = 20 } end
  N.PonerAjuste("qol.wearOffer", true)
  MB.Revisar()
  MB.Oferta = of
  local u = N.Uso.Pagina("equipo.avisos")
  local despues = u and u.b and u.b.ofrecida and u.b.ofrecida.n or 0
  REVISA(despues == antes + 1, "la oferta de «Ponte esto» no se contó (" .. antes .. " → " .. despues .. ")")
end)

PASO("la oferta que se queda sin respuesta cuenta como ignorada (y «Esta no», no)", function()
  if type(E.Anotar) ~= "function" then return end
  local function n(q) local u = N.Uso.Pagina("equipo.avisos") return u and u.b and u.b[q] and u.b[q].n or 0 end
  local of = MB.Oferta
  local function ofrecer(id) MB.Oferta = function() return { id = id, link = Q177.Enlace(id), slot = 5, pct = 20 } end MB.Revisar() end
  local ign0 = n("ignorada")
  ofrecer(97751)      -- la anterior (97742) se quedó sin respuesta
  REVISA(n("ignorada") == ign0 + 1, "la oferta sin respuesta no se contó como ignorada (" .. ign0 .. " → " .. n("ignorada") .. ")")
  local pue0 = n("puesta")
  local ei = C_Item.EquipItemByName
  C_Item.EquipItemByName = function() end
  MB.Poner({ id = 97751, link = Q177.Enlace(97751), slot = 5 })
  REVISA(n("puesta") == pue0 + 1, "«Ponérmelo» no se contó")
  C_Item.EquipItemByName = ei
  ofrecer(97752)
  REVISA(n("ignorada") == ign0 + 1, "la que te pusiste se contó como ignorada")
  AlfaCharDB.qol = AlfaCharDB.qol or {}
  AlfaCharDB.qol.wearDeclined = AlfaCharDB.qol.wearDeclined or {}
  AlfaCharDB.qol.wearDeclined[97752] = true
  ofrecer(97753)
  REVISA(n("ignorada") == ign0 + 1, "la que dijiste «Esta no» se contó como ignorada")
  AlfaCharDB.qol.wearDeclined[97752] = nil
  MB.Oferta = of
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

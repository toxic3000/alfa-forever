-- Prueba de la 1.8.7 (C3, C4, C5, C7 y batería): el correo que vence.
--
-- Un buzón con 60 cartas, con objetos con precio: 4 vencen en menos de un día, 8 en menos de 3 y el resto en 20 a 30.
--   1. Al abrirlo, UN solo aviso (nada de más), que dice cuántas vencen en menos de un día y lo que valen.
--   2. Alfa apunta cuándo vence la primera de cada personaje; al entrar al juego avisa de ese buzón aunque no lo abras
--      (una vez al día, con el nombre del personaje y lo que lleva).
--   3. «Tomar todo» dice lo que valía lo que tomaste.
--   4. Todo esto sin errores, sin marcos nuevos y sin ningún mensaje a la casa de subastas.
PRUEBA_AREA("1.8.7 el correo que vence")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Co = NS_OF("Alfa_Comercio")
local Bz = Co.Buzon

local PRECIO = 1000
local cartas = {}
local function evento(ev) C_Timer.After(0, function() FIRE_EVENT(ev) end) end
GetInboxNumItems = function() return #cartas, #cartas end
GetInboxHeaderInfo = function(i)
  local c = cartas[i]
  if not c then return nil end
  return "icono", nil, c.remitente, "Asunto", c.dinero or 0, 0, c.dias, #c.objetos, false, false, false, true, false
end
GetInboxItem = function(i, a)
  local c = cartas[i]
  local o = c and c.objetos[a]
  if not o then return nil end
  return "Objeto " .. o[1], o[1], 134400, o[2], 1, true
end
HasInboxItem = function(i, a) local c = cartas[i] return c and c.objetos[a] ~= nil or false end
TakeInboxMoney = function() end
TakeInboxItem = function(i, a)
  local c = cartas[i]
  if not (c and c.objetos[a]) then return end
  table.remove(c.objetos, a)
  if #c.objetos == 0 and (c.dinero or 0) == 0 then table.remove(cartas, i) end
  evento("MAIL_INBOX_UPDATE")
end
C_Mail = { IsCommandPending = function() return false end, SetOpeningAll = function() end, HasInboxMoney = function() return false end }
C_Container = C_Container or {}
C_Container.CalculateTotalNumberOfFreeBagSlots = function() return 50 end
ATTACHMENTS_MAX_RECEIVE = 16
MailFrame = MailFrame or CreateFrame("Frame", "MailFrame", UIParent)

local mensajesSubasta = 0
C_AuctionHouse = C_AuctionHouse or {}
setmetatable(C_AuctionHouse, { __newindex = rawset })
for _, f in ipairs({ "QueryOwnedAuctions", "SendBrowseQuery", "SendSearchQuery", "PostItem", "PostCommodity", "ReplicateItems" }) do
  C_AuctionHouse[f] = function() mensajesSubasta = mensajesSubasta + 1 end
end

for i = 1, 60 do
  local dias = i <= 4 and 0.5 or (i <= 12 and 2 or 20 + (i % 10))
  cartas[i] = { remitente = "Amigo " .. i, dias = dias, objetos = { { 40000 + i, 1 + i % 3 } } }
  Co.Anotar(40000 + i, PRECIO, 5, 1, time())
end

local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
local marcos = 0
local crear = CreateFrame
CreateFrame = function(...) marcos = marcos + 1 return crear(...) end
local function con(id) local n, u = 0, nil for _, a in ipairs(avisos) do if a.id == id then n = n + 1 u = a end end return n, u end

PASO("al abrir el buzón, un solo aviso con lo que vale", function()
  avisos = {}
  FIRE_EVENT("MAIL_SHOW")
  FIRE_EVENT("MAIL_INBOX_UPDATE")
  TIEMPO(3)
  local n, a = con("comercio.buzonVence")
  REVISA(#avisos == 1 and n == 1, "salieron " .. #avisos .. " avisos al abrir el buzón (uno solo)")
  REVISA(a and a.texto:find("vale unos", 1, true), "el aviso no dice lo que valen: " .. tostring(a and a.texto))
  REVISA(a and a.texto:find("4 vencen en menos de un día", 1, true), "el aviso no cuenta las 4 que vencen hoy: " .. tostring(a and a.texto))
  REVISA(a and a.primero, "las que vencen hoy no van primero")
  local _, _, valor, hoy = Bz.Vencen()
  REVISA(hoy == 4 and valor > 0, "Vencen() no devuelve el valor ni las de hoy")
  print(string.format("KPI correo: avisos al abrir %d; dice el valor (%d) y las de hoy (%d)", #avisos, valor, hoy))
end)

PASO("sin marcos de más ni mensajes a la subasta", function()
  REVISA(marcos == 0, marcos .. " marcos nuevos con el buzón abierto")
  REVISA(mensajesSubasta == 0, mensajesSubasta .. " mensajes a la subasta por mirar el correo")
end)

PASO("Alfa apunta el buzón y avisa al entrar, una vez al día", function()
  local d = Co.Datos()
  local fila = d.buzones and d.buzones[Co.ClavePersonaje()]
  REVISA(fila and fila.n == 60 and fila.vence and fila.vence - time() < 0.6 * 86400, "no anotó cuándo vence la primera")
  -- Otro personaje tuyo, con una que vence mañana.
  d.buzones["Otro-Reino"] = { vence = time() + 0.8 * 86400, n = 3, valor = 54321, nombre = "Otro" }
  avisos = {}
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(35)
  local n, a = con("comercio.buzonVenceEntrar")
  REVISA(n == 1, "avisó " .. n .. " veces al entrar (una)")
  -- (la más cercana es la de este personaje, de hace un momento: vence en menos de 12 h)
  REVISA(a and a.texto:find("tu buzón", 1, true), "debía avisar primero del buzón que vence antes: " .. tostring(a and a.texto))
  REVISA(Bz.AvisarAlEntrar() == false, "avisó otra vez el mismo día")
  d.buzones[Co.ClavePersonaje()] = nil
  avisos = {}
  d.buzones["Otro-Reino"].avisado = nil
  REVISA(Bz.AvisarAlEntrar() == true, "no avisó del buzón de otro personaje")
  local _, b = con("comercio.buzonVenceEntrar")
  REVISA(b and b.texto:find("buzón de Otro", 1, true) and b.texto:find("vale unos", 1, true), "debía nombrar a Otro y lo que lleva: " .. tostring(b and b.texto))
  d.buzones["Otro-Reino"] = nil
end)

PASO("Tomar todo dice lo que valía", function()
  avisos = {}
  Bz.Tomar()
  for _ = 1, 400 do if not Bz.Tomando() then break end RUN_TIMERS(1) end
  local u = Bz.ultimo
  REVISA(u and u.objetos > 0, "Tomar todo no tomó nada")
  REVISA(u and u.valor and u.valor >= PRECIO, "el resumen no trae el valor: " .. tostring(u and u.valor))
  REVISA(u and u.texto:find("Lo que tomaste vale unos", 1, true), "el resumen no lo dice: " .. tostring(u and u.texto))
  print("KPI correo: Tomar todo -> " .. tostring(u and u.texto))
end)

PASO("el ratón sigue siendo del jugador", function() K.Aviso, CreateFrame = avisoReal, crear TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

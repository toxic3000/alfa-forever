-- Prueba de la 1.9.4: las preguntas calladas al juego (punto 9) y lo de la 1.9.3 que falta ver.
--
-- El banco no sabe qué contesta Forever: aquí se le hace contestar de las dos formas (legible y en secreto) y se revisa
-- que Alfa lo anote bien, sin errores, sin avisos y sin guardar nombres.
-- Con el código de antes no existe N.Sondas194 (falla).
PRUEBA_AREA("1.9.4 preguntas calladas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local So = N.Sondas194
if not REVISA(type(So) == "table", "no existe N.Sondas194") then return PRUEBA_FIN() end

local pelea = false
local vida, forma, usable = 800, 1, {}
local fijo = {}
local function poner(n, v) fijo[#fijo + 1] = { n, rawget(_G, n) } _G[n] = v end
poner("InCombatLockdown", function() return pelea end)
poner("UnitHealth", function() return vida end)
poner("UnitHealthMax", function() return 1000 end)
poner("UnitClass", function() return "Guerrero", "WARRIOR", 1 end)
poner("IsPlayerSpell", function() return true end)
poner("C_ActionBar", { GetBonusBarOffset = function() return forma end })
local esp = {}
for k, v in pairs(C_Spell or {}) do esp[k] = v end
esp.IsSpellUsable = function(id) local u = usable[id] if type(u) == "table" then return u[1], u[2] end return u end
poner("C_Spell", esp)
-- las curvas del juego: con la vida en secreto, lo que dan también lo es
poner("C_CurveUtil", { CreateCurve = function() return { AddPoint = function(c, x, y) c[#c + 1] = { x, y } end } end })
poner("UnitHealthPercent", function(_, _, c)
  local f = issecretvalue(vida) and 0.5 or vida / 1000
  if c then f = 0.25 + f * 0.005 end
  return issecretvalue(vida) and SECRETO(f) or f
end)

local avisosAntes = N.Uso.Datos().p.avisos and N.Uso.Datos().p.avisos.n or 0
local function empezar() pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO(So.ESPERA + 1) end
local function acabar() pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(So.ESPERA + 1) end
local function punto(id) for _, p in ipairs(N.PuntosPorProbar()) do if p.id == id then return p end end end
local function limpiar()
  AlfaNucleoDB.sondas.s194 = nil
  for _, id in ipairs({ "nucleo.vida", "nucleo.curva", "nucleo.actitud", "nucleo.pideGrupo", "nucleo.quintaBolsa", "nucleo.tanda193" }) do N.Probado(id, nil) end
end
limpiar()

PASO("la vida se lee fuera y llega en secreto en pelea", function()
  usable = { [6572] = false, [355] = false, [6552] = { false, true }, [1680] = true, [20252] = SECRETO(true) }
  for _ = 1, 5 do
    vida = 800 acabar()
    vida = SECRETO(300) empezar()
  end
  vida = 800 acabar()
  local v = So.Datos().vida
  REVISA(v.fuera.UnitHealth.l == 6 and v.pelea.UnitHealth.s == 5 and not v.pelea.UnitHealth.l, "la vida no quedó anotada")
  REVISA(v.pelea.UnitHealthMax.l == 5 and v.pelea.UnitHealthPercent.s == 5, "el máximo o el porcentaje no quedaron anotados")
  N.RevisarPorProbar()
  local p = punto("nucleo.vida")
  REVISA(p and p.estado == "no" and p.detalle:find("6 de 6") and p.detalle:find("0 de 5"), "/alfa confirmar dice: " .. tostring(p and p.detalle))
end)

PASO("la actitud: de batalla, las de otra actitud dicen lo que el juego contestó", function()
  local t = So.Datos().actitud
  REVISA(t.forma.l == 5, "la actitud se leyó " .. tostring(t.forma.l) .. " de 5")
  REVISA(not t.h["7384"] and not t.h["100"], "contó como de otra actitud una de la que llevas")
  REVISA(t.otra.si == 5 and t.otra.ira == 5 and t.otra.no == 10 and t.otra.s == 5,
    ("sí %s, ira %s, no %s, secreto %s"):format(tostring(t.otra.si), tostring(t.otra.ira), tostring(t.otra.no), tostring(t.otra.s)))
  REVISA(punto("nucleo.actitud").estado == "si", "/alfa confirmar no se enteró de la actitud")
end)

PASO("la curva: el banco puede aceptar el secreto, ignorarlo o tronar", function()
  local c = So.Datos().curva
  print("MEDIDA CURVA", c.a, c.i, c.e, c.n, c.l)
  REVISA((c.l or 0) >= 5, "con la vida legible, la textura no tomó la opacidad de la curva")
  REVISA((c.a or 0) + (c.i or 0) + (c.e or 0) == 5, "las cinco peleas en secreto no quedaron anotadas")
  So.Datos().curva = { a = 5 }
  N.RevisarPorProbar()
  REVISA(punto("nucleo.curva").estado == "si", "aceptada cinco veces no se marcó")
end)

PASO("sin esas funciones en el juego: «sin respuesta» y ningún error", function()
  limpiar()
  local a, b, c = UnitHealthPercent, C_ActionBar, C_Spell
  UnitHealthPercent, C_ActionBar, C_Spell = nil, nil, nil
  for _ = 1, 5 do empezar() acabar() end
  local s = So.Datos()
  REVISA(s.vida.pelea.UnitHealthPercent.n == 5, "una función que no existe no quedó como «sin respuesta»")
  UnitHealthPercent, C_ActionBar, C_Spell = a, b, c
  N.RevisarPorProbar()
  REVISA(punto("nucleo.vida").estado == "si", "con la vida legible en pelea, dice " .. tostring(punto("nucleo.vida").estado))
end)

PASO("el chat: cuenta por canal quién pide mazmorra, sin nombres ni textos", function()
  limpiar()
  local function dice(texto, tipo, nombre) FIRE_EVENT("CHAT_MSG_CHANNEL", texto, "Korgan-Reino", "", "x", "Korgan", "", tipo, 1, nombre) end
  for _, t in ipairs({ "LF2M SM lib need heal", "busco grupo para Zul'Farrak", "LFM Uldaman tanque", "lfg rfd dps 38", "Faltan 2 para Monasterio Escarlata" }) do dice(t, 26, "BuscarGrupo") end
  for _, t in ipairs({ "WTS [Lingote de hierro] 20s", "¿dónde está el banco?", "busco herrero", "gracias por la mazmorra" }) do dice(t, 1, "General - Arathi") end
  dice("LFM SM", 0, "secretodeKorgan")
  dice(SECRETO("LFM SM"), 1, "General - Arathi")
  local c = So.Datos().chat
  REVISA(c.c.BuscarGrupo and c.c.BuscarGrupo.g == 5, "de 5 que pedían mazmorra contó " .. tostring(c.c.BuscarGrupo and c.c.BuscarGrupo.g))
  REVISA(c.c.General and c.c.General.m == 4 and not c.c.General.g, "en General contó de más")
  REVISA(c.c.propio and c.c.propio.g == 1 and c.s == 1, "el canal propio o el mensaje en secreto no se contaron")
  local function buscar(t) for k, v in pairs(t) do
    if tostring(k):find("organ") or (type(v) == "string" and (v:find("organ") or v:find("SM"))) then return true end
    if type(v) == "table" and buscar(v) then return true end end end
  REVISA(not buscar(So.Datos()), "se guardó un nombre o un mensaje")
  for i = 1, 30 do dice("hola", 1, "Canal" .. i) end
  local n = 0
  for _ in pairs(c.c) do n = n + 1 end
  REVISA(n <= So.CANALES + 1, "guarda " .. n .. " canales")
  N.RevisarPorProbar()
  REVISA(punto("nucleo.pideGrupo").estado == "si", "/alfa confirmar no se enteró del chat")
end)

PASO("la quinta bolsa: solo contesta si llevas una normal puesta", function()
  local casillas, subclase = 0, 11
  local cont, item = {}, {}
  for k, v in pairs(C_Container or {}) do cont[k] = v end
  for k, v in pairs(C_Item or {}) do item[k] = v end
  cont.GetContainerNumSlots = function(b) return b == 5 and casillas or 16 end
  cont.ContainerIDToInventoryID = function(b) return 30 + b end
  item.GetItemInfoInstant = function(id) return id, "", "", "INVTYPE_BAG", 1, 1, subclase end
  poner("C_Container", cont) poner("C_Item", item) poner("GetInventoryItemID", function() return 4500 end)
  REVISA(So.Bolsa() == "vacia", "vacía salió " .. tostring(So.Bolsa()))
  casillas = 16
  REVISA(So.Bolsa() == "componentes", "de componentes salió " .. tostring(So.Bolsa()))
  N.RevisarPorProbar()
  REVISA(N.FaltaProbar("nucleo.quintaBolsa"), "con una de componentes no se sabe, y Alfa dijo que sí")
  subclase = 0
  N.RevisarPorProbar()
  REVISA(So.Bolsa() == "normal" and punto("nucleo.quintaBolsa").estado == "si", "con una normal puesta no se marcó")
end)

PASO("lo de la 1.9.3 se marca jugando: la tanda al acabar una, la meta y el peligro al verlos guardados", function()
  N.Datos("medidas").versiones = nil
  N.RevisarPorProbar()
  REVISA(N.FaltaProbar("nucleo.tanda193"), "sin ninguna tanda ya estaba marcada")
  N.MedidaVersion.Sumar("te") N.MedidaVersion.Sumar("ta")
  N.RevisarPorProbar()
  REVISA(punto("nucleo.tanda193").estado == "si", "acabar una tanda no la marcó")
  local R = N.DatosPersonaje("rutas")
  local meta, peligro = R.tandaMeta, R.paratiPeligro
  for _, id in ipairs({ "nucleo.tramos193", "nucleo.peligro193" }) do N.Probado(id, nil) end
  R.tandaMeta, R.paratiPeligro = nil, nil
  N.RevisarPorProbar()
  REVISA(N.FaltaProbar("nucleo.tramos193") and N.FaltaProbar("nucleo.peligro193"), "sin meta ni peligro elegido ya estaban marcados")
  R.tandaMeta, R.paratiPeligro = { desde = 39, hasta = 41 }, "arriesgado"
  N.RevisarPorProbar()
  REVISA(punto("nucleo.tramos193").estado == "si" and punto("nucleo.tramos193").detalle:find("39 al 41"), "la meta no se marcó")
  REVISA(punto("nucleo.peligro193").estado == "si", "el peligro elegido no se marcó")
  R.tandaMeta, R.paratiPeligro = meta, peligro
  local g = NS_OF("Alfa_Rutas").Confirmar.DeVersion()
  for _, p in ipairs(g.toca) do REVISA(not p.id:find("193$"), "le pide algo a la vista: " .. p.id) end
end)

PASO("sin ruido: tope por sesión y ningún aviso", function()
  limpiar()
  for _ = 1, So.TOPE + 5 do So.Mirar("fuera") end
  local t = So.Datos().vida.fuera.UnitHealth
  REVISA((t.l or 0) <= So.TOPE, "miró " .. tostring(t.l) .. " veces")
  local a = N.Uso.Datos().p.avisos and N.Uso.Datos().p.avisos.n or 0
  REVISA(a == avisosAntes, "salieron avisos")
end)

for i = #fijo, 1, -1 do _G[fijo[i][1]] = fijo[i][2] end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

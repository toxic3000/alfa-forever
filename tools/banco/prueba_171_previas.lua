-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.1: el plan con las misiones que te faltan para llegar a otra (src/Alfa_Rutas/Previas.lua).
--
-- Toxic, 11/12, jugando con un compañero: «queríamos hacer una misión y no me dejaba compartirla porque yo no tenía ese
-- tramo de misiones. Que me diga qué misiones hacer, que yo las haga y que lleve el tracking de todo eso, que se genere
-- como un plan de eso que necesito para llegar a esas misiones».
-- Antes Alfa te ofrecía «Pedírselas» con misiones que el juego no te iba a dejar tomar, y no decía cuáles te faltan.
-- El caso (Tierras Altas de Arathi, misiones de verdad): 651 -> 652 -> 653.
PRUEBA_AREA("1.7.1 previas")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local UNO, DOS, TRES, LIBRE = 651, 652, 653, 690 -- LIBRE: sin nada antes
T.TITULOS[UNO], T.TITULOS[DOS], T.TITULOS[TRES], T.TITULOS[LIBRE] = "Piedras de atadura", "Romper la piedra angular", "Los aliados de Myzrael", "La carta de Malin"
-- (una entregada se queda entregada: cada escena, con su cadena; todas de tu nivel y de la Alianza)
-- (1.7.2: las de antes de KURZEN y NAGA, 533 y 581, solo las da la Horda, y Alfa ya lo sabe: estas sí son de la Alianza)
local TROLL, KURZEN, NAGA, VUELTA = { 207, 205, 206 }, { 1396, 1421, 1398 }, { 536, 559, 560 }, { 606, 607, 609 }
for nombre, c in pairs({ Troll = TROLL, Kurzen = KURZEN, Naga = NAGA, Vuelta = VUELTA }) do for i, q in ipairs(c) do T.TITULOS[q] = nombre .. " " .. i end end
local RECARGA = BANCO_FASE_RECARGA
T.hechas[642] = true -- («La princesa atrapada», la que va antes de las tres)
if RECARGA == 2 then T.hechas[VUELTA[1]] = true end
T.Poner({ 1275, 303 })
local N = T.Entrar()
local Ru, K = T.Ru, T.K
local G, Rs, M, Pl, D = Ru.Guia, Ru.Rastreador, Ru, Ru.Planes, Ru.Disp
local V = N.Viaje
Rs.Mostrar()
dofile("tools/banco/recuadro170.lua")
local C = R170C
local pintar, dice, lineas, sano = C.pintar, C.dice, C.lineas, C.sano
local Pv = M.Previas
REVISA(Pv ~= nil, "no existe Rutas/Previas.lua: Alfa no sabe decir qué misiones te faltan")

-- Ana, en tu grupo y con Alfa: lo que lleva
local deAna = {}
local enGrupo = false
local un, ue = UnitName, UnitExists
IsInGroup = function() return enGrupo end
IsInRaid = function() return false end
UnitExists = function(u) if u == "party1" then return enGrupo end return ue(u) end
UnitName = function(u) if u == "party1" then return "Ana" end return un(u) end
UnitFullName = UnitName
Ambiguate = function(s) return s end
local pedido = {}
C_ChatInfo.SendAddonMessage = function(_, texto, canal) pedido[#pedido + 1] = texto return true end
AlfaGrupo.Miembros = function() return enGrupo and { { name = "Ana", quests = deAna } } or {} end
AlfaGrupo.Progreso = function() return {} end
local function ana(...) deAna = {} for _, q in ipairs({ ... }) do deAna[q] = { { 1, 5 } } end enGrupo = true end

local avisos = {}
local avisoDeVerdad = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoDeVerdad(o) end
local function aviso(trozo)
  for i = #avisos, 1, -1 do if (tostring(avisos[i].titulo) .. " " .. tostring(avisos[i].texto)):find(trozo, 1, true) then return avisos[i] end end
end
local function dichos() local t = {} for i, o in ipairs(avisos) do t[i] = tostring(o.titulo) .. ": " .. tostring(o.texto) end return table.concat(t, " || ") end
local function luego() RUN_TIMERS(3) T.Correr() pintar() end
local function cab()
  local out = {}
  for _, x in ipairs(T.Textos(Rs.Piezas().cab)) do out[#out + 1] = x.t end
  return table.concat(out, " | ")
end
local function tarjeta() -- la sugerencia del recuadro
  local b = Rs.Piezas().aviso
  return b:IsVisible() and (b.Titulo:GetText() or "") or nil, b
end
local function plan() return Pl.Activo() end
local function titulos(pl) local t = {} for i, m in ipairs(pl and pl.metas or {}) do t[i] = Pl.Titulo(m) end return table.concat(t, " > ") end
local function idGuia() local a = G.Actual() return a and a.id end
local function enFila(texto) -- cuántas veces sale en el recuadro
  local n = 0
  for _, x in ipairs(C.cuerpo()) do if x.t:find(texto, 1, true) and not x.t:find("^Luego") then n = n + 1 end end
  return n
end

if RECARGA == 2 then
  PASO("tras /reload: el plan sigue donde iba, con lo que hiciste mientras tanto", function()
    luego()
    local pl = plan()
    if not REVISA(pl and pl.mision == VUELTA[3], "el plan se perdió") then return end
    local n, total = Pl.Avance(pl)
    REVISA(n == 1 and total == 3, "no cuenta la que entregaste: " .. n .. " de " .. total)
    REVISA(idGuia() == "mis-rutas/desbloquear", "su guía ya no está: " .. tostring(idGuia()))
    REVISA(cab():find("1 de 3 metas", 1, true), "la cabecera no lleva la cuenta: " .. cab())
  end)
  PRUEBA_FIN()
  return
end

PASO("no te ofrece pedirle una que el juego no te va a dejar tomar; dice qué te falta", function()
  ana(TRES)
  local RG = M.RutaGrupo
  for _, c in ipairs(RG.QueLleva()) do for _, q in ipairs(c.ids) do REVISA(q ~= TRES, "ofrece pedirle a Ana la 653, que pide dos antes") end end
  luego()
  local t = tarjeta()
  REVISA(t and t:find("Ana", 1, true) and t:find("Los aliados de Myzrael", 1, true), "el recuadro no dice que aún no la puedes tomar: " .. tostring(t))
  REVISA(not (t and t:find("que tú no tienes", 1, true)), "sigue ofreciendo pedírsela: " .. tostring(t))
  sano("con lo que te falta", true)
  T.Foto("171-previas-sugerencia")
end)

PASO("si lleva varias así, eliges cuál", function()
  ana(TRES, TROLL[3])
  luego()
  local t, b = tarjeta()
  if not REVISA(t and t:find("Ana lleva 2 misiones que aún no puedes tomar", 1, true), "no las junta: " .. tostring(t)) then return end
  sano("con varias", true)
  local op, elegir
  local menu = K.Menu
  K.Menu = function(_, o, _, fn) op, elegir = o, fn end
  FIRE(b.Uno, "OnClick", "LeftButton")
  K.Menu = menu
  REVISA(op and #op == 2 and op[1].texto:find("faltan 2 antes", 1, true), "el menú no dice cuántas pide cada una: " .. tostring(op and op[1] and op[1].texto))
end)

PASO("una que sí puedes tomar, como siempre", function()
  ana(LIBRE)
  luego()
  local t, b = tarjeta()
  REVISA(t and t:find("lleva 1 misión que tú no tienes", 1, true), "no ofrece la que sí puedes tomar: " .. tostring(t))
  REVISA(b.Uno:IsVisible() and b.Uno.alfaTexto == "Pedírselas" or T.Dice(b, "Pedírselas"), "sin «Pedírselas»")
end)

PASO("en Mis misiones: lo que lleva tu grupo, con lo que te falta", function()
  ana(LIBRE, TRES)
  N.Abrir("rutas")
  RUN_TIMERS(3)
  local ui = M.PaginaUI
  local g = ui and ui.grupo
  if not REVISA(g and g:IsVisible(), "la página no dice lo que lleva tu grupo") then return end
  REVISA(T.Dice(g, "La carta de Malin") and T.Dice(g, "Ana la lleva. Ya la puedes tomar."), "no está la que sí puedes tomar")
  REVISA(T.Dice(g, "Los aliados de Myzrael") and T.Dice(g, "Te faltan 2 misiones antes."), "no está la que pide otras")
  T.Foto("171-grupo-pagina", N.VentanaMarco and N.VentanaMarco() or rawget(_G, "AlfaVentana") or g)
  enGrupo = false
  N.RehacerPagina(N.PaginaActual and N.PaginaActual() or nil)
  M.Rehacer()
  RUN_TIMERS(2)
  REVISA(not g:IsVisible(), "sin grupo se quedó la sección")
end)

PASO("el juego no te deja tomarla: Alfa dice cuáles te faltan, una vez", function()
  ana(TRES)
  ERR_QUEST_PUSH_PREREQUISITE_TO_RECIPIENT_S = '%s no pudo compartir la misión "%s". Primero debes completar todas las misiones requeridas.'
  avisos = {}
  local linea = 'Ana no pudo compartir la misión "Los aliados de Myzrael". Primero debes completar todas las misiones requeridas.'
  FIRE_EVENT("CHAT_MSG_SYSTEM", linea)
  FIRE_EVENT("UI_ERROR_MESSAGE", 1, linea)
  luego()
  local a = aviso("Te faltan 2 misiones para")
  if not REVISA(a, "el juego no te dejó y Alfa no dice cuáles te faltan: " .. dichos()) then return end
  REVISA(a.texto:find("Piedras de atadura", 1, true) and a.texto:find("Romper la piedra angular", 1, true), "no las nombra: " .. tostring(a.texto))
  REVISA(a.accion and a.accion.texto == "Hacer lo que falta", "no ofrece hacerlas")
  local n = 0
  for _, o in ipairs(avisos) do if o.titulo == a.titulo then n = n + 1 end end
  REVISA(n == 1, "lo dijo " .. n .. " veces")
  luego()
  REVISA(not (tarjeta() or ""):find("Myzrael", 1, true), "el recuadro repite lo que acaba de decir el aviso")
end)

PASO("sin Alfa tu compañero: la encuentra por lo que el juego sabe de esa persona", function()
  deAna = {}
  local iu = C_QuestLog.IsUnitOnQuest
  C_QuestLog.IsUnitOnQuest = function(u, q) return u == "party1" and q == TRES end
  local decir
  local antes = M.Aviso
  M.Aviso = function(t, x, o) if tostring(t):find("Te faltan", 1, true) then decir = t end return antes(t, x, o) end
  -- (como recién entrado: aún no lo ha dicho)
  if Pv.Olvidar then Pv.Olvidar() end
  FIRE_EVENT("CHAT_MSG_SYSTEM", 'Ana no pudo compartir la misión "Los aliados de Myzrael". Primero debes completar todas las misiones requeridas.')
  luego() luego()
  M.Aviso = antes
  C_QuestLog.IsUnitOnQuest = iu
  REVISA(decir, "sin su lista, no supo cuál es")
end)

PASO("«Hacer lo que falta»: un plan con las tres, en orden, y su guía", function()
  ana(TRES)
  avisos = {}
  local ok = Pv and Pv.Plan(TRES)
  luego()
  local pl = plan()
  if not REVISA(ok and pl, "no armó el plan") then return end
  REVISA(pl.nombre:find("Los aliados de Myzrael", 1, true) and pl.nombre:find("Llegar a", 1, true), "el plan se llama " .. tostring(pl.nombre))
  REVISA(titulos(pl):find("Piedras de atadura.*>.*Romper la piedra angular.*>.*Los aliados de Myzrael"), "sus metas no van en orden: " .. titulos(pl))
  REVISA(titulos(pl):find("Hacer", 1, true), "las metas no dicen qué hacer: " .. titulos(pl))
  REVISA(idGuia() == "mis-rutas/desbloquear", "no abrió su guía: " .. tostring(idGuia()))
  REVISA(V.DestinoActual() ~= nil, "la flecha no va a la primera")
  local en = 0
  for _, o in ipairs(avisos) do if tostring(o.titulo):find("en marcha", 1, true) then en = en + 1 end end
  -- 1.9.1 (36): con el recuadro a la vista, que ya enseña el plan, no hay aviso de tu propio clic; escondido, uno.
  REVISA(M.Lineas.ALaVista(), "el recuadro no quedó a la vista")
  REVISA(en == 0, "con el recuadro a la vista, avisos al empezar: " .. en .. ": " .. dichos())
  local vista, n = M.Lineas.ALaVista, #avisos
  M.Lineas.ALaVista = function() return false end
  M.Confirma("Plan en marcha: prueba", "x")
  M.Lineas.ALaVista = vista
  REVISA(#avisos == n + 1, "con el recuadro escondido no lo dijo")
end)

PASO("el recuadro es ese plan: su nombre, su cuenta y cada misión una vez", function()
  REVISA(cab():find("Llegar a", 1, true), "la cabecera no dice el plan: " .. cab())
  REVISA(cab():find("0 de 3 metas", 1, true), "la cabecera no lleva la cuenta: " .. cab())
  REVISA(not Rs.Piezas().plan:IsVisible(), "el plan sale otra vez abajo: " .. lineas())
  REVISA(enFila("Piedras de atadura") <= 1, "la misión sale dos veces: " .. lineas())
  sano("con el plan")
  T.Foto("171-previas")
  local n = 0
  for _, it in ipairs(M.EnCurso.Lista()) do if tostring(it.nombre):find("Myzrael", 1, true) then n = n + 1 end end
  REVISA(n == 1, "en Planes sale " .. n .. " veces")
end)

PASO("al hacerlas, la cuenta sube sola y sigue la siguiente", function()
  T.Tomar(UNO) luego()
  REVISA(cab():find("0 de 3", 1, true), "tomarla no es hacerla: " .. cab())
  T.Terminar(UNO) luego()
  T.Entregar(UNO) luego()
  REVISA(cab():find("1 de 3 metas", 1, true), "entregaste la primera y la cuenta no subió: " .. cab())
  REVISA(aviso("Meta cumplida (1 de 3)"), "no dijo que la cumpliste: " .. dichos())
  REVISA(dice("Romper la piedra angular"), "el recuadro no pasó a la segunda: " .. lineas())
  sano("en la segunda")
end)

PASO("al quedar solo ella: ya la puedes tomar, y se la pides de un clic", function()
  avisos = {}
  T.Tomar(DOS) luego()
  T.Terminar(DOS) luego()
  T.Entregar(DOS) luego()
  local a = aviso("Ya puedes tomar")
  if not REVISA(a and a.titulo:find("Los aliados de Myzrael", 1, true), "no avisó que ya la puedes tomar: " .. dichos()) then return end
  REVISA(a.texto:find("Ana", 1, true) and a.accion and a.accion.texto == "Pedírsela", "Ana la lleva y no ofrece pedírsela: " .. tostring(a.texto))
  pedido = {}
  if a.accion then K.Llamar(a.accion.alClic) end
  local bien = false
  for _, t in ipairs(pedido) do if t:find("^3P|Ana|653") then bien = true end end
  REVISA(bien, "no se la pidió: " .. table.concat(pedido, " "))
end)

PASO("y al entregarla, el plan termina y vuelves a lo que llevabas, con un solo aviso", function()
  avisos = {}
  T.Tomar(TRES) luego()
  REVISA(cab():find("2 de 3", 1, true), "la cuenta no va en 2 de 3: " .. cab())
  T.Terminar(TRES) luego()
  T.Entregar(TRES) luego()
  RUN_TIMERS(5) luego()
  REVISA(aviso("¡Terminaste Llegar a"), "no dijo que terminaste: " .. dichos())
  REVISA(not aviso("¡Ya la desbloqueaste!"), "dos avisos por lo mismo: " .. dichos())
  REVISA(not Rs.Piezas().plan:IsVisible(), "el plan cumplido sigue en el recuadro")
end)

PASO("dejarlo quita el plan y su guía, y «Deshacer» los regresa", function()
  local pl = Pv and Pv.Plan(TROLL[3])
  luego()
  if not REVISA(pl and plan(), "no se armó") then return end
  M.EnCurso.Quitar({ tipo = "plan", id = pl.id, nombre = pl.nombre })
  luego()
  REVISA(plan() == nil and idGuia() ~= "mis-rutas/desbloquear", "quedó algo: " .. tostring(idGuia()))
  M.EnCurso.Deshacer()
  luego()
  REVISA(plan() and plan().id == pl.id and idGuia() == "mis-rutas/desbloquear", "«Deshacer» no regresó los dos: " .. tostring(idGuia()))
  M.EnCurso.Quitar({ tipo = "guia", id = "mis-rutas/desbloquear", nombre = pl.nombre })
  luego()
  REVISA(plan() == nil, "quitaste la guía y el plan se quedó en el recuadro")
end)

PASO("tu otro plan vuelve al terminar", function()
  local otro = Pl.Nuevo("Mi montura", { { tipo = "oro", cobre = 900000000 } })
  Pl.Seguir(otro.id)
  local pl = Pv and Pv.Plan(KURZEN[3])
  luego()
  if not REVISA(pl and plan() and plan().id == pl.id, "no sigue el plan nuevo") then return end
  for _, q in ipairs(KURZEN) do T.Tomar(q, true) T.Entregar(q) end
  luego() RUN_TIMERS(5) luego()
  REVISA(plan() and plan().id == otro.id, "no volvió a tu plan de antes: " .. tostring(plan() and plan().nombre))
  Pl.Dejar()
end)

PASO("si te falta nivel, el plan lo dice donde toca", function()
  local nivel = T.nivel
  local pide = AlfaDatos.Mision(TROLL[1]).min
  T.nivel = pide - 1
  D.Olvidar()
  local pl = Pv and Pv.Plan(TROLL[3])
  luego()
  REVISA(pl and titulos(pl):find("^Llegar a nivel " .. pide .. " > .*Troll 1"), "el nivel no va antes de la que lo pide: " .. titulos(pl))
  T.nivel = nivel
  D.Olvidar()
  if pl then M.EnCurso.Quitar({ tipo = "plan", id = pl.id, nombre = pl.nombre }) end
  luego()
end)

PASO("una que no es para ti lo dice y no arma nada", function()
  local de
  AlfaDatos.Cada("misiones", function(q) if D.Faltan(q) == "no" and not T.hechas[q] then de = q return true end end)
  avisos = {}
  local antes = plan()
  REVISA(Pv and Pv.Plan(de) == false, "armó un plan imposible")
  luego()
  REVISA(plan() == antes and aviso("no se puede tomar"), "no dijo por qué: " .. dichos())
end)

PASO("en la pelea, nada se mete", function()
  ana(NAGA[3])
  if Pv and Pv.Olvidar then Pv.Olvidar() end
  avisos = {}
  FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true
  FIRE_EVENT("CHAT_MSG_SYSTEM", 'Ana no pudo compartir la misión "Naga 3". Primero debes completar todas las misiones requeridas.')
  RUN_TIMERS(3) pintar()
  REVISA(not aviso("Te faltan"), "avisó en la pelea")
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED")
  luego()
  REVISA(aviso("Te faltan 2 misiones para"), "al terminar la pelea no lo dijo: " .. dichos())
end)

PASO("para la vuelta: el plan armado", function()
  Pv.Plan(VUELTA[3])
  luego()
  REVISA(plan() and plan().mision == VUELTA[3], "no quedó armado")
end)

PRUEBA_FIN()

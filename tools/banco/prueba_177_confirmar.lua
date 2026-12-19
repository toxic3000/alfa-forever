-- Prueba de la 1.7.7 (mejora 18 y el bug de las barras): /alfa confirmar de la 1.7.7, sin pasar de cinco, y la sonda
-- de las barras de acción.
--
-- Toxic tenía 11 puntos de la 1.7.0–1.7.2 (3 sí, 2 no, 6 sin ver). Lo nuevo de esta versión no cabía: los de antes que
-- nadie provoca jugando ocupaban los cinco lugares. Y el 13/12: «a veces se bugean las barras de acción y no funcionan
-- igual». Alfa no pagina ni liga las barras del juego; lo que solo se ve en su juego se anota sin tocar nada.
--   1. Con su lista de antes y los cinco puntos nuevos, a la vista van los cinco nuevos; lo de antes sin ver, a «se
--      marca jugando». Lo de antes que ya se vio sigue con su sí o su no.
--   2. Nunca más de cinco a la vista, aunque se registren siete nuevos.
--   3. Las sondas nuevas son calladas o solas: no ocupan ninguno de los cinco.
--   4. La barra: al cambiar de actitud la página cambia bien y se cuenta; si el juego no la cambia (contaminada en
--      pelea), se anota con su contexto, en /alfa errores una vez y en «Tus barras de acción» con un «no».
--   5. Una tecla de tus barras que al empezar una pelea hace otra cosa (prestada y sin soltar) se anota.
--   6. Ninguna sonda escribe en el juego (ni atributos, ni teclas).
PRUEBA_AREA("1.7.7 confirmar")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Cf = Ru.Confirmar
local Sb = N.SondaBarras
local format = string.format
if not REVISA(Sb and Sb.Revisar, "no hay sonda de las barras (N.SondaBarras)") then return PRUEBA_FIN() end
if not REVISA(N.POR_PROBAR_DE_ANTES, "Confirmar.lua no sabe qué puntos son de antes de la 1.7.7") then return PRUEBA_FIN() end

-- Lo que guardó su juego el 13/12: 3 sí y 2 no de antes; los demás, sin ver.
-- 1.9.0: los puntos de la 1.9.0 (Confirmar190) ya están vistos: esta escena solo habla de los suyos.
local function sin190(pv)
  for _, lista in ipairs({ N.Confirmar190 and N.Confirmar190.CINCO or {}, N.Confirmar190 and N.Confirmar190.POR_JUGAR or {} }) do
    for _, p in ipairs(lista) do pv[p.id] = { e = "si", t = 1, v = "1.9.0" } end
  end
  return pv
end
local function comoEstaba()
  N.Datos("confirmar").pv = sin190({
    ["comercio.comision"] = { e = "si", t = 1, v = "1.7.1", d = "Comisión de 5.0 %." },
    ["rutas.tranvia"] = { e = "si", t = 1, v = "1.7.0" },
    ["ruido.cuadro"] = { e = "si", t = 1, v = "1.7.2" },
    ["ligera.fondo"] = { e = "no", t = 1, v = "1.7.1", d = "16.5 ms" },
    ["manada.gruposJuego"] = { e = "no", t = 1, v = "1.7.0" },
  })
end
local NUEVOS = { "recuadro.botones", "chat.pestanas", "curacion.tonos", "social.pidesela", "integrar.libre" }
local function registrarNuevos(lista)
  for i, id in ipairs(lista) do
    N.PorProbar({ id = id, modulo = "prueba177", orden = 10 + i, minutos = 2, titulo = "Nuevo " .. i, paso = "Haz algo " .. i,
      hecho = function() return nil end })
  end
end
local function ids(t) local l = {} for _, p in ipairs(t) do l[#l + 1] = p.id end return table.concat(l, ", ") end

PASO("a la vista van los cinco de esta versión; lo de antes sin ver se marca jugando", function()
  comoEstaba()
  registrarNuevos(NUEVOS)
  local g = Cf.DeVersion()
  print("  a la vista: " .. ids(g.toca))
  print("  se marcan jugando: " .. ids(g.solas))
  print(format("  KPI 18: %d a la vista, %d de la 1.7.7", #g.toca, #g.toca))
  REVISA(#g.toca == 5, "a la vista van " .. #g.toca .. " (deben ser los cinco nuevos)")
  local nuevo = {}
  for _, id in ipairs(NUEVOS) do nuevo[id] = true end
  for _, p in ipairs(g.toca) do REVISA(nuevo[p.id], "a la vista va uno de antes: " .. p.id) end
  for _, p in ipairs(g.luego) do REVISA(not N.POR_PROBAR_DE_ANTES[p.id] or p.ojo, "uno de antes espera turno en vez de marcarse jugando: " .. p.id) end
  local vistos = 0
  for _, p in ipairs(g.vistas) do if N.POR_PROBAR_DE_ANTES[p.id] then vistos = vistos + 1 end end
  REVISA(vistos >= 4, "lo de antes que ya se vio perdió su sí o su no (" .. vistos .. ")")
end)

PASO("nunca más de cinco a la vista", function()
  registrarNuevos({ "extra.a", "extra.b" })
  local g = Cf.DeVersion()
  REVISA(#g.toca <= 5, "a la vista van " .. #g.toca)
  REVISA(#g.luego >= 2, "lo que no cabe no espera su turno (" .. #g.luego .. ")")
end)

PASO("las sondas nuevas no ocupan lugar", function()
  local g = Cf.DeVersion()
  for _, grupo in ipairs({ g.toca, g.luego }) do
    for _, p in ipairs(grupo) do
      REVISA(not p.id:find("^nucleo%."), "la sonda " .. p.id .. " pide algo a la vista")
    end
  end
end)

-- La barra principal, como la arma el juego (ActionBarController_UpdateAll, solo lo que la sonda lee).
local escrito = {}
local pagina, offset, contaminada = 1, 0, false
C_ActionBar = C_ActionBar or {}
for k, v in pairs({
  GetActionBarPage = function() return pagina end,
  GetBonusBarOffset = function() return offset end,
  HasBonusActionBar = function() return offset > 0 end,
  GetBonusBarIndex = function() return 6 + offset end,
  HasOverrideActionBar = function() return false end, HasVehicleActionBar = function() return false end,
  HasTempShapeshiftActionBar = function() return false end,
}) do C_ActionBar[k] = v end
local barra = CreateFrame("Frame", "MainActionBar", UIParent)
local attrs = { actionpage = 1 }
barra.GetAttribute = function(_, k) return attrs[k] end
barra.SetAttribute = function(_, k, v) escrito[#escrito + 1] = "SetAttribute " .. tostring(k) attrs[k] = v end
local boton = CreateFrame("CheckButton", "ActionButton1", barra)
boton.action = 1
local function controlador()
  local p = (offset > 0 and pagina == 1) and (6 + offset) or pagina
  if contaminada and InCombatLockdown() then return end -- (el juego no deja ponerlo: la barra se queda)
  attrs.actionpage = p
  boton.action = (p - 1) * 12 + 1
end
local pelea = false
local pelea0 = InCombatLockdown
InCombatLockdown = function() return pelea or pelea0() end
local function actitud(n)
  offset = n
  controlador()
  FIRE_EVENT("UPDATE_BONUS_ACTIONBAR")
  RUN_TIMERS(3)
end

PASO("la barra cambia bien: se cuenta, nada se anota", function()
  N.Datos("sondas").barras = nil
  for i = 1, 22 do actitud(i % 3) end
  local b = Sb.Estado()
  print(format("  barras: %d cambios mirados, %d desfases", b.n or 0, b.d or 0))
  REVISA((b.n or 0) >= 20 and (b.d or 0) == 0, format("con la barra sana: %d mirados, %d desfases", b.n or 0, b.d or 0))
  N.RevisarPorProbar()
  local pv = N.Datos("confirmar").pv["nucleo.barras"]
  REVISA(pv and pv.e == "si", "tras 20 cambios bien, «Tus barras de acción» no dice que sí")
end)

PASO("si el juego no deja cambiarla en pelea, se anota con su contexto", function()
  N.Datos("sondas").barras = nil
  N.Datos("confirmar").pv["nucleo.barras"] = nil
  local antes = #(N.Errores and N.Errores() or {})
  contaminada, pelea = true, true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  actitud(2)
  RUN_TIMERS(3)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  local b = Sb.Estado()
  REVISA((b.d or 0) >= 1, "la barra se quedó en la página de antes y no se anotó")
  local u = b.ultima or {}
  print(format("  anotado: esperaba %s, vio %s/%s, pelea=%s, actitud=%s", tostring(u.esperada), tostring(u.attr), tostring(u.boton),
    tostring(u.pelea), tostring(u.forma)))
  REVISA(u.esperada == 8 and u.pelea == true and u.forma == 2, "no guardó con qué pasó (página, pelea y actitud)")
  local errs = N.Errores and N.Errores() or {}
  local hay = false
  for _, e in ipairs(errs) do if type(e) == "table" and tostring(e.msg):find("barra principal", 1, true) then hay = true end end
  REVISA(hay, "no quedó en /alfa errores (" .. (#errs - antes) .. " nuevos)")
  N.RevisarPorProbar()
  local pv = N.Datos("confirmar").pv["nucleo.barras"]
  REVISA(pv and pv.e == "no", "«Tus barras de acción» no dice que no")
  contaminada = false
  actitud(0)
end)

PASO("una tecla de tus barras que hace otra cosa al empezar la pelea", function()
  N.Datos("sondas").barras = nil
  local gbk, gba = GetBindingKey, GetBindingAction
  GetBindingKey = function(cmd) if cmd == "ACTIONBUTTON1" then return "1" end if cmd == "ACTIONBUTTON2" then return "2" end return nil end
  GetBindingAction = function(k, conPrestadas)
    if k == "1" then return conPrestadas and "CLICK AlfaPescaBoton:LeftButton" or "ACTIONBUTTON1" end
    if k == "2" then return "ACTIONBUTTON2" end
    return ""
  end
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  RUN_TIMERS(2)
  pelea = false
  local b = Sb.Estado()
  local u = b.ultimaTecla or {}
  REVISA((b.teclas or 0) == 1 and u.tecla == "1" and tostring(u.accion):find("AlfaPescaBoton", 1, true), "la tecla tomada no se anotó")
  REVISA(u.cuantas == 1, "contó también la tecla que estaba bien")
  GetBindingKey, GetBindingAction = gbk, gba
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
end)

-- Revisión (1.7.7): sin avisos falsos. Un «no» sin causa en «Tus barras de acción» mandaría a Toxic a buscar donde no hay.
PASO("sin falsos: la tecla que otro suelta al empezar la pelea, la barra prestada y el atributo solo", function()
  N.Datos("sondas").barras = nil
  local gbk, gba = GetBindingKey, GetBindingAction
  local prestada = true
  GetBindingKey = function(cmd) if cmd == "ACTIONBUTTON1" then return "1" end return nil end
  GetBindingAction = function(k, conPrestadas)
    if k == "1" then return (conPrestadas and prestada) and "CLICK AlfaPescaBoton:LeftButton" or "ACTIONBUTTON1" end
    return ""
  end
  -- Pesca suelta sus teclas en el mismo PLAYER_REGEN_DISABLED, después de la sonda (carga después).
  local suelta = CreateFrame("Frame")
  suelta:RegisterEvent("PLAYER_REGEN_DISABLED")
  suelta:SetScript("OnEvent", function() prestada = false end)
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  RUN_TIMERS(2)
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  suelta:UnregisterEvent("PLAYER_REGEN_DISABLED")
  REVISA((Sb.Estado().teclas or 0) == 0, "anotó la tecla de Pesca que se soltó al empezar la pelea")
  -- En un vehículo el juego presta tus teclas 1-12 a su barra.
  prestada = true
  local veh = C_ActionBar.HasVehicleActionBar
  C_ActionBar.HasVehicleActionBar = function() return true end
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  RUN_TIMERS(2)
  pelea = false
  C_ActionBar.HasVehicleActionBar = veh
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA((Sb.Estado().teclas or 0) == 0, "anotó las teclas que el vehículo toma prestadas")
  GetBindingKey, GetBindingAction = gbk, gba
  -- El botón lanza lo de la página buena aunque el atributo diga otra cosa: no es un problema para el jugador.
  N.Datos("sondas").barras = nil
  actitud(1)
  attrs.actionpage = 99
  FIRE_EVENT("ACTIONBAR_PAGE_CHANGED")
  RUN_TIMERS(3)
  REVISA((Sb.Estado().d or 0) == 0, "con el botón en su página, anotó un desfase por el atributo")
  actitud(0)
end)

PASO("las sondas solo leen", function()
  REVISA(#escrito == 0, "una sonda escribió en la barra: " .. table.concat(escrito, ", "))
  N.RevisarPorProbar()
  local o = N.Datos("confirmar").pv["nucleo.obsoletas"]
  REVISA(o == nil or o.e == "si", "la sonda de las funciones viejas dice otra cosa que sí")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

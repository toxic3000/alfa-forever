-- Prueba de la 1.4.9, paquete F: Combate, Curación, Comodidades, Pesca y Paisaje
-- sin el motor en navegación e interfaz, y sus mejoras.
--   viaje    la siguiente parada del vuelo: lugares y tiempos de N.Viaje (no del
--            motor: A.Nav, A.Maps.Client); su línea, el probador y el minimapa
--            vestidos con el Kit (sin A.Widgets ni A.Theme)
--   O33      el ícono de «les falta tu hechizo de apoyo» sin reloj: cuenta al cambiar
--   O36      la marca de misión se recuerda por GUID hasta que cambia tu registro
--   O38      recargas: apagado no engancha botones; los ganchos de antes salen ya
--   U67      «Restablecer» los marcos de Combate y Curación se puede deshacer
--   U68      la × cierra; «No volver a mostrar» va aparte (Reacciones, Rotación)
--   O64      el registro de pesca compacto (y lo de antes se compacta solo)
--   U26      mover los marcos en combate: en espera, y al terminar se puede
PRUEBA_AREA("1.4.9 f")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MC = NS_OF("Alfa_Comodidades")
local MCb = NS_OF("Alfa_Combate")
local MCu = NS_OF("Alfa_Curacion")
local MP = NS_OF("Alfa_Pesca")

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end

local impreso = {}
local imprimirReal = N.Imprimir
N.Imprimir = function(...) impreso[#impreso + 1] = table.concat({ ... }, " ") return imprimirReal(...) end
local function dijo(trozo)
  for _, t in ipairs(impreso) do if tostring(t):find(trozo, 1, true) then return true end end
  return false
end

-- Los avisos del Kit que salen (para ver su «Deshacer»).
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o, ...) avisos[#avisos + 1] = o return avisoReal(o, ...) end
local function ultimoAviso() return avisos[#avisos] end

local function leer(ruta)
  local f = io.open(ruta, "rb")
  if not f then return "" end
  local s = f:read("*a")
  f:close()
  return s
end

---------------------------------------------------------------------------
PASO("viaje: la parada del vuelo sale de N.Viaje, no del motor", function()
  local src = leer("src/Alfa_Comodidades/Vuelo.lua")
  REVISA(not src:find("A%.Nav") and not src:find("Maps%.Client") and not src:find("GetTravelData"),
    "Vuelo.lua todavía lee la navegación del motor (A.Nav / Maps.Client / GetTravelData)")
  REVISA(not src:find("A%.Widgets") and not src:find("A%.Theme"), "Vuelo.lua todavía viste su línea con el motor")
  local V = N.Viaje
  REVISA(V and V.Nodo and V.TiempoVuelo, "no hay N.Viaje")
  -- Un vuelo de tres escalas: el mapa de vuelo da los nodos por ranura; N.Viaje sus lugares y tiempos.
  local nodos = { [1] = { c = 0, wx = 0, wy = 0 }, [2] = { c = 0, wx = 600, wy = 0 }, [3] = { c = 0, wx = 1200, wy = 0 }, [4] = { c = 0, wx = 1800, wy = 0 } }
  local pedidos = 0
  local Vf = {
    Nodo = function(id) return nodos[id] end,
    -- puente 1.4.9 (integración): el tramo es el vuelo entre dos maestros
    -- (TiempoVuelo); Estimar planea a pie y no se debe pedir.
    TiempoVuelo = function(a, b) pedidos = pedidos + 1 return 40 end, -- lo medido al volar: 40 s cada tramo
    Estimar = function() error("el tramo de un vuelo no se planea con N.Viaje.Estimar") end,
  }
  local motorNav = A.Nav
  con(N, { Viaje = setmetatable(Vf, { __index = V }) }, function()
    con(_G, {
      GetTaxiMapID = function() return 1414 end,
      C_TaxiMap = { GetAllTaxiNodes = function() return {
        { slotIndex = 1, nodeID = 1, name = "Origen, Zona" }, { slotIndex = 2, nodeID = 2, name = "Uno, Zona" },
        { slotIndex = 3, nodeID = 3, name = "Dos, Zona" }, { slotIndex = 4, nodeID = 4, name = "Fin, Zona" } } end },
      GetNumRoutes = function() return 3 end,
      TaxiGetNodeSlot = function(slot, i, origen) if origen then return i end return i + 1 end,
      TaxiNodeName = function(s) return ({ "Origen, Zona", "Uno, Zona", "Dos, Zona", "Fin, Zona" })[s] end,
    }, function()
      -- Aunque el motor no sepa nada (sin A.Nav), la parada sabe dónde y cuánto.
      A.Nav = nil
      local ok, e = pcall(MC.Vuelo.AlTomar, 4)
      A.Nav = motorNav
      REVISA(ok, "al tomar el vuelo dio un error: " .. tostring(e))
      local v = MC.Vuelo.Viaje()
      REVISA(v and #v.paradas == 3, "no armó las 3 escalas del vuelo")
      if not v then return end
      REVISA(v.origen.wx == 0 and v.paradas[2].wx == 1200, "las escalas no tienen el lugar que da N.Viaje.Nodo")
      REVISA(v.paradas[1].nombre == "Uno" and v.paradas[3].nombre == "Fin", "los nombres de las escalas no salen del mapa de vuelo")
      REVISA(v.paradas[1].seg == 40 and v.paradas[3].seg == 40, "los tiempos de cada tramo no son los de N.Viaje.TiempoVuelo")
      REVISA(pedidos == 3, "N.Viaje.TiempoVuelo se pidió " .. pedidos .. " veces (debía ser una por tramo, al despegar)")
      -- En el aire, por el reloj: a los 50 s vas en el segundo tramo.
      v.t = time() - 50
      local k, f = MC.VueloPorTiempo(v)
      REVISA(k == 2 and f and f > 0.2 and f < 0.3, "por el tiempo no supo que vas en el tramo 2 (dio " .. tostring(k) .. ")")
      REVISA(pedidos == 3, "en el aire se volvió a pedir el tiempo de los tramos")
      -- Un viaje guardado antes de la 1.4.9 (sin seg): se estima una vez y se queda.
      for _, p in ipairs(v.paradas) do p.seg = nil end
      MC.VueloPorTiempo(v)
      local una = pedidos
      MC.VueloPorTiempo(v)
      MC.VueloPorTiempo(v)
      REVISA(una > 3 and pedidos == una, "un viaje viejo pidió los tiempos en cada vuelta (" .. (pedidos - 3) .. " veces)")
    end)
  end)
  -- Sin N.Viaje que conteste (paquete sin cargar): la línea recta, como antes.
  local s = MC.VueloEstimarTramo({ c = 0, wx = 0, wy = 0 }, { c = 0, wx = 300, wy = 0 })
  REVISA(type(s) == "number" and s > 2, "sin tiempos de N.Viaje no estimó el tramo")
  REVISA(MC.VueloEstimarTramo({ c = 0, wx = 0, wy = 0 }, { nombre = "x" }) == nil, "sin lugar estimó un tiempo")
end)

PASO("viaje: el probador y el minimapa con el Kit (sin A.Widgets ni A.Theme)", function()
  for _, f in ipairs({ "Probador.lua", "Minimapa.lua", "Vuelo.lua" }) do
    local src = leer("src/Alfa_Comodidades/" .. f)
    REVISA(not src:find("A%.Widgets") and not src:find("A%.Theme") and not src:find("%f[%w]W%.[A-Z]") and not src:find("%f[%w]T%.Border") and not src:find("T%.Skin"),
      f .. " todavía usa la interfaz del motor")
  end
  -- El borde fino del Kit: cuatro piezas, con su grosor y su color.
  local m = CreateFrame("Frame", nil, UIParent)
  m:SetSize(40, 40)
  local e = MC.BordeFino(m, "textMuted", 0.55, "OVERLAY", 3)
  REVISA(e and #e == 4, "el borde fino no armó sus cuatro lados")
  local _, _, _, a = e[1]:GetVertexColor()
  REVISA(a and math.abs(a - 0.55) < 0.01, "el borde fino no tiene su transparencia")
  REVISA(MC.BordeFino(m, { 0, 0, 0 }, 0.9) == e, "volver a pedir el borde armó otro")
end)

---------------------------------------------------------------------------
PASO("O33: el ícono de los que no tienen tu apoyo, sin reloj", function()
  local Sb = MCu.SinBuff
  REVISA(Sb and Sb.Pedir, "SinBuff.lua no tiene Sb.Pedir")
  if not (Sb and Sb.Pedir) then return end
  local veces = 0
  con(Sb, { Refrescar = function() veces = veces + 1 end }, function()
    con(_G, { IsInGroup = function() return true end }, function()
      N.Set("curacion", "activo", true)
      N.Set("curacion", "buffs", true)
      FIRE_EVENT("GROUP_ROSTER_UPDATE")
      RUN_TIMERS(1)
      REVISA(not N.HayTarea("curacion.sinBuff") or not N.TareaRepite or not N.TareaRepite("curacion.sinBuff"),
        "en grupo sigue un reloj que repite")
      local antes = veces
      TIEMPO(10)
      REVISA(veces - antes <= 1, "sin cambios, contó " .. (veces - antes) .. " veces en 10 s (antes: cada 1,5 s)")
      -- Un punto azul que cambia: cuenta una vez, aunque lleguen veinte juntos.
      antes = veces
      for _ = 1, 20 do MCu.SinBuffCambio() end
      RUN_TIMERS(1)
      REVISA(veces - antes == 1, "veinte cambios juntos contaron " .. (veces - antes) .. " veces (debía ser 1)")
    end)
  end)
  N.Set("curacion", "activo", false)
end)

---------------------------------------------------------------------------
PASO("O36: la marca de misión se recuerda por GUID hasta que cambia tu registro", function()
  local MM = MCb.MarcaMision
  REVISA(MM and MM.Recordada, "MarcaMision.lua no recuerda por GUID (MM.Recordada)")
  if not (MM and MM.Recordada) then return end
  local src = leer("src/Alfa_Combate/MarcaMision.lua")
  REVISA(not src:find('"QUEST_LOG_UPDATE"') and src:find("N%.AlDiario"), "MarcaMision sigue oyendo QUEST_LOG_UPDATE (no N.AlDiario)")
  local guid = { u1 = "Creature-0-1-2-3-100-0001", u2 = "Creature-0-1-2-3-100-0002" }
  con(_G, { UnitGUID = function(u) return guid[u] end, UnitIsPlayer = function() return false end, UnitIsDead = function() return false end,
    UnitIsQuestBoss = function(u) return u == "u1" end, InCombatLockdown = function() return false end }, function()
    MM.lecturas = 0
    REVISA(MM.Recordada("u1") == true, "no supo que u1 te falta")
    REVISA(MM.Recordada("u1") == true and MM.lecturas == 1, "la misma criatura se leyó otra vez (" .. MM.lecturas .. " lecturas)")
    MM.Recordada("u2")
    REVISA(MM.lecturas == 2, "otra criatura no se leyó")
    -- Tu registro cambia: lo recordado ya no vale.
    con(N, { Diario = function() return 999, "x" end }, function()
      MM.Recordada("u1")
      REVISA(MM.lecturas == 3, "tras cambiar tu registro no volvió a leer")
    end)
    -- Un jugador (GUID de jugador) no se recuerda: se lee siempre.
    guid.u3 = "Player-1-0001"
    MM.lecturas = 0
    MM.Recordada("u3") MM.Recordada("u3")
    REVISA(MM.lecturas == 2, "un GUID que no es de criatura se recordó")
  end)
end)

---------------------------------------------------------------------------
PASO("O38: recargas apagadas no enganchan; los ganchos de antes salen enseguida", function()
  local Rc = MC.Recargas
  REVISA(Rc and Rc.Prendido, "Recargas.lua no lee sus ajustes en locales (Rc.Prendido)")
  if not (Rc and Rc.Prendido) then return end
  N.Set("comodidades", "recargas", false)
  RUN_TIMERS(1)
  REVISA(Rc.Prendido() == false, "apagado, sigue prendido por dentro")
  local n = 0
  for _ in pairs(Rc.Registros) do n = n + 1 end
  REVISA(n == 0, "con el ajuste apagado de fábrica se engancharon " .. n .. " botones")
  -- Un botón enganchado y luego apagado: su gancho no llama a nada.
  local b = CreateFrame("Button", "AlfaPruebaBoton149", UIParent)
  local cd = CreateFrame("Cooldown", nil, b)
  b.cooldown = cd
  cd.SetCooldown = cd.SetCooldown or function() end
  local r = Rc.Preparar(b)
  REVISA(r ~= nil, "no se pudo preparar un botón")
  local llamadas = 0
  con(MC, { Seguro = function(fn, ...) llamadas = llamadas + 1 return true end }, function()
    if r and r.cd and r.cd.SetCooldown then pcall(r.cd.SetCooldown, r.cd, GetTime(), 30) end
  end)
  REVISA(llamadas == 0, "apagado, el gancho de la recarga corrió " .. llamadas .. " veces")
end)

---------------------------------------------------------------------------
PASO("U67: «Restablecer» los marcos de Combate se puede deshacer", function()
  local dp = N.DatosPersonaje("combate")
  dp.pos = { Rotacion = { "CENTER", "CENTER", 100, -50 } }
  avisos = {}
  impreso = {}
  REVISA(MCb.ReiniciarPosiciones() == true, "no restableció")
  REVISA(next(N.DatosPersonaje("combate").pos) == nil, "el lugar guardado no se borró")
  local a = ultimoAviso()
  REVISA(a and a.accion and a.accion.texto == "Deshacer", "no ofreció «Deshacer»")
  if a and a.accion then a.accion.alClic() end
  local p = N.DatosPersonaje("combate").pos.Rotacion
  REVISA(p and p[3] == 100 and p[4] == -50, "«Deshacer» no devolvió el marco a donde estaba")
  REVISA(dijo("volvieron a donde los tenías"), "«Deshacer» no dijo nada")
  -- Sin nada movido: lo dice, sin «Deshacer».
  MCb.ReiniciarPosiciones(true)
  avisos = {}
  MCb.ReiniciarPosiciones()
  REVISA(#avisos == 0, "sin nada movido ofreció deshacer")
end)

PASO("U67: «Restablecer» los marcos de Curación se puede deshacer", function()
  N.Datos("curacion").pos = { punto = "TOPLEFT", rel = "TOPLEFT", x = 300, y = -120 }
  avisos = {}
  impreso = {}
  MCu.ReiniciarPosicion()
  REVISA(dijo("volvieron a su lugar"), "no dijo que volvieron a su lugar")
  REVISA(N.Datos("curacion").pos == nil, "el lugar guardado no se borró")
  local a = ultimoAviso()
  REVISA(a and a.accion and a.accion.texto == "Deshacer", "no ofreció «Deshacer»")
  if a and a.accion then a.accion.alClic() end
  local p = N.Datos("curacion").pos
  REVISA(p and p.x == 300 and p.y == -120, "«Deshacer» no devolvió los marcos")
  N.Datos("curacion").pos = nil
end)

---------------------------------------------------------------------------
PASO("U68: la × cierra; «No volver a mostrar» va aparte", function()
  local Rc = MCb.Reacciones
  N.Set("combate", "avisos", true)
  local callados = {}
  con(MCb, { Callar = function(k) callados[#callados + 1] = k end, TextoPuede = function() return true end, TextoMostrado = function() end }, function()
    Rc.Mostrar({ def = { clave = "prueba149", texto = "¡Prueba!", porque = "Porque sí." }, id = 1 })
    local f = _G.AlfaCombateAviso
    REVISA(f and f.Cerrar and f.Callar, "el aviso no tiene su × y su «No volver a mostrar»")
    if not (f and f.Cerrar and f.Callar) then return end
    REVISA(f.Callar:IsShown(), "«No volver a mostrar» no se ve en el aviso")
    f.Cerrar:Click()
    REVISA(#callados == 0, "la × lo calló para siempre")
    REVISA(not f:IsShown(), "la × no lo cerró")
    Rc.Mostrar({ def = { clave = "prueba149b", texto = "¡Otra!", porque = "Otra vez." }, id = 1 })
    f.Callar:Click()
    REVISA(#callados == 1, "«No volver a mostrar» no lo calló")
    -- Que «No volver a mostrar» no tape el porqué: queda debajo, dentro del aviso.
    local ab, ar = f.Callar:GetBottom(), f.Porque:GetBottom()
    REVISA(not (ab and ar) or f.Callar:GetTop() <= ar + 0.5, "«No volver a mostrar» tapa el porqué")
  end)
  local src = leer("src/Alfa_Combate/Rotacion.lua")
  REVISA(src:find('ic%-cerrar", function%(%) p:Hide%(%) end'), "en Rotación la × todavía calla la explicación")
  REVISA(src:find("p%.Callar = M%.Enlace"), "en Rotación no hay «No volver a mostrar» aparte")
end)

---------------------------------------------------------------------------
PASO("O64: el registro de pesca compacto", function()
  local d = N.DatosPersonaje("pesca")
  d.registro = {
    { t = 1700000000, id = 6303, n = 2, z = 1, s = 2, g = 1234.5, mm = 210 },
    { t = 1700000100, id = "Pez, raro", n = 1, z = 1 }, -- uno sin id: su nombre, con coma
  }
  local reg = MP.Registro()
  REVISA(#reg == 2 and reg[1].id == 6303 and reg[1].g == 1234.5 and reg[1].s == 2, "lo de antes no se leyó igual")
  REVISA(reg[2].id == "Pez, raro" and reg[2].s == nil, "un nombre con coma no volvió igual")
  REVISA(type(d.registro[1]) == "string" and type(d.registro[2]) == "string", "lo de antes no quedó compacto")
  -- Una captura nueva: una línea más.
  MP.R.Captura({ { id = 6303, nombre = "Pez", cantidad = 1 } })
  REVISA(#d.registro == 3 and type(d.registro[3]) == "string", "la captura nueva no quedó compacta")
  REVISA(#MP.Registro() == 3 and MP.Registro()[3].id == 6303, "la captura nueva no se lee")
  -- El tope de 1500 sigue.
  local lineas = {}
  for i = 1, 1500 do lineas[i] = MP.R.Codificar({ t = i, id = 1, n = 1, z = 1 }) end
  d.registro = lineas
  MP.R.Captura({ { id = 7, nombre = "Otro", cantidad = 1 } })
  local r2 = MP.Registro()
  REVISA(#d.registro == 1500 and #r2 == 1500 and r2[1].t == 2 and r2[1500].id == 7, "el tope de 1500 no se respetó al compactar")
  d.registro = nil
end)

---------------------------------------------------------------------------
PASO("U26: mover los marcos en combate queda en espera", function()
  impreso = {}
  local combate = InCombatLockdown
  InCombatLockdown = function() return true end
  MCb.Desbloquear(true)
  REVISA(not MCb.Desbloqueado() and dijo("Lo hago en cuanto termine la pelea"), "en combate no lo dejó en espera ni lo dijo")
  impreso = {}
  MCu.Mover(true)
  REVISA(not MCu.Moviendo() and dijo("Lo hago en cuanto termine la pelea"), "Curación: en combate no lo dejó en espera")
  InCombatLockdown = combate
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(MCb.Desbloqueado(), "al terminar la pelea los marcos de Combate no se pueden mover")
  MCb.Desbloquear(false)
  if MCu.Moviendo() then MCu.Mover(false) end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

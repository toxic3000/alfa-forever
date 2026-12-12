-- Prueba de la 1.7.1 (P1 y P2): /alfa confirmar es la única lista de pruebas en el juego.
--
-- En la 1.7.0 las pruebas eran un papel de 10 partes y 141 renglones; quedaron partes sin hacer y Toxic tenía que
-- contar él lo que Alfa ya había visto. Ahora lo de esta versión va arriba: cinco cosas como mucho, un paso cada una,
-- y se marcan solas. Se prueba con lo que guardó su juego (27 ventas con 5 % de comisión, un escaneo).
--   1. con sus datos: la comisión ya sale vista, y lo que queda son cinco cosas como mucho y 15 minutos como mucho
--   2. un escaneo 21 h después no prueba la espera; uno a los 16 min, sí
--   3. el buscador de grupos, los lobos, el lugar en la mazmorra y el tranvía se marcan solos con su sonda
--   4. lo que solo dice el ojo lleva «Sí» y «No», y la respuesta se puede cambiar
--   5. lo visto no se borra al salir del juego (ahí todo da cero) ni hace falta la ventana
--   6. otro equipo registra lo suyo; nunca salen más de cinco
--   7. en una pelea no se abre; no sale ni un aviso; nada se corta
PRUEBA_AREA("1.7.1 confirmar")
local MARGEN_JUEGO = 16 * 60
local api = { activo = true, ids = {}, info = {} }
C_LFGList = {
  IsPremadeGroupFinderEnabled = function() return api.activo end,
  CanCreateQuestGroup = function() return true end,
  GetSearchResults = function() return #api.ids, api.ids end,
  GetSearchResultInfo = function(id) return api.info[id] end,
}
local adentro, conectados = false, 13
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
IsInGuild = function() return true end
GetNumGuildMembers = function() return 80, conectados, conectados end
UnitFactionGroup = function() return "Alliance", "Alianza" end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Co, Ma, Mz, Ru = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Manada"), NS_OF("Alfa_Mazmorras"), NS_OF("Alfa_Rutas")
local Sd, Cf = Co.Sondas, Ru.Confirmar
local format = string.format
if not REVISA(type(N.PorProbar) == "function" and type(Cf.DeVersion) == "function", "/alfa confirmar no tiene lo que falta probar de esta versión (todo es a mano)") then
  PRUEBA_FIN() return
end

local avisos = 0
local avisoReal = K.Aviso
K.Aviso = function(...) avisos = avisos + 1 return avisoReal(...) end

-- Lo que guardó el juego de Toxic el 11/12.
Sd.Olvidar()
for i = 1, 20 do Sd.Factura(10000, 120, i == 7 and 480 or 500, 10000 - (i == 7 and 480 or 500) + 120, "carta" .. i) end
Sd.Escaneo(true, 78439)
N.Datos("confirmar").pv = nil
N.Cliente.RangoOficio = (function(real) return function(l) if l == 333 then return nil end return real(l) end end)(N.Cliente.RangoOficio)

local function punto(id) for _, p in ipairs(N.PuntosPorProbar()) do if p.id == id then return p end end end
local function estado(id) local p = punto(id) return p and p.estado end
local function en(lista, id) for i, p in ipairs(lista) do if p.id == id then return i end end end
local function abrir() SlashCmdList.ALFA("confirmar") TIEMPO_CORTO(0.5) return Cf.Ventana() end
-- Los textos a la vista de la ventana.
local function textos(f, out, nivel)
  out, nivel = out or {}, nivel or 0
  if nivel > 10 or not f:IsShown() then return out end
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsShown() and (r:GetText() or "") ~= "" then out[#out + 1] = r end
  end
  for _, h in ipairs({ f:GetChildren() }) do textos(h, out, nivel + 1) end
  return out
end
local function dice(v, s) for _, fs in ipairs(textos(v)) do if fs:GetText():find(s, 1, true) then return true end end return false end

PASO("1. con lo que ya vio su juego: cinco cosas y 15 minutos como mucho", function()
  local v, ui = abrir()
  if not REVISA(v and v:IsShown(), "/alfa confirmar no abre") then return end
  REVISA(ui.vista == "version", "no abre en lo de esta versión: " .. tostring(ui.vista))
  REVISA(estado("comercio.comision") == "si", "la comisión ya se vio en 20 ventas y no sale marcada")
  local d = punto("comercio.comision").detalle or ""
  REVISA(d:find("5.0 %", 1, true) and d:find("20 ventas", 1, true), "no dice con qué dato: " .. d)
  local g = Cf.DeVersion()
  print(format("  toca: %d cosas, unos %d min · solas: %d · vistas: %d · este personaje no puede: %d", #g.toca, g.minutos, #g.solas, #g.vistas, #g.noPuede))
  REVISA(#g.toca >= 1 and #g.toca <= 5 and g.minutos <= 15, format("pide %d cosas y %d minutos", #g.toca, g.minutos))
  for _, p in ipairs(g.toca) do
    REVISA(p.paso ~= "" and #p.paso <= 160 and not p.paso:find("\n"), "un paso no es corto: " .. p.paso)
    REVISA(dice(v, p.paso), "la lista no enseña el paso de «" .. p.titulo .. "»")
  end
  REVISA(en(g.noPuede, "comercio.desencantar") and not en(g.toca, "comercio.desencantar"), "pide desencantar a quien no tiene Encantamiento")
  REVISA(dice(v, "Hace falta Encantamiento."), "no dice por qué no puede desencantar")
  REVISA(dice(v, "La comisión de la subasta"), "lo ya visto no sale")
  SNAPSHOTS = SNAPSHOTS or {}
  local entries, l, b, w, h = DUMP(v)
  SNAPSHOTS["171-confirmar"] = { entries = entries, l = l, b = b, w = w, h = h }
end)

PASO("2. la espera del escaneo: 21 h después no la prueba, a los 16 min sí", function()
  REVISA(estado("comercio.escaneo") == nil, "un escaneo 21 h después del anterior la dio por probada")
  REVISA(Sd.Estado().escaneo.estado == "sinDatos", "/alfa comercio cifras dice «coincide» con ese escaneo")
  Sd.Escaneo(true, MARGEN_JUEGO)
  N.RevisarPorProbar()
  REVISA(estado("comercio.escaneo") == "si", "un escaneo que llegó a los 16 min no la marcó")
end)

PASO("3. el buscador, los lobos, la mazmorra y el tranvía se marcan solos", function()
  REVISA(estado("manada.gruposJuego") == nil, "el buscador sale visto sin buscar nada")
  api.ids = {}
  Ma.GruposJuego.AlResultados()
  N.RevisarPorProbar()
  REVISA(estado("manada.gruposJuego") == nil, "una búsqueda vacía lo dio por respondido")
  api.ids, api.info = { 11, 12 }, { [11] = { questID = 101 }, [12] = { questID = 0 } }
  Ma.GruposJuego.AlResultados()
  N.RevisarPorProbar()
  REVISA(estado("manada.gruposJuego") == "si", "dos grupos, uno con su misión, y no se marcó: " .. tostring(estado("manada.gruposJuego")))
  -- Los lobos: con 13 conectados (tú y 12 más) y nadie con Alfa ya se sabe; luego se ve uno.
  N.Datos("manada").censo, N.Datos("manada").censoMedida = {}, nil
  Ma.Censo.Medir()
  local p = punto("manada.lobos")
  REVISA(p.estado == "no" and (p.detalle or ""):find("12 conectados", 1, true), "nadie con Alfa entre 12 no se anotó: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  Ma.Censo.AlMensaje("nuevo", "Nuevo-Reino", { "v", "1.7.1", "30", "0", "" }, "GUILD")
  Ma.Censo.Medir()
  REVISA(estado("manada.lobos") == "si", "se vio un lobo con Alfa y no se marcó")
  -- La mazmorra: al entrar, la sonda dice si el juego da tu lugar.
  REVISA(estado("mazmorras.lugar") == nil, "el lugar en la mazmorra sale visto sin entrar a una")
  N.Datos("mazmorras").sonda = nil
  local up = UnitPosition
  UnitPosition = function(u) if adentro then return nil end return up(u) end
  adentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO_CORTO(5)
  Mz.Brujula.Sonda("entrada")
  N.RevisarPorProbar()
  REVISA(estado("mazmorras.lugar") == "no", "entraste a una mazmorra y la duda del lugar sigue: " .. tostring(estado("mazmorras.lugar")))
  adentro = false
  UnitPosition = up
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO_CORTO(2)
end)

PASO("3b. el tranvía: esperas en el andén, sale y se marca", function()
  local V, Cl = N.Viaje, N.Cliente
  local VP = V._p
  local S = VP.S
  local real = { Cl.PosicionJugador, Cl.EnInstancia, GetUnitSpeed }
  local yo, velocidad = { c = 0, wx = -4835, wy = -1325 }, 0
  Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
  Cl.EnInstancia = function() return false end
  GetUnitSpeed = function() return velocidad, 7 end
  local function pasan(seg, mover) for _ = 1, seg * 2 do NOW = NOW + 0.5 if mover then mover(0.5) end V.Muestra() end end
  local function viaje()
    VP.OlvidarDestino()
    S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1
    S.abordo, S.salioEn, S.caminoEn, S.sondaTunel = false, nil, nil, nil
    VP.Olvidar()
    yo.c, yo.wx, yo.wy = 0, -4835, -1325
    V.Destino(1453, 60, 60, "Ventormenta", { mundo = { c = 0, wx = -8860, wy = 600 } })
    pasan(2)
  end
  viaje()
  -- Un /reload a medio túnel: no dice nada.
  yo.c, yo.wx, yo.wy = 369, 12, 1200
  pasan(20, function(dt) yo.wy = yo.wy + 35 * dt end)
  REVISA(estado("rutas.tranvia") == nil, "apareciste a medio túnel y el tranvía quedó marcado")
  viaje()
  yo.c, yo.wx, yo.wy = 369, 69, 10
  pasan(48)
  REVISA(estado("rutas.tranvia") == nil, "esperando en el andén ya se marcó")
  pasan(20, function(dt) yo.wy = yo.wy + 35 * dt end)
  local p = punto("rutas.tranvia")
  REVISA(p.estado == "si", "esperaste, salió y no se marcó: " .. tostring(p.estado))
  REVISA((p.detalle or ""):find("%d+ s en el andén"), "no dice cuánto esperaste: " .. tostring(p.detalle))
  -- Si el andén del juego no estuviera donde Alfa cree: quieto y «a bordo» a la vez.
  N.Probado("rutas.tranvia", nil)
  viaje()
  yo.c, yo.wx, yo.wy = 369, 69, 400
  pasan(15)
  REVISA(estado("rutas.tranvia") == "no", "parado en el andén y «a bordo», y no lo dice: " .. tostring(estado("rutas.tranvia")))
  VP.OlvidarDestino()
  Cl.PosicionJugador, Cl.EnInstancia, GetUnitSpeed = real[1], real[2], real[3]
end)

PASO("4. lo del ojo: «Sí» o «No», y se puede cambiar", function()
  local v, ui = abrir()
  local function bloqueDe(id) for _, f in ipairs(ui.bloques) do if f:IsShown() and f.alfaPunto and f.alfaPunto.id == id then return f end end end
  local b = bloqueDe("mazmorras.plano")
  if not REVISA(b and b.Si:IsShown() and b.No:IsShown(), "el plano no pregunta «Sí» o «No»") then return end
  REVISA(dice(v, "¿Con el plano supiste hacia dónde ir?"), "no hace la pregunta")
  FIRE(b.No, "OnClick", "LeftButton") TIEMPO_CORTO(0.5)
  REVISA(estado("mazmorras.plano") == "no", "«No» no se guardó")
  b = bloqueDe("mazmorras.plano")
  REVISA(b and b.Si:IsShown() and not b.No:IsShown(), "lo contestado no se puede cambiar")
  FIRE(b.Si, "OnClick", "LeftButton") TIEMPO_CORTO(0.5)
  REVISA(estado("mazmorras.plano") == nil, "cambiar la respuesta no la volvió a preguntar")
  b = bloqueDe("mazmorras.plano")
  FIRE(b.Si, "OnClick", "LeftButton") TIEMPO_CORTO(0.5)
  REVISA(estado("mazmorras.plano") == "si", "«Sí» no se guardó")
  -- Va en el reporte.
  local r = Cf.Resumen()
  REVISA(r and r:find("mazmorras.plano: sí", 1, true) and r:find("comercio.comision: sí", 1, true), "el reporte no lleva lo de esta versión: " .. tostring(r))
end)

PASO("5. lo visto se queda: al salir del juego y sin sus datos", function()
  local antes = {}
  for _, p in ipairs(N.PuntosPorProbar()) do if p.estado then antes[p.id] = p.estado end end
  REVISA(next(antes) ~= nil, "no hay nada visto")
  Sd.Olvidar() N.Datos("mazmorras").sonda = nil N.Datos("manada").censoMedida = nil
  FIRE_EVENT("PLAYER_LOGOUT")
  N.RevisarPorProbar()
  for id, e in pairs(antes) do REVISA(estado(id) == e, format("«%s» decía %s y ahora %s", id, e, tostring(estado(id)))) end
  local pv = AlfaNucleoDB.confirmar and AlfaNucleoDB.confirmar.pv or {}
  REVISA(type(pv["comercio.comision"]) == "table" and pv["comercio.comision"].v and pv["comercio.comision"].t, "no quedó guardado cuándo y con qué versión")
end)

PASO("6. otro equipo registra lo suyo y nunca salen más de cinco", function()
  REVISA(not N.PorProbar({ id = "x.nada", titulo = "Sin cómo saberse" }), "entró una cosa que nada puede marcar")
  local visto = false
  for i = 1, 9 do
    REVISA(N.PorProbar({ id = "ruido.prueba" .. i, orden = 5 + i, minutos = 1, titulo = "Cosa " .. i, paso = "Haz la cosa " .. i .. ".",
      hecho = function() if i == 3 and visto then return "si", "la vi" end end }), "no entró la cosa " .. i)
  end
  -- (una que truena no tumba la lista)
  N.PorProbar({ id = "ruido.rota", orden = 1, titulo = "Rota", paso = "Nada.", hecho = function() return nil end, aplica = function() return false end })
  local v = abrir()
  local g = Cf.DeVersion()
  REVISA(#g.toca == 5, "toca " .. #g.toca .. " cosas")
  REVISA(#g.luego >= 4 and dice(v, "Después de estas: "), "lo demás no espera su turno a la vista")
  visto = true
  N.RevisarPorProbar()
  RUN_TIMERS(1)
  REVISA(estado("ruido.prueba3") == "si" and not en(Cf.DeVersion().toca, "ruido.prueba3"), "su condición se cumplió y no se marcó")
  REVISA(dice(v, "la vi"), "con la ventana abierta, lo marcado no se ve al momento")
end)

PASO("7. nada se corta, en una pelea no se abre y no sale ni un aviso", function()
  local v = abrir()
  local cl, _, cw = v:GetRect()
  for _, fs in ipairs(textos(v.Cuerpo)) do
    local l, w = fs:GetLeft(), math.min(K.AnchoTexto(fs), fs:GetWidth() > 0 and fs:GetWidth() or 1e9)
    REVISA(l >= cl and l + w <= cl + cw, "se sale de la ventana: " .. fs:GetText())
    REVISA(not (fs.IsTruncated and fs:IsTruncated()), "se corta: " .. fs:GetText())
  end
  v:Cerrar()
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  SlashCmdList.ALFA("confirmar") TIEMPO_CORTO(0.5)
  REVISA(not v:IsShown(), "se abrió en plena pelea")
  REVISA(N.RevisarPorProbar() == 0, "revisó las sondas en plena pelea")
  InCombatLockdown = real
  FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO_CORTO(1)
  REVISA(v:IsShown(), "al terminar la pelea no se abrió sola la que pediste")
  REVISA(avisos == 0, format("salieron %d avisos", avisos))
  -- El catálogo de siempre sigue a un clic, y de ahí se vuelve.
  FIRE(v.VerLista, "OnClick", "LeftButton") TIEMPO_CORTO(0.5)
  REVISA(dice(v, "La tarjeta del barco"), "«Todo lo demás» no enseña el catálogo")
  FIRE(v.VerLista, "OnClick", "LeftButton") TIEMPO_CORTO(0.5)
  REVISA(dice(v, "Ya visto en el juego") or dice(v, "YA VISTO EN EL JUEGO"), "«Volver» no regresa a lo de esta versión")
  v:Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

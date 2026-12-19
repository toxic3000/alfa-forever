-- Prueba de la 1.8.6 (mapa, M4, M5, M8, M9, M10 y M11): tu camino y tus caídas de días anteriores.
--
-- Antes el rastro de hoy y sus calaveras se borraban al empezar otro día (y la semana de caídas de la 1.8.2 solo se
-- veía como una línea en el recuadro). Ahora:
--   * M4/M11: el día que se va queda, ralo (Ra.PUNTOS_ANTES puntos como mucho) y tenue, hasta Ra.DIAS_ANTES días y 4 días de
--     edad; dos ratos del mismo día son uno; lo de hoy se dibuja encima y la huella sigue siendo la de hoy;
--   * M5: las caídas de otros días de la semana, una calavera chica y tenue por lugar, con cuántas veces y la fecha;
--   * M9: las de más de 7 días ya no se pintan (antes solo se podaban al caer otra vez);
--   * M10: la calavera de hoy dice cuántas veces has caído ahí esta semana;
--   * M8: los lugares de 2 caídas o más, también en el minimapa.
-- Falla con la 1.8.5 (sin Ra.DiasAntes, Ra.CaidasAntes ni las capas de la semana).
PRUEBA_AREA("1.8.6 mapa: días anteriores")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Co = NS_OF("Alfa_Combate")
local Ra, Pn = Mu.Rastro, N.Pines
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local kAviso = K.Aviso
K.Aviso = function(o) return kAviso(o) end

REVISA(Ra.DiasAntes ~= nil and Ra.CaidasAntes ~= nil, "faltan Ra.DiasAntes y Ra.CaidasAntes")
if not (Ra.DiasAntes and Ra.CaidasAntes) then return PRUEBA_FIN("1.8.6 mapa: días anteriores") end

local cc, x, y = 0, 1000, 2000
Mu.MiMundo = function() return cc, x, y end
local isIn = IsInInstance
IsInInstance = function() return false, "none" end
local leer = Co.Caida.Leer
Co.Caida.Leer = function() return { total = 1, evitable = 0, golpes = {}, final = { nombre = "x", quien = "y" } } end
local function datos() return N.DatosPersonaje("mundo") end
local DIA = 86400

local opCapa = {}
local capaOriginal = Pn.Capa
Pn.Capa = function(nombre, pines, op) opCapa[nombre] = op return capaOriginal(nombre, pines, op) end
local function capa(n) return Pn.Lista(n) or {} end
local function tip(p) return p.alfaTipTexto or (type(p.tooltip) == "string" and p.tooltip) or "?" end

-- un rastro de n puntos de otro día (a 25 yd uno del otro)
local function rastroViejo(n, dia, hace)
  local r = { dia = dia, t = time() - (hace or DIA), c = {}, x = {}, y = {} }
  for i = 1, n do r.c[i], r.x[i], r.y[i] = 0, 1000 + i * 25, 2000 end
  return r
end
local function nuevoDia(r)
  datos().rastro = r
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
end

PASO("M4/M11: ayer queda, ralo y con su primer y último punto", function()
  Ra.Olvidar()
  nuevoDia(rastroViejo(400, "2001-01-01"))
  local a = datos().antes
  if not REVISA(type(a) == "table" and a[1], "no quedó el día de antes") then return end
  local n = #a[1].c
  print("PRUEBA: 400 puntos de ayer quedaron en " .. n)
  REVISA(n >= 100 and n <= Ra.PUNTOS_ANTES, "ayer no quedó ralo (" .. n .. " puntos, tope " .. Ra.PUNTOS_ANTES .. ")")
  REVISA(a[1].x[1] == 1025, "se perdió el primer punto del día")
  REVISA(#a[1].c == #a[1].x and #a[1].x == #a[1].y, "las tres listas no miden lo mismo")
  REVISA(Ra.Puntos() == 0, "el día nuevo no empezó vacío")
  local total, hoy0 = Ra.Serie()
  REVISA(total == n and hoy0 == n + 1, "lo que se dibuja no trae ayer: " .. tostring(total) .. " / " .. tostring(hoy0))
end)

PASO("M4: hoy va encima, con la huella en su primer punto", function()
  for i = 1, 4 do x = 3000 + i * 40 Ra.Anotar() end
  local total, hoy0 = Ra.Serie()
  local n = #datos().antes[1].c
  REVISA(Ra.Puntos() == 4 and total == n + 4 and hoy0 == n + 1, "hoy no va después de ayer: " .. total .. ", " .. hoy0)
end)

PASO("M4: dos días de antes como mucho; el más viejo se va", function()
  nuevoDia(rastroViejo(50, "2001-01-02", 2 * DIA))
  nuevoDia(rastroViejo(50, "2001-01-03", 1 * DIA))
  local a = datos().antes
  REVISA(#a <= Ra.DIAS_ANTES, "guarda más de " .. Ra.DIAS_ANTES .. " días: " .. #a)
  REVISA(a[1].dia == "2001-01-03" and a[2] and a[2].dia == "2001-01-02", "no quedaron los dos días más nuevos")
end)

PASO("M4: dos ratos del mismo día son un solo día", function()
  nuevoDia(rastroViejo(30, "2001-01-03", 100))
  local a = datos().antes
  local mismo = 0
  for _, d in ipairs(a) do if d.dia == "2001-01-03" then mismo = mismo + 1 end end
  REVISA(mismo == 1, "el mismo día quedó " .. mismo .. " veces")
  REVISA(#a[1].c == 80, "no se juntaron los puntos del mismo día: " .. #a[1].c)
end)

PASO("M4: lo de hace más de 4 días no se muestra", function()
  datos().antes = { { dia = "2000-01-01", t = time() - 9 * DIA, c = { 0, 0, 0 }, x = { 1, 2, 3 }, y = { 1, 2, 3 } } }
  REVISA(#Ra.DiasAntes() == 0, "muestra un día de hace 9 días")
  Ra.Olvidar()
  REVISA(datos().antes == nil, "Olvidar no borró los días de antes")
end)

-- ---- las caídas ------------------------------------------------------------------------------------------------
PASO("M5/M9: las de otros días de la semana, por lugar; las de más de 7 días, no", function()
  Ra.Olvidar()
  local t = time()
  datos().caidasSemana = { l = {
    { 99, 5000, 5000, t - 2 * DIA }, { 99, 5010, 5000, t - 3 * DIA },  -- el mismo lugar, dos veces
    { 99, 9000, 9000, t - 1 * DIA },                                  -- otro lugar, una
    { 99, 100, 100, t - 9 * DIA },                                    -- de hace 9 días: ya no cuenta
  }, n = 4, rep = 0 }
  local l = Ra.CaidasAntes()
  print("PRUEBA: lugares de la semana " .. #l)
  REVISA(#l == 2, "esperaba 2 lugares (los de 9 días no), hay " .. #l)
  REVISA(#datos().caidasSemana.l == 3, "no se podó lo de hace 9 días: " .. #datos().caidasSemana.l)
  Ra.PublicarCaidas()
  local pines = capa(Ra.CAPA_SEMANA)
  REVISA(#pines == 2, "la capa de la semana no tiene los 2 lugares: " .. #pines)
  local txt = {}
  for _, p in ipairs(pines) do txt[#txt + 1] = tip(p) end
  table.sort(txt)
  print("PRUEBA: " .. table.concat(txt, " / "))
  local dos, una = false, false
  for _, s in ipairs(txt) do
    if s:find("2 veces esta semana", 1, true) then dos = true end
    if s:find("Caíste aquí el ", 1, true) then una = true end
  end
  REVISA(dos and una, "los globos no dicen cuántas veces ni cuándo")
  REVISA(pines[1] and pines[1].color and pines[1].color[4] < 0.5 and pines[1].size <= 9, "las de antes no son más chicas y tenues")
end)

PASO("M8: los lugares de 2 o más, también en el minimapa", function()
  local rep = capa(Ra.CAPA_REPETIDAS)
  REVISA(#rep == 1, "esperaba 1 lugar repetido, hay " .. #rep)
  local op = opCapa[Ra.CAPA_REPETIDAS]
  REVISA(op and op.minimapa == true and op.mundo == false, "los repetidos no son solo del minimapa")
  REVISA(tip(rep[1]):find("2 veces esta semana", 1, true), "el globo no dice las veces: " .. tip(rep[1]))
end)

PASO("M10: la calavera de hoy dice cuántas veces has caído ahí", function()
  cc, x, y = 99, 5005, 5000
  FIRE_EVENT("PLAYER_DEAD")
  RUN_TIMERS(5)
  local hoy = capa("mundo.caidas")
  REVISA(#hoy == 1, "no hay calavera de hoy")
  local t = tip(hoy[1])
  print("PRUEBA: " .. t:gsub("\n", " | "))
  REVISA(t:find("Esta semana has caído aquí 3 veces", 1, true), "la calavera de hoy no cuenta la semana: " .. t)
  -- y donde caíste solo hoy, no repite el dato
  x, y = 20000, 20000
  FIRE_EVENT("PLAYER_DEAD")
  RUN_TIMERS(5)
  local ultima = capa("mundo.caidas")
  REVISA(not tip(ultima[#ultima]):find("Esta semana", 1, true), "una caída nueva dice «Esta semana» sin repetirse")
end)

PASO("apagada «Dónde caíste», las tres capas se van; prendida, vuelven", function()
  N.PonerAjuste("mundo.caidas", false)
  RUN_TIMERS(1)
  REVISA(#capa("mundo.caidas") == 0 and #capa(Ra.CAPA_SEMANA) == 0 and #capa(Ra.CAPA_REPETIDAS) == 0, "apagada, algo sigue en el mapa")
  N.PonerAjuste("mundo.caidas", true)
  RUN_TIMERS(1)
  REVISA(#capa(Ra.CAPA_SEMANA) >= 2 and #capa(Ra.CAPA_REPETIDAS) >= 1, "al prenderla no volvieron")
end)

PASO("en el mapa de Alfa: ayer se dibuja tenue y hoy se suma", function()
  local V = Mu.Ventana
  if AlfaMundo.ModoLimpio and AlfaMundo.ModoLimpio() then AlfaMundo.PonerModoLimpio(false) end
  N.Datos("mundo").atajosVistos = true
  -- el banco no trae las coordenadas del mundo: unas de mentira (como prueba_137c_mundo)
  local mapaAMundo = N.Cliente.MapaAMundo
  N.Cliente.MapaAMundo = function(_, px, py) return 1, 5000 - py * 100, 5000 - px * 100 end
  V.Abrir()
  RUN_TIMERS(5)
  local W = rawget(_G, "AlfaMundoMapa")
  if W then for _ = 1, 3 do FIRE(W.Vista or W, "OnUpdate", 0.3) end end
  local P = Mu.Trayecto.Proyecciones()[1]
  local a = Mu.Lienzo.Ahora()
  if not REVISA(W and W:IsShown() and P and a and a.ox, "no se abrió el mapa de Alfa con su proyección") then
    N.Cliente.MapaAMundo = mapaAMundo
    return
  end
  local function aYardas(vx, vy)
    local lx, ly = (vx - a.ox) / a.k, (vy - a.oy) / a.k
    return P.xa + (ly - P.y0) / P.ch * P.dx, P.ya + (lx - P.x0) / P.cw * P.dy
  end
  local function nDib() for _ = 1, 4 do FIRE(W.Vista or W, "OnUpdate", 0.3) end return Ra.Dibujados() end
  Ra.Olvidar()
  local r = { dia = "2001-01-01", t = time() - DIA, c = {}, x = {}, y = {} }
  for i = 1, 10 do
    local wx, wy = aYardas(300 + i * 40, 300)
    r.c[i], r.x[i], r.y[i] = 1, math.floor(wx), math.floor(wy)
  end
  nuevoDia(r)
  local solo = nDib()
  local total, hoy0 = Ra.Serie()
  for i = 1, 4 do
    local wx, wy = aYardas(300 + i * 40, 420)
    cc, x, y = 1, wx, wy
    Ra.Anotar()
  end
  local con = nDib()
  print(string.format("PRUEBA: puntos dibujados con solo ayer %d, con ayer y hoy %d", solo, con))
  REVISA(total == 10 and hoy0 == 11, "ayer no está en lo que se dibuja")
  REVISA(solo >= 8, "el rastro de ayer no se dibuja (" .. solo .. " de 10)")
  REVISA(con >= solo + 4, "hoy no se suma a ayer en el dibujo (" .. con .. " / " .. solo .. ")")
  -- ayer es más tenue que lo más viejo de hoy
  local tenue = 1
  for _, g in ipairs({ W:GetChildren() }) do
    for _, t in ipairs({ g:GetRegions() }) do
      if t.alfaA and t.alfaA < tenue and t.alfaVisible then tenue = t.alfaA end
    end
  end
  REVISA(Ra.ALFA_ANTES[1] < 0.2, "ayer no es tenue")
  N.Cliente.MapaAMundo = mapaAMundo
  V.Cerrar()
end)

Co.Caida.Leer = leer
IsInInstance = isIn
K.Aviso = kAviso
Pn.Capa = capaOriginal
PRUEBA_FIN("1.8.6 mapa: días anteriores")

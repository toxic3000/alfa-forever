-- Prueba de la 1.9.1 (mejora 47): lo de las mazmorras y de los botones de Alfa que ninguna escena nombraba.
--   Cronometro (las instancias por hora y tu récord), Rotulos (dónde va cada nombre en el plano),
--   Lanzador (el botón flotante) y MinimapButton (el lobo del minimapa).
PRUEBA_AREA("1.9.1 mazmorras y botones")
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local K = N.Kit
local Ma = NS_OF("Alfa_Mazmorras")
local D, Cr, Ro = Ma.D, Ma.Crono, Ma.Rotulos
local pelea = false
InCombatLockdown = function() return pelea end

local T, mapa, tipo, dentro, key = 5000000, 36, "party", true, nil
D.Ahora = function() return T end
D.MazmorraActual = function() return dentro and key or nil end
IsInInstance = function() return dentro, dentro and tipo or "none" end
GetInstanceInfo = function() return "Minas", tipo, 1, "Normal", 5, 0, false, mapa end
INSTANCE_RESET_SUCCESS = "%s se ha reiniciado."
local function horas() return #N.Datos("mazmorras").horas end
local function copia(zona) return "Creature-0-1-36-" .. zona .. "-644-0000ABCDEF" end

PASO("Cronometro: qué cuenta como instancia", function()
  local si, t, m = Cr.Instancia()
  REVISA(si == true and t == "party" and m == 36, "dentro de una mazmorra no la reconoce")
  tipo = "pvp" REVISA(Cr.Instancia() == false, "un campo de batalla contó como mazmorra") tipo = "party"
  mapa = SECRETO(36) local ok, _, sm = Cr.Instancia() REVISA(ok == true and sm == nil, "usó un mapa secreto") mapa = 36
  dentro = false REVISA(Cr.Instancia() == false, "afuera") dentro = true
  CON(_G, { IsInInstance = function() error("no") end }, function() REVISA(Cr.Instancia() == false, "el juego falla y tronó") end)
end)
PASO("Cronometro: las instancias de esta hora y el límite", function()
  local d = N.Datos("mazmorras")
  d.horas, d.reinicio = {}, nil
  REVISA(Cr.Linea() == nil and Cr.Estado().hora == 0, "sin entradas dice algo")
  REVISA(Cr.ContarEntrada(36) == true and horas() == 1, "la primera no contó")
  T = T + 10
  REVISA(Cr.ContarEntrada(36) == false and horas() == 1, "volver a la misma contó otra vez")
  T = T + 10
  FIRE_EVENT("CHAT_MSG_SYSTEM", "Lobato se ha conectado.")
  REVISA(d.reinicio == nil, "cualquier aviso del sistema contó como reinicio")
  FIRE_EVENT("CHAT_MSG_SYSTEM", SECRETO("Las Minas de la Muerte se ha reiniciado."))
  FIRE_EVENT("CHAT_MSG_SYSTEM", "Las Minas de la Muerte se ha reiniciado.")
  REVISA(d.reinicio == T, "no oyó el reinicio")
  T = T + 10
  REVISA(Cr.ContarEntrada(36) == true and horas() == 2, "reiniciada no contó")
  for i, otro in ipairs({ 33, 43, 47 }) do T = T + 10 Cr.ContarEntrada(otro) REVISA(horas() == 2 + i, "la entrada a " .. otro) end
  local e = Cr.Estado()
  REVISA(e.hora == 5 and e.limite == 5 and e.libreEn == 3600 - 60, "cuándo se libera: " .. tostring(e.libreEn))
  local linea, tono = Cr.Linea()
  REVISA(linea:find("en 59 min", 1, true) and tono == "aviso", "la línea del límite: " .. tostring(linea))
  T = T + 3600 - 60
  e = Cr.Estado()
  REVISA(e.hora == 4 and e.libreEn == nil and horas() == 4, "pasada la hora sigue contando la primera")
  linea, tono = Cr.Linea()
  REVISA(linea:find("4 de 5", 1, true) and tono == "aviso", "con 4 de 5: " .. tostring(linea))
  T = T + 4000
  d.horas[#d.horas + 1] = "roto"
  REVISA(Cr.Estado().hora == 0 and horas() == 0, "no borró lo viejo o lo roto")
end)
PASO("Cronometro: la huella de la copia corrige la cuenta", function()
  local d = N.Datos("mazmorras")
  d.horas, d.reinicio = {}, nil
  REVISA(Cr.HuellaDe(copia(555)) == "36-555", "huella: " .. tostring(Cr.HuellaDe(copia(555))))
  REVISA(Cr.HuellaDe("Player-1-ABC") == nil and Cr.HuellaDe(nil) == nil and Cr.HuellaDe(SECRETO(copia(555))) == nil and Cr.HuellaDe("Creature-0-1") == nil, "sacó huella de lo que no es")
  Cr.ContarEntrada(36)
  REVISA(Cr.Huella("Player-1-ABC") == false and Cr.Huella(copia(555)) == false and d.horas[1].h == "36-555", "no anotó la copia")
  -- (el juego avisó un reinicio, pero la copia es la misma)
  T = T + 10 d.reinicio = T T = T + 10
  Cr.ContarEntrada(36)
  REVISA(horas() == 2 and Cr.Huella(copia(555)) == true and horas() == 1, "contó de más la misma copia: " .. horas())
  -- (nadie avisó, pero es otra copia)
  T = T + 10 d.reinicio = nil
  Cr.ContarEntrada(36)
  REVISA(horas() == 1 and Cr.Huella(copia(777)) == true and horas() == 2, "otra copia no contó: " .. horas())
  REVISA(Cr.Huella(copia(888)) == false and horas() == 2, "la copia cambió sin salir")
end)
PASO("Cronometro: tu récord y lo que llevas dentro", function()
  key = "deadmines"
  N.DatosPersonaje("mazmorras").crono = {}
  REVISA(Cr.Record(key) == nil and Cr.Datos(key) == nil and Cr.Fin(key) == nil, "sin vuelta inventó un récord")
  Cr.Empezar(key) T = T + 1500
  local e = Cr.Estado()
  REVISA(e.dentro and e.dentro.key == key and e.dentro.seg == 1500, "lo que llevas: " .. tostring(e.dentro and e.dentro.seg))
  local r = Cr.Fin(key)
  REVISA(r and r.seg == 1500 and r.primera and not r.record and Cr.Record(key) == 1500, "la primera vuelta")
  Cr.Empezar(key) T = T + 1700 r = Cr.Fin(key)
  REVISA(r and r.seg == 1700 and not r.record and Cr.Record(key) == 1500 and Cr.Datos(key).ultima == 1700 and Cr.Datos(key).veces == 2, "una más lenta cambió el récord")
  Cr.Empezar(key) T = T + 900 r = Cr.Fin(key)
  REVISA(r and r.record and r.antes == 1500 and Cr.Record(key) == 900, "no vio el récord nuevo")
  dentro = false
  REVISA(Cr.Estado().dentro == nil, "afuera sigue contando")
  Cr.AlEntrar()
  REVISA(Cr.visita == nil, "afuera sigue la visita")
end)

local function item(px, py, o)
  local it = { px = px, py = py, t = 20, w = 60, h = 12, wm = 70, hm = 12, prioridad = 1 }
  for k, v in pairs(o or {}) do it[k] = v end
  return it
end
local function chocan(a, b) return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] end
local function encimados(items)
  local n = 0
  for i = 1, #items do for j = i + 1, #items do
    if items[i].caja and items[j].caja and chocan(items[i].caja, items[j].caja) then n = n + 1 end
  end end
  return n
end
local SIN = { lw = 400, lh = 300, x0 = 0, x1 = 400, y0 = 0, y1 = 300 }
local CONM = { lw = 400, lh = 300, x0 = -150, x1 = 550, y0 = 0, y1 = 300 }
PASO("Rotulos: junto a su calavera si cabe", function()
  REVISA(Ro.Acomodar({}, {}, {}, SIN) == 0, "sin jefes")
  local a = item(200, 100)
  REVISA(Ro.Acomodar({ a }, { { 190, 90, 210, 110, dueno = a } }, {}, SIN) == 0 and a.lugar == "cerca" and a.vecino == "abajo", "uno solo no va abajo")
  REVISA(a.caja[1] == 170 and a.caja[2] == 115 and a.caja[3] == 230 and a.caja[4] == 127 and a.alinear == "CENTER" and not a.gx, "la caja de abajo")
  local b = item(200, 292)
  Ro.Acomodar({ b }, {}, {}, SIN)
  REVISA(b.vecino == "arriba" and b.caja[4] <= 300, "en el borde de abajo se sale")
  a = item(200, 100) Ro.Acomodar({ a }, {}, { 200, 121, 4 }, SIN)
  REVISA(a.lugar == "cerca" and a.vecino == "arriba", "tapó un punto rojo")
  a = item(200, 100) Ro.Acomodar({ a }, { { 150, 112, 250, 130 }, { 150, 70, 250, 88 } }, {}, SIN)
  REVISA(a.vecino == "derecha" and a.alinear == "LEFT", "tapó la entrada u otra calavera")
  a = item(200, 100, { w = 450, w2 = 90, h2 = 24 }) Ro.Acomodar({ a }, {}, {}, SIN)
  REVISA(a.lugar == "cerca" and a.dos and a.caja[4] - a.caja[2] == 24, "no lo partió en dos renglones")
  local muchos, menos = item(200, 100, { prioridad = 1 }), item(200, 100, { prioridad = 2 })
  Ro.Acomodar({ menos, muchos }, {}, {}, SIN)
  REVISA(muchos.vecino == "abajo" and menos.vecino ~= "abajo", "el jefe importante no eligió primero")
end)
local function montones(n)
  local items, muros = {}, {}
  for i = 1, n do
    local it = item(190 + (i % 4) * 9, 140 + i * 3, { orden = i })
    items[i] = it
    muros[i] = { it.px - 10, it.py - 10, it.px + 10, it.py + 10, dueno = it }
  end
  return items, muros
end
PASO("Rotulos: muchos juntos, al margen o a un hueco, ninguno encima de otro", function()
  local items, muros = montones(14)
  REVISA(Ro.Acomodar(items, muros, {}, CONM) == 0, "con margen escondió nombres")
  local margen = 0
  for _, it in ipairs(items) do
    REVISA(it.lugar and it.caja, "un nombre sin lugar")
    if it.lugar == "margen" then
      margen = margen + 1
      REVISA(it.gx and (it.caja[3] <= -16 or it.caja[1] >= 416) and it.caja[1] >= -150 and it.caja[3] <= 550, "el margen no es el margen")
      REVISA(it.caja[2] >= -0.5 and it.caja[4] <= 300.5, "la columna se sale")
    end
  end
  REVISA(margen > 0 and encimados(items) == 0, "al margen: " .. margen .. ", encimados: " .. encimados(items))
  items, muros = montones(14)
  local sin = Ro.Acomodar(items, muros, {}, SIN)
  local hueco = 0
  for _, it in ipairs(items) do
    if it.lugar == "hueco" then hueco = hueco + 1 REVISA(it.gx and it.gy, "un hueco sin guía") end
    if it.caja then REVISA(it.caja[1] >= 0 and it.caja[3] <= 400 and it.caja[2] >= 0 and it.caja[4] <= 300, "se salió del plano") end
  end
  REVISA(sin == 0 and hueco > 0 and encimados(items) == 0, "sin margen: " .. sin .. " escondidos, " .. hueco .. " en hueco")
  local solo = item(20, 20, { gx = 9, lugar = "viejo" })
  REVISA(Ro.Acomodar({ solo }, {}, {}, { lw = 40, lh = 40, x0 = 0, x1 = 40, y0 = 0, y1 = 40 }) == 1 and solo.lugar == nil and solo.gx == nil and solo.caja == nil, "sin lugar no lo contó como escondido")
end)

local La, Mm = B.Lanzador, B.Minimapa
local function pon(ruta, v) B.PonerAjuste(ruta, v) TIEMPO(1) end
PASO("Lanzador: solo si lo pides, y según combate y mazmorra", function()
  dentro = false
  pon("ui.launcher", false)
  REVISA(not La.Quiere() and not (La.Boton() and La.Boton():IsShown()), "apagado y a la vista")
  pon("ui.launcherPos", { 300, 200 }) pon("ui.launcher", true)
  local b = La.Boton()
  REVISA(b and b:IsShown() and b:GetName() == "AlfaLauncher", "prendido y no sale")
  local p, rel, rp, x, y = b:GetPoint(1)
  REVISA(p == "CENTER" and rel == UIParent and rp == "BOTTOMLEFT" and x == 300 and y == 200, "no está donde lo pusiste")
  pon("ui.launcherPos", { "a" }) REVISA(select(3, b:GetPoint(1)) == "TOPRIGHT", "un lugar roto no vuelve al de fábrica")
  pon("ui.combat", "hide") pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO(1)
  REVISA(not b:IsShown(), "en pelea con «esconder» sigue")
  pon("ui.combat", "fade")
  REVISA(b:IsShown() and math.abs(b:GetAlpha() - 0.35) < 0.001 and not b:IsMouseClickEnabled(), "«atenuar» no lo deja tenue y sin ratón")
  pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(1)
  REVISA(b:GetAlpha() == 1 and b:IsMouseClickEnabled(), "tras la pelea no volvió")
  pon("ui.instance", "hide")
  CON(B.Cliente, { EnInstancia = function() return true end }, function()
    CON(B, { Guia = { Visible = function() return false end } }, function() REVISA(not La.Quiere(), "en una mazmorra con «esconder»") end)
    CON(B, { Guia = { Visible = function() return true end } }, function() REVISA(La.Quiere(), "con la guía abierta ahí debe salir") end)
    pon("ui.instance", "show") REVISA(La.Quiere(), "en una mazmorra sin «esconder»")
  end)
  pon("ui.instance", nil) pon("ui.combat", nil)
end)
PASO("Lanzador: clic, clic derecho y arrastrar", function()
  local b = La.Boton()
  local que = {}
  CON(Mm, { AbrirAlfa = function(p) que[#que + 1] = "abre " .. tostring(p) end, Menu = function(a) que[#que + 1] = a == b and "menu" or "otro" end }, function()
    b:Click("LeftButton") b:Click("RightButton")
  end)
  REVISA(table.concat(que, ",") == "abre flotante,menu", "los clics: " .. table.concat(que, ","))
  b.GetCenter = function() return 123.6, 77.2 end
  pon("ui.lockHud", true)
  b:GetScript("OnDragStart")(b) b:GetScript("OnDragStop")(b)
  REVISA(type(B.Ajuste("ui.launcherPos")) ~= "table" or B.Ajuste("ui.launcherPos")[1] ~= 124, "fijo y se movió")
  pon("ui.lockHud", false)
  b:GetScript("OnDragStart")(b) b:GetScript("OnDragStop")(b)
  local pos = B.Ajuste("ui.launcherPos")
  REVISA(type(pos) == "table" and pos[1] == 124 and pos[2] == 77, "no guardó dónde lo soltaste")
  b.GetCenter = nil
  pon("ui.lockHud", nil) pon("ui.launcherPos", nil) pon("ui.launcher", false)
  REVISA(not b:IsShown(), "apagado y sigue")
end)
PASO("MinimapButton: en la orilla, cuadrada o redonda, y respeta a otro addon", function()
  pon("maps.minimapButton", true) pon("maps.minimapButtonAngle", 0)
  local b = Mm.Boton()
  local r = Minimap:GetWidth() / 2 + 5
  local function en(x, y) local p, rel, _, bx, by = b:GetPoint(1) return p == "CENTER" and rel == Minimap and math.abs(bx - x) < 0.01 and math.abs(by - y) < 0.01 end
  REVISA(b and b:IsShown() and b:GetName() == "AlfaMinimapButton" and b:GetParent() == Minimap, "no está")
  REVISA(en(r, 0), "a 0 grados no está al este")
  pon("maps.minimapButtonAngle", 450) REVISA(en(0, r), "450 grados no son 90")
  GetMinimapShape = function() return "SQUARE" end
  pon("maps.minimapButtonAngle", 45) REVISA(en(r, r), "en un minimapa cuadrado no va a la esquina")
  GetMinimapShape = nil
  pon("maps.minimapButtonAngle", "x") REVISA(en(r * math.cos(math.rad(225)), r * math.sin(math.rad(225))), "un ángulo roto no es el de fábrica")
  Minimap.GetCenter = function() return 100, 100 end
  Minimap.GetEffectiveScale = function() return 1 end
  CON(_G, { GetCursorPosition = function() return 100, 180 end }, function()
    b:GetScript("OnDragStart")(b) b:GetScript("OnUpdate")(b)
    REVISA(en(0, r), "no sigue al ratón")
    b:GetScript("OnDragStop")(b)
  end)
  REVISA(B.Ajuste("maps.minimapButtonAngle") == 90 and not b:GetScript("OnUpdate"), "no guardó dónde lo soltaste")
  b:ClearAllPoints() b:SetPoint("LEFT", UIParent, "LEFT", 3, 3)
  pon("maps.minimapButtonAngle", 10)
  REVISA(b:GetPoint(1) == "LEFT", "le quitó el lugar a otro addon")
  b:GetScript("OnDragStart")(b) REVISA(not b:GetScript("OnUpdate"), "arrastra lo que acomodó otro addon")
  Minimap.GetCenter, Minimap.GetEffectiveScale = nil, nil
  pon("maps.minimapButton", false) REVISA(not b:IsShown(), "apagado y sigue")
  pon("maps.minimapButton", nil) pon("maps.minimapButtonAngle", nil)
end)
PASO("MinimapButton: el clic, el globo y Alfa oculto", function()
  local dicho, que, oculto = nil, {}, false
  local b = Mm.Boton()
  CON(K.Piezas, { Globo = function(_, _, _, l) dicho = l end }, function()
    CON(B, { Oculto = function() return oculto end, Ocultar = function(v) que[#que + 1] = "ocultar " .. tostring(v) end,
      Emitir = function(m) que[#que + 1] = m end, Ventana = { Puerta = function(p) que[#que + 1] = "por " .. p end, MenuAlfa = function() que[#que + 1] = "menu" end } }, function()
      CON(N, { AvisosSinVer = function() return 3 end, TextoSinVer = function(n) return n .. " avisos" end }, function()
        Mm.Globo(b, "arrastra")
        REVISA(#dicho == 4 and dicho[3][1]:find("3 avisos", 1, true) and dicho[4] == "arrastra", "el globo con avisos")
      end)
      Mm.AbrirAlfa()
      REVISA(table.concat(que, ",") == "por minimapa,TOGGLE_OPTIONS", "el clic: " .. table.concat(que, ","))
      que, oculto = {}, true
      Alfa_OnAddonCompartmentClick("Alfa", "LeftButton") Alfa_OnAddonCompartmentClick("Alfa", "RightButton")
      REVISA(table.concat(que, ",") == "por addons,ocultar false,SHOW_OPTIONS,menu", "desde la lista de addons, oculto: " .. table.concat(que, ","))
      Mm.Globo(b) REVISA(type(dicho[1]) == "table" and dicho[1][1]:find("oculto", 1, true), "oculto y el globo no lo dice")
      Mm.PintarOculto(b) REVISA(b.Icon:GetAlpha() == 0.4, "oculto y no se ve tenue")
      oculto = false Mm.PintarOculto(b) REVISA(b.Icon:GetAlpha() == 1, "de vuelta y sigue tenue")
      Mm.PintarOculto(nil)
    end)
  end)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

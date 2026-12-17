-- Prueba de la 1.4.9 (paquete A, Rutas): la navegación de Rutas por N.Viaje y las mejoras.
--
--   NAV  tu lugar (M.Aqui) y la línea recta (M.LineaRecta) propios; «Toma el grifo»
--        sin la ruta del motor lee tus vuelos de N.Viaje; el peligro del camino
--        pregunta la zona al juego; los tramos propios traen su texto; la piedra en
--        la ruta se lee de N.Viaje.Tramos.
--   R20  «Misiones para ti» en Buscar cerca, de los datos propios (AD.Elegible).
--   R21  «¿De dónde sale?»: los 3 que más lo sueltan (con su %) y el comerciante.
--   R22  «Caza y vende»: el valor de lo que sueltan los que ya cazaste × cuántos hay.
--   R44  Conseguir compara también el precio de comerciante de los datos (buyprice).
--   U48  quitar una meta de tu plan con «Deshacer».
--   O28  las guías guardadas sin los campos fijos; las de hace más de 30 días se podan.
--   O29  Rutas oye el registro de misiones por N.AlDiario (una vez y solo si cambió).
--   U75  «Revisar Alfa» con su botón en vez de mandar a escribir /alfa diagnostico.
PRUEBA_AREA("1.4.9 rutas")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cl = N.Cliente
local V = rawget(_G, "AlfaViaje")
local R = NS_OF("Alfa_Rutas")
local floor, format = math.floor, string.format

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

local avisos = {}
local function conAvisos(fn)
  avisos = {}
  con(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end, PorLya = function() return false end }, fn)
end
local function ultimo() return avisos[#avisos] end

-- El bosque de Elwynn (uiMapID 1429) en el mundo, como en prueba_148_rutas.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function xy(pos)
  if type(pos) ~= "table" then return nil end
  if pos.GetXY then return pos:GetXY() end
  return pos.x, pos.y
end
C_Map.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = xy(pos)
  if not wx then return nil end
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
C_Map.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = xy(pos)
  if not x then return nil end
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
local function mundo(x, y)
  local c, pos = C_Map.GetWorldPosFromMapPos(1429, V2(x / 100, y / 100))
  local wx, wy = pos:GetXY()
  return c, wx, wy
end
local function punto(x, y)
  local c, wx, wy = mundo(x, y)
  return format("%d,%d,%d,10", c, floor(wx), floor(wy))
end
-- Estás en (50, 50) de Elwynn.
local function aqui(fn)
  local c, wx, wy = mundo(50, 50)
  con(Cl, { PosicionEnMapa = function() return 1429, 50, 50 end, PosicionJugador = function() return c, wx, wy end }, fn)
end

local AD = rawget(_G, "AlfaDatos")
PASO("los datos de prueba entran al paquete de Alfa", function()
  REVISA(AD and AD.Agregar and AD.Cargar and AD.Cargar(), "no hay AlfaDatos para la prueba")
  if not (AD and AD.Agregar) then return end
  -- R44: 990301 lo vende el PNJ 990302 (junto a ti) a 120 de cobre; 990311 es un
  -- reactivo (tipo 1) con precio que nadie vende.
  AD.Agregar("objetos", "990301\t;;990302")
  AD.Agregar("objetos_info", "990301\t7;;;120;30;1;20\n990311\t5;;1;80;20;1;20")
  AD.Agregar("pnj", "990302\t" .. punto(52, 50))
  -- R22: el enemigo 990401 (nivel 8-10, vuelve a los 300 s) en 6 puntos cerca; suelta 990402.
  local pts = {}
  for i = 0, 5 do pts[#pts + 1] = punto(55 + i, 55) end
  AD.Agregar("pnj", "990401\t" .. table.concat(pts, "|"))
  AD.Agregar("pnj_info", "990401\t;8;10;;;;300")
  -- R21: 990601 lo sueltan cuatro (40 %, 25 %, 10 % y 5 %).
  AD.Agregar("objetos", "990601\t990602,40,990603,25,990604,10,990605,5;;")
  for i, id in ipairs({ 990602, 990603, 990604, 990605 }) do
    AD.Agregar("pnj", id .. "\t" .. punto(40 + i * 3, 60))
    AD.Agregar("pnj_info", id .. "\t;" .. (5 + i) .. ";" .. (6 + i) .. ";;;;300")
  end
  -- R20: 990501 la da el PNJ 990502 (junto a ti, desde nivel 1); 990503 la da el
  -- mismo PNJ pero pide nivel 30; 990504 la da 990505 (lejos, a más de 2500 yd).
  AD.Agregar("misiones", "990501\t5;1;;;990502;990502;;;;;;12;;;\n990503\t30;30;;;990502;990502;;;;;;12;;;\n990504\t5;1;;;990505;990505;;;;;;12;;;")
  AD.Agregar("pnj", "990502\t" .. punto(51, 51))
  AD.Agregar("pnj", "990505\t" .. punto(5, 5))
  if AD.OlvidarIndices then AD.OlvidarIndices() end
  REVISA(AD.Mision(990501) ~= nil and AD.ObjetoInfo(990301) ~= nil, "los datos de prueba no entraron")
end)

---------------------------------------------------------------------------
PASO("NAV: tu lugar y la línea recta son propios", function()
  REVISA(type(R.Aqui) == "function" and type(R.LineaRecta) == "function", "no existen Rutas.Aqui / Rutas.LineaRecta")
  if not (R.Aqui and R.LineaRecta) then return end
  aqui(function()
    local p = R.Aqui()
    REVISA(p and p.map == 1429 and p.x == 50 and p.y == 50, "tu lugar no sale del cliente")
  end)
  con(Cl, { PosicionEnMapa = function() return nil end }, function()
    REVISA(R.Aqui() == nil, "en una instancia (sin lugar) no da nil")
  end)
  local a, b = { map = 1429, x = 50, y = 50 }, { map = 1429, x = 60, y = 50 }
  local c1, x1, y1 = mundo(50, 50)
  local _, x2, y2 = mundo(60, 50)
  local yd = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  local s = R.LineaRecta(a, b)
  -- (1.5.5, NAV11, a propósito: la cuenta única de N.Viaje, la recta × 1,25 a tu paso; antes yd / 7)
  local V = AlfaNucleo.Viaje
  local quiere = V and V.Segundos and V.Segundos(yd, { recta = true }) or yd / 7
  REVISA(s and math.abs(s - quiere) < 0.01, format("la línea recta no es la cuenta de N.Viaje (%s s): %s", tostring(quiere), tostring(s)))
  REVISA(R.LineaRecta(a, { c = 1, wx = 0, wy = 0 }) == R.LEJOS, "otro continente no es LEJOS")
  REVISA(R.LineaRecta(a, { map = 999999, x = 1, y = 1 }) == nil, "un punto sin mundo no da nil")
  REVISA(c1 == 0, "(el mapa de prueba)")
end)

---------------------------------------------------------------------------
PASO("NAV: «Toma el grifo» sin la ruta del motor lee tus vuelos de N.Viaje", function()
  local Gf = R.Grifo
  local Nav = A.Nav
  REVISA(Gf and V and Nav, "faltan Grifo, AlfaViaje o la flecha del motor")
  if not (Gf and V and Nav) then return end
  Gf.Reiniciar()
  A.Set("nav.travel", false)
  -- Caminas de (5, 5) a (95, 95) de Elwynn (unas 3700 yd); hay un maestro junto a
  -- ti y otro junto a tu destino.
  local c, ax, ay = mundo(5, 6)
  local _, bx, by = mundo(95, 94)
  local nodos = {
    [91001] = { id = 91001, c = c, wx = ax, wy = ay, map = 1429, x = 5, y = 6, nombre = "Villa Dorada, Elwynn" },
    [91002] = { id = 91002, c = c, wx = bx, wy = by, map = 1429, x = 95, y = 94, nombre = "Lejana, Elwynn" },
  }
  local yc, yx, yy = mundo(5, 5)
  local puesto
  con(V, { NodosConocidos = function() return { [91001] = true, [91002] = true } end, Nodo = function(id) return nodos[id] end }, function()
    con(Nav, { GetTarget = function() return { label = "Allá", map = 1429, x = 95, y = 95, kind = "manual" } end, GetRoute = function() return nil end,
      SetTarget = function(m, x, y, l) puesto = { m, x, y, l } return true end }, function()
      con(Cl, { PosicionEnMapa = function() return 1429, 5, 5 end, PosicionJugador = function() return yc, yx, yy end }, function()
        local d, por = Gf.Calcular()
        REVISA(d and d.propio, "sin la ruta del motor no mira tus vuelos (N.Viaje.NodosConocidos): " .. tostring(por))
        if not d then return end
        REVISA(d.nodo == "Villa Dorada" and d.hacia == "Lejana", "los maestros no son los de N.Viaje: " .. tostring(d.nodo) .. " / " .. tostring(d.hacia))
        conAvisos(function() Gf.Llevar(d) end)
        REVISA(puesto and puesto[1] == 1429 and puesto[2] == 5 and puesto[3] == 6, "la flecha no fue al maestro de vuelo por N.Viaje.Destino")

      end)
    end)
  end)
  A.Set("nav.travel", true)
  Gf.Reiniciar()
end)

---------------------------------------------------------------------------
PASO("NAV: el peligro del camino pregunta la zona al juego", function()
  local Pg = R.Peligro
  REVISA(Pg and Pg.ZonaEn, "no existe Peligro.ZonaEn")
  if not (Pg and Pg.ZonaEn) then return end
  con(C_Map, { GetMapInfoAtPosition = function(cont, x, y) return cont == 1415 and { mapID = x < 0.5 and 1429 or 1436 } or nil end }, function()
    con(Cl, { MundoAMapa = function(c, wx) return wx > 0 and 70 or 30, 50 end }, function()
      REVISA(Pg.ZonaEn(0, -10, 0, 1415) == 1429 and Pg.ZonaEn(0, 10, 0, 1415) == 1436, "no lee la zona de C_Map.GetMapInfoAtPosition")
      REVISA(Pg.ZonaEn(0, 10, 0, nil) == nil, "sin continente no da nil")
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("NAV: los tramos propios traen su texto y la piedra se lee de N.Viaje", function()
  local Vj, Hg = R.Viaje, R.Hogar
  REVISA(Vj and Vj.TextoTramo, "no existe Viaje.TextoTramo")
  if Vj and Vj.TextoTramo and V then
    con(V, { Nodo = function(id) return id == 7 and { id = 7, nombre = "Ventormenta, Elwynn" } or nil end }, function()
      REVISA(Vj.TextoTramo({ kind = "fly", nodos = { 3, 7 } }) == "Vuela a Ventormenta", "un vuelo propio no dice a dónde: " .. tostring(Vj.TextoTramo({ kind = "fly", nodos = { 3, 7 } })))
      REVISA(Vj.TextoTramo({ kind = "fly", nodos = { 9 } }) == "Vuela", "un vuelo sin nombre no dice «Vuela»")
    end)
    REVISA(Vj.TextoTramo({ kind = "boat" }) == "Toma el barco" and Vj.TextoTramo({ kind = "hearth" }) == "Usa tu piedra de hogar", "barco o piedra sin su texto")
    REVISA(Vj.TextoTramo({ kind = "walk", label = "Ve al muelle" }) == "Ve al muelle", "el texto del tramo del motor no manda")
    REVISA(Vj.TextoTramo({ kind = "walk" }) == "Camina", "a pie no dice «Camina»")
  end
  if Hg and V then
    con(V, { Tramos = function() return { { kind = "walk" }, { kind = "hearth" } }, 2 end }, function()
      REVISA(Hg.RutaConPiedra(), "Hogar no ve la piedra en N.Viaje.Tramos")
    end)
    con(V, { Tramos = function() return { { kind = "hearth" }, { kind = "walk" } }, 2 end }, function()
      REVISA(not Hg.RutaConPiedra(), "Hogar ve la piedra en un tramo que ya pasó")
    end)
  end
end)

---------------------------------------------------------------------------
PASO("R44: Conseguir compara el precio de comerciante de los datos", function()
  local Cs = R.Conseguir
  REVISA(Cs and Cs.PrecioDeDatos, "no existe Conseguir.PrecioDeDatos")
  if not (Cs and Cs.PrecioDeDatos) then return end
  Cs.OlvidarPrecios()
  local Co = rawget(_G, "AlfaComercio")
  con(Co or {}, { Vendedor = function() return nil end }, function()
    aqui(function()
      local c, quien, pos = Cs.PrecioComerciante(990301)
      REVISA(c == 120, "sin verlo en el juego no sabe el precio de comerciante: " .. tostring(c))
      REVISA(type(quien) == "string" and quien:find("comerciante", 1, true), "no dice dónde se compra: " .. tostring(quien))
      REVISA(pos and pos.mapa == 1429 and math.abs(pos.x - 52) < 1, "no da el lugar del comerciante")
      REVISA(select(2, Cs.Como(990301)) == "vendedor", "no lo ve como algo que se compra")
      REVISA(Cs.PrecioComerciante(990311) == nil, "un reactivo que nadie vende salió con precio de comerciante")
      local texto = Cs.Comparar({ item = 990301, falta = 10, precio = 200 })
      REVISA(type(texto) == "string" and texto:find("comerciante", 1, true), "la comparación no cuenta al comerciante: " .. tostring(texto))
    end)
  end)
  Cs.OlvidarPrecios()
end)

---------------------------------------------------------------------------
PASO("R22: «Caza y vende» con lo que sueltan los que ya cazaste", function()
  local Cs = R.Conseguir
  local Ap = N.Aprende
  REVISA(Cs and Cs.Cazar and Ap and Ap.Datos, "no existe Conseguir.Cazar o N.Aprende")
  if not (Cs and Cs.Cazar and Ap and Ap.Datos) then return end
  local b = Ap.Datos().b
  b[990401] = { k = 10, [990402] = 10 }
  b[990406] = { k = 3, [990402] = 3 } -- (pocos botines: no se fía)
  con(Cs, { Venta = function(id) return id == 990402 and 50 or nil end, NetoSubasta = function() return nil end }, function()
    con(_G, { UnitLevel = function() return 9 end }, function()
      aqui(function()
        local caza = Cs.Cazar(1000)
        REVISA(caza and caza.npc == 990401, "no propone cazar al que ya cazaste: " .. tostring(caza and caza.npc))
        if caza then
          REVISA(caza.valor == 50 and caza.n == 20, format("la cuenta no cuadra: vale %s y pide %s", tostring(caza.valor), tostring(caza.n)))
          REVISA(caza.cuantos == 6 and caza.map == 1429, "no cuenta cuántos hay en su zona")
          REVISA(caza.minutos and caza.minutos > 0 and caza.minutos < 60, "minutos fuera de lugar: " .. tostring(caza.minutos))
        end
        local r = Cs.Oro(GetMoney() + 1000)
        local op
        for _, o in ipairs(r.opciones or {}) do if o.clave == "cazar" then op = o end end
        REVISA(op and op.titulo:find("Caza y vende", 1, true) and op.metas and op.metas[1].modo == "punto", "el plan de oro no trae «Caza y vende»")
      end)
    end)
    -- A nivel 30, un enemigo de nivel 8-10 es gris: no se propone.
    con(_G, { UnitLevel = function() return 30 end }, function()
      aqui(function() REVISA(Cs.Cazar(1000) == nil, "propone cazar grises") end)
    end)
  end)
  b[990401], b[990406] = nil, nil
end)

---------------------------------------------------------------------------
PASO("R21: «¿De dónde sale?» con los tres que más lo sueltan", function()
  local Dd = R.DeDonde
  REVISA(Dd and Dd.Opciones, "no existe DeDonde")
  if not (Dd and Dd.Opciones) then return end
  local ops
  aqui(function() ops = Dd.Opciones(990601) end)
  local suelta = {}
  for _, o in ipairs(ops or {}) do if o.clave:find("^suelta") then suelta[#suelta + 1] = o end end
  REVISA(#suelta == 3, "no son los tres que más lo sueltan: " .. #suelta)
  REVISA(suelta[1] and suelta[1].texto:find("40 %", 1, true) and suelta[3] and suelta[3].texto:find("10 %", 1, true),
    "no van del que más lo suelta al que menos: " .. tostring(suelta[1] and suelta[1].texto))
  REVISA(suelta[1] and suelta[1].titulo:find("nivel 6", 1, true), "no dice el nivel del enemigo: " .. tostring(suelta[1] and suelta[1].titulo))
  local puesto
  con(V, { Destino = function(m, x, y, l) puesto = { m, x, y, l } return { map = m } end, Empezar = function() end }, function()
    conAvisos(function() if suelta[1] then suelta[1].ir() end end)
  end)
  REVISA(puesto and puesto[1] == 1429 and math.abs(puesto[2] - 43) < 1, "«Llévame» no va al que más lo suelta")
  -- Con el comerciante (R44): la opción de comprarlo.
  local opsV
  local Co = rawget(_G, "AlfaComercio")
  con(Co or {}, { Vendedor = function() return nil end }, function() aqui(function() opsV = Dd.Opciones(990301) end) end)
  local vende
  for _, o in ipairs(opsV or {}) do if o.clave == "vende" then vende = o end end
  REVISA(vende and vende.titulo:find("Lo vende", 1, true), "no dice quién lo vende")
  -- En el menú del paso (clic derecho de una meta de juntar).
  local items
  con(K, { Menu = function(_, l) items = l end }, function()
    aqui(function() Dd.Menu(UIParent, 990601) end)
  end)
  REVISA(items and #items >= 3, "el menú no sale")
  -- En combate, espera al final de la pelea.
  conAvisos(function()
    con(_G, { InCombatLockdown = function() return true end }, function() Dd.Menu(UIParent, 990601) end)
  end)
  REVISA(ultimo() and (ultimo().texto or ""):find("en cuanto termine la pelea", 1, true), "en combate no lo deja para después")
end)

---------------------------------------------------------------------------
PASO("R20: «Misiones para ti» en Buscar cerca", function()
  -- (1.8.1: la lista sale de la cuenta de «Para ti», que piensa en el fondo con Tareas.lua: ESPERA_FONDO la deja
  -- terminar; RUN_TIMERS solo corre los temporizadores)
  local CM = R.CercaMisiones
  REVISA(CM and CM.Lista, "no existe CercaMisiones")
  if not (CM and CM.Lista) then return end
  CM.Olvidar()
  -- (1.8.1: quien da 990504 está a ~1880 yd, no a más de 2500: Elwynn no es tan grande. Antes pasaba porque 7 misiones
  -- de la Feria de la Luna Negra, que solo están en la fiesta, llenaban las 8 filas; con la cuenta de «Para ti» ya no
  -- salen. El radio se acorta aquí para que «de lejos» siga siendo de lejos.)
  local radio = CM.RADIO
  CM.RADIO = 1500
  local l, por
  con(_G, { UnitLevel = function() return 5 end }, function()
    aqui(function()
      l, por = CM.Lista()
      for _ = 1, 40 do
        if l then break end
        ESPERA_FONDO(200) RUN_TIMERS(2)
        l, por = CM.Lista()
      end
    end)
  end)
  REVISA(l, "la lista no llegó: " .. tostring(por))
  if not l then return end
  local hay = {}
  for _, e in ipairs(l) do hay[e.qid] = e end
  REVISA(hay[990501], "no sale la misión que puedes tomar junto a ti")
  REVISA(not hay[990503], "sale una misión de nivel 30 a nivel 5")
  REVISA(not hay[990504], "sale una misión de lejos (más de 2500 yd)")
  local e = hay[990501]
  REVISA(e and e.lugar and e.lugar.map == 1429 and math.abs(e.lugar.x - 51) < 1, "no da el lugar de quien la da")
  -- La que ya llevas no sale.
  CM.Olvidar()
  con(_G, { UnitLevel = function() return 5 end }, function()
    con(Cl, { EnMision = function(q) return q == 990501 end }, function()
      aqui(function()
        local l2 = CM.Lista()
        for _ = 1, 10 do if l2 then break end ESPERA_FONDO(200) RUN_TIMERS(2) l2 = CM.Lista() end
        local esta = false
        for _, x in ipairs(l2 or {}) do if x.qid == 990501 then esta = true end end
        REVISA(l2 and not esta, "sale una misión que ya llevas")
      end)
    end)
  end)
  -- La página de Buscar cerca y «Llévame».
  local Ce = R.Cerca
  if Ce and Ce.Menu then
    CM.Olvidar()
    con(_G, { UnitLevel = function() return 5 end }, function()
      aqui(function()
        Ce.Menu(nil)
        local F = rawget(_G, "AlfaCercaMenu")
        REVISA(F and F:IsShown(), "Buscar cerca no abrió")
        Ce.Menu(nil, "misiones")
        for _ = 1, 40 do ESPERA_FONDO(200) RUN_TIMERS(2) if CM.Lista() then break end end
        Ce.Repintar()
        REVISA(F and F:IsShown(), "la página de misiones no abrió")
        Ce.Cerrar()
      end)
    end)
  end
  local puesto
  con(V, { Destino = function(m, x, y, l2) puesto = { m, x, y, l2 } return { map = m } end, Empezar = function() end }, function()
    conAvisos(function() CM.Ir(e) end)
  end)
  REVISA(puesto and puesto[1] == 1429, "«Llévame» no puso la flecha en quien la da")
  CM.RADIO = radio
  CM.Olvidar()
end)

---------------------------------------------------------------------------
PASO("U48: quitar una meta con «Deshacer»", function()
  local Pl = R.Planes
  local pl = Pl and Pl.Nuevo("Prueba U48", { { tipo = "oro", cobre = 500 }, { tipo = "oro", cobre = 900 }, { tipo = "oro", cobre = 1200 } }, "oro")
  REVISA(pl and #pl.metas == 3, "no armó el plan")
  if not pl then return end
  local uid = pl.metas[2].uid
  conAvisos(function() Pl.QuitarMeta(pl.id, uid, true) end)
  REVISA(#Pl.De(pl.id).metas == 2, "no quitó la meta")
  local a = ultimo()
  local deshacer
  for _, ac in ipairs(a and a.acciones or {}) do if ac.texto == "Deshacer" then deshacer = ac end end
  REVISA(deshacer, "el aviso no trae «Deshacer»")
  if deshacer then deshacer.alClic() end
  local m = Pl.De(pl.id).metas
  REVISA(#m == 3 and m[2].uid == uid, "«Deshacer» no la devolvió a su lugar")
  REVISA(not Pl.DeshacerQuitar(), "se puede deshacer dos veces")
  Pl.Borrar(pl.id)
end)

---------------------------------------------------------------------------
PASO("O28: guías guardadas sin campos fijos; las de hace un mes se podan", function()
  local G = R.Guias
  REVISA(G and G.Compacta and G.Restaurar, "no existen Guias.Compacta / Guias.Restaurar")
  if not (G and G.Compacta and G.Restaurar) then return end
  local r = R.NuevaRuta("Prueba O28", {})
  local p = R.Personaje()
  local id = G.IdRuta(r.id)
  local pasos = { { title = "Uno", goals = { { t = "note", text = "nada" } } } }
  REVISA(G.Instalar(G.Def(id, "Prueba O28", pasos, { zone = 1429 })), "no instaló la guía")
  local g = p.guias[r.id]
  REVISA(g and g.pack == nil and g.category == nil and g.keywords == nil and g.author == nil, "la guía guardó los campos fijos")
  REVISA(g and g.zone == 1429 and g.steps and g.t, "la guía no guardó lo suyo (zona, pasos, fecha)")
  -- Una vieja, entera y sin fecha: se compacta y su mes empieza hoy.
  p.guias[r.id] = R.Copia(G.Def(id, "Prueba O28", pasos))
  G.Restaurar()
  g = p.guias[r.id]
  REVISA(g and g.pack == nil and g.t, "la guía de antes no se compactó")
  -- Sin usar hace 31 días: se poda (la ruta sigue).
  g.t = time() - 31 * 86400
  G.Restaurar()
  REVISA(p.guias[r.id] == nil, "la guía sin usar hace un mes no se podó")
  REVISA(R.Ruta(r.id) ~= nil, "se borró la ruta al podar su guía")
  -- La ruta en marcha no se poda aunque sea vieja.
  G.Instalar(G.Def(id, "Prueba O28", pasos))
  p.guias[r.id].t = time() - 40 * 86400
  local antes = p.activa
  p.activa = r.id
  G.Restaurar()
  REVISA(p.guias[r.id] ~= nil, "se podó la guía de tu ruta en marcha")
  p.activa = antes
  R.BorrarRuta(r.id)
end)

---------------------------------------------------------------------------
PASO("O29: Rutas oye el registro de misiones una vez y solo si cambió", function()
  local La = R.ListaAviso
  REVISA(La and La.Revisar and N.AlDiario, "falta ListaAviso o N.AlDiario")
  if not (La and La.Revisar and N.AlDiario) then return end
  local veces = 0
  local hay = {}
  local function log()
    return {
      GetNumQuestLogEntries = function() return #hay, #hay end,
      GetInfo = function(i) return hay[i] and { questID = hay[i], isHeader = false } or nil end,
      IsComplete = function() return false end, GetQuestObjectives = function() return {} end,
    }
  end
  local QL = log()
  con(La, { Revisar = function() veces = veces + 1 end }, function()
    con(C_QuestLog, QL, function()
      if N.RevisarDiario then N.RevisarDiario() end
      RUN_TIMERS(5)
      veces = 0
      -- Una ráfaga sin cambios en el registro: nada.
      for _ = 1, 6 do FIRE_EVENT("QUEST_LOG_UPDATE") end
      RUN_TIMERS(5)
      REVISA(veces == 0, "una ráfaga sin cambios hizo que Rutas releyera el registro " .. veces .. " veces")
      -- Una misión nueva en el registro: una vez.
      hay = { 990501 }
      for _ = 1, 6 do FIRE_EVENT("QUEST_LOG_UPDATE") end
      RUN_TIMERS(5)
      REVISA(veces == 1, "con un cambio de verdad releyó " .. veces .. " veces (una)")
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("U75: «Revisar Alfa» con su botón", function()
  local Ce = R.Cerca
  local Nav = A.Nav
  if not (Ce and Nav) then return end
  conAvisos(function()
    -- puente 1.5.0 (oleada 3, C): el buscador es de Rutas (CercaBuscar.lua); sin él, el aviso.
    con(R, { CercaBuscar = false }, function() Ce.Ir("auction") end)
  end)
  local a = ultimo()
  REVISA(a and not (a.texto or ""):find("/alfa", 1, true), "el aviso manda a escribir un comando: " .. tostring(a and a.texto))
  REVISA(a and a.accion and a.accion.texto == "Revisar Alfa", "el aviso no trae «Revisar Alfa»")
  REVISA(R.AccionRevisar and R.AccionRevisar() and R.AccionRevisar().texto == "Revisar Alfa", "no existe Rutas.AccionRevisar")
end)

PRUEBA_FIN("1.4.9 rutas")

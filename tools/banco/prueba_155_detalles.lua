-- Prueba de la 1.5.5 (equipo H1, tercera ronda): los detalles que quedaban en Rutas y en Hoy.
--
-- Lo que quedó pendiente en las notas de la 1.5.5 (seguir.md, planes.md, analisis-planes.md):
--   1. El rastreador sacaba su propio tiempo (la recta × 1,25 a tu paso) aunque la flecha, caminando,
--      dijera otro (ella cuenta cuánto te acercas) o la tarjeta del muelle; su rumbo era la recta al
--      destino y no hacia donde acaba lo que dice la flecha. Sin muestra, la recta / tu paso.
--   2. NAV11: M.LineaRecta (recta / 7, sin rodeo) y el «Toma el grifo» (7 yd/s y 1,25 propios) no
--      contaban como N.Viaje (la recta × 1,25 a tu paso): un «≈ 4 min» de una lista era otro número.
--   3. PL18: «Juntar 40 menas» → «Fundir 40 barras»: lo ya fundido no contaba (juntabas de más).
--   4. PL20: «Llegaste a tu tope: toca ir con el instructor» también para Cocina, Primeros auxilios
--      y Pesca (libro o misión); la ficha no decía nada con un oficio topado.
--   5. La Biblioteca leía g.stepCount, que nadie llena: nunca decía el tiempo ni los pasos.
--   6. Hoy, en un viaje de varios tramos, «Hacia: X» decía el destino final, no el tramo de ahora.
-- Con el código de antes falla en los pasos 1 a 6 (tools/falla_antes.py).
PRUEBA_AREA("1.5.5 los detalles de Rutas y Hoy")
Alfa.Hidden = function() return false end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local Ru = NS_OF("Alfa_Rutas")
local Ini = NS_OF("Alfa_Inicio")
local Rs = Ru and Ru.Rastreador
local format, sqrt, floor, abs = string.format, math.sqrt, math.floor, math.abs

-- El mundo: Elwynn en yardas (como prueba_155_seguir), un humano de nivel 30.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
local CM = C_Map
local viejoMapa = { CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition }
CM.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = XY(pos)
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
CM.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = XY(pos)
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
UnitFactionGroup = function() return "Alliance", "Alianza" end
local nivelJugador = 30
UnitLevel = function() return nivelJugador end
UnitRace = function() return "Humano", "Human", 1 end
local yo = { c = 0, wx = -9465, wy = 16.8 }
CM.GetBestMapForUnit = function() return 1429 end
CM.GetPlayerMapPosition = function() local _, p = CM.GetMapPosFromWorldPos(0, V2(yo.wx, yo.wy)) return p or V2(0.5, 0.5) end
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "Orientacion", function() return 0 end)
UnitPosition = function() return yo.wx, yo.wy, 0, 0 end
GetPlayerFacing = function() return 0 end
local correr = 7
GetUnitSpeed = function() return 0, correr, correr, 4.72 end
NOW = NOW + 40

local META = { c = 0, wx = -8913, wy = -133 } -- la Abadía de Villanorte, desde Villadorada
local function hacia(yd)
  local dx, dy = META.wx - yo.wx, META.wy - yo.wy
  local l = sqrt(dx * dx + dy * dy)
  yo.wx, yo.wy = yo.wx + dx / l * yd, yo.wy + dy / l * yd
end
local function limpio()
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  if S then S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1 end
  if VP.OlvidarMuestra then VP.OlvidarMuestra() end
  yo.wx, yo.wy, correr = -9465, 16.8, 7
end

---------------------------------------------------------------------------
PASO("1. El rastreador dice el tiempo y el rumbo de la flecha, también caminando", function()
  REVISA(Rs and Rs.ComoLaFlecha and Rs.Distancia, "no está el rastreador")
  if not (Rs and Rs.Distancia) then return end
  local Arrow = V.Flecha and V.Flecha()
  REVISA(Arrow and Arrow.frame, "no está la flecha")
  if not (Arrow and Arrow.frame) then return end
  limpio()
  -- derecho (sin camino medido) y caminando hacia la Abadía: la flecha cuenta cuánto te acercas
  CON(V, { Camino = function() return nil, "prueba" end }, function()
    local t = V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
    Arrow:OnTarget(t)
    for _ = 1, 10 do
      hacia(3)
      NOW = NOW + 0.3
      if Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", 0.3) else Arrow:Refresh() end
    end
    local eta = Arrow.etaText:IsShown() and Arrow.etaText:GetText() or ""
    local txt, _, _, seg = Rs.Distancia()
    local dicho = seg and N.Duracion(seg, seg >= 120) or "(nada)"
    REVISA(seg and eta ~= "" and eta:find(dicho, 1, true),
      format("caminando, la flecha dice «%s» y el rastreador «%s» (%s)", eta, dicho, tostring(txt)))
    V.Soltar()
    Arrow:OnTarget(nil)
  end)
  limpio()
  -- lo que dice la muestra de la flecha: su tiempo (4.º), false = sin tiempo, y su rumbo (5.º, 6.º)
  local t = V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
  local dn = META.wx - yo.wx -- (la Abadía queda al norte, la recta)
  REVISA(dn > 0, "la Abadía no queda al norte")
  CON(V, { UltimaMuestra = function() return "travel", 800, false, 333, 0, 800, 0.1 end }, function()
    local d, s, n, o = Rs.ComoLaFlecha()
    REVISA(d == 800 and s == 333 and o == 800, format("el rastreador no toma lo de la flecha: %s yd, %s s, rumbo %s/%s", tostring(d), tostring(s), tostring(n), tostring(o)))
    local txt, _, _, seg = Rs.Distancia()
    REVISA(seg == 333, "el rastreador no dice el tiempo de la flecha: " .. tostring(seg))
    REVISA(type(txt) == "string" and txt:find(N.Textos({})["al oeste"], 1, true),
      "el rumbo no es hacia donde acaba lo que dice la flecha (al oeste): " .. tostring(txt))
  end)
  CON(V, { UltimaMuestra = function() return "travel", 800, false, false, 0, 800, 0.1 end }, function()
    local _, _, _, seg = Rs.Distancia()
    REVISA(not seg, "la flecha no dice tiempo y el rastreador sí: " .. tostring(seg))
  end)
  -- sin muestra: la cuenta de todo Alfa (la recta × 1,25 a tu paso), no la recta / tu paso
  CON(V, { UltimaMuestra = function() return nil end }, function()
    local _, _, _, seg = Rs.Distancia()
    local quiere = V.SegundosEntre(nil, META)
    REVISA(seg and quiere and abs(seg - quiere) < 1, format("sin muestra el rastreador dice %s s; la cuenta de N.Viaje, %s s", tostring(seg), tostring(quiere)))
  end)
  V.Soltar()
end)

---------------------------------------------------------------------------
PASO("2. NAV11: las listas y «Toma el grifo» cuentan como N.Viaje", function()
  limpio()
  local a, b = { map = 1429, x = 40, y = 40 }, { map = 1429, x = 70, y = 60 }
  for _, vel in ipairs({ 7, 11.2 }) do
    correr = vel
    NOW = NOW + 1
    local s = Ru.LineaRecta(a, b)
    local q = V.SegundosEntre(a, b)
    REVISA(s and q and abs(s - q) < 0.01, format("a %.1f yd/s M.LineaRecta dice %s s y N.Viaje %s s", vel, tostring(s), tostring(q)))
  end
  correr = 7
  NOW = NOW + 1
  REVISA(Ru.LineaRecta(a, { c = 1, wx = 0, wy = 0 }) == Ru.LEJOS, "otro continente no es M.LEJOS")
  -- las yardas siguen siendo yardas (Datos: la altura y la distancia; antes segundos × 7)
  local BD = Ru.BD
  if BD and BD.Distancia then
    local _, yd = V.SegundosEntre(a, b)
    REVISA(abs((BD.Distancia(a, b) or 0) - yd) < 0.5, "BD.Distancia no da yardas: " .. tostring(BD.Distancia(a, b)) .. " contra " .. yd)
  end
  -- lo más cerca sigue siendo lo más cerca, a pie y montado
  if BD and BD.Cerca then
    local lugares = { { map = 1429, x = 80, y = 80 }, { map = 1429, x = 41, y = 42 }, { map = 1429, x = 60, y = 30 } }
    for _, vel in ipairs({ 7, 11.2 }) do
      correr = vel
      NOW = NOW + 1
      local mejor = BD.Cerca(lugares, a)
      REVISA(mejor == lugares[2], format("a %.1f yd/s lo más cerca cambió", vel))
    end
  end
  -- «Toma el grifo»: a pie, la cuenta de N.Viaje (montado, también)
  local Gf = Ru.Grifo
  REVISA(Gf and Gf.Calcular, "no está «Toma el grifo»")
  if Gf and Gf.Calcular then
    local legs = { { kind = "walk", seconds = 20, rest = 10, from = {}, to = {} },
      { kind = "fly", seconds = 60, rest = 0, nodos = { 2, 4 }, from = {}, to = {} } }
    correr = 11.2
    NOW = NOW + 1
    local t = V.Destino(1429, 90, 90, "Lejos")
    CON(V, { Tramos = function() return legs, 1, "propio" end }, function()
      local d, motivo = Gf.Calcular()
      local quiere = V.SegundosEntre(Ru.Aqui(), { map = 1429, x = 90, y = 90 })
      REVISA(d and quiere and abs(d.camina - quiere) < 1,
        format("montado, «Toma el grifo» dice que a pie son %s s y N.Viaje %s s (%s)", tostring(d and d.camina), tostring(quiere), tostring(motivo)))
    end)
    V.Soltar()
  end
  correr = 7
  -- «Cerrar mis misiones» sin coordenadas del mundo: por el tamaño del mapa (antes «1 % ≈ 35 yd»)
  local viejoTam = CM.GetMapWorldSize
  CM.GetMapWorldSize = function(m) if m == 9999 then return 1000, 500 end return nil end
  local yd = Ru.YardasMapa and Ru.YardasMapa({ map = 9999, x = 10, y = 10 }, { map = 9999, x = 20, y = 10 })
  REVISA(yd and abs(yd - 100) < 0.5, "sin coordenadas del mundo, 10 % de un mapa de 1000 yd no son 100 yd: " .. tostring(yd))
  CM.GetMapWorldSize = viejoTam
end)

---------------------------------------------------------------------------
PASO("3. PL18: lo ya fundido cuenta como mena (no juntas de más)", function()
  local Cs, Pl = Ru.Conseguir, Ru.Planes
  REVISA(Cs and Cs.Armar and Cs.Metas and Pl and Pl.NuevaMeta and Pl.Estado, "no está «Un plan para conseguir…»")
  if not (Cs and Pl) then return end
  local MENA, BARRA, ESTANO, BESTANO, BRONCE = 2770, 2840, 2771, 3576, 2841
  local RECETAS = {
    [BARRA] = { item = BARRA, linea = 186, spell = 2657, rinde = 1, reagents = { { item = MENA, count = 1 } } },
    [BESTANO] = { item = BESTANO, linea = 186, spell = 3304, rinde = 1, reagents = { { item = ESTANO, count = 1 } } },
    [BRONCE] = { item = BRONCE, linea = 186, spell = 2659, rinde = 2, reagents = { { item = BARRA, count = 1 }, { item = BESTANO, count = 1 } } },
  }
  local bolsas = {}
  local Of = Ru.OficiosGuia
  -- (1.5.9: con Minería; sin el oficio, un plan dice «cómpralo»)
  local hab = Of.Habilidad
  Of.Habilidad = function(l, ...) if l == 186 then return 150, 150 end return hab(l, ...) end
  local function armar(id, n)
    local plan
    CON(Cs, { Receta = function(x) return RECETAS[x] end, Tienes = function(x) return bolsas[x] or 0, 0 end,
      Como = function() return "juntar", "recoleccion" end, Precio = function() return nil end,
      CostoMaterial = function() return nil end }, function()
      CON(Of, { Otros = function() return 0, {} end }, function() plan = Cs.Armar(id, n) end)
    end)
    local metas = {}
    for i, m in ipairs(Cs.Metas(plan)) do metas[i] = Pl.NuevaMeta(m) end
    return plan, metas
  end
  local function de(metas, item) for _, m in ipairs(metas) do if m.item == item then return m end end end
  local function estado(m)
    local hecha, actual, total, txt
    CON(Cl, { CuantosObjetos = function(item) return bolsas[item] or 0 end }, function()
      hecha, actual, total, txt = Pl.Estado(m)
    end)
    return hecha, actual, total, txt
  end
  -- 40 barras de cobre: juntas 40 menas y fundes 40
  local _, metas = armar(BARRA, 40)
  local mena = de(metas, MENA)
  REVISA(mena and mena.cantidad == 40, "no hay «Juntar 40 menas»")
  REVISA(mena and mena.equivale and mena.equivale[BARRA] == 1, "la meta de menas no sabe que una barra vale una mena")
  -- juntaste 30 y fundiste 20: tienes 10 menas y 20 barras -> 30 de 40
  bolsas = { [MENA] = 10, [BARRA] = 20 }
  local hecha, actual, _, txt = estado(mena)
  REVISA(not hecha and actual == 30, format("con 10 menas y 20 barras fundidas la meta dice %s de 40 (%s)", tostring(actual), tostring(txt)))
  -- juntaste las 40 (20 ya fundidas): la meta de juntar está hecha
  bolsas = { [MENA] = 20, [BARRA] = 20 }
  hecha = estado(mena)
  REVISA(hecha, "con 20 menas y 20 barras ya fundidas te pide seguir juntando")
  local falta
  CON(Cl, { CuantosObjetos = function(item) return bolsas[item] or 0 end }, function() falta = Pl.Falta and Pl.Falta(mena) end)
  REVISA(falta == 0, "Llévame juntaría de más: faltan " .. tostring(falta))
  -- las barras que ya tenías al armar el plan no salieron de lo que juntas
  bolsas = { [BARRA] = 10 }
  _, metas = armar(BARRA, 40)
  mena = de(metas, MENA)
  REVISA(mena and mena.cantidad == 30, "con 10 barras ya en bolsas no pide 30 menas: " .. tostring(mena and mena.cantidad))
  bolsas = { [MENA] = 10, [BARRA] = 20 }
  _, actual = estado(mena)
  REVISA(actual == 20, "las 10 barras que ya tenías contaron como menas: " .. tostring(actual) .. " de 30")
  -- en cadena: 20 de bronce = 10 barras de cobre + 10 de estaño (rinde 2): una de bronce vale media mena
  bolsas = {}
  _, metas = armar(BRONCE, 20)
  mena = de(metas, MENA)
  REVISA(mena and mena.equivale and abs((mena.equivale[BRONCE] or 0) - 0.5) < 0.001,
    "una barra de bronce no vale media mena de cobre: " .. tostring(mena and mena.equivale and mena.equivale[BRONCE]))
  bolsas = { [MENA] = 2, [BARRA] = 4, [BRONCE] = 8 }
  _, actual = estado(mena)
  REVISA(actual == 10, "2 menas + 4 barras + 8 de bronce no son las 10 menas de cobre: " .. tostring(actual))
  bolsas = {}
end)

---------------------------------------------------------------------------
PASO("4. PL20: un oficio en su tope dice cómo se aprende el rango que sigue", function()
  local As = Ru.Asistente
  REVISA(As and As.TopeOficio and As.TextoTope and As.Opciones, "el asistente no sabe de un oficio en su tope")
  if not (As and As.TopeOficio) then return end
  local habilidad = { [185] = { 150, 150 }, [129] = { 225, 225 }, [186] = { 150, 150 }, [164] = { 225, 225 }, [356] = { 150, 150 } }
  local L = N.Textos({})
  nivelJugador = 40
  -- sin los datos de Alfa cargados: la regla clásica
  CON(_G, { AlfaDatos = CON_NADA }, function()
    CON(Cl, { RangoOficio = function(l) local h = habilidad[l] if h then return h[1], h[2] end return nil end }, function()
      local function como(l) local t = As.TopeOficio(l) return t and t.como, t end
      REVISA(como(185) == "libro", "Cocina 150/150: Experto no se aprende con un libro: " .. tostring(como(185)))
      REVISA(como(129) == "mision", "Primeros auxilios 225/225: Artesano no se aprende con una misión: " .. tostring(como(129)))
      REVISA(como(356) == "libro", "Pesca 150/150: Experto no se aprende con un libro: " .. tostring(como(356)))
      REVISA(como(186) == "instructor", "Minería 150/150: Experto no es con el instructor: " .. tostring(como(186)))
      nivelJugador = 30
      local c, t = como(164)
      REVISA(c == "nivel" and t.nivel == 35, "Herrería 225/225 a nivel 30: no dice que Artesano pide nivel 35: " .. tostring(c))
      REVISA(As.TextoTope(t):find(L["el rango %s pide nivel %d."]:format(L["Artesano"], 35), 1, true), "el texto no dice el nivel: " .. tostring(As.TextoTope(t)))
      nivelJugador = 40
      -- el asistente: la tarjeta de Cocina ya no dice «toca ir con el instructor»
      CON(Ru.OficiosGuia, { Mios = function() return { { linea = 185, rank = 150, max = 150, secundario = true } } end }, function()
        local ops = As.Opciones("profesiones")
        local texto = ops[1] and ops[1].texto or ""
        REVISA(not texto:find(L["Llegaste a tu tope (%d): toca ir con el instructor."]:format(150), 1, true)
          and texto:find(L["el rango %s se aprende con un libro."]:format(L["Experto"]), 1, true),
          "el asistente dice para Cocina: " .. texto)
      end)
    end)
    -- la ficha: «Lo que sigue» con el oficio topado
    local Fi = Ini and Ini.Ficha
    REVISA(Fi and Fi.LoQueSigue, "no está la ficha")
    if Fi and Fi.LoQueSigue then
      local d = { oficios = { { linea = 185, nombre = "Cocina", r = 150, m = 150, secundario = true },
        { linea = 356, nombre = "Pesca", r = 225, m = 225, secundario = true } }, recargas = {} }
      local hay = {}
      for _, s in ipairs(Fi.LoQueSigue(d)) do hay[#hay + 1] = s.texto end
      local todo = table.concat(hay, " | ")
      REVISA(todo:find("Cocina", 1, true) and todo:find(L["el rango %s se aprende con un libro."]:format(L["Experto"]), 1, true),
        "la ficha no dice cómo sube Cocina: " .. todo)
      REVISA(todo:find("Pesca", 1, true) and todo:find(L["el rango %s se aprende con una misión."]:format(L["Artesano"]), 1, true),
        "la ficha no dice cómo sube Pesca: " .. todo)
    end
  end)
  -- con los datos de Alfa ya cargados (si el banco los trae): sale de la guía del oficio, sin errores
  local AD = rawget(_G, "AlfaDatos")
  if type(AD) == "table" and AD.Listo and AD.Listo() and AD.ObjetosListos and AD.ObjetosListos() then
    CON(Cl, { RangoOficio = function(l) local h = habilidad[l] if h then return h[1], h[2] end return nil end }, function()
      local ok, t = pcall(As.TopeOficio, 186)
      REVISA(ok and t and (t.como == "instructor" or t.como == "mazmorra"), "con los datos, Minería: " .. tostring(ok and t and t.como or t))
    end)
  end
  nivelJugador = 30
end)

---------------------------------------------------------------------------
PASO("5. La Biblioteca dice cuántos pasos y cuánto te toma cada guía", function()
  local B, H = Ru.Biblioteca, Ru.Hora
  local G = rawget(_G, "AlfaGuia")
  REVISA(B and B.TiempoDe and G and G.Registrar, "no está la Biblioteca")
  if not (B and B.TiempoDe and G and G.Registrar) then return end
  local ok = G.Registrar({ id = "prueba/h1-biblioteca", esquema = 1, categoria = "prueba", niveles = { 1, 10 }, zona = 1429,
    pasos = "Z1429\nA783@823\n-- una nota\nE783@197 A7@197\n\nH7\nE7@197\n" })
  REVISA(ok, "no se registró la guía de prueba")
  local g = Ru.Guias.Info("prueba/h1-biblioteca")
  CON(H, { EstimadoPasos = function(n, id) if id then return 47 end return n and n * 6 end }, function()
    local t = g and B.TiempoDe(g)
    REVISA(t and t:find(N.Duracion(4 * 6 * 60, true), 1, true), "la Biblioteca no dice el tiempo de una guía de 4 pasos: " .. tostring(t))
    local lineas = g and table.concat(B.LineasDetalle(g), " | ") or ""
    REVISA(lineas:find(Ru.Plural(4, N.Textos({})["%d paso"], N.Textos({})["%d pasos"]), 1, true), "el detalle no dice «4 pasos»: " .. lineas)
    -- una guía de oficio: lo que te falta de ella (Hora.EstimadoPasos con su id)
    local Of = Ru.OficiosGuia
    local id = Of and Of.Id and Of.Id(185)
    local go = id and Ru.Guias.Info(id)
    local to = go and B.TiempoDe(go)
    REVISA(to and to:find(N.Duracion(47 * 60, true), 1, true), "la guía de Cocina no dice su tiempo: " .. tostring(to))
  end)
  if G.Quitar then G.Quitar("prueba/h1-biblioteca") end
end)

---------------------------------------------------------------------------
PASO("6. Hoy: en un viaje de varios tramos, «Hacia» dice el tramo de ahora", function()
  local P = Ini and Ini.Pagina
  REVISA(P and P.InsigniasPaso and P.TramoAhora, "Hoy no sabe del tramo de ahora")
  if not (P and P.InsigniasPaso) then return end
  limpio()
  V.Destino(1429, 50, 50, "La Abadía", { mundo = META })
  local L = N.Textos({})
  local legs = {
    { kind = "walk", from = {}, to = {}, label = "Camina hasta el barco" },
    { kind = "boat", from = { name = "Puerto de Menethil" }, to = { name = "Auberdine" } },
    { kind = "walk", from = {}, to = {} },
  }
  local function hacia(ci)
    local out
    CON(V, { Tramos = function() return legs, ci, "propio" end }, function()
      for _, i in ipairs(P.InsigniasPaso({ titulo = "Entrega algo", metas = {} })) do
        if type(i[1]) == "string" and i[1]:find(L["Hacia: %s"]:gsub("%%s", ""), 1, true) then out = i[1] end
      end
    end)
    return out or "(sin «Hacia»)"
  end
  local quiere = L["Hacia: %s"]:format(L["%s · luego %s"]:format("Puerto de Menethil", "Auberdine"))
  local dice = hacia(1)
  REVISA(dice == quiere, format("caminando al muelle Hoy dice «%s» (se esperaba «%s»)", dice, quiere))
  quiere = L["Hacia: %s"]:format(L["%s · luego %s"]:format("Auberdine", "La Abadía"))
  dice = hacia(2)
  REVISA(dice == quiere, format("a bordo Hoy dice «%s» (se esperaba «%s»)", dice, quiere))
  -- el último tramo (o un viaje de uno): el destino, como siempre
  dice = hacia(3)
  REVISA(dice == L["Hacia: %s"]:format("La Abadía"), "en el último tramo Hoy dice " .. dice)
  -- sin el nombre del muelle: qué es
  legs[2].from = {}
  dice = hacia(1)
  REVISA(dice == L["Hacia: %s"]:format(L["%s · luego %s"]:format(L["el muelle"], "Auberdine")), "sin el nombre del muelle Hoy dice " .. dice)
  V.Soltar()
end)

CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition =
  viejoMapa[1], viejoMapa[2], viejoMapa[3], viejoMapa[4]

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

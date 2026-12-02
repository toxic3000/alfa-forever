-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.5, tercera ronda (equipo H2; docs/notas-1.5.5/datos2.md): los pendientes de datos.
--
-- Lo que quedó pendiente de la segunda ronda (docs/notas-1.5.5/datos.md, seguir.md, planes.md):
--   1. tools/datos.py no traía la habilidad que pide el instructor para enseñar una receta
--      (reqskillvalue: las guías de oficio mandaban a aprender la Hebilla de hierro, 150, con 40)
--      ni cuántos deja un nodo o un botín (el loto negro salía «0,63 por nodo»: es 1 por loto).
--   2. Los comerciantes nuevos de Forever no entraban en «quién lo vende»: Alfa sabía que eran
--      comerciantes, no lo que venden.
--   3. NAV11: cada quien contaba el tiempo a su manera (la recta / 7 en la Enciclopedia y las
--      Mazmorras; otra cuenta en Recolección): ahora la de N.Viaje (V.Segundos, V.SegundosEntre).
--   4. La Enciclopedia armaba una fila por cada uno de los 192 comerciantes de agua (230 filas,
--      22-33 ms): ahora los más cercanos a ti y «y N más».
--   5. NAV6: con la flecha que vuelve a la guía, una vuelta para juntar que pediste tú se soltaba
--      cuando la guía avanzaba estando tú en un nodo.
-- Con los datos reales (los paquetes de dist) y los mapas reales (BANCO_FIEL).
PRUEBA_AREA("1.5.5 datos2")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local V = N.Viaje
local Ap = N.Aprende
local MR = NS_OF("Alfa_Recoleccion")
local Ll, Ruta = MR and MR.Llevar, MR and MR.Ruta
local E = NS_OF("Alfa_Enciclopedia")
local Lk, F = E and E.Lk, E and E.F
local DZ = NS_OF("Alfa_Mazmorras").D
local MN = NS_OF("Alfa_Manada")
local Ma, R = MN and MN.Aprende, MN and MN.Red
local function MIDE(...) print("MIDE: " .. string.format(...)) end
local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end
local function tiene(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end
local function cerca(a, b, tol) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (tol or 0.01) end

-- Casco Antiguo de Ventormenta (donde estaba Toxic) y la posada de Villadorada; Alianza, nivel 35.
local CASCO = { c = 0, wx = -8619.0, wy = 397.2 }
local VILLADORADA = { c = 0, wx = -9461.0, wy = 40.0 }
local function ponerme(p) FIEL_POSICION(p.c, p.wx, p.wy) end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 35 end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end
ponerme(CASCO)
REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
REVISA(AD.CargarObjetos and AD.CargarObjetos(), "no cargó Alfa_Datos_Objetos")
if Ap and Ap.Olvidar then Ap.Olvidar() end

PASO("1. datos.py: la habilidad que pide el instructor para enseñar la receta", function()
  local r = AD.Receta(8768) -- Hebilla de hierro (Herrería)
  REVISA(r and r.aprende == 150, "AlfaDatos.Receta(8768).aprende no dice 150 (la habilidad que pide el instructor): " .. tostring(r and r.aprende))
  REVISA(r and r.instructor ~= nil, "la Hebilla de hierro ya no dice que la enseña un instructor")
  local r2 = AD.Receta(3116)
  REVISA(r2 and r2.aprende == 65, "AlfaDatos.Receta(3116).aprende no dice 65: " .. tostring(r2 and r2.aprende))
  -- Una de libro (sin instructor): nada que pedir.
  local r3 = AD.Receta(9813)
  REVISA(r3 and r3.aprende == nil, "una receta que no enseña un instructor trae habilidad de instructor: " .. tostring(r3 and r3.aprende))
  -- Lo demás de la receta, igual (los campos nuevos van al final).
  REVISA(r and r.objeto == 7071 and r.oficio == 164 and r.amarillo == 150 and #r.reactivos == 1, "la receta perdió sus campos de antes")
end)

PASO("2. datos.py: cuántos da un nodo (y el loto negro: 1 por loto)", function()
  local function obj(item, id)
    local f = AD.FuentesDe(item)
    for _, o in ipairs(f and f.obj or {}) do if o.id == id then return o end end
  end
  local loto = obj(13468, 176589)
  REVISA(loto and loto.cuantos == 1 and loto.veces == 1, "el loto negro no dice 1 por loto: " .. tostring(loto and loto.cuantos) .. " × " .. tostring(loto and loto.veces))
  local flor = obj(2447, 1618) -- flor de paz: de 1 a 3
  REVISA(flor and flor.min == 1 and flor.max == 3 and flor.cuantos == 2, "la flor de paz no dice de 1 a 3: " .. tostring(flor and flor.min) .. "-" .. tostring(flor and flor.max))
  local veta = obj(2770, 1731) -- veta de cobre: 1 mena cada vez, se mina de 2 a 4 veces
  REVISA(veta and veta.cuantos == 1 and veta.vecesMin == 2 and veta.vecesMax == 4, "la veta de cobre no dice que se mina de 2 a 4 veces: " ..
    tostring(veta and veta.vecesMin) .. "-" .. tostring(veta and veta.vecesMax))
  -- Lo que sueltan los PNJ también: alguien que suelta tela de lino de 1 a más.
  local f = AD.FuentesDe(2589)
  local varios = false
  for _, p in ipairs(f and f.pnj or {}) do if (p.max or 1) > 1 then varios = true end end
  REVISA(varios, "ningún PNJ dice que suelta más de una tela de lino")
  -- FuentesTodas (objetos de misión + catálogo) no pierde las cantidades.
  local t = AD.FuentesTodas(2447)
  local ft
  for _, o in ipairs(t and t.obj or {}) do if o.id == 1618 then ft = o end end
  REVISA(ft and ft.cuantos == 2, "AlfaDatos.FuentesTodas perdió cuántos da la flor de paz")
  -- El ritmo de un recurso (AlfaRecoleccion.RitmoDe) con lo que deja cada nodo.
  local AR = rawget(_G, "AlfaRecoleccion")
  REVISA(AR and AR.RitmoDe, "no hay AlfaRecoleccion.RitmoDe")
  if not (AR and AR.RitmoDe) then return end
  local l = AR.RitmoDe(13468)
  MIDE("loto negro: parte %.2f, deja %s, %.2f por nodo, 3 = %s nodos", l and l.parte or -1, tostring(l and l.cuantos), l and l.porNodo or -1, tostring(l and l.nodosPara(3)))
  REVISA(l and l.cuantos == 1 and l.deDatos, "el loto negro no cuenta 1 por loto (sale " .. tostring(l and l.cuantos) .. ")")
  REVISA(l and cerca(l.porNodo, l.parte, 1e-6), "el loto negro no rinde «1 por loto vivo × la parte de su ruta»: " .. tostring(l and l.porNodo))
  local p = AR.RitmoDe(2447)
  REVISA(p and p.cuantos == 2, "la flor de paz no cuenta 2 por nodo (de 1 a 3): " .. tostring(p and p.cuantos))
  local c = AR.RitmoDe(2770)
  MIDE("mena de cobre: deja %s, se mina %s veces, %.2f por vez, 20 = %s veces en %s vetas", tostring(c and c.cuantos), tostring(c and c.veces),
    c and c.porNodo or -1, tostring(c and c.nodosPara(20)), tostring(c and c.vetasPara and c.vetasPara(20)))
  REVISA(c and c.veces == 3 and c.vetasPara and c.vetasPara(20) < c.nodosPara(20), "la mena de cobre no cuenta que una veta se mina varias veces")
end)

---------------------------------------------------------------------------
-- 3. La Enciclopedia con muchos comerciantes
---------------------------------------------------------------------------
PASO("3. la Enciclopedia del agua: los comerciantes más cercanos y «y N más»", function()
  REVISA(Lk and Lk.Sources and F and F.Construir, "no está la Enciclopedia")
  if not (Lk and F) then return end
  ponerme(CASCO)
  local function vendedores(lista)
    local n, primero = 0, nil
    for _, r in ipairs(lista) do
      if r.type == "vendor" then
        n = n + 1
        primero = primero or r
      end
    end
    return n, primero
  end
  if Lk.ResetSources then Lk.ResetSources() end
  local t0 = debugprofilestop()
  local lista = Lk.Sources("item", 159)
  local frio = debugprofilestop() - t0
  -- (otra vez, con lo de AlfaDatos ya leído: lo que cuesta armar las filas)
  if Lk.ResetSources then Lk.ResetSources() end
  t0 = debugprofilestop()
  lista = Lk.Sources("item", 159)
  local ms = debugprofilestop() - t0
  local n, primero = vendedores(lista)
  MIDE("agua: %d filas, %d de comerciantes, %s más; %.1f ms (la primera vez %.1f ms)", #lista, n, tostring(lista.vendedoresOcultos), ms, frio)
  REVISA(n <= 10, "la ficha del agua arma " .. n .. " filas de comerciantes (los 192): debían ser los más cercanos")
  REVISA((lista.vendedoresOcultos or 0) >= 150, "no dice cuántos comerciantes más hay: " .. tostring(lista.vendedoresOcultos))
  REVISA(primero and primero.src and primero.src.npc == 1328, "el primer comerciante no es el de al lado (1328): " .. tostring(primero and primero.src and primero.src.npc))
  -- La ficha: la sección «Se vende en» con los cercanos y «y N más».
  local f = F.Construir("item", 159)
  local s
  for _, x in ipairs(f and f.secciones or {}) do if x.clave == "vendor" then s = x end end
  REVISA(s and (s.ocultas or 0) >= 150 and type(s.alMas) == "function", "la sección de comerciantes no ofrece «y N más»")
  REVISA(s and (s.cuenta or 0) >= 190, "la sección de comerciantes no cuenta a todos: " .. tostring(s and s.cuenta))
  -- «y N más»: ahora sí todos (lo que costaba antes, de una vez).
  if s and s.alMas then s.alMas() end
  local todas = Lk.Sources("item", 159)
  if Lk.ResetSources then Lk.ResetSources() end
  local t1 = debugprofilestop()
  todas = Lk.Sources("item", 159)
  local ms2 = debugprofilestop() - t1
  local n2 = vendedores(todas)
  MIDE("agua con todos: %d filas, %d de comerciantes; %.1f ms (los cercanos: %.1f ms)", #todas, n2, ms2, ms)
  REVISA(n2 >= 190 and not todas.vendedoresOcultos, "«y N más» no arma a todos los comerciantes: " .. n2)
  if Lk.VerTodosVendedores then Lk.VerTodosVendedores("item", 159, false) end
  REVISA(vendedores(Lk.Sources("item", 159)) <= 10, "olvidar «todos» no vuelve a los cercanos")
  -- Con pocos comerciantes, todos de una vez.
  local pocos = Lk.Sources("item", 858) -- (poción de sanación inferior: 7 comerciantes)
  REVISA(vendedores(pocos) == 7 and not pocos.vendedoresOcultos, "un objeto con pocos comerciantes también se recorta: " .. vendedores(pocos))
  -- La ventana: «y N más» se ve bajo los cercanos y al clicarlo salen todos.
  local W = E.V
  if W and W.Abrir and W.Bloques then
    W.Abrir({ kind = "item", id = 159 })
    TIEMPO_CORTO(0.5)
    local function bloque()
      for _, b in ipairs(W.Bloques().secciones or {}) do
        if b:IsShown() and b.alfaS and b.alfaS.clave == "vendor" then return b end
      end
    end
    local b = bloque()
    REVISA(b and b.MasBoton and b.MasBoton:IsShown(), "la ficha del agua no enseña «y N más» bajo los comerciantes")
    if b and b.MasBoton then
      local texto = b.MasBoton.Texto and b.MasBoton.Texto:GetText() or ""
      MIDE("ficha del agua: %d comerciantes a la vista, «%s»", b.alfaN or -1, texto)
      REVISA((b.alfaN or 0) >= 8 and texto:find("más", 1, true), "bajo los comerciantes cercanos no dice «y N más»: " .. texto)
      b.MasBoton:GetScript("OnClick")(b.MasBoton, "LeftButton")
      TIEMPO_CORTO(0.5)
      local b2 = bloque()
      REVISA(b2 and (b2.alfaN or 0) > 10, "clicar «y N más» no enseña más comerciantes: " .. tostring(b2 and b2.alfaN))
    end
    if Lk.VerTodosVendedores then Lk.VerTodosVendedores("item", 159, false) end
    local w = rawget(_G, "AlfaEnciclopediaVentana")
    if w then w:Hide() end
  end
end)

---------------------------------------------------------------------------
-- 4. Lo que vende cada comerciante de Forever
---------------------------------------------------------------------------
local function guid(tipo, id) return tipo .. "-0-1-2-3-" .. id .. "-00AA" end
local NPC, VENDE = nil, {}
local tienda = {
  UnitGUID = function(u) if u == "npc" then return NPC end return "Player-1-00000001" end,
  UnitName = function() return "Tendera" end,
  UnitIsPlayer = function() return false end,
  CheckInteractDistance = function() return true end,
  GetMerchantNumItems = function() return #VENDE end,
  GetMerchantItemID = function(i) return VENDE[i] end,
}
local function abrirTienda(npc, objetos)
  NPC, VENDE = guid("Creature", npc), objetos
  con(_G, tienda, function() FIRE_EVENT("MERCHANT_SHOW") end)
end

PASO("4. lo que vende cada comerciante de Forever entra en «quién lo vende»", function()
  REVISA(Ap and Ap.AlComerciante and Ap.VendeDe, "Alfa no aprende lo que vende un comerciante (Ap.AlComerciante)")
  if not (Ap and Ap.VendeDe) then return end
  ponerme(CASCO)
  -- Una comerciante de Forever (id >= 200000): todo lo que vende.
  abrirTienda(210050, { 159, 880050 })
  local ve = Ap.VendeDe(210050)
  REVISA(#ve == 2 and tiene(ve, 159) and tiene(ve, 880050), "no anotó lo que vende la comerciante de Forever: " .. table.concat(ve, ","))
  REVISA(tiene(AD.VendedoresDe(159), 210050), "AlfaDatos.VendedoresDe(159) no la suma")
  REVISA(tiene(AD.VendedoresDe(880050), 210050), "AlfaDatos.VendedoresDe de un objeto de Forever no la da")
  local v = AD.Vende(210050) or {}
  local hay = false
  for _, x in ipairs(v) do if x.id == 880050 then hay = true end end
  REVISA(hay, "AlfaDatos.Vende(210050) no da lo que le viste vender")
  REVISA(tiene((AD.FuentesTodas(880050) or {}).vende, 210050), "AlfaDatos.FuentesTodas no la cuenta como comerciante")
  -- Uno de las bases (vende agua): solo lo nuevo; lo que las bases ya dicen no se guarda.
  local base = AD.Vende(1328) or {}
  REVISA(#base > 0, "el PNJ 1328 no vende nada en las bases")
  local suyos = {}
  for _, x in ipairs(base) do suyos[#suyos + 1] = x.id end
  local conNuevo = { 880051 }
  for _, i in ipairs(suyos) do conNuevo[#conNuevo + 1] = i end
  abrirTienda(1328, conNuevo)
  local ve2 = Ap.VendeDe(1328)
  REVISA(#ve2 == 1 and ve2[1] == 880051, "de un comerciante de las bases guardó más que lo nuevo: " .. table.concat(ve2, ","))
  REVISA(tiene(AD.VendedoresDe(880051), 1328), "AlfaDatos.VendedoresDe no suma lo nuevo de un comerciante de las bases")
  -- Uno de las bases sin nada nuevo: nada.
  abrirTienda(1328, suyos)
  REVISA(#Ap.VendeDe(1328) == 1, "volver a la misma tienda cambió lo anotado")
  local otro = AD.VendedoresDe(159)
  local otroBase
  for _, n in ipairs(otro) do if n ~= 1328 and n < 200000 then otroBase = n break end end
  local deOtro = {}
  for _, x in ipairs(AD.Vende(otroBase) or {}) do deOtro[#deOtro + 1] = x.id end
  abrirTienda(otroBase, deOtro)
  REVISA(#Ap.VendeDe(otroBase) == 0, "guardó lo que las bases ya dicen de un comerciante")
  -- En combate, nada.
  con(_G, { InCombatLockdown = function() return true end }, function() abrirTienda(210051, { 159 }) end)
  REVISA(#Ap.VendeDe(210051) == 0, "aprendió lo que vende un comerciante en combate")
  -- Sin el paquete cargado, uno de las bases no se anota (no se sabe qué es nuevo); uno de Forever, sí.
  con(AD, { Listo = function() return false end }, function()
    abrirTienda(5111, { 880052 })
    abrirTienda(210052, { 880052 })
  end)
  REVISA(#Ap.VendeDe(5111) == 0 and #Ap.VendeDe(210052) == 1, "sin el paquete, lo de un comerciante de las bases se guardó a ciegas")
  -- Lo guardado: solo ids de objeto, sin precios ni textos.
  local r = Ap.Datos().p[210050]
  for _, x in ipairs(r and r.ve or {}) do REVISA(type(x) == "number", "lo guardado de un comerciante no son solo ids") end
end)

PASO("4b. la manada: lo que vende un comerciante vale con dos lobos", function()
  REVISA(Ma and Ma.Mensaje and R, "La Jauría no comparte lo que vende un comerciante")
  if not (Ma and R) then return end
  -- El mensaje: en pedazos de Ma.VENDE_POR_MENSAJE.
  local muchos = {}
  for i = 1, 25 do muchos[i] = 880100 + i end
  local t = Ma.Mensaje("v", 210070, { ve = muchos })
  REVISA(t and t:find("^1g|v|210070|") and select(2, t:gsub("|", "")) == 2 + Ma.VENDE_POR_MENSAJE, "el mensaje de un comerciante no sale en su pedazo: " .. tostring(t))
  REVISA(t and #t < 200, "el mensaje de un comerciante no cabe: " .. tostring(t and #t))
  con(_G, { IsInGuild = function() return true end }, function()
    local antes = Ma.Pendientes()
    Ma.AlAprender("v", 210070, { ve = muchos })
    REVISA(Ma.Pendientes() == antes + 2, "25 objetos no salieron en 2 mensajes: " .. (Ma.Pendientes() - antes))
  end)
  R.Escuchar()
  local Fa = N.FaccionLetra and N.FaccionLetra() or "A"
  local function llega(cuerpo, quien)
    FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", cuerpo .. "|^2|~" .. Fa, "GUILD", quien, "", "", 0, "")
  end
  con(_G, { IsInGuild = function() return true end }, function()
    llega("1g|v|210080|2320|880060", "Ana-Reino")
    REVISA(not tiene(AD.VendedoresDe(880060), 210080), "un solo lobo bastó para aprender lo que vende")
    llega("1g|v|210080|2320|880060", "Beto-Reino")
    REVISA(tiene(AD.VendedoresDe(880060), 210080), "dos lobos no bastaron para aprender lo que vende un comerciante")
    REVISA(tiene(AD.VendedoresDe(2320), 210080), "lo que dijeron dos lobos no se sumó a lo de las bases")
    local malos = Ma.diag.malos
    llega("1g|v|210081|abc", "Ana-Reino")
    llega("1g|v|210081", "Ana-Reino")
    REVISA(Ma.diag.malos == malos + 2, "un mensaje malo de comerciante no se contó como malo")
  end)
end)

---------------------------------------------------------------------------
-- 5. NAV11: una sola cuenta del tiempo
---------------------------------------------------------------------------
PASO("5. NAV11: la Enciclopedia, las Mazmorras y Recolección cuentan el tiempo como la flecha", function()
  REVISA(V and V.Segundos and V.SegundosEntre, "no está la cuenta única de N.Viaje")
  if not (V and V.Segundos) then return end
  -- Un paso que no es el de fábrica: así se ve si alguien sigue dividiendo entre 7.
  con(_G, { GetUnitSpeed = function() return 0, 9, 9, 4.72 end }, function()
    local a = { map = 1453, x = 40, y = 60 }
    local b = { map = 1453, x = 70, y = 30 }
    local c1, x1, y1 = Lk.AlMundo(a)
    local c2, x2, y2 = Lk.AlMundo(b)
    REVISA(c1 and c2, "no hay mundo para los puntos de prueba")
    if not (c1 and c2) then return end
    local recta = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local quiere = recta * V.RODEO / 9
    local enc = Lk.Viaje(a, b)
    MIDE("%.0f yd en recta: la flecha %.1f s, la Enciclopedia %.1f s, las Mazmorras %.1f s", recta, quiere, enc or -1, DZ and DZ.Lejania(a, b) or -1)
    REVISA(cerca(enc, quiere, 0.05), "la Enciclopedia no cuenta como la flecha (× 1,25 a tu paso): " .. tostring(enc) .. " en vez de " .. quiere)
    REVISA(DZ and cerca(DZ.Lejania(a, b), quiere, 0.05), "las Mazmorras no cuentan como la flecha: " .. tostring(DZ and DZ.Lejania(a, b)))
    -- Recolección: «unos N min a pie» y la vuelta.
    if Ll and Ll.Viaje then
      local z = { distancia = 1400 }
      local v = Ll.Viaje(z)
      local mins = math.max(1, math.floor(V.Segundos(1400, { recta = true, estado = "pie" }) / 60 + 0.5))
      REVISA(v and v.texto and v.texto:find(tostring(mins), 1, true), "Recolección no dice los minutos de N.Viaje: " .. tostring(v and v.texto))
    end
    if Ruta and Ruta.Resumen then
      local t = Ruta.Resumen({ n = 5, largo = 3000 })
      local pie = math.max(1, math.floor(V.Segundos(3000, { estado = "pie" }) / 60 + 0.5))
      REVISA(t and t:find(tostring(pie), 1, true), "la vuelta no dice los minutos de N.Viaje: " .. tostring(t))
    end
    -- AlfaDatos: lo más cercano en recta, con la misma cuenta.
    local m = AD.MasCercano({ 1328 }, { viaje = false })
    REVISA(m and m.yardas and cerca(m.segundos, V.Segundos(m.yardas, { recta = true }), 0.01), "AlfaDatos.MasCercano no cuenta como N.Viaje")
  end)
end)

---------------------------------------------------------------------------
-- 6. NAV6: la vuelta para juntar no se suelta cuando la guía avanza
---------------------------------------------------------------------------
PASO("6. NAV6: tu vuelta para juntar no se suelta cuando la guía avanza estando tú en un nodo", function()
  REVISA(Ruta and Ruta.Crear and V and V.DestinoActual, "no está la Recolección o N.Viaje")
  if not (Ruta and V) then return end
  local B = AlfaBase
  ponerme(VILLADORADA)
  local function armar(op)
    Ruta.Borrar()
    local ok = Ruta.Crear("mineria", { copper_vein = true }, 1429, function(r) if r then Ruta.Guiar() end end, op)
    for _ = 1, 80 do if not Ruta.Calculando() then break end TIEMPO_CORTO(0.2) end
    return ok and Ruta.Actual()
  end
  local r = armar({ cerca = 10 })
  REVISA(r and r.guiando and r.objetivo and V.DestinoActual() == r.objetivo, "la vuelta para juntar no guía")
  if not (r and r.objetivo) then return end
  REVISA(r.objetivo.persistent, "la vuelta que pediste no va retenida (N.Viaje.Retener)")
  -- Llegaste al nodo y, mientras juntas, la guía avanza.
  local t = r.objetivo
  B.Emitir("NAV_ARRIVED", t)
  NOW = NOW + 5
  B.Emitir("ALFA_GUIA_PASO")
  TIEMPO_CORTO(1)
  REVISA(V.DestinoActual() == t and Ruta.Actual() and Ruta.Actual().guiando, "la guía avanzó estando tú en un nodo y la flecha soltó tu vuelta para juntar")
  -- La que pidió un paso de guía sí se va con su paso.
  local g = armar({ cerca = 10, deGuia = true })
  REVISA(g and g.objetivo and not g.objetivo.persistent, "la vuelta de un paso de guía quedó retenida")
  if g and g.objetivo then
    B.Emitir("NAV_ARRIVED", g.objetivo)
    NOW = NOW + 5
    B.Emitir("ALFA_GUIA_PASO")
    TIEMPO_CORTO(1)
    REVISA(V.DestinoActual() ~= g.objetivo, "la vuelta de un paso de guía no se fue al avanzar la guía")
  end
  Ruta.Borrar()
  if V.Soltar then V.Soltar() end
  ponerme(CASCO)
end)

if Ap and Ap.Olvidar then Ap.Olvidar() end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

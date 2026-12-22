-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (revisión antes de instalar, área datos): la ficha que se arma por partes, los precios guardados y la
-- marca de lo que se abre.
--
--   1  los nombres que el juego contesta mientras la ficha se arma quedan en la ficha (antes: «Objeto n.º 1931» para siempre),
--      y la ficha no se rehace sin parar, ni cuando un nombre nunca llega
--   2  el índice de misiones que termina con la ficha a medio armar la completa (antes: sin «Lo piden estas misiones»)
--   3  los precios cortos van en «ps2»: volver a la 1.9.0 no los borra, y al regresar gana el precio más nuevo
--   4  en pelea, si otra cosa cae en la casilla de una almeja ya abierta, no hereda su marca
--   Segunda ronda (los arreglos de arriba, completos):
--   5  las fichas de objeto (sus fuentes se guardan 5 s con el nombre ya escrito) acaban sin «Cargando nombre»
--   6  el índice que termina con la ficha YA armada también la completa, una vez por índice
--   7  abrir una ficha con su catálogo pendiente y luego otra de otro tipo: no regresa a la primera
--   8  un PNJ que AlfaDatos ya conoce sale con su nombre aunque se acabaran las 10 preguntas del segundo
--   9  con las bolsas del JUEGO, en pelea, la marca pintada se quita, sin tocar nada protegido
--   10 una sesión con el Precios.lua de verdad de la 1.9.0 (y su poda), con y sin «pedido»: vuelven precios, historia y escalera
--
-- El reloj de los presupuestos es de la escena: armar la ficha gasta `CUESTA` ms cada vez que se mira; lo de fondo, `FONDO`.
PRUEBA_AREA("1.9.1 revisión: datos")
JUGADOR_TOXIC()
local ms, CUESTA, FONDO = 0, 0, 0
debugprofilestop = function()
  local N = rawget(_G, "AlfaNucleo")
  ms = ms + ((N and N.EnTrabajo and N.EnTrabajo()) and CUESTA or FONDO)
  return ms
end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (la pila de verdad: sin ella N.Respiro no para)
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local M = NS_OF("Alfa_Enciclopedia")
local V, I, Cat = M.V, M.Indices, M.Cat
local format = string.format

-- El juego: contesta el globo de una criatura; un objeto llega un cuadro después de pedirlo (fiel.lua), salvo los `mudos`
-- (mudos.todos: ninguno contesta).
local mudos, tardan, preguntado = {}, nil, {} -- (tardan: segundos que el juego tarda en saber el nombre de una criatura)
C_TooltipInfo = rawget(_G, "C_TooltipInfo") or {}
C_TooltipInfo.GetHyperlink = function(e)
  local id = tostring(e):match("^unit:Creature%-0%-0%-0%-0%-(%d+)")
  if id and tardan then
    preguntado[id] = preguntado[id] or GetTime()
    if GetTime() - preguntado[id] < tardan then return nil end
  end
  if id and not mudos.todos and not mudos["pnj" .. id] then return { lines = { { leftText = "Criatura " .. id } } } end
end
for _, f in ipairs({ "GetItemInfo", "GetItemNameByID", "RequestLoadItemDataByID" }) do
  local de = C_Item[f]
  C_Item[f] = function(x, ...) if mudos.todos or mudos[tonumber(x)] then return nil end return de(x, ...) end
end
GetItemInfo = C_Item.GetItemInfo
local pelea = false
InCombatLockdown = function() return pelea end
local function pelear(si) pelea = si FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end

local function ficha(id) local f = V.est.ficha return f and f.id == id and f or nil end
local function seccion(id, clave)
  for _, s in ipairs(ficha(id) and ficha(id).secciones or {}) do if s.clave == clave then return s end end
end
-- los renglones sin su nombre -> cuántos, de cuántos, el primero
local function sinNombre(id)
  local mal, n, cual = 0, 0, nil
  for _, s in ipairs(ficha(id) and ficha(id).secciones or {}) do
    for _, f in ipairs(s.filas) do
      n = n + 1
      local t = tostring(f.titulo)
      if t:find("Cargando nombre", 1, true) or t:find("n.º", 1, true) then mal, cual = mal + 1, cual or t end
    end
  end
  return mal, n, cual
end
-- pasan `seg` segundos; -> cuántas veces se rehízo la ficha
local function pasan(seg)
  local antes, veces = V.est.ficha, 0
  for _ = 1, seg * 60 do
    CUADRO_JUEGO(1 / 60)
    if V.est.ficha ~= antes then antes, veces = V.est.ficha, veces + 1 end
  end
  return veces
end

-- «Cargando nombre» en cualquier parte de la ficha (también en «Lo mejor para ti») -> cuántos, el primero
local function cargando(id)
  local n, cual = 0, nil
  local function mira(t) if type(t) == "string" and t:find("Cargando nombre", 1, true) then n, cual = n + 1, cual or t end end
  local f = ficha(id)
  if not f then return -1, "sin ficha" end
  if f.mejor then mira(f.mejor.titulo) mira(f.mejor.texto) end
  for _, s in ipairs(f.secciones) do for _, x in ipairs(s.filas) do mira(x.titulo) mira(x.texto) mira(x.valor) end end
  return n, cual
end
local function hasta(seg, listo) for _ = 1, seg * 60 do if listo() then return true end CUADRO_JUEGO(1 / 60) end return listo() end

local function PASO_5() PASO("5. las fichas de objeto acaban sin «Cargando nombre» cuando los nombres llegan tarde", function()
  tardan = 1.5
  CUESTA, FONDO = 1, 1 -- (la ficha, en varios cuadros)
  for _, id in ipairs({ 2589, 159, 2835 }) do
    V.Abrir({ kind = "objeto", id = id })
    hasta(5, function() return ficha(id) and V.ui.lf.FichaPila:GetAlpha() == 1 end)
    local alPrincipio = cargando(id)
    local veces = pasan(20)
    local mal, cual = cargando(id)
    local prov = 0 -- (sin las misiones: el banco no sabe sus nombres)
    for _, s in ipairs(ficha(id) and ficha(id).secciones or {}) do
      for _, x in ipairs(s.filas) do local t = tostring(x.titulo) if t:find("PNJ n.º", 1, true) or t:find("Objeto n.º", 1, true) then prov = prov + 1 end end
    end
    print(format("MEDIDA 5: objeto %d, «Cargando nombre» al abrir %d, a los 20 s %d (sin nombre %d); rehecha %d veces", id, alPrincipio, mal, prov, veces))
    REVISA(mal == 0 and prov == 0, format("la ficha del objeto %d quedó con %d «Cargando nombre» y %d sin nombre: «%s»", id, mal, prov, tostring(cual)))
    REVISA(veces <= 12, format("la ficha del objeto %d se rehízo %d veces en 20 s", id, veces))
    REVISA(pasan(6) == 0, format("la ficha del objeto %d no se queda quieta", id))
  end
  tardan = nil
  CUESTA, FONDO = 0, 0
end) end

-- El índice, como al entrar al juego: sin hacer (es el estado con que empieza Indices.lua); se vuelve a preparar de verdad.
local function indicePendiente(cual)
  local _, listos = debug.getupvalue(I.Listo, 1)
  if not REVISA(type(listos) == "table" and listos[cual] ~= nil, "la escena ya no encuentra los índices") then return false end
  listos[cual] = false
  return true
end
CUADROS_JUEGO(1, 60)
CUESTA, FONDO = 7, 1

-- (antes del paso 2, que deja mudas a las criaturas del lino: el juego no se vuelve a preguntar por ellas)
PASO_5()
CUESTA, FONDO = 7, 1

PASO("2. el índice que acaba con la ficha a medio armar la completa", function()
  -- (la ventana ya abierta y el catálogo de objetos listo; el índice de misiones, todavía no: entras en pelea y espera)
  indicePendiente("misiones") -- (el paso 5 dio tiempo a hacerlo)
  V.Abrir({ tipo = "objeto" })
  I.PrepararMisiones()
  for _ = 1, 3000 do if Cat.Listo("objeto") and I.Listo("objetos") then break end CUADRO_JUEGO(1 / 60) end
  if not REVISA(Cat.Listo("objeto") and not I.Listo("misiones"), "la escena ya no llega con el índice de misiones pendiente") then return end
  pelear(true)
  pasan(1)
  mudos.todos = true -- (que no la rehaga un nombre: solo el índice)
  V.Abrir({ kind = "objeto", id = 2589 })
  for _ = 1, 3000 do if ficha(2589) then break end CUADRO_JUEGO(1 / 60) end
  REVISA(ficha(2589) and not seccion(2589, "pide") and V.ui.lf.FichaPila:GetAlpha() == 0, "la escena ya no pilla la ficha a medio armar")
  FONDO = 0 -- (el índice acaba antes que la ficha)
  pelear(false)
  local medio = false
  for _ = 1, 3000 do
    CUADRO_JUEGO(1 / 60)
    if I.Listo("misiones") then medio = V.ui.lf.FichaPila:GetAlpha() == 0 break end
  end
  REVISA(medio, "la escena ya no acaba el índice con la ficha a medio armar")
  pasan(20)
  mudos.todos = nil
  local s = seccion(2589, "pide")
  print("MEDIDA 2: piden el lino " .. (s and #s.filas or 0) .. " misiones")
  REVISA(s and #s.filas > 0, "la ficha del lino quedó sin «Lo piden estas misiones»: el índice acabó mientras se armaba")
end)

PASO("1. los nombres que llegan mientras se arma quedan en la ficha", function()
  FONDO = 0
  for _, id in ipairs({ 448, 11520, 639, 10184 }) do
    V.Abrir({ kind = "pnj", id = id })
    local veces = pasan(12)
    local mal, n, cual = sinNombre(id)
    print(format("MEDIDA 1: pnj %d, %d renglones, %d sin nombre; rehecha %d veces", id, n, mal, veces))
    REVISA(n > 0, "no abrió la ficha de " .. id)
    REVISA(mal == 0, format("la ficha de %d quedó con %d de %d renglones sin nombre: «%s»", id, mal, n, tostring(cual)))
    REVISA(veces <= 6, format("la ficha de %d se rehízo %d veces", id, veces))
    REVISA(pasan(5) == 0, "con todos los nombres puestos, la ficha se sigue rehaciendo")
  end
  -- uno que el juego nunca contesta: los demás salen y la ficha se queda quieta
  local suelta = AlfaDatos.SueltaConLoVisto(1533).objetos
  mudos[suelta[1].id] = true
  V.Abrir({ kind = "pnj", id = 1533 })
  local veces = pasan(12)
  local mal = sinNombre(1533)
  REVISA(mal == 1, "con un objeto que el juego no contesta, quedaron " .. mal .. " renglones sin nombre (era 1)")
  REVISA(veces <= 6 and pasan(20) == 0, "un nombre que nunca llega tiene a la ficha rehaciéndose")
  V.Cerrar()
end)

---------------------------------------------------------------------------
-- 3. Los precios
---------------------------------------------------------------------------
CUESTA, FONDO = 0, 0
local Co = NS_OF("Alfa_Comercio")
-- Lo que hace la 1.9.0 (0e28eb04, Precios.lua: M.AbrirDatos y M.CerrarDatos) con lo guardado.
local TEXTO_DE = { p = "ps", h = "hs", b = "bs" }
local function abre190(d)
  for _, r in pairs(d.reinos) do
    for campo, clave in pairs(TEXTO_DE) do
      local s = r[clave]
      if type(s) == "string" then
        local destino = type(r[campo]) == "table" and r[campo] or {}
        r[campo] = destino
        for id, v in s:gmatch("(%d+)=([^;]*);") do
          id = tonumber(id)
          if destino[id] == nil then destino[id] = v end
        end
        r[clave] = nil
      end
    end
  end
end
local function cierra190(d)
  for _, r in pairs(d.reinos) do
    for campo, clave in pairs(TEXTO_DE) do
      if type(r[campo]) == "table" then
        local l = {}
        for id, v in pairs(r[campo]) do l[#l + 1] = id .. "=" .. v .. ";" end
        if #l > 0 then r[clave], r[campo] = table.concat(l), nil end
      end
    end
  end
end
local function copia(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end
local function distintos(a, b)
  local n = 0
  for k, v in pairs(a) do if (b or {})[k] ~= v then n = n + 1 end end
  for k in pairs(b or {}) do if a[k] == nil then n = n + 1 end end
  return n
end
local AHORA = Co.Ahora()
local function precios()
  local p = {}
  for i = 1, 3900 do -- (el tope son 4 000)
    p[1000 + i * 3 + i % 2] = Co.EscribirPrecio(37 + (i * 7919) % 45000, AHORA - (i % 9 == 0 and (i % 13) * 86400 + i or 3600), 1 + i % 400,
      i % 50 == 0 and 2 or 1, 1 + (i * 131) % 16383, i % 11 ~= 0 and 50 + (i * 37) % 900 or nil)
  end
  return p
end
local UNO, OTRO = Co.ClaveReino(), "Otro reino-Horde"
local function guarda()
  local d = Co.Datos()
  d.reinos = { [UNO] = { p = precios(), h = { [1004] = "20797:200,+1:90" } }, [OTRO] = { p = precios() } }
  FIRE_EVENT("PLAYER_LOGOUT")
  return N.Datos("comercio")
end

PASO("3. volver a la 1.9.0 y regresar: ningún precio se borra", function()
  local todos = precios()
  local d = guarda()
  local g = N.RevisarGuardado({ variables = { "AlfaNucleoDB" } })
  for _, x in ipairs(g.problemas) do REVISA(not x.ruta:find("reinos", 1, true), "el guardián se queja de los precios: " .. x.tipo .. " " .. x.ruta) end
  abre190(d)
  cierra190(d)
  Co.AbrirDatos(d)
  for _, k in ipairs({ UNO, OTRO }) do
    local n = distintos(todos, d.reinos[k] and d.reinos[k].p)
    REVISA(n == 0, format("tras una sesión con la 1.9.0 se perdieron %d de 3900 precios (%s)", n, k))
  end
  REVISA(d.reinos[UNO].h and d.reinos[UNO].h[1004] == "20797:200,+1:90", "la historia cambió")
  REVISA(d.reinos[UNO].ps2 == nil and d.reinos[UNO].ps == nil, "abierto, el texto se quedó también")
end)
PASO("3b. lo que anotó la 1.9.0 gana a lo guardado; lo demás sigue", function()
  local todos = precios()
  local d = guarda()
  abre190(d)
  local nuevo = Co.EscribirPrecio(123456, AHORA, 7, 2, 1)
  for _, r in pairs(d.reinos) do r.p = type(r.p) == "table" and r.p or {} r.p[1004], r.p[999999] = nuevo, nuevo end
  cierra190(d)
  Co.AbrirDatos(d)
  todos[1004], todos[999999] = nuevo, nuevo
  local n = distintos(todos, d.reinos[UNO].p)
  REVISA(d.reinos[UNO].p[1004] == nuevo, "un precio viejo tapó al que se anotó después")
  REVISA(n == 0, format("al regresar de la 1.9.0 faltan o cambiaron %d precios", n))
  -- la poda de esta versión, recién entrado (los reinos todavía en su texto corto): no los toma por vacíos
  FIRE_EVENT("PLAYER_LOGOUT")
  Co.Podar(AHORA)
  local otro = N.Datos("comercio").reinos[OTRO]
  REVISA(otro and type(otro.p) == "table" and distintos(todos, otro.p) == 0, "la poda se llevó un reino que solo tenía su texto corto")
end)

---------------------------------------------------------------------------
-- 4. La marca de lo que se abre
---------------------------------------------------------------------------
PASO("4. en pelea, otra cosa en la casilla de la almeja no lleva su marca", function()
  local Bo = NS_OF("Alfa_Bolsas")
  local Ab = Bo.Abrir
  local bolsa = {}
  C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
  C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 8 or 0, 0 end
  C_Container.GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end
  C_Container.GetContainerItemID = function(b, s) return b == 0 and bolsa[s] and bolsa[s].itemID or nil end
  C_Container.GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and bolsa[s].hyperlink or nil end
  local function objeto(id, abre)
    return { itemID = id, stackCount = 1, quality = 1, iconFileID = 134400, hasLoot = abre or false, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  end
  local function cambio() FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") CUADROS_JUEGO(3, 60) end
  local function pintadas()
    local r = {}
    for b, ent in pairs(Bo.Ventana.Ventana("bolsas").puestos or {}) do
      local p = Bo.Botones.Partes[b]
      if p and p.abrir and p.abrir:IsShown() then r[ent.casilla] = true end
    end
    return r
  end
  bolsa[2], bolsa[3], bolsa[5] = objeto(5523, true), objeto(5524, true), objeto(2589)
  Bo.Ventana.MostrarBolsas(true)
  cambio()
  local m = pintadas()
  REVISA(Ab.Marca(0, 2) == "abrir" and Ab.Marca(0, 3) == "abrir" and m[2] and m[3], "fuera de pelea las almejas no llevan su marca")
  pelear(true)
  bolsa[2] = objeto(2592) -- (abriste la almeja y en su lugar cayó lana)
  cambio()
  m = pintadas()
  REVISA(Ab.Marca(0, 2) == nil and not m[2], "en pelea, la lana que cayó donde estaba la almeja lleva la marca de «se abre»")
  REVISA(Ab.Marca(0, 3) == "abrir" and m[3], "la almeja que sigue en su casilla perdió su marca")
  bolsa[2] = nil
  cambio()
  REVISA(Ab.Marca(0, 2) == nil and not pintadas()[2], "la casilla vacía conserva la marca")
  pelear(false)
  CUADROS_JUEGO(3, 60)
  Bo.Ventana.MostrarBolsas(false)
end)

---------------------------------------------------------------------------
-- Segunda ronda
---------------------------------------------------------------------------
CUESTA, FONDO = 0, 0
PASO("6. el índice que acaba con la ficha ya armada la completa", function()
  if not indicePendiente("misiones") then return end
  V.Abrir({ kind = "objeto", id = 2589 })
  pasan(1)
  pasan(10)
  REVISA(ficha(2589) and not seccion(2589, "pide") and not ficha(2589).nota, "la escena ya no arma la ficha antes que el índice")
  I.PrepararMisiones()
  REVISA(not I.Listo("misiones"), "la escena ya no espera al índice")
  local antes, veces = V.est.ficha, 0
  hasta(30, function() return I.Listo("misiones") end)
  if V.est.ficha ~= antes then veces = 1 end
  veces = veces + pasan(10)
  local s = seccion(2589, "pide")
  print(format("MEDIDA 6: piden el lino %d misiones; rehecha %d veces al acabar el índice", s and #s.filas or 0, veces))
  REVISA(s and #s.filas > 0, "la ficha del lino, ya armada cuando acabó el índice, quedó sin «Lo piden estas misiones»")
  REVISA(veces <= 2, "al acabar el índice la ficha se rehízo " .. veces .. " veces")
  REVISA(pasan(20) == 0, "con los índices listos la ficha se sigue rehaciendo")
  -- los dos pendientes y ninguno llega: quieta
  indicePendiente("misiones") indicePendiente("objetos")
  V.Abrir({ kind = "objeto", id = 159 })
  pasan(3)
  REVISA(pasan(15) == 0, "con los índices pendientes, la ficha se rehace sola")
  -- llegan los dos, cada uno la completa
  I.PrepararMisiones()
  hasta(30, function() return I.Listo("misiones") end)
  local _, listos = debug.getupvalue(I.Listo, 1)
  listos.objetos = true
  M.alIndice("objetos")
  pasan(5)
  REVISA(ficha(159) and not ficha(159).nota and not ficha(159).faltaIndice, "con los dos índices listos la ficha sigue incompleta")
  REVISA(pasan(15) == 0, "con los dos índices listos la ficha se sigue rehaciendo")
end)

PASO("7. otra ficha de otro tipo mientras el catálogo de la primera se arma: no regresa", function()
  FONDO = 1 -- (el catálogo tarda varios cuadros; la ficha sale en uno)
  for _, x in ipairs({ { "objeto", 2589, "pnj", 448, "objeto" }, { "pnj", 448, "objeto", 159, "pnj" } }) do
    V.Cerrar()
    pasan(1)
    Cat.Soltar()
    if not REVISA(not Cat.Listo(x[5]), "la escena ya no suelta el catálogo") then return end
    V.Abrir({ kind = x[1], id = x[2] })
    CUADRO_JUEGO(1 / 60)
    REVISA(ficha(x[2]) and not Cat.Listo(x[5]), "la escena ya no abre la primera con su catálogo pendiente")
    V.Abrir({ kind = x[3], id = x[4] })
    local regreso = false
    for _ = 1, 40 * 60 do
      CUADRO_JUEGO(1 / 60)
      if ficha(x[2]) then regreso = true end
    end
    REVISA(Cat.Listo(x[5]) and Cat.Listo(x[3]), "la escena ya no arma los dos catálogos")
    REVISA(not regreso and ficha(x[4]), format("abriste %s %d y la ventana regresó a %s %d", x[3], x[4], x[1], x[2]))
    REVISA(V.est.tipo == x[3], "la lista quedó en «" .. tostring(V.est.tipo) .. "»")
  end
  FONDO = 0
end)

PASO("8. un PNJ que AlfaDatos ya conoce, con las preguntas del segundo gastadas", function()
  local AD = AlfaDatos
  local id = 1423
  REVISA(M.NombreSiSe("npc", id) == nil, "la escena necesita uno que la Enciclopedia no sepa")
  REVISA(AD.Nombre("pnj", id) == "Criatura " .. id, "AlfaDatos no aprendió el nombre")
  NOW = math.floor(NOW) + 1 -- (un segundo nuevo)
  for k = 1, 10 do mudos["pnj" .. (900000 + k)] = true M.Nombre("npc", 900000 + k) end
  M.esperados = {}
  local s = M.Nombre("npc", id)
  M.esperados = nil
  REVISA(s == "Criatura " .. id, "sale «" .. tostring(s) .. "»")
  pasan(15)
  REVISA(M.Nombre("npc", id) == "Criatura " .. id, "15 s después sigue «" .. tostring(M.Nombre("npc", id)) .. "»")
end)

PASO("9. con las bolsas del juego, en pelea, la marca pintada se quita", function()
  V.Cerrar()
  local Bo = NS_OF("Alfa_Bolsas")
  local Ab = Bo.Abrir
  local antes = { R = Bo.Get("reemplazar"), f = rawget(_G, "ContainerFrame1") }
  local bolsa = {}
  C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
  C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 8 or 0, 0 end
  C_Container.GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end
  C_Container.GetContainerItemID = function(b, s) return b == 0 and bolsa[s] and bolsa[s].itemID or nil end
  C_Container.GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and bolsa[s].hyperlink or nil end
  local function objeto(id, abre)
    return { itemID = id, stackCount = 1, quality = 1, iconFileID = 134400, hasLoot = abre or false, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" }
  end
  Bo.Set("reemplazar", false)
  REVISA(not Bo.Reemplazo.Activo(), "la escena ya no deja las bolsas del juego")
  -- la bolsa del juego: sus casillas, como si fueran protegidas (lo más estricto)
  local marco = CreateFrame("Frame", nil, UIParent)
  marco:SetSize(200, 200)
  local casillas = {}
  for s = 1, 6 do
    local b = CreateFrame("Button", nil, marco)
    b:SetSize(37, 37)
    b:SetID(s)
    b.GetBagID = function() return 0 end
    rawset(b, "_protegido", true)
    casillas[s] = b
  end
  marco.EnumerateValidItems = function() return ipairs(casillas) end
  ContainerFrame1 = marco
  -- la marca de cada casilla: el dibujo de Alfa que se ve en ella
  local creadas, crear = {}, Ab.CrearMarca
  Ab.CrearMarca = function(capa, b) local t = crear(capa, b) creadas[b] = t return t end
  local function pintada(s) local t = creadas[casillas[s]] return t and t:IsShown() and t.fondo:IsShown() or false end
  local function cambio() FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") CUADROS_JUEGO(3, 60) end
  bolsa[2], bolsa[3], bolsa[5] = objeto(5523, true), objeto(5524, true), objeto(2589)
  cambio()
  REVISA(pintada(2) and pintada(3) and not pintada(5), "fuera de pelea las almejas no llevan su marca en las bolsas del juego")
  local bloqueos = #BLOQUEOS_BANCO
  pelear(true)
  bolsa[2] = objeto(2592)
  cambio()
  REVISA(not pintada(2), "en pelea, la lana que cayó donde estaba la almeja lleva pintada la marca de «se abre»")
  REVISA(pintada(3), "la almeja que sigue en su casilla perdió su marca")
  bolsa[3] = nil
  cambio()
  REVISA(not pintada(3), "la casilla vacía conserva la marca pintada")
  -- (una casilla que nunca llevó marca, con la almeja movida a ella: no truena ni toca nada protegido)
  bolsa[6] = objeto(5524, true)
  cambio()
  REVISA(#BLOQUEOS_BANCO == bloqueos, "en pelea tocó algo protegido: " .. tostring(BLOQUEOS_BANCO[#BLOQUEOS_BANCO]))
  pelear(false)
  CUADROS_JUEGO(3, 60)
  REVISA(pintada(6) and not pintada(2) and not pintada(3), "al acabar la pelea las marcas no quedaron al día")
  Ab.CrearMarca, ContainerFrame1 = crear, antes.f
  Bo.Set("reemplazar", antes.R)
end)

-- El Precios.lua de verdad de la 1.9.0, sobre lo guardado que se le dé (sin sus eventos).
local fuente190
local function precios190(d)
  if not fuente190 then
    local p = io.popen("git show 0e28eb04:src/Alfa_Comercio/Precios.lua")
    fuente190 = p and p:read("*a") or ""
    if p then p:close() end
  end
  local fn = loadstring(fuente190, "@precios190.lua")
  if not REVISA(fn and #fuente190 > 40000, "no se pudo leer el Precios.lua de la 1.9.0 (git show 0e28eb04)") then return nil end
  local nada = function() end
  local N9 = setmetatable({ Datos = function(id) if id == "comercio" then return d end return N.Datos(id) end, Evento = nada, AlConectar = nada, Una = nada,
    AlFinal = nada, Escuchar = nada, Podador = nada }, { __index = N })
  local M9 = setmetatable({}, { __index = Co })
  setfenv(fn, setmetatable({ AlfaNucleo = N9 }, { __index = _G }))
  fn("Alfa_Comercio", M9)
  return M9
end
local function honda(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = honda(v) end return o end
PASO("10. una sesión con la 1.9.0 de verdad y su poda: precios, historia y escalera", function()
  local dia = Co.DiaDe(AHORA)
  local h, b, mio = {}, {}, {}
  local todos, n = precios(), 0
  for id in pairs(todos) do
    n = n + 1
    if n <= 300 then
      h[id], mio[id] = (dia - 9) .. ":200,+3:90,+2:" .. (100 + n), { 100, AHORA }
      b[id] = "100:5,120:" .. n .. ",300:20"
    end
  end
  for _, conPedido in ipairs({ false, true }) do
    local quien = conPedido and "con pedido" or "sin pedido"
    local d = Co.Datos()
    d.reinos = {}
    for _, k in ipairs({ UNO, OTRO }) do
      d.reinos[k] = { p = precios(), h = copia(h), b = copia(b), mio = honda(mio), pedido = conPedido and AHORA - 600 or nil }
    end
    FIRE_EVENT("PLAYER_LOGOUT")
    local viejo = honda(N.Datos("comercio"))
    for _ = 1, 2 do -- (dos sesiones seguidas con la 1.9.0)
      local P = precios190(viejo)
      if not P then return end
      P.AbrirDatos(viejo)
      P.Reino()
      P.Podar(AHORA)
      P.CerrarDatos()
    end
    d = N.Datos("comercio")
    d.reinos = viejo.reinos
    Co.AbrirDatos(d)
    for _, k in ipairs({ UNO, OTRO }) do
      local r = d.reinos[k] or {}
      local a, c, e = distintos(todos, r.p), distintos(h, r.h), distintos(b, r.b)
      print(format("MEDIDA 10 (%s, %s): cambiaron %d de %d precios, %d de 300 historias, %d de 300 escaleras", quien, k, a, n, c, e))
      REVISA(a == 0 and c == 0 and e == 0, format("tras la 1.9.0 (%s, %s) se perdieron %d precios, %d historias y %d escaleras", quien, k, a, c, e))
      REVISA(r.hs2 == nil and r.bs2 == nil and r.ps2 == nil, "abierto, el texto se quedó también")
    end
    -- y la poda de esta versión no toca nada de lo que volvió
    Co.Podar(AHORA)
    REVISA(d.reinos[UNO] and d.reinos[OTRO] and distintos(todos, d.reinos[UNO].p) == 0 and distintos(b, d.reinos[UNO].b) == 0, "la poda de esta versión se llevó lo que volvió")
  end
end)
PRUEBA_FIN()

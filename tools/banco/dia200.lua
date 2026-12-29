-- Ayuda de prueba_200_dia_*.lua (2.0.0, 11): un día entero en una sola sesión, con TODO lo de Alfa a la vez.
--
--   D200.Armar({ bando, raza, clase, nivel, monto, oro, misiones, mapa = { id, x, y }, ciudad = { id, x, y } })   antes de entrar
--   D200.Entrar() -> N, Ru
--   D200.Parte(nombre, fn)     una parte del día: un PASO que además vigila (abajo)
--   D200.TodoPrendido()        prende lo que viene apagado de fábrica
--   D200.Rato(seg)             pasa el tiempo (cuadros de 1 s) y vigila
--   D200.Pelea(seg, ganas)     una pelea fuera de mazmorra
--   D200.Caer()                te tumban, corres a tu cuerpo y revives
--   D200.Subir(n)              subes a ese nivel
--   D200.Fin()                 lo que se revisa del día completo
-- Lo que vigila en cada parte: el recuadro nunca enseña dos sugerencias a la vez; ningún cuadro (ni evento) pasa de 500 ms;
-- ni un error de Lua; y al final, que ningún aviso salió dos veces y que lo guardado no crece sin tope.
-- Va después de PRUEBA_AREA. Usa el mundo de ruta170 (misiones y lugar) y la subasta de subasta198.
D200 = { TOPE_MS = 500, peor = 0, enCual = "", oro = 0, monto = 0, carta = false, quien = nil, cartas = {}, vistasLinea = {}, dobles = {} }
local D = D200
local reloj = PERFIL_RELOJ or os.clock

local function vigila(nombre, fn, ...)
  local a = reloj()
  local r = fn(...)
  local ms = (reloj() - a) * 1000
  if ms > D.peor then D.peor, D.enCual = ms, nombre end
  return r
end

function D.Armar(o)
  D.o = o
  dofile("tools/banco/ruta170.lua")
  local T = R170
  local gi, gii = C_Item and C_Item.GetItemInfo or GetItemInfo, C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
  dofile("tools/banco/subasta198.lua")
  local sInfo, sInst = S198.Info, C_Item.GetItemInfoInstant
  local function id(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
  C_Item.GetItemInfo = function(x) if S198.OBJ[id(x) or 0] then return sInfo(x) end return gi(x) end
  GetItemInfo = C_Item.GetItemInfo
  C_Item.GetItemInfoInstant = function(x) if S198.OBJ[id(x) or 0] then return sInst(x) end return gii(x) end
  GetItemInfoInstant = C_Item.GetItemInfoInstant
  T.nivel = o.nivel
  JUGADOR({ bando = o.bando, raza = o.raza, clase = o.clase, nivel = o.nivel, oficios = o.oficios })
  local ul = UnitLevel
  UnitLevel = function(u, ...) if u == nil or u == "player" then return T.nivel end return ul(u, ...) end
  UnitEffectiveLevel = UnitLevel
  T.Poner(o.misiones or {})
  C_QuestLog.GetQuestDifficultyLevel = function() return T.nivel end
  D.oro, D.monto = o.oro or 0, o.monto or 0
  GetMoney = function() return D.oro end
  HasNewMail = function() return D.carta end
  local guid = UnitGUID
  UnitGUID = function(u, ...)
    if u == "npc" then return D.quien and ("Creature-0-1-0-0-" .. D.quien .. "-0000000001") or nil end
    return guid and guid(u, ...) or "Player-1-1"
  end
  -- pelea y muerte
  local ic, uac = InCombatLockdown, UnitAffectingCombat
  InCombatLockdown = function() return D.peleando or (ic and ic()) or false end
  UnitAffectingCombat = function(u, ...) if u == "player" then return D.peleando or false end return uac and uac(u, ...) end
  local ud, ug = UnitIsDeadOrGhost, UnitIsGhost
  UnitIsDeadOrGhost = function(u, ...) if u == "player" then return D.muerto ~= nil end return ud and ud(u, ...) end
  UnitIsDead = function(u) return u == "player" and D.muerto == "muerto" end
  UnitIsGhost = function(u, ...) if u == "player" then return D.muerto == "fantasma" end return ug and ug(u, ...) end
  -- el buzón
  GetInboxNumItems = function() return #D.cartas, #D.cartas end
  GetInboxHeaderInfo = function(i)
    local c = D.cartas[i]
    if not c then return nil end
    return "i", nil, "Casa de subastas", c.asunto, c.dinero or 0, 0, 29, c.objeto and 1 or nil, false, false, false, false, nil
  end
  GetInboxInvoiceInfo = function(i)
    local c = D.cartas[i]
    if not c then return nil end
    return c.tipo, c.n, "Alguien", c.puja, c.puja, 0, c.comision or 0, 0, 0, 0, c.q or 1
  end
  GetInboxItem = function(i, a) local c = D.cartas[i] if c and c.objeto and a == 1 then return c.n, c.objeto, 134400, c.q or 1, 1, true end end
  HasInboxItem = function(i, a) local c = D.cartas[i] return c ~= nil and c.objeto ~= nil and a == 1 end
  local function toma(i) local c = D.cartas[i] if c and not c.ido then c.ido = true D.oro = D.oro + (c.dinero or 0) end end
  TakeInboxMoney = toma TakeInboxItem = function(i) toma(i) end AutoLootMailItem = toma
  C_Mail = { IsCommandPending = function() return false end, SetOpeningAll = function() end, HasInboxMoney = function(i) return D.cartas[i] and (D.cartas[i].dinero or 0) > 0 end }
  ATTACHMENTS_MAX_RECEIVE = 16
  -- los instructores
  D.servicios = {}
  GetNumTrainerServices = function() return #D.servicios end
  GetTrainerServiceInfo = function(i) return D.servicios[i][1], "", D.servicios[i][2] end
  GetTrainerServiceCost = function(i) return D.servicios[i][3] end
  IsTradeskillTrainer = function() return false end
end

-- Los títulos de todo lo que quiso la línea del recuadro, para ver si salen dos.
local function espiaLineas()
  local Ln = D.Ru.Lineas
  local poner = Ln.Poner
  Ln.Poner = function(clave, d, ...) if type(d) == "table" and type(d.titulo) == "string" then D.vistasLinea[d.titulo] = clave end return poner(clave, d, ...) end
  for k = 1, 30 do
    local n, v = debug.getupvalue(Ln.Elegir, k)
    if not n then break end
    if n == "puesta" then
      for j = 1, 30 do
        local m, w = debug.getupvalue(v, j)
        if not m then break end
        if m == "fuentes" then
          for clase, fn in pairs(w) do
            w[clase] = function(...)
              local d = fn(...)
              if type(d) == "table" and type(d.titulo) == "string" then D.vistasLinea[d.titulo] = clase end
              return d
            end
          end
        end
      end
    end
  end
end
-- cuántas sugerencias se leen ahora en el recuadro
local function sugerencias()
  local r = R170.Recuadro()
  if not (r and r:IsVisible()) then return {} end
  local l, ya = {}, {}
  for _, x in ipairs(R170.Textos(r)) do
    if D.vistasLinea[x.t] and not ya[x.t] and x.fs:IsVisible() then ya[x.t] = true l[#l + 1] = x.t end
  end
  return l
end
function D.Mira(donde)
  local l = sugerencias()
  if #l > 1 then D.dobles[table.concat(l, " + ")] = donde end
  D.miradas = (D.miradas or 0) + 1
  if #l == 1 then D.conUna = (D.conUna or 0) + 1 end
end

function D.Rato(seg)
  for _ = 1, math.max(1, math.ceil(seg / 5)) do
    vigila(D.parte or "?", RATON_ADELANTAR, 5, 1)
    D.Mira(D.parte)
  end
end
function D.Evento(...)
  local n = ...
  vigila((D.parte or "?") .. " / " .. tostring(n), FIRE_EVENT, ...)
  D.Mira(D.parte)
end
function D.Parte(nombre, fn)
  D.parte = nombre
  PASO(nombre, function() fn() D.Rato(5) end)
end
function D.Abrir(id, seg)
  vigila("abrir " .. id, D.N.Emitir, "SHOW_OPTIONS", id)
  D.Rato(seg or 5)
end
function D.Cerrar() local w = D.N.Ventana and D.N.Ventana.Marco and D.N.Ventana.Marco() or rawget(_G, "AlfaOptions") if w and w.Hide then w:Hide() end end

function D.Entrar()
  D.parte = "entrar"
  local N = R170.Entrar({ ajustes = false })
  D.N, D.Ru = N, R170.Ru
  local rango = N.Cliente.RangoOficio
  N.Cliente.RangoOficio = function(l, ...) if l == 762 then return D.monto, D.monto > 0 and 75 or 0 end return rango(l, ...) end
  AlfaDatos.CargarObjetos() AlfaDatos.PrepararIndices() RUN_TIMERS(5)
  R170.Ir(D.o.mapa[1], D.o.mapa[2], D.o.mapa[3])
  D.Ru.Rastreador.Mostrar()
  espiaLineas()
  D.valores = N.RevisarGuardado().valores
  return N, D.Ru
end

-- Prende todos los interruptores que vienen apagados de fábrica (los de las páginas de los módulos). -> cuántos
function D.TodoPrendido()
  local n, cuales = 0, {}
  for _, m in ipairs(D.N.modulos or {}) do
    for _, c in ipairs(m.controles or {}) do
      if c.kind == "toggle" and type(c.key) == "string" and not c.get and not c.set and D.N.Ajuste(c.key) == false then
        D.N.PonerAjuste(c.key, true) n = n + 1 cuales[n] = c.key
      end
    end
  end
  D.Rato(5)
  print("KPI prendidos además de los de fábrica: " .. n .. " (" .. table.concat(cuales, ", ") .. ")")
  return n
end
function D.Pelea(seg)
  D.peleando = true D.Evento("PLAYER_REGEN_DISABLED")
  D.Rato(seg or 15)
  local l = sugerencias()
  REVISA(#l == 0, "en plena pelea el recuadro sugiere «" .. tostring(l[1]) .. "»")
  D.peleando = false D.Evento("PLAYER_REGEN_ENABLED")
  D.Rato(3)
end
function D.Caer()
  D.caidas = (D.caidas or 0) + 1
  D.peleando = true D.Evento("PLAYER_REGEN_DISABLED") D.Rato(10)
  D.muerto = "muerto" D.peleando = false
  D.Evento("PLAYER_DEAD") D.Evento("PLAYER_REGEN_ENABLED") D.Rato(5)
  D.muerto = "fantasma" D.Evento("PLAYER_ALIVE") D.Rato(30)
  D.muerto = nil D.Evento("PLAYER_UNGHOST") D.Evento("PLAYER_ALIVE") D.Rato(10)
end
function D.Subir(n) R170.nivel = n D.Evento("PLAYER_LEVEL_UP", n) D.Rato(15) end
function D.Buzon(cartas)
  D.cartas = cartas
  D.Evento("MAIL_SHOW") D.Evento("MAIL_INBOX_UPDATE") D.Rato(5)
  for i = #cartas, 1, -1 do AutoLootMailItem(i) NS_OF("Alfa_Comercio").RevisarCarta(i) end
  D.cartas, D.carta = {}, false
  D.Evento("PLAYER_MONEY") D.Evento("MAIL_INBOX_UPDATE") D.Rato(5)
  D.Evento("MAIL_CLOSED") D.Rato(3)
end
function D.Instructor(pnj, servicios, alli)
  D.quien, D.servicios = pnj, servicios
  D.Evento("TRAINER_SHOW") D.Rato(3)
  if alli then alli() D.Evento("PLAYER_MONEY") end
  D.Evento("TRAINER_CLOSED") D.Rato(3)
  D.quien = nil
end
local JEFES = { "Mordaz", "Galgosh", "Rondel", "Venturo", "Ísaro", "Kalimar" }
function D.Mazmorra(mapa, cuantos)
  local m = FIEL_MAZMORRA(mapa, { nombre = "La mazmorra", enemigo = "Guardia" })
  D.Rato(10)
  for i = 1, math.min(cuantos, #m.jefes) do
    m.jefes[i].nombre = JEFES[i]
    m.Pelea(10, { paso = 1 }) m.Pelea(20, { jefe = i, paso = 1 }) D.Rato(10)
  end
  return m
end
function D.Banco()
  D.Evento("BANKFRAME_OPENED") D.Rato(5) D.Evento("BANKFRAME_CLOSED") D.Rato(3)
end
function D.Comerciante(pnj)
  D.quien = pnj
  D.Evento("MERCHANT_SHOW") D.Rato(3) D.Evento("MERCHANT_CLOSED") D.Rato(3)
  D.quien = nil
end
function D.Fin()
  PASO("todo el día: una sugerencia a la vez en el recuadro", function()
    local l = {}
    for t, donde in pairs(D.dobles) do l[#l + 1] = donde .. ": " .. t end
    print(("KPI recuadro: %d miradas, %d con una sugerencia, %d con dos"):format(D.miradas or 0, D.conUna or 0, #l))
    REVISA(#l == 0, "salieron dos a la vez: " .. table.concat(l, " | ", 1, math.min(#l, 5)))
  end)
  PASO("todo el día: ningún aviso dos veces", function()
    local l = {}
    -- (tras cada caída, un renglón de cómo revivir: uno por caída no es repetir)
    local function bien(v) return v.texto:find("Revive con el ángel", 1, true) and v.n <= (D.caidas or 0) end
    for _, v in pairs(AVISOS_VISTOS) do if v.n > 1 and not bien(v) then l[#l + 1] = v.de .. " x" .. v.n .. " " .. v.texto end end
    table.sort(l)
    local n = 0
    for _ in pairs(AVISOS_VISTOS) do n = n + 1 end
    print(("KPI avisos: %d distintos en el día, %d repetidos"):format(n, #l))
    for _, x in ipairs(l) do print("   repetido " .. x) end
    REVISA(#l == 0, #l .. " avisos repetidos: " .. table.concat(l, " | ", 1, math.min(#l, 5)))
  end)
  PASO("todo el día: sin tirones", function()
    print(("KPI el cuadro más largo: %.0f ms, en %s"):format(D.peor, D.enCual))
    REVISA(D.peor <= D.TOPE_MS, ("un cuadro de %.0f ms en %s"):format(D.peor, D.enCual))
  end)
  PASO("lo guardado se puede guardar y no crece sin tope", function()
    local g = REVISA_GUARDADO("al terminar el día")
    print(("KPI guardado: %d valores al entrar, %d al terminar"):format(D.valores, g.valores))
    -- la misma tarde otras tres veces: cada vuelta suma lo mismo o menos (los anillos se llenan y dejan de crecer)
    local antes, creces = g.valores, {}
    for v = 1, 3 do
      for _ = 1, 3 do D.Pelea(5) D.Comerciante(D.o.comerciante) D.Rato(300) end
      D.Buzon({ { tipo = "seller", n = "Paño de seda", puja = 1000, comision = 50, dinero = 950, asunto = "Venta" } })
      local x = D.N.RevisarGuardado().valores
      creces[v], antes = x - antes, x
    end
    print("   por vuelta: +" .. table.concat(creces, ", +"))
    REVISA(creces[3] <= 400, "la tercera vuelta igual todavía suma " .. creces[3] .. " valores")
  end)
  PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
  PRUEBA_FIN()
end

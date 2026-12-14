-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.7.0 (frente R, todo junto): partidas al azar.
--
-- Las otras pruebas siguen un guion; un jugador no. Aquí se toman, terminan, entregan y abandonan misiones en
-- cualquier orden, se arma y se deja la ruta, se salta, se omite, se lee el avance, se contesta lo que el recuadro
-- sugiere, se sigue un plan (tu montura, un oficio, oro), se marca o se deja, se camina o se vuela a otro lugar, se
-- cambia de guía o se cierra, y todo también en plena pelea; y en cada partida cambian el ancho del
-- recuadro, la vista, los botones (dentro o sueltos), lo que piden las misiones y lo que traes en la bolsa. Después de
-- cada cosa, cuando Alfa acaba de pensar, tiene que ser cierto:
--   * ningún error y nada bloqueado por el juego;
--   * una misión entregada no la pide nadie (ni tu guía, ni tu ruta, ni el recuadro), aunque el juego tarde en marcarla;
--   * en «Tu ruta», lo de ahora se puede hacer: entregar una lista, terminar una que llevas o tomar una que no tienes;
--   * una misión que dejas no vuelve sola a la ruta en la que ibas;
--   * lo lejano que se ofrece lo traes, está listo y dice la zona donde se entrega; cada zona, una vez, de la que menos
--     suma a la que más; lo que suma poco ya entró, y a lo que dijiste «Ahora no» la ruta no te lleva;
--   * tu plan se ve mientras le falte algo, con lo que toca una sola vez; cumplido o dejado, se va, y su flecha con él;
--   * el recuadro empieza por lo de ahora, nada se corta, se sale ni se encima, y sus botones van dentro.
-- Cada partida tiene su semilla: si una falla, se repite igual con BANCO_AZAR=<semilla> (BANCO_AZAR=100-140, varias;
-- BANCO_AZAR_VER=1 cuenta cada jugada).
PRUEBA_AREA("1.7.0 al azar")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local H, G, P, Rs, Rb = AlfaRuta.Hacer, Ru.Guia, Ru.GuiaP, Ru.Rastreador, Ru.Restablecer
local Pl, V = Ru.Planes, N.Viaje
local ORO = 184512
GetMoney = function() return ORO end
local F = T.Recuadro()
local GUIA = G.Actual().id
Rs.Mostrar()
RELOJ_FIEL()

local PARTIDAS, JUGADAS = 6, 45
local de, a = tostring(os.getenv("BANCO_AZAR") or ""):match("^(%d+)%-?(%d*)$")
local una = tonumber(de)
local ultima = una and (tonumber(a) or una) or PARTIDAS
local VER = os.getenv("BANCO_AZAR_VER") ~= nil

-- Un azar propio: el mismo en cualquier máquina
local semilla = 1
local function azar(n) semilla = (semilla * 16807) % 2147483647 return semilla % n + 1 end
local function uno(l) return l[azar(#l)] end

local function pasa(seg) CUADROS_JUEGO(seg, 20) end
local function quieto()
  for _ = 1, 40 do
    pasa(0.5)
    if not Ru.Tareas.Alguna() then pasa(2.2) if not Ru.Tareas.Alguna() then return true end end
  end
  return false
end

-- Las misiones de la partida: las de su registro y otras de la zona
local MISIONES = { 322, 1275, 204, 1199, 303, 657, 691, 642, 651, 681, 663, 664, 665, 660, 187 }
-- (títulos largos también: a nadie se le corta el suyo)
T.TITULOS[681] = "El pasadizo de las Tierras Altas que ya nadie vigila de noche"
T.TITULOS[663] = "Tierra a la vista"
T.TITULOS[664] = "Las penas se ahogan mejor en la bahía"
T.TITULOS[665] = "El largo camino de regreso a las ruinas del norte, segunda parte"
local LUGARES = { { 1417, 0.506, 0.450 }, { 1417, 0.458, 0.475 }, { 1417, 0.30, 0.55 }, { 1437, 0.10, 0.58 }, { 1453, 0.60, 0.65 }, { 1424, 0.51, 0.58 } }

-- Lo que pide una misión (a veces una cosa, a veces varias, con nombres largos)
local COSAS = { "Arpía del cañón", "Bruto Puño de Roca", "Cabeza de ogro", "Cristal de la ruina del norte, aún tibio", "Maza",
  "Acechador de la garganta de los vientos" }
local entregada, dejada, historia = {}, {}, {}
local flechaDe -- { uid, t }: la flecha que puso la meta de ahora de tu plan
local function enLog(si)
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] == si then l[#l + 1] = q end end
  return l
end
local function nombre(q) return T.TITULOS[q] or ("Mision " .. q) end

---------------------------------------------------------------------------
-- Lo que tiene que ser cierto siempre
---------------------------------------------------------------------------
local function letras(fs)
  local l, b, w, h = RECT_PANTALLA(fs)
  local sw = math.min(w, fs:GetStringWidth() * ESCALA_EFECTIVA(fs))
  local j = fs:GetJustifyH()
  if j == "RIGHT" then l = l + w - sw elseif j == "CENTER" then l = l + (w - sw) / 2 end
  return l, b, l + sw, b + h
end
local function cuelga(r, padre)
  local p = r:GetParent()
  while p and p ~= UIParent do if p == padre then return true end p = p:GetParent() end
  return false
end
-- Lo lejano que se ofrece con sus minutos
local function ofertas(mal, r)
  local zonas, menos = {}, nil
  for _, a in ipairs(r.aparte or {}) do
    local listas = 0
    for _, q in ipairs(a.misiones) do
      if T.log[q] then listas = listas + 1 end
      if T.log[q] == nil and r.misiones[q] ~= false then mal("guarda la oferta de «" .. nombre(q) .. "», que ya no traes") end
    end
    if not a.tomada and listas == #a.misiones then
      local por = a.seg / listas
      if zonas[a.mapa] then mal("la misma zona sale en dos ofertas (" .. tostring(Ru.Zona(a.mapa)) .. ")") end
      if por <= 300 then mal(("ofrece «%s» por %.1f min: ya debía ir en la ruta"):format(nombre(a.misiones[1]), por / 60)) end
      if menos and por < menos then mal(("ofrece «%s» (%.1f min) después de una que suma más (%.1f)"):format(nombre(a.misiones[1]), por / 60, menos / 60)) end
      zonas[a.mapa], menos = true, por
    end
  end
  local g = G.Actual()
  for i, paso in ipairs(next(r.no or {}) and g and g.pasos or {}) do
    local e = G.EstadoPaso(i)
    for _, x in ipairs((e == "vivo" or e == "pendiente") and paso.objetivos or {}) do
      if x.tipo == "entregar" and r.no[x.mision] then mal("te lleva a entregar «" .. nombre(x.mision) .. "» y dijiste que no (paso " .. i .. ")") end
    end
  end
end
local function oferta(mal)
  local o, r = H.Oferta(), H._.ruta()
  if r and H.Ruta() then ofertas(mal, r) end
  if not (o and r) then return end
  for _, a in ipairs(r.aparte) do
    local de, n = nil, 0
    for _, q in ipairs(not a.callada and a.misiones or {}) do if T.log[q] ~= nil and (a.tomada or T.log[q]) then de, n = de or q, n + 1 end end
    if n > 0 then
      if n == 1 and not o.texto:find(T.TITULOS[de] or "Una misión", 1, true) then mal("ofrece «" .. o.texto .. "» y le toca a " .. T.TITULOS[de]) end
      if not a.tomada then
        local f = Ru.Indice.FinDe(Ru.BD.Mision(de)["end"], Ru.Aqui(), Ru.Indice.Jugador())
        local zona = f and Ru.Zona(f.map)
        if zona and not o.texto:find(zona, 1, true) then mal("ofrece «" .. o.texto .. "» y se entrega en " .. zona) end
      end
      return
    end
  end
  mal("ofrece «" .. o.texto .. "» y no traes ninguna así")
end
-- Tu plan en el recuadro: lo que toca, una vez; ni cumplido ni dejado sigue ahí
local function plan(mal)
  local p, pl = Rs.Piezas(), Pl.Activo()
  local m = pl and Pl.Actual(pl, true)
  if F:IsVisible() and not (Rs.Plegada() and G.Actual()) then
    local toca = pl and (m or #pl.metas == 0)
    if p.plan:IsVisible() ~= (toca and true or false) then mal(toca and "tu plan no sale" or "sale un plan que ya no sigues o ya cumpliste") end
    if m and p.plan.Titulo:GetText() ~= Pl.Titulo(m) then mal("el plan dice «" .. tostring(p.plan.Titulo:GetText()) .. "» y toca «" .. Pl.Titulo(m) .. "»") end
    if pl and m and not (G.Actual() and G.PasoVivo()) and not G.Actual() and p.cab.Titulo:GetText() ~= pl.nombre then mal("solo sigues tu plan y la cabecera dice «" .. tostring(p.cab.Titulo:GetText()) .. "»") end
  end
  local t = V.DestinoActual()
  if flechaDe and t == flechaDe.t and not (m and m.uid == flechaDe.uid) then mal("la flecha sigue yendo a una meta que ya no es la tuya: " .. tostring(t and t.label)) end
  if m and t and t ~= (flechaDe and flechaDe.t) and V.DestinoPropio() and not G.EsMiDestino(t) then
    local mapa, x, y = Pl.Destino(m)
    if mapa and t.map == mapa and math.abs(t.x - x) < 0.3 and math.abs(t.y - y) < 0.3 then flechaDe = { uid = m.uid, t = t } end
  end
end
local function recuadro(mal)
  local p = Rs.Piezas()
  if not (F:IsVisible() and p.ahora:IsVisible()) then return end
  local l = {}
  for _, x in ipairs(T.Textos(F)) do
    if not cuelga(x.fs, p.cab) and x.t ~= "···" then x.r = { letras(x.fs) } l[#l + 1] = x end
  end
  local L_, B_, W_, H_ = RECT_PANTALLA(F)
  local ahora = select(4, letras(p.ahora))
  for i, x in ipairs(l) do
    local r = x.r
    if r[4] > ahora + 0.6 then mal("«" .. x.t .. "» va encima de lo de ahora") end
    if r[1] < L_ - 0.6 or r[2] < B_ - 0.6 or r[3] > L_ + W_ + 0.6 or r[4] > B_ + H_ + 0.6 then mal("«" .. x.t .. "» se sale del recuadro") end
    if x.fs:IsTruncated() then mal("«" .. x.t .. "» sale cortado") end
    for j = i + 1, #l do
      local o = l[j].r
      if math.min(r[3], o[3]) - math.max(r[1], o[1]) > 1 and math.min(r[4], o[4]) - math.max(r[2], o[2]) > 2 then mal("«" .. x.t .. "» se encima con «" .. l[j].t .. "»") end
    end
  end
  for _, n in ipairs(N.Ajuste("qol.buttonDock") ~= false and T.BOTONES or {}) do
    local b = rawget(_G, n)
    if b and b:IsVisible() then
      local x, y, w, h = RECT_PANTALLA(b)
      if x < L_ - 1 or y < B_ - 1 or x + w > L_ + W_ + 1 or y + h > B_ + H_ + 1 then mal(n .. " quedó fuera del recuadro") end
    end
  end
end

local errores, bloqueos = #ERRORS, #(rawget(_G, "BLOQUEOS_BANCO") or {})
local malas = 0
local function revisa(donde)
  local function mal(que)
    malas = malas + 1
    if malas <= 12 then NOTE("azar", donde .. ": " .. que) end
  end
  if #ERRORS > errores then mal("un error: " .. tostring(ERRORS[#ERRORS]):sub(1, 200)) errores = #ERRORS end
  local b = #(rawget(_G, "BLOQUEOS_BANCO") or {})
  if b > bloqueos then mal("el juego bloqueó " .. (b - bloqueos) .. " acciones") bloqueos = b end
  local g = G.Actual()
  for i, paso in ipairs(g and g.pasos or {}) do
    local e = G.EstadoPaso(i)
    if e == "vivo" or e == "pendiente" then
      local v
      for j, o in ipairs(paso.objetivos) do
        if o.mision and entregada[o.mision] then
          v = v or G.Vista(i)
          local m = v.objetivos[j].estado
          if m ~= "hecha" and m ~= "na" and m ~= "omitida" then mal(("pide %s «%s», que ya entregaste (paso %d)"):format(o.tipo, nombre(o.mision), i)) end
        end
      end
    end
  end
  for q in pairs(entregada) do
    local x = T.Dice(F, "“" .. nombre(q) .. "”")
    if x then mal("el recuadro dice «" .. x.t .. "» y ya la entregaste") end
  end
  local va = H.Ruta()
  if not va then dejada = {} end
  for q in pairs(dejada) do -- (la dejaste: no vuelve sola a la ruta en la que ibas)
    for i, paso in ipairs(va and g and g.pasos or {}) do
      local e = G.EstadoPaso(i)
      if e == "vivo" or e == "pendiente" then
        for _, o in ipairs(paso.objetivos) do
          if o.mision == q then mal(("la ruta pide %s «%s», que dejaste (paso %d)"):format(o.tipo, nombre(q), i)) end
        end
      end
    end
  end
  if va then
    if not (va.i >= 1 and va.i <= va.total) then mal("va en la parada " .. va.i .. " de " .. va.total) end
    local k, v = G.PasoVivo()
    if not v then mal("la ruta sigue abierta y no tiene qué hacer")
    else
      local o = v.objetivos[v.actual or 1]
      local q = o and o.mision
      if q and o.tipo == "entregar" and T.log[q] ~= true then mal(("te manda a entregar «%s» y %s"):format(nombre(q), T.log[q] == false and "no está terminada" or "no la llevas")) end
      if q and o.tipo == "hacer" and T.log[q] == nil then mal(("te manda a hacer «%s» y no la llevas (paso %d)"):format(nombre(q), k)) end
      if q and o.tipo == "aceptar" and T.log[q] ~= nil then mal(("te manda a tomar «%s» y ya la llevas"):format(nombre(q))) end
    end
  end
  oferta(mal)
  plan(mal)
  recuadro(mal)
  -- 1.7.7 (frente R): sin el recuadro a la vista, sus botones se guardan con él (fuera de la pelea; en ella, quietos)
  if N.Ajuste("qol.buttonDock") ~= false and not InCombatLockdown() and not F:IsVisible() then
    for _, n in ipairs(T.BOTONES) do
      local b = rawget(_G, n)
      if b and b:IsVisible() then mal(n .. " sigue a la vista sin el recuadro") end
    end
  end
end

---------------------------------------------------------------------------
-- Las jugadas
---------------------------------------------------------------------------
local function entregar(q)
  local modo = azar(3) -- al momento, unos segundos después, o nunca la marca
  T.log[q] = nil
  entregada[q] = true
  if modo == 1 then T.hechas[q] = true end
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
  FIRE_EVENT("QUEST_REMOVED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if modo == 2 then C_Timer.After(1 + azar(5), function() if entregada[q] then T.hechas[q] = true end end) end
  return "entregar " .. q .. "/" .. modo
end
local J = {}
J[#J + 1] = { 5, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] == nil and not entregada[q] then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  T.log[q] = azar(4) == 1
  dejada[q] = nil
  local esta
  for _, x in ipairs(T.orden) do if x == q then esta = true end end
  if not esta then T.orden[#T.orden + 1] = q end
  FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE")
  return "tomar " .. q
end }
J[#J + 1] = { 5, function()
  local l = enLog(false)
  if #l == 0 then return end
  local q = uno(l)
  T.log[q] = true FIRE_EVENT("QUEST_LOG_UPDATE")
  return "terminar " .. q
end }
J[#J + 1] = { 5, function() -- una más de lo que pide
  local l = {}
  for _, q in ipairs(enLog(false)) do if T.metas[q] then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  local falta
  for _, o in ipairs(T.metas[q]) do
    if o[2] < o[3] and not falta then o[2] = o[2] + 1 falta = true end
  end
  local todas = true
  for _, o in ipairs(T.metas[q]) do if o[2] < o[3] then todas = false end end
  if todas then T.log[q] = true end
  FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") FIRE_EVENT("QUEST_LOG_UPDATE")
  return "una más de " .. q
end }
J[#J + 1] = { 4, function() local l = enLog(true) if #l > 0 then return entregar(uno(l)) end end }
J[#J + 1] = { 4, function() -- lo que dice la ruta: lo de ahora
  local _, v = G.PasoVivo()
  local o = v and v.objetivos[v.actual or 1]
  local q = o and o.mision
  if not q or entregada[q] then return end
  if o.tipo == "entregar" and T.log[q] then return "(ahora) " .. entregar(q) end
  if o.tipo == "hacer" and T.log[q] == false then T.log[q] = true FIRE_EVENT("QUEST_LOG_UPDATE") return "(ahora) terminar " .. q end
end }
J[#J + 1] = { 2, function()
  local l = {}
  for _, q in ipairs(MISIONES) do if T.log[q] ~= nil then l[#l + 1] = q end end
  if #l == 0 then return end
  local q = uno(l)
  T.log[q] = nil
  if H.Ruta() then dejada[q] = true end
  FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_LOG_UPDATE")
  return "abandonar " .. q
end }
J[#J + 1] = { 2, function() local l = uno(LUGARES) FIEL_POSICION_MAPA(l[1], l[2], l[3]) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") return "ir a " .. l[1] end }
J[#J + 1] = { 1, function() -- en el grifo: pasas por encima de otra zona y bajas en otra
  local a, b, antes = uno(LUGARES), uno(LUGARES), rawget(_G, "UnitOnTaxi")
  local r = H._.ruta()
  local era = r and r.aparte
  UnitOnTaxi = function() return true end
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  FIEL_POSICION_MAPA(a[1], a[2], a[3]) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  pasa(4)
  local igual = H._.ruta() ~= r or not r or r.aparte == era
  FIEL_POSICION_MAPA(b[1], b[2], b[3]) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  UnitOnTaxi = antes
  FIRE_EVENT("PLAYER_CONTROL_GAINED")
  return "volar por " .. a[1] .. " a " .. b[1] .. (igual and "" or " (pensó en el aire)")
end }
J[#J + 1] = { 4, function()
  if H.Ruta() then return end
  local e, c = azar(3) > 1, azar(2) == 1
  H.Elegir("entregar", e) H.Elegir("cerca", c or not e)
  H.Empezar()
  return "empezar" .. (e and " entregar" or "") .. ((c or not e) and " cerca" or "")
end }
J[#J + 1] = { 1, function() if H.Ruta() then H.Terminar(true) return "dejar la ruta" end end }
J[#J + 1] = { 2, function() if H.Ruta() then H.Saltar() return "saltar" end end }
J[#J + 1] = { 1, function() local i = G.PasoVivo() if i and not H.Ruta() then G.Omitir(i) return "omitir " .. i end end }
J[#J + 1] = { 2, function() Rb.LeerAvance() return "leer mi avance" end }
J[#J + 1] = { 3, function() -- lo que sugiere el recuadro: un botón o la ×
  local a = Rs.Piezas().aviso
  if not a:IsVisible() then return end
  local l = {}
  for _, b in ipairs({ a.Uno, a.Dos, a.Cerrar }) do if b:IsVisible() and b.alClic then l[#l + 1] = b end end
  if #l == 0 then return end
  local b = uno(l)
  local dice = b == a.Cerrar and "×" or (b.Texto and b.Texto:GetText()) or "?"
  b.alClic(b, "LeftButton")
  return "sugerencia «" .. tostring(a.Titulo:GetText()) .. "»: " .. dice
end }
J[#J + 1] = { 2, function() local si = azar(2) == 1 Rs.Encima(si) return si and "ratón encima" or "ratón fuera" end }
J[#J + 1] = { 1, function() local si = azar(3) == 1 Rs.Plegar(si) return si and "plegar" or "desplegar" end }
J[#J + 1] = { 1, function() T.nivel = T.nivel + 1 FIRE_EVENT("PLAYER_LEVEL_UP", T.nivel) return "subir a " .. T.nivel end }
J[#J + 1] = { 1, function()
  if H.Ruta() then return end
  if G.Actual() and G.Actual().id == GUIA then Ru.OficiosGuia.Abrir(uno({ 186, 185, 356 })) return "guía de oficio" end
  G.Abrir(GUIA)
  return "mi guía"
end }
J[#J + 1] = { 3, function() -- un plan: de los listos, o uno tuyo
  local METAS = { { tipo = "oro", cobre = ({ 500000, 1000000, 1234567 })[azar(3)] }, { tipo = "nivel", nivel = T.nivel + azar(3) }, { tipo = "prof", linea = uno({ 186, 164, 185, 356 }), nivel = 300 },
    { tipo = "objeto", item = 2772, cantidad = azar(40) }, { tipo = "nota", texto = "Arma tu grupo de 5 (buscador de grupos o tu manada)." },
    { tipo = "lugar", modo = "servicio", servicio = uno({ "repair", "food", "innkeeper" }) }, { tipo = "mision", quest = uno(MISIONES), verbo = uno({ "accept", "complete", "turnin" }) } }
  local pl
  if azar(2) == 1 then pl = Pl.DesdePlantilla(uno({ "montura", "mazmorra", "oficios", "cocinaPesca" }))
  else
    local l = {}
    for i = 1, azar(4) - 1 do l[i] = uno(METAS) end
    pl = Pl.Nuevo(uno({ "Mi plan", "Todo lo que me falta para entrar con mi hermandad a la Torre" }), l)
  end
  if not (pl and Pl.Seguir(pl.id)) then return end
  return "seguir «" .. pl.nombre .. "» (" .. #pl.metas .. " metas)"
end }
J[#J + 1] = { 1, function() local pl = Pl.Activo() if pl then Ru.EnCurso.Quitar({ tipo = "plan", id = pl.id, nombre = pl.nombre }) return "dejar el plan" end end }
J[#J + 1] = { 2, function()
  local pl = Pl.Activo()
  local m = pl and Pl.Actual(pl, true)
  if m then Pl.MarcarHecha(pl, m, true) return "ya hice «" .. Pl.Titulo(m) .. "»" end
end }
J[#J + 1] = { 2, function() -- su botón, si lleva a un lugar (los demás abren una ventana)
  local pl = Pl.Activo()
  local m = pl and Pl.Actual(pl, true)
  local b = Rs.Piezas().plan
  if not (m and m.tipo == "lugar" and b:IsVisible()) then return end
  if b.Boton:IsVisible() then b.Boton:Click("LeftButton") elseif b.Uno:IsVisible() then b.Uno:Click("LeftButton") else return end
  return "llévame a «" .. Pl.Titulo(m) .. "»"
end }
J[#J + 1] = { 1, function() ORO = ORO + azar(6) * 90000 FIRE_EVENT("PLAYER_MONEY") return "ganar oro" end }
J[#J + 1] = { 1, function() -- cerrar la guía: queda tu plan, o nada
  if H.Ruta() or #G.Pestanas() == 0 then return end
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  return "cerrar mi guía"
end }
local peso = 0
for _, j in ipairs(J) do peso = peso + j[1] end
local function jugada()
  for _ = 1, 30 do
    local x = azar(peso)
    for _, j in ipairs(J) do
      x = x - j[1]
      if x <= 0 then local r = j[2]() if r then return r end break end
    end
  end
  return "nada"
end

local lock = InCombatLockdown
local function pelea(si)
  if si then
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    InCombatLockdown = function() return true end
  else
    InCombatLockdown = lock
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
  end
end

---------------------------------------------------------------------------
-- Las partidas
---------------------------------------------------------------------------
local function empieza(s)
  semilla = s * 7919 + 13
  errores, bloqueos = #ERRORS, #(rawget(_G, "BLOQUEOS_BANCO") or {}) -- (cada partida cuenta los suyos)
  for _ = 1, 5 do azar(10) end
  H.Terminar(true)
  entregada, dejada, historia = {}, {}, {}
  flechaDe, ORO = nil, 184512
  Pl.Dejar()
  for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
  T.hechas, T.nivel = {}, 36
  OLVIDAR_ENTREGADAS()
  local l = {}
  for _, q in ipairs(MISIONES) do if azar(2) == 1 then l[#l + 1] = { q, azar(3) == 1 } end end
  T.metas = {}
  for _, q in ipairs(MISIONES) do
    local n = azar(5) - 1 -- (0: una sola cosa, la de siempre)
    if n > 0 then
      local m = {}
      for i = 1, n do local tope = azar(12) m[i] = { uno(COSAS), azar(tope) - 1, tope, azar(2) == 1 and "monster" or "item" } end
      T.metas[q] = m
    end
  end
  T.bolsa[3] = azar(2) == 1 and { id = 4056, nombre = "Nota incinerada", mision = 624 } or nil
  local compacto, ancho, dentro = azar(3) > 1, uno({ 260, 300, 344, 440 }), azar(4) > 1
  N.PonerAjuste("ui.compact", compacto) N.PonerAjuste("rutas.seguimientoCompleto", not compacto)
  N.PonerAjuste("rutas.rastreadorAncho", ancho)
  N.PonerAjuste("qol.buttonDock", dentro)
  print(("PRUEBA: semilla %d: ancho %d, %s, botones %s"):format(s, ancho, compacto and "compacto" or "amplio", dentro and "dentro" or "sueltos"))
  T.Poner(l)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  Rs.Plegar(false) Rs.Encima(false)
  if N.Oculto() then N.Ocultar(false) end
  Rs.Mostrar()
  -- (nada de la partida anterior: la misma semilla, sola o entre otras, se juega igual)
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  FIEL_POSICION_MAPA(LUGARES[1][1], LUGARES[1][2], LUGARES[1][3])
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  Rs.OlvidarCerradas() H.Olvidar()
  G.Abrir(GUIA) G.Reiniciar(GUIA)
  P.OlvidarCompletas() P.Olvidar() P.Pedir(true)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  quieto()
end

local total, rutas, planes = 0, 0, 0
for s = una or 1, ultima do
  PASO("partida al azar, semilla " .. s, function()
    empieza(s)
    local antes = malas
    for k = 1, JUGADAS do
      local dura = azar(6) == 1 and azar(3) or 0 -- (una de cada seis veces, en una pelea)
      if dura > 0 then pelea(true) historia[#historia + 1] = "PELEA" pasa(0.3) end
      for _ = 1, math.max(1, dura) do
        local que = jugada()
        total = total + 1
        historia[#historia + 1] = que
        if VER then print(("  %d.%d %s"):format(s, k, que)) end
        pasa(azar(12) / 10)
      end
      if dura > 0 then
        if #ERRORS > errores then revisa("en la pelea, tras " .. historia[#historia]) end
        pelea(false) historia[#historia + 1] = "FIN"
      end
      REVISA(quieto(), "semilla " .. s .. ", jugada " .. k .. " (" .. historia[#historia] .. "): Alfa no acaba de pensar")
      if H.Ruta() then rutas = rutas + 1 end
      if Rs.Piezas().plan:IsVisible() then planes = planes + 1 end
      revisa(("semilla %d, jugada %d (%s)"):format(s, k, historia[#historia]))
      if malas > antes then -- (la historia hasta aquí, para repetirlo)
        local l = {}
        for i = math.max(1, #historia - 9), #historia do l[#l + 1] = historia[i] end
        print("PRUEBA: falló tras: " .. table.concat(l, " > "))
        break
      end
    end
    -- 1.7.7 (frente R): al final de cada partida, en el estado que dejó, cerrar el recuadro con su ×, abrirlo, ocultar
    -- Alfa y volver: los botones van con él. (Aquí y no como jugadas: no gasta azar y cada semilla se juega igual que antes.)
    if malas == antes then
      local function vuelta(que, fn) fn() pasa(1) quieto() historia[#historia + 1] = que revisa(("semilla %d, al final (%s)"):format(s, que)) end
      if F:IsVisible() then vuelta("cerrar el recuadro (×)", Rs.OcultarConAviso) end
      vuelta("abrir el recuadro", Rs.Mostrar)
      vuelta("ocultar Alfa", function() N.Ocultar(true) end)
      vuelta("mostrar Alfa", function() N.Ocultar(false) end)
    end
    REVISA(malas == antes, "la partida " .. s .. " no salió limpia")
  end)
end
print(("PRUEBA: %d jugadas; %d veces con «Tu ruta» en marcha, %d con un plan; %d cosas mal"):format(total, rutas, planes, malas))
if not una then
  REVISA(total >= PARTIDAS * JUGADAS * 0.9 or malas > 0, "se jugó poco")
  REVISA(rutas > 40 or malas > 0, "casi no hubo rutas") REVISA(planes > 40 or malas > 0, "casi no hubo planes")
end
PRUEBA_FIN()

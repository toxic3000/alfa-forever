-- banco: BANCO_FIEL=1
-- 1.7.0 (R3 y R4): que entra en «Tu ruta» y como se acomoda sola en el camino, con el caso de Toxic (Arathi).
PRUEBA_AREA("1.7.0 ruta mixta")
dofile("tools/banco/ruta170.lua")
-- Lo suyo y cerca: tres por hacer en Arathi, una lista en Ventormenta y otra lista aqui mismo.
R170.Poner({ { 322, true }, 691, 642, 651, 204 })
R170.metas[691] = { { "Cabeza de ogro", 0, 1 }, { "Cabeza de brujo ogro", 0, 1 }, { "Cabeza de ogro mago", 0, 1 } }
local N = R170.Entrar()
local T, Ru, L = R170, R170.Ru, R170.Ru.L
N.Viaje._p.sincrono = true
local H, G = AlfaRuta.Hacer, Ru.Guia
local MIA = "mis-rutas/hacer"

local instaladas = 0
do
  local f = Ru.Guias.Instalar
  Ru.Guias.Instalar = function(def, ...) if def and def.id == MIA then instaladas = instaladas + 1 end return f(def, ...) end
end
local function misiones(desde)
  local g, out, visto = G.Actual(), {}, {}
  for i, p in ipairs(g and g.pasos or {}) do
    if not desde or G.EstadoPaso(i) == "vivo" or G.EstadoPaso(i) == "pendiente" then
      for _, o in ipairs(p.objetivos) do if o.mision and not visto[o.mision] then visto[o.mision] = true out[#out + 1] = o.mision end end
    end
  end
  table.sort(out)
  return table.concat(out, ",")
end
local function pasos()
  local g, out = G.Actual(), {}
  for i, p in ipairs(g and g.pasos or {}) do
    local l = {}
    for k, o in ipairs(p.objetivos) do l[k] = tostring(o.tipo) .. ":" .. tostring(o.mision or o.mandado or "") .. (o.parte and ("." .. o.parte) or "") end
    out[i] = G.EstadoPaso(i):sub(1, 1) .. "[" .. table.concat(l, " ") .. "]"
  end
  return table.concat(out, " ")
end
-- El orden que de verdad se puede caminar: tomar antes de hacer, hacer antes de entregar.
local function ordenBien()
  local g, tomada, entregada = G.Actual(), {}, {}
  for i, p in ipairs(g and g.pasos or {}) do
    for _, o in ipairs(p.objetivos) do
      local q = o.mision
      if q then
        if entregada[q] then return false, "algo de " .. q .. " sale despues de su entrega (paso " .. i .. ")" end
        if o.tipo == "aceptar" then tomada[q] = true
        elseif not tomada[q] and not T.log[q] ~= nil and T.log[q] == nil and not T.hechas[q] then return false, "sale " .. o.tipo .. ":" .. q .. " sin tomarla antes" end
        if o.tipo == "entregar" then entregada[q] = true end
      end
    end
  end
  return true
end
local function correr() T.Correr() RUN_TIMERS(4) T.Correr() end

PASO("de fabrica, marcado lo de siempre: entregar lo listo y lo de cerca", function()
  REVISA(H.Elegida("entregar") and H.Elegida("cerca") and not H.Elegida("oro") and not H.Elegida("mandados"), "no viene marcado entregar y cerca")
  H.Elegir("mandados", true)
  REVISA(H.Elegida("entregar") and H.Elegida("cerca") and H.Elegida("mandados"), "al marcar otra se perdieron las de fabrica")
  H.Elegir("mandados", false)
  H.Elegir("cerca", false)
  REVISA(not H.Elegida("cerca") and H.Elegida("entregar"), "no deja quitar la de fabrica")
  H.Elegir("entregar", false)
  REVISA(not H.Elegida("entregar") and not H.Elegida("cerca"), "al quitar todas vuelven las de fabrica")
  H.Elegir("entregar", true)
  H.Elegir("cerca", true)
end)

PASO("lo lejano no entra callado: se ofrece con sus minutos", function()
  H.Opciones()
  correr()
  H.Resumen()
  correr()
  local r = H.Resumen()
  print("PRUEBA: " .. tostring(r and r.titulo) .. " | " .. tostring(r and r.texto))
  REVISA(r and r.estado == "lista", "no armo la ruta")
  REVISA(r.texto:find("aparte", 1, true) and r.texto:find("min", 1, true), "el resumen no dice lo que queda aparte y cuanto suma: " .. tostring(r.texto))
  REVISA(not r.texto:find("entrega", 1, true), "dice que entrega algo y no: " .. tostring(r.texto))
  REVISA(H.Empezar() == true, "no empezo")
  correr()
  print("PRUEBA: " .. pasos())
  local m = misiones()
  REVISA(G.Actual() and G.Actual().id == MIA, "no sigues tu ruta")
  REVISA(not m:find("322", 1, true), "la de Ventormenta entro sola: " .. m)
  for _, q in ipairs({ 691, 642, 651 }) do REVISA(m:find(tostring(q), 1, true), "falta " .. q .. ": " .. m) end
  local ok, por = ordenBien()
  REVISA(ok, por)
  local o = H.Oferta()
  print("PRUEBA: oferta: " .. tostring(o and o.texto))
  REVISA(o and o.texto:find("Brazo bendito", 1, true) and o.texto:find("+", 1, true) and o.texto:find("min", 1, true), "no ofrece la de Ventormenta con sus minutos")
end)

PASO("entregar solo lo listo: va todo, aunque quede lejos", function()
  local res = H.Armar({ entregar = true }, function() end)
  local t = {}
  for _, s in ipairs(res.pasos or {}) do for _, g in ipairs(s.goals) do t[#t + 1] = g.t .. g.quest end end
  REVISA(table.concat(t, " "):find("turnin322", 1, true), "pediste entregar lo listo y la dejo fuera: " .. table.concat(t, " "))
  REVISA(#res.aparte == 0, "algo quedo aparte")
end)

PASO("«Completa» no trae un lugar fijo: el motor te manda a lo que te falte", function()
  local n = 0
  for i, p in ipairs(G.Actual().pasos) do
    for _, o in ipairs(p.objetivos) do
      if o.tipo == "hacer" and not o.parte then
        n = n + 1
        REVISA(not o.x, "el «Completa» de " .. o.mision .. " (paso " .. i .. ") manda siempre al mismo lugar: " .. tostring(o.x) .. "," .. tostring(o.y))
      end
    end
  end
  REVISA(n > 0, "la ruta no trae ningun «Completa»")
end)

PASO("el tiempo de arriba es el de la flecha y lo que sigue, uno solo", function()
  local Ho = Ru.Hora
  local a = G.Actual()
  local seg = G.Segundos(a.id)
  if not REVISA(seg and #seg == #a.pasos, "la ruta no trae lo que tarda cada parada") then return end
  local suma = 0
  for _, s in ipairs(seg) do suma = suma + s end
  local m = Ho.Estimado()
  print(("PRUEBA: %d paradas, %d min planeados, arriba dice %s min"):format(#seg, suma / 60, tostring(m)))
  REVISA(m and math.abs(m - suma / 60) <= math.max(3, suma / 60 * 0.15), "arriba dice otra cosa que el plan")
  local _, v = G.PasoVivo()
  local hace = v.extra and v.extra.hace or 0
  local luego = suma - seg[v.index]
  CON(N.Viaje, { UltimaMuestra = function() return "travel", 3000, true, 600 end }, function()
    REVISA(Ho.Estimado() == math.floor((600 + hace + luego) / 60 + 0.5), "con la flecha a 10 min: " .. tostring(Ho.Estimado()) .. " y no " .. math.floor((600 + hace + luego) / 60 + 0.5))
  end)
  CON(N.Viaje, { UltimaMuestra = function() return "arrived", 0, true end }, function()
    REVISA(Ho.Estimado() == math.max(1, math.floor((hace + luego) / 60 + 0.5)), "ya llegaste y cuenta el camino: " .. tostring(Ho.Estimado()))
  end)
  local f0 = Ho.Ritmo().fn
  Ho.AlCambiarPaso()
  REVISA(Ho.Ritmo().fn == f0, "los segundos de la ruta movieron el factor de la guia de subir")
end)

PASO("sumar lo que ofrece: entra donde menos alarga, y deja de ofrecerse", function()
  local antes = #G.Actual().pasos
  H.Oferta().alSi()
  correr()
  print("PRUEBA: " .. pasos())
  REVISA(misiones():find("322", 1, true), "no entro: " .. misiones())
  REVISA(#G.Actual().pasos == antes + 1, "se esperaba una parada mas: " .. antes .. " -> " .. #G.Actual().pasos)
  REVISA(H.Oferta() == nil, "la sigue ofreciendo: " .. tostring(H.Oferta() and H.Oferta().texto))
  local ok, por = ordenBien()
  REVISA(ok, por)
end)

PASO("si nada cambia, no toca nada", function()
  instaladas = 0
  local antes = pasos()
  for _ = 1, 3 do H.Ajustar() correr() end
  REVISA(instaladas == 0, "rearmo la ruta " .. instaladas .. " veces sin que cambiara nada")
  REVISA(pasos() == antes, "cambio sola: " .. pasos())
end)

PASO("por menos de 45 segundos no te cambia el orden", function()
  local antes = pasos()
  instaladas = 0
  local c = { T.N.Cliente.PosicionEnMapa() }
  for _, d in ipairs({ { 0.5, 0.45 }, { 0.512, 0.455 }, { 0.50, 0.46 } }) do
    T.Ir(1417, d[1], d[2])
    correr()
  end
  print("PRUEBA: rearmada " .. instaladas .. " veces al caminar unos pasos")
  REVISA(pasos() == antes, "caminar unos pasos le cambio el orden: " .. pasos())
end)

PASO("llegas a otro lado: se acomoda desde ahi y dice por que", function()
  local e0 = H.Ruta()
  local antes = pasos()
  T.Ir(1417, 0.24, 0.30) -- al otro extremo
  correr()
  local ok, por = ordenBien()
  REVISA(ok, por)
  local _, v = G.PasoVivo()
  print("PRUEBA: " .. pasos())
  print("PRUEBA: ahora: " .. tostring(v and v.texto) .. " | " .. tostring(v and v.por))
  REVISA(pasos() ~= antes, "te fuiste al otro lado del mapa y la ruta te regresa al principio")
  REVISA(v and v.por and v.por:find("ahorras", 1, true), "no dice por que cambio: " .. tostring(v and v.por))
  local e = H.Ruta()
  -- (dos paradas que ahora quedan seguidas y juntas se hacen una)
  REVISA(e and e.i == e0.i and e.total <= e0.total and e.total >= e0.total - 2, "la cuenta de paradas brinco: " .. e0.i .. "/" .. e0.total .. " -> " .. tostring(e and e.i) .. "/" .. tostring(e and e.total))
end)

PASO("una que tomas en el camino y queda de paso entra sola, y lo dice", function()
  local e0 = H.Ruta()
  REVISA(not misiones():find("633", 1, true), "la prueba necesita una que no este en la ruta")
  T.TITULOS[633] = "Una que queda de paso" -- (1.7.3: era la 664, de la Cala de Faldir: en línea recta parecía de paso y son 11 min más)
  T.Tomar(633)
  correr()
  print("PRUEBA: " .. pasos())
  REVISA(misiones(true):find("633", 1, true), "la que tomaste no entro: " .. misiones(true))
  local ok, por = ordenBien()
  REVISA(ok, por)
  local _, v = G.PasoVivo()
  print("PRUEBA: ahora: " .. tostring(v and v.por))
  REVISA(v and v.por and v.por:find("queda de paso", 1, true), "no dice que la sumo: " .. tostring(v and v.por))
  local e = H.Ruta()
  REVISA(e and e.total > e0.total, "no sumo sus paradas")
end)

PASO("una de la ruta que tomas no cambia nada: ya iba", function()
  instaladas = 0
  local antes = misiones(true)
  T.TITULOS[681] = "Asunto del norte"
  T.Tomar(681)
  correr()
  REVISA(misiones(true) == antes, "cambio lo que falta: " .. antes .. " -> " .. misiones(true))
  print("PRUEBA: " .. pasos() .. " (rearmada " .. instaladas .. ")")
end)

PASO("una que ya llevabas y queda lista en el camino: se ofrece con su precio", function()
  REVISA(H.Oferta() == nil, "ya ofrecia algo: " .. tostring(H.Oferta() and H.Oferta().texto))
  T.Terminar(204)
  correr()
  local o = H.Oferta()
  print("PRUEBA: oferta: " .. tostring(o and o.texto))
  REVISA(o and o.texto:find("Malas hierbas", 1, true), "no la ofrece")
  REVISA(not misiones():find("204", 1, true), "entro sola")
  if o then o.alNo() end
  H.Ajustar()
  correr()
  REVISA(H.Oferta() == nil, "dijiste que no y la vuelve a ofrecer")
end)

PASO("una de otra zona que tomas no se cuela ni se ofrece aqui", function()
  local antes = misiones()
  T.Tomar(1199)
  correr()
  REVISA(misiones() == antes, "se colo: " .. misiones())
  REVISA(H.Oferta() == nil, "la ofrece: " .. tostring(H.Oferta() and H.Oferta().texto))
  T.Abandonar(1199)
  correr()
end)

PASO("saltar una parada: lo suyo no vuelve al acomodarse", function()
  local _, v = G.PasoVivo()
  local q = v.objetivos[1].mision
  REVISA(H.Saltar(), "no salto")
  correr()
  H.Ajustar()
  correr()
  local vivas = misiones(true)
  print("PRUEBA: saltaste " .. tostring(q) .. "; quedan " .. vivas)
  REVISA(not ("," .. vivas .. ","):find("," .. q .. ",", 1, true), "la mision que saltaste volvio: " .. vivas)
  local e = H.Ruta()
  REVISA(e and e.i >= 2, "la parada saltada no cuenta: " .. tostring(e and e.i))
end)

PASO("a media pelea no la toca; al acabar, si", function()
  instaladas = 0
  local ll = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  T.Ir(1417, 0.75, 0.60)
  correr()
  REVISA(instaladas == 0, "cambio la ruta en plena pelea")
  InCombatLockdown = ll
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  correr()
  local ok, por = ordenBien()
  REVISA(ok, por)
  print("PRUEBA: tras la pelea, rearmada " .. instaladas .. " veces")
end)

PASO("lo que estas haciendo no se mueve de primera", function()
  -- (una con algo ya hecho, en su lugar)
  local k, v = G.PasoVivo()
  local o = v.objetivos[1]
  local hecha
  for i, p in ipairs(G.Actual().pasos) do
    local x = p.objetivos[1]
    if (G.EstadoPaso(i) == "pendiente" or G.EstadoPaso(i) == "vivo") and x.parte and x.x then hecha = x break end
  end
  if not REVISA(hecha, "la prueba necesita una por hacer") then return end
  T.metas[hecha.mision] = T.metas[hecha.mision] or {}
  for i = 1, 4 do T.metas[hecha.mision][i] = T.metas[hecha.mision][i] or { "Cosa " .. i, 0, 5 } end
  T.metas[hecha.mision][hecha.parte][2] = 1
  T.metas[hecha.mision][hecha.parte][3] = 5
  T.Ir(hecha.mapa, hecha.x / 100, hecha.y / 100)
  T.Diario()
  correr()
  local _, w = G.PasoVivo()
  print("PRUEBA: vas en " .. tostring(w.objetivos[1].mision) .. "." .. tostring(w.objetivos[1].parte) .. " y tienes 1/5 de " .. hecha.mision .. "." .. hecha.parte)
  REVISA(w.objetivos[1].mision == hecha.mision and w.objetivos[1].parte == hecha.parte, "estas ahi, ya empezaste, y te manda a otro lado")
end)

PASO("entregar, y la ruta sigue con lo que falta", function()
  for _, q in ipairs({ 691, 642, 651, 681, 664 }) do
    if T.log[q] ~= nil and misiones(true):find(tostring(q), 1, true) then
      T.Terminar(q)
      correr()
      T.Entregar(q)
      correr()
      REVISA(not ("," .. misiones(true) .. ","):find("," .. q .. ",", 1, true), q .. " entregada y sigue saliendo: " .. misiones(true))
    end
  end
  print("PRUEBA: al final: " .. tostring(H.Ruta() and (H.Ruta().i .. " de " .. H.Ruta().total)) .. " " .. misiones(true))
end)
PASO("recien llegado, sin poder medir los caminos: al rato se revisa sola", function()
  H.Terminar(true)
  T.Poner({ 691, 642, 651 })
  T.Diario()
  local V, pedidas = N.Viaje, 0
  local aj = H.Ajustar
  H.Ajustar = function(...) pedidas = pedidas + 1 return aj(...) end
  -- (como el juego tras una pantalla de carga: la medida se apunta y no llega en los 8 s que espera la ruta)
  local esperando = { MedirCaminatas = function() return true end,
    CostoCaminar = function(c, x1, y1, x2, y2) return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2) * 1.3, false end }
  H.Olvidar()
  CON(V, esperando, function()
    REVISA(H.Empezar(), "no empezo")
    for _ = 1, 400 do
      if G.Actual() and G.Actual().id == MIA then break end
      T.Correr(nil, 20)
    end
  end)
  REVISA(G.Actual() and G.Actual().id == MIA, "no quedo puesta")
  RUN_TIMERS(40)
  correr()
  H.Ajustar = aj
  REVISA(pedidas > 0, "no la volvio a mirar")
end)

-- (el caso de Toxic al instalar la 1.7.0: dejo el juego con su ruta a medias, y traia otras cuatro misiones de Arathi)
PASO("una ruta a medias de antes de actualizar: lo que ya traias no es nuevo, lo que tomas despues si", function()
  H.Terminar(true)
  T.Ir(1417, 0.506, 0.450)
  T.Poner({ { 322, true }, 691, 642, 657 })
  T.Diario()
  H.Elegir("cerca", false) H.Elegir("entregar", true)
  correr()
  H.Olvidar()
  REVISA(H.Empezar(), "no empezo")
  correr()
  if not REVISA(G.Actual() and G.Actual().id == MIA and misiones() == "322", "no quedo puesta con su entrega: " .. misiones()) then return end
  -- (asi la dejaba la 1.6.1: sin lo que marcaste, sin lo lejano y sin lo que llevabas)
  local r = H._.ruta()
  r.claves, r.aparte, r.habia, r.no = nil, nil, nil, nil
  T.Diario()
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(4)
  correr()
  local o = H.Oferta()
  REVISA(o == nil, "ofrece lo que ya traias: " .. tostring(o and o.texto))
  REVISA(misiones() == "322", "la ruta cambio sola: " .. misiones())
  T.Tomar(651)
  correr()
  o = H.Oferta()
  REVISA(o and o.texto:find("Piedras de la ruina", 1, true), "la que tomaste despues no se ofrece: " .. tostring(o and o.texto))
end)

-- Lo lejano, zona por zona. (De prueba_170_azar: dejas una de las entregas lejanas, tocas «Sumar» y esa volvia a la ruta
-- desde aceptarla; la linea decia la zona de otra y los minutos de todas juntas.)
local CERCA = { 691, 642 }
local function conLejos(...)
  local d = {}
  for _, q in ipairs({ ... }) do d[#d + 1] = { q, true } end
  for _, q in ipairs(CERCA) do d[#d + 1] = q end
  return d
end
local function deNuevo() -- (lo que entregaste en otro paso de la prueba, aqui no)
  H.Terminar(true)
  T.hechas = {}
  OLVIDAR_ENTREGADAS()
end
local function empezarCon(diario)
  deNuevo()
  T.Ir(1417, 0.506, 0.450)
  T.Poner(diario)
  T.Diario()
  H.Elegir("cerca", true) H.Elegir("entregar", true)
  correr()
  H.Olvidar()
  REVISA(H.Empezar(), "no empezo")
  correr()
end
local function minutos(o) return tonumber(((o and o.texto) or ""):match("%+(%d+) min")) end
local function zonaDe(q) return Ru.Zona(Ru.Indice.FinDe(Ru.BD.Mision(q)["end"], Ru.Aqui(), Ru.Indice.Jugador()).map) end
-- Los pasos de una ruta ya pensada, con su lugar
local function lugares(res)
  local l = {}
  for _, s in ipairs(res.pasos or {}) do
    for _, g in ipairs(s.goals or {}) do l[#l + 1] = ("%s%d.%s@%s,%.2f,%.2f"):format(g.t, g.quest or 0, tostring(g.oi), tostring(g.map), g.x or 0, g.y or 0) end
  end
  return table.concat(l, " ")
end

PASO("varias lejos: la que queda de paso entra sola, aunque otra este lejisimos; la otra se ofrece con su zona", function()
  empezarCon(conLejos(303, 1275))
  local o = H.Oferta()
  print("PRUEBA: oferta: " .. tostring(o and o.texto) .. " | en la ruta: " .. misiones())
  REVISA(misiones():find("303", 1, true), "la de Los Humedales (a 4 min) se quedo fuera por la de Costa Oscura: " .. misiones())
  REVISA(not misiones():find("1275", 1, true), "la de Costa Oscura entro sola")
  REVISA(o and o.texto:find(T.TITULOS[1275], 1, true) and o.texto:find(zonaDe(1275), 1, true), "no ofrece la de Costa Oscura con su zona: " .. tostring(o and o.texto))
end)

-- Las cuentas, con tiempos puestos a mano (segundos que suma cada juego de entregas lejanas).
PASO("que entra y que se ofrece: las cuentas, caso por caso", function()
  local A, B, C = 204, 1275, 322
  T.TITULOS[583] = "La carta del cazador"
  local CASOS = {
    { "dos en la misma zona se reparten el viaje", { A = 500, B = 2000, AB = 2500 }, { A, 583, B }, B .. "+2000", 2000 },
    { "juntas valen el viaje, aunque ninguna sola", { A = 480, B = 480, AB = 540 }, { A, B }, "", nil },
    { "ninguna vale", { A = 400, B = 500, AB = 650 }, { A, B }, A .. "+400 " .. B .. "+500", 650 },
    { "una barata y una lejisima", { A = 1800, B = 120, AB = 1900 }, { A, B }, A .. "+1780", 1780 },
    { "una queda de paso gracias a otra", { A = 100, B = 2000, C = 350, AB = 2050, AC = 150, BC = 2300, ABC = 2100 }, { A, B, C }, B .. "+1950", 1950 },
    { "dos entregas en un viaje, antes que una sola por casi lo mismo", { A = 900, B = 600, AB = 1500 }, { A, 583, B }, A .. "+900 " .. B .. "+600", 1500 },
    { "una sola, cara", { A = 301 }, { A }, A .. "+301", 301 },
    { "una sola, barata", { A = 300 }, { A }, "", nil },
  }
  for _, c in ipairs(CASOS) do
    T.Ir(1417, 0.506, 0.450)
    T.Poner(conLejos(unpack(c[3])))
    T.Diario()
    local Cr = Ru.Cerrar
    local letra, abiertos = { [A] = "A", [B] = "B", [C] = "C" }, 0
    local res
    CON(Cr, { EnOrden = function(partes, desde)
      local clave, pasos = "", {}
      for _, l in ipairs({ A, B, C }) do
        for _, pm in ipairs(partes) do if pm.q.id == l and not pm.sinEntregar then clave = clave .. letra[l] end end
      end
      for i, pm in ipairs(partes) do if not (pm.sinEntregar and pm.listo) then pasos[#pasos + 1] = { goals = { { t = "turnin", quest = pm.q.id, map = 1417, x = 50, y = 45 } } } end end
      abiertos = abiertos + 1
      return pasos, desde, { segundos = 1000 + (clave == "" and 0 or c[2][clave]), camino = 0, zonas = {} }, function() return 0 end, function() abiertos = abiertos - 1 end
    end }, function() res = H.Armar({ entregar = true, cerca = true }, function() end) end)
    local l = {}
    for i, o in ipairs(res.aparte) do l[i] = o.misiones[1] .. "+" .. o.seg end
    local dice = table.concat(l, " ")
    REVISA(dice == c[4], c[1] .. ": se ofrece [" .. dice .. "] y no [" .. c[4] .. "]")
    local ofrecidas = {}
    for _, o in ipairs(res.aparte) do for _, q in ipairs(o.misiones) do ofrecidas[q] = true end end
    for _, q in ipairs(c[3]) do
      local fuera = ofrecidas[q] == true
      REVISA((res.misiones[q] == nil) == fuera, c[1] .. ": " .. q .. (fuera and " no iba y es de la ruta" or " entra y no es de la ruta"))
    end
    REVISA(abiertos == 1, c[1] .. ": de las rutas que solo se pensaron, " .. (abiertos - 1) .. " dejaron movido lo suyo")
    if c[5] then
      local min = math.floor(c[5] / 60 + 0.5)
      REVISA(res.texto:find("+" .. min .. " min", 1, true), c[1] .. ": el resumen no dice +" .. min .. " min: " .. res.texto)
    else
      REVISA(not res.texto:find("aparte", 1, true), c[1] .. ": el resumen dice que algo queda aparte: " .. res.texto)
    end
  end
end)

PASO("lo que solo se ofrece no cambia la ruta: es la misma que sin ello", function()
  local function armar(diario)
    T.Ir(1417, 0.506, 0.450)
    T.Poner(diario)
    T.Diario()
    return lugares(H.Armar({ entregar = true, cerca = true }, function() end))
  end
  local sin, con = armar(CERCA), armar(conLejos(1275, 204, 322))
  REVISA(sin ~= "" and sin == con, "con tres entregas que solo se ofrecen, la ruta es otra:\n   sin: " .. sin .. "\n   con: " .. con)
end)

PASO("cada zona con su precio, la que menos suma primero; al sumar una, la siguiente dice lo que suma con esa", function()
  empezarCon(conLejos(322, 1199, 204))
  local a = H.Oferta()
  local l = H._.ruta().aparte
  local orden = {}
  for i, o in ipairs(l) do orden[i] = ("%d +%.0f min"):format(o.misiones[1], o.seg / 60) end
  print("PRUEBA: " .. table.concat(orden, ", ") .. " | la linea: " .. tostring(a and a.texto))
  REVISA(#l == 3, "se esperaban tres ofertas, una por zona: " .. #l)
  for i = 2, #l do REVISA(l[i].seg >= l[i - 1].seg, "no van de la que menos suma a la que mas: " .. table.concat(orden, ", ")) end
  local primera = l[1].misiones[1]
  REVISA(a and a.texto:find(zonaDe(primera), 1, true), "la linea no dice la zona de la primera: " .. tostring(a and a.texto))
  -- (Ventormenta queda camino de la Vega: con una en la ruta, la otra suma menos)
  local antes = {}
  for _, o in ipairs(l) do antes[o.misiones[1]] = o.seg end
  -- (de las rutas que se piensan para sacar precios, solo una es la que queda: las demas deshacen lo que movieron)
  local pensadas, abiertas = 0, 0
  local real = Ru.Cerrar.EnOrden
  CON(Ru.Cerrar, { EnOrden = function(...)
    local pasos, fin, calc, costo, deshacer = real(...)
    pensadas, abiertas = pensadas + 1, abiertas + 1
    return pasos, fin, calc, costo, function() abiertas = abiertas - 1 return deshacer() end
  end }, function()
    a.alSi()
    correr()
  end)
  REVISA(pensadas >= 3 and abiertas == 1, "se pensaron " .. pensadas .. " y " .. abiertas .. " dejaron movido lo suyo (va una)")
  REVISA(misiones(true):find(tostring(primera), 1, true), "no la sumo: " .. misiones(true))
  local menos = false
  for _, o in ipairs(H._.ruta().aparte) do
    local q = o.misiones[1]
    print(("PRUEBA: con %d en la ruta, %d suma %.0f min (antes %.0f)"):format(primera, q, o.seg / 60, antes[q] / 60))
    REVISA(not o.otraVez, q .. ": sus minutos siguen sin sacarse otra vez")
    if o.seg < antes[q] - 60 then menos = true end
  end
  REVISA(menos, "ninguna cambio de precio: siguen los de antes de sumar")
  local ok, por = ordenBien()
  REVISA(ok, por)
end)

-- Los pasos de ahora en adelante que hablan de una mision, y lo que dice el de ahora.
local function deLaMision(q)
  local g, l = G.Actual(), {}
  for i, p in ipairs(g and g.pasos or {}) do
    local e = G.EstadoPaso(i)
    for _, o in ipairs(e == "vivo" and p.objetivos or e == "pendiente" and p.objetivos or {}) do if o.mision == q then l[#l + 1] = o.tipo end end
  end
  return table.concat(l, " ")
end
local function porque()
  local k = G.PasoVivo()
  return k and G.Actual().pasos[k] and G.Actual().pasos[k].por or nil
end
local function ofertas()
  local l = {}
  for i, o in ipairs((H._.ruta() or {}).aparte or {}) do l[i] = ("%s +%.1f%s"):format(table.concat(o.misiones, "+"), o.seg / 60, o.callada and " (callada)" or "") end
  return table.concat(l, " | ")
end
-- (la ruta se guarda en la cuenta: de cada oferta, solo lo suyo)
local CAMPOS = { misiones = true, mapa = true, seg = true, callada = true, tomada = true }
local function soloLoSuyo()
  for _, o in ipairs(H._.ruta().aparte) do for k in pairs(o) do if not CAMPOS[k] then return false, k end end end
  return true
end
local ARATHI, VENTORMENTA = { 1417, 0.506, 0.450 }, { 1453, 0.6, 0.6 }
local function viajar(a)
  T.Ir(unpack(a))
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  correr()
end

PASO("al sumar una, las que quedan se ofrecen otra vez de la que menos suma a la que mas", function()
  empezarCon(conLejos(322, 204, 1199))
  local antes = ofertas()
  local ok, que = soloLoSuyo()
  REVISA(ok, "al empezar, cada oferta se guarda con de mas: " .. tostring(que))
  H.Oferta().alSi()
  correr()
  ok, que = soloLoSuyo()
  REVISA(ok, "al acomodarse, cada oferta se guarda con de mas: " .. tostring(que))
  local l = H._.ruta().aparte
  print("PRUEBA: antes: " .. antes .. " | con la primera en la ruta: " .. ofertas() .. " | la linea: " .. tostring(H.Oferta() and H.Oferta().texto))
  if not REVISA(#l == 2, "la prueba necesita que queden dos: " .. ofertas()) then return end
  REVISA(l[1].seg < l[2].seg, "ofrece antes la que mas suma: " .. ofertas())
  REVISA(H.Oferta().texto:find(zonaDe(l[1].misiones[1]), 1, true), "la linea no es la de la primera: " .. H.Oferta().texto)
end)

PASO("al sumar una, la que ahora queda de paso entra sola, y lo dice", function()
  empezarCon(conLejos(1275, 1199)) -- (Costa Oscura y Darnassus estan juntas)
  local antes = ofertas()
  H.Oferta().alSi()
  correr()
  print("PRUEBA: antes: " .. antes .. " | despues: " .. ofertas() .. " | " .. tostring(porque()))
  REVISA(deLaMision(1275) == "entregar", "no sumo la que pediste")
  REVISA(deLaMision(1199) == "entregar", "la de al lado sigue fuera: " .. ofertas())
  REVISA(H.Oferta() == nil and #H._.ruta().aparte == 0, "y la sigue ofreciendo: " .. ofertas())
  REVISA(porque() == L["Sumé %s a tu ruta."]:format(Ru.Citar(T.TITULOS[1199])), "no dice por que: " .. tostring(porque()))
  local ok, por = ordenBien()
  REVISA(ok, por)
end)

PASO("llegas a la zona de una que ofrecia: entra sola, y las demas dicen lo que suman desde ahi", function()
  empezarCon(conLejos(322, 1275))
  local antes = {}
  for _, o in ipairs(H._.ruta().aparte) do antes[o.misiones[1]] = o.seg end
  viajar(VENTORMENTA)
  print("PRUEBA: en Ventormenta: " .. ofertas() .. " | " .. tostring(porque()) .. " | " .. misiones(true))
  REVISA(deLaMision(322) == "entregar", "estas en Ventormenta y la de Ventormenta no entra: " .. ofertas())
  REVISA(porque() == L["Sumé %s a tu ruta."]:format(Ru.Citar(T.TITULOS[322])), "no dice por que: " .. tostring(porque()))
  local o = H._.ruta().aparte[1]
  REVISA(o and o.misiones[1] == 1275 and math.abs(o.seg - antes[1275]) > 1, "la otra dice los minutos de cuando estabas en Arathi: " .. ofertas())
end)

PASO("en el grifo no se acomoda nada: al bajar, si", function()
  empezarCon(conLejos(322, 1275))
  local antes, i0 = ofertas(), instaladas
  CON(_G, { UnitOnTaxi = function() return true end }, function()
    viajar(VENTORMENTA) -- (vas pasando por encima)
    RUN_TIMERS(8)
    T.Correr()
    REVISA(instaladas == i0 and ofertas() == antes, "pasas volando y ya te cambio la ruta: " .. ofertas())
  end)
  RUN_TIMERS(8)
  correr()
  REVISA(instaladas > i0 and deLaMision(322) == "entregar", "bajaste y no la volvio a mirar: " .. ofertas())
end)

PASO("tocas Sumar en pleno vuelo: entra ya, y al bajar se vuelve a ver desde ahi", function()
  empezarCon(conLejos(322))
  local pensadas, lanzar = 0, Ru.Tareas.Lanzar
  CON(Ru.Tareas, { Lanzar = function(clave, ...) if clave == "hacer:ajustar" then pensadas = pensadas + 1 end return lanzar(clave, ...) end }, function()
    CON(_G, { UnitOnTaxi = function() return true end }, function()
      H.Oferta().alSi()
      correr()
      REVISA(deLaMision(322) == "entregar" and H.Oferta() == nil, "tocaste Sumar y no entro: " .. ofertas())
      REVISA(pensadas == 1, "en el aire se penso " .. pensadas .. " veces")
    end)
    RUN_TIMERS(8)
    correr()
    REVISA(pensadas == 2, "al bajar no la volvio a ver: " .. pensadas)
  end)
end)

PASO("una que tomas y se ofrece: sus minutos son los suyos, tambien despues de sumar otra", function()
  deNuevo()
  T.Ir(unpack(ARATHI))
  T.Poner({ { 691, true } })
  T.Diario()
  H.Elegir("cerca", false) H.Elegir("entregar", true)
  correr()
  H.Olvidar()
  if not REVISA(H.Empezar(), "no empezo") then return end
  correr()
  T.Tomar(642) correr()
  T.Tomar(651) correr()
  local l = H._.ruta().aparte
  local antes = ofertas()
  if not REVISA(#l == 2 and l[1].tomada and l[2].tomada, "la prueba necesita dos que tomaste: " .. antes) then return end
  local primera, otra = l[1].misiones[1], l[2].misiones[1]
  H.Oferta().alSi()
  correr()
  l = H._.ruta().aparte
  local o = H.Oferta()
  print("PRUEBA: " .. antes .. " | con " .. primera .. " en la ruta: " .. ofertas() .. " | la linea: " .. tostring(o and o.texto))
  if not REVISA(o and #l == 1 and l[1].misiones[1] == otra, "la otra ya no se ofrece: " .. ofertas()) then return end
  -- (lo que de verdad suma: hacerla y entregarla, no nada)
  REVISA(l[1].seg > 300 and minutos(o) == math.floor(l[1].seg / 60 + 0.5), "dice que casi no suma nada: " .. o.texto)
  o.alSi()
  correr()
  REVISA(deLaMision(otra):find("entregar", 1, true) and H.Oferta() == nil, "no la sumo: " .. pasos())
  H.Elegir("cerca", true)
end)

PASO("a lo que dijiste «Ahora no» no te lleva, aunque acabes lo de aqui", function()
  -- (una que se hace aqui y se entrega alla, en la misma linea que otra que ya esta lista)
  empezarCon(conLejos(322))
  local r = H._.ruta()
  T.Tomar(663)
  r.misiones[663], r.aparte[1].misiones[2] = true, 663
  H.Oferta().alNo()
  H.Ajustar()
  correr()
  REVISA(not deLaMision(663):find("entregar", 1, true), "dijiste que no y su entrega se metio a la ruta: " .. pasos())
end)

PASO("tocas la linea de hace un momento, ya con la lista hecha de nuevo: hace lo mismo", function()
  empezarCon(conLejos(322, 1275))
  local vieja = H.Oferta()
  H.Ajustar() correr()
  vieja.alSi()
  correr()
  REVISA(deLaMision(322) == "entregar", "no la sumo: " .. ofertas())
  REVISA(not ofertas():find("322", 1, true), "la sumo y la sigue ofreciendo: " .. ofertas())
  empezarCon(conLejos(322, 1275))
  vieja = H.Oferta()
  H.Ajustar() correr()
  vieja.alNo()
  correr()
  REVISA(H.Oferta() == nil, "dijiste que no y sigue preguntando: " .. tostring(H.Oferta() and H.Oferta().texto))
end)

PASO("dices «Ahora no» mientras piensa: no vuelve", function()
  empezarCon(conLejos(322, 1275))
  local o, rep = H.Oferta(), H._.repartir
  CON(H._, { repartir = function(...)
    local l = rep(...)
    if o then -- (ya hizo la lista con ella; todavia no la pone)
      local x = o
      o = nil
      x.alNo()
    end
    return l
  end }, function()
    H.Ajustar()
    correr()
    correr()
  end)
  REVISA(o == nil, "la prueba no llego a tiempo")
  REVISA(H.Oferta() == nil and not ofertas():find("322", 1, true), "volvio a ofrecerla: " .. ofertas())
end)

-- Las que se hacen aqui y se entregan en otra zona (de verdad: 627, en la Vega)
T.TITULOS[627] = "Un favor para el goblin"
PASO("una que haces aqui y se entrega lejos: su entrega no se cuela cuando entra otra", function()
  empezarCon({ { 322, true }, 627, 642 })
  print("PRUEBA: en Arathi: " .. ofertas() .. " | 627: " .. deLaMision(627))
  REVISA(deLaMision(627):find("hacer", 1, true) and not deLaMision(627):find("entregar", 1, true), "lo de aqui no entra, o su entrega si: " .. pasos())
  viajar(VENTORMENTA)
  print("PRUEBA: en Ventormenta: " .. ofertas() .. " | 627: " .. deLaMision(627))
  if not REVISA(deLaMision(322) == "entregar" and ofertas():find("627", 1, true), "la prueba necesita que entre solo la de Ventormenta: " .. ofertas()) then return end
  REVISA(not deLaMision(627):find("entregar", 1, true), "se colo una entrega que nadie pidio: " .. pasos())
end)

PASO("«Ahora no» calla las que suman mas, no una mas cercana que aun no acabas", function()
  local diario = conLejos(1199)
  diario[#diario + 1] = 627
  empezarCon(diario)
  local o = H.Oferta()
  print("PRUEBA: " .. ofertas() .. " | la linea: " .. tostring(o and o.texto))
  if not REVISA(o and o.texto:find(T.TITULOS[1199], 1, true) and H._.ruta().aparte[1].misiones[1] == 627, "la prueba necesita una mas cercana sin acabar: " .. ofertas()) then return end
  o.alNo()
  correr()
  REVISA(H.Oferta() == nil, "ofrece entregar una que aun no acabas: " .. tostring(H.Oferta() and H.Oferta().texto))
  T.Terminar(627)
  correr()
  REVISA(H.Oferta() and H.Oferta().texto:find(T.TITULOS[627], 1, true) or deLaMision(627) == "entregar", "ya la acabaste, queda mas cerca que la que no quisiste, y no dice nada: " .. ofertas())
end)

PASO("entra una zona con una que aun no tomas: sigue «por tomar», no «la dejaste»", function()
  empezarCon(conLejos(322))
  local r = H._.ruta()
  r.misiones[633], r.aparte[1].misiones[2] = false, 633
  viajar(VENTORMENTA)
  if not REVISA(deLaMision(322) == "entregar", "la prueba necesita que entre la zona: " .. ofertas()) then return end
  REVISA(r.misiones[633] == false, "la anota como que ya la llevas")
  H.Revisar()
  REVISA(deLaMision(633):find("aceptar", 1, true), "la saco de la ruta: " .. pasos())
end)

-- (queda otra oferta de la misma zona, como la que deja una que tomaste y se entrega alla)
local function otraEnSuZona(q, lista)
  T.log[q], T.orden[#T.orden + 1] = lista, q
  T.Diario()
  table.insert(H._.ruta().aparte, { misiones = { q }, mapa = H._.ruta().aparte[1].mapa, seg = 500 })
  H.Ajustar() correr()
end
PASO("dos entregas en la misma zona van en una linea, con lo que suman juntas", function()
  T.TITULOS[583] = "La carta del cazador"
  empezarCon(conLejos(204))
  local uno = H._.ruta().aparte[1].seg
  otraEnSuZona(583, true)
  local l = H._.ruta().aparte
  print("PRUEBA: " .. ofertas() .. " | la linea: " .. tostring(H.Oferta() and H.Oferta().texto))
  REVISA(#l == 1 and #l[1].misiones == 2, "la misma zona sale en dos lineas: " .. ofertas())
  REVISA(H.Oferta() and H.Oferta().texto:find("2 entregas", 1, true) and l[1].seg < uno + 240, "no las junta: " .. tostring(H.Oferta() and H.Oferta().texto))
end)

PASO("dos en la misma zona que juntas valen el viaje: entran las dos", function()
  empezarCon(conLejos(322)) -- (sola, +9 min: se ofrece)
  if not REVISA(#H._.ruta().aparte == 1, "la prueba necesita que una sola se ofrezca: " .. ofertas()) then return end
  otraEnSuZona(1274, true)
  REVISA(deLaMision(322) == "entregar" and deLaMision(1274) == "entregar" and H.Oferta() == nil, "menos de 5 min por entrega y las deja fuera: " .. ofertas())
end)

PASO("una que espera (aun le falta algo que saltaste) ni entra ni se cuenta como si no sumara", function()
  empezarCon(conLejos(204))
  otraEnSuZona(583, false)
  local l = H._.ruta().aparte
  print("PRUEBA: " .. ofertas() .. " | la linea: " .. tostring(H.Oferta() and H.Oferta().texto))
  REVISA(deLaMision(583) == "", "entro sin que la puedas entregar: " .. pasos())
  REVISA(#l == 2 and l[1].misiones[1] == 204 and H.Oferta().texto:find(T.TITULOS[204], 1, true), "no ofrece la que si esta lista: " .. ofertas())
  -- (queda lista: ya va con la otra)
  T.Terminar(583)
  correr()
  l = H._.ruta().aparte
  REVISA(#l == 1 and #l[1].misiones == 2, "quedo lista y sigue aparte: " .. ofertas())
end)

PASO("«Ahora no» a la que menos suma: no te pregunta por las mas lejanas, y al acabar se recuerdan", function()
  empezarCon(conLejos(1275, 204))
  local o = H.Oferta()
  local primera = H._.ruta().aparte[1].misiones[1]
  local otra = primera == 204 and 1275 or 204
  o.alNo()
  REVISA(H.Oferta() == nil, "dijiste que no y pregunta por una mas lejos: " .. tostring(H.Oferta() and H.Oferta().texto))
  H.Ajustar()
  correr()
  REVISA(H.Oferta() == nil, "al acomodarse la vuelve a ofrecer: " .. tostring(H.Oferta() and H.Oferta().texto))
  T.Tomar(651)
  correr()
  REVISA(misiones(true):find("651", 1, true) or H.Oferta(), "una que tomas despues ya no se ofrece")
  H.Terminar(true, true)
  local q = Ru.Personaje().quedan or {}
  REVISA(q[otra] and not q[primera], "al acabar no recuerda la que no te pregunto, o recuerda la que no quisiste")
  REVISA(Ru.Zona(q[otra]) == zonaDe(otra), "la recuerda con otra zona: " .. tostring(Ru.Zona(q[otra])))
  Ru.Vuelta.Quedan(nil)
end)

PASO("dejas una de las que te ofrecia en una zona: la linea queda al dia, y Sumar trae solo la otra", function()
  T.TITULOS[583] = "La carta del cazador"
  empezarCon(conLejos(204, 583))
  local o = H.Oferta()
  print("PRUEBA: las dos: " .. tostring(o and o.texto))
  if not REVISA(o and o.texto:find("2 entregas", 1, true) and o.texto:find(zonaDe(204), 1, true), "la prueba necesita que ofrezca las dos juntas, con su zona") then return end
  T.Abandonar(583)
  correr()
  o = H.Oferta()
  print("PRUEBA: queda una: " .. tostring(o and o.texto))
  if not REVISA(o and o.texto:find(T.TITULOS[204], 1, true) and o.texto:find(zonaDe(204), 1, true) and minutos(o), "no ofrece la que queda") then return end
  REVISA(#H._.ruta().aparte[1].misiones == 1, "la que dejaste sigue en la oferta")
  o.alSi()
  correr()
  REVISA(misiones(true):find("204", 1, true), "no la sumo: " .. misiones(true))
  REVISA(not misiones():find("583", 1, true), "volvio la que dejaste: " .. misiones())
  REVISA(H.Oferta() == nil, "la sigue ofreciendo: " .. tostring(H.Oferta() and H.Oferta().texto))
end)

PASO("dejas una y tocas Sumar en el mismo instante, antes de que nada se acomode: tampoco vuelve", function()
  empezarCon(conLejos(204, 583))
  local o = H.Oferta()
  T.Abandonar(583)
  o.alSi()
  correr()
  REVISA(misiones(true):find("204", 1, true) and not misiones():find("583", 1, true), "volvio la que dejaste: " .. misiones())
end)

PASO("entregas por tu cuenta lo que ofrecia: ya no hay nada que ofrecer ni que guardar", function()
  empezarCon(conLejos(204, 583))
  T.Entregar(204)
  correr()
  local o = H.Oferta()
  REVISA(o and o.texto:find(T.TITULOS[583], 1, true), "no ofrece la que queda: " .. tostring(o and o.texto))
  T.Entregar(583)
  correr()
  REVISA(H.Oferta() == nil, "ya no hay ninguna y ofrece: " .. tostring(H.Oferta() and H.Oferta().texto))
  REVISA(#H._.ruta().aparte == 0, "la oferta vacia se queda guardada")
end)

PASO("una de aqui que se entrega lejos: se ofrece al quedar lista, y sumarla antes de tomarla no la pierde", function()
  -- (la suma lleva las de esa zona que aun no tomas: siguen siendo «por tomar», no «la dejaste»)
  empezarCon(conLejos(322))
  local r = H._.ruta()
  r.misiones[663] = false
  r.aparte[1].misiones[2] = 663
  H.Sumar(r.aparte[1])
  REVISA(r.misiones[663] == false, "la anota como que ya la llevabas")
  correr()
  REVISA(misiones(true):find("663", 1, true), "la saco de la ruta: " .. misiones(true))
end)

PASO("el raton sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.7.0 ruta mixta")

-- Prueba de la 1.5.6: datos (equipo 1). R1, R2 (idea grande A), A1, A2 y F2 de docs/PLAN-1.5.6.md.
-- banco: BANCO_FIEL=1
--
-- Lo que se notaba (docs/notas-1.5.6/analisis-rendimiento.md H1/H2, analisis-economia-mundo.md A1/A5/A6/B8):
--   * entregar la primera misión de la sesión congelaba ~0,12 s (22 MB de basura): AlfaDatos armaba de
--     un jalón sus índices al revés (quién da y recibe cada misión...); lo mismo el primer comerciante;
--   * abrir la Enciclopedia: ~5 s de «Preparando…», 150-250 MB de basura, un tirón al terminar el
--     catálogo (la ficha de la primera fila, armada en ese cuadro) y otro cada vez que llegaban nombres
--     (las 17 700 claves rehechas y ordenadas en un cuadro);
--   * «De dónde sale» no salía en el globo de ningún objeto hasta abrir la Enciclopedia;
--   * buscar «dónde se consigue X» eran 4 clics y una espera (ni tecla ni buscador listo);
--   * las líneas de historia de Forever no estaban en los datos de Alfa.
-- Ahora los índices vienen hechos en el paquete (tools/datos.py: «alreves», «roles», «alreves_obj»,
-- «listas_obj») y las líneas de historia salen del juego instalado («historia», «poi»).
PRUEBA_AREA("1.5.6 datos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")
local reloj = PERFIL_RELOJ or os.clock

local function medir(fn)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  local a, b = fn()
  local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  return ms, kb, a, b
end
local function tiene(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end

PASO("R1: entregar la primera misión no congela (los índices vienen hechos)", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargaron los datos de Alfa")
  if not (AD and AD.Listo and AD.Listo()) then return end
  -- Lo que pide entregar una misión (la cadena: AD.Siguientes), un PNJ de la guía (AD.Pnj) y el
  -- primer comerciante (¿es de misión? AD.PideObjeto), en frío.
  local ms, kb = medir(function()
    AD.Siguientes(783)
    AD.Pnj(823)
    AD.PideObjeto(7628)
  end)
  print(string.format("MEDIDA R1: la primera consulta de los índices al revés: %.1f ms, %.0f KB", ms, kb))
  REVISA(ms < 25, string.format("la primera consulta tardó %.0f ms (el juego se queda quieto; antes ~120 ms)", ms))
  REVISA(kb < 3000, string.format("la primera consulta dejó %.0f KB de basura (antes ~22 MB)", kb))
  REVISA((AD.IndicesArmados and AD.IndicesArmados() or -1) == 0, "se armaron índices en el juego teniendo los del paquete")
  -- Y responden lo de siempre: la 783 la da el 823 y la recibe el 197; la 8 pide el 7628.
  REVISA(tiene(AD.DaMisiones(823), 783) and tiene(AD.RecibeMisiones(197), 783), "la 783 no la da el 823 o no la recibe el 197")
  REVISA(tiene(AD.PideObjeto(7628), 8), "nadie pide el objeto 7628 (la misión 8)")
end)

PASO("R1: los índices hechos dicen lo mismo que armarlos en el juego", function()
  if not (AD and AD.Listo and AD.Listo()) then return end
  -- Lo que armaba DatosPropios.lua (indices(): deMision), aquí a mano, para compararlo todo.
  local r = { da = {}, recibe = {}, siguientes = {}, objeto = {}, pnj = {}, exclusivas = {}, empieza = {} }
  local function agregar(t, k, v) local l = t[k] if not l then l = {} t[k] = l end l[#l + 1] = v end
  AD.Cada("misiones", function(q)
    local m = AD.Mision(q)
    if not m then return end
    for _, ref in ipairs(m.inicio) do agregar(r.da, ref, q) end
    for _, ref in ipairs(m.fin) do agregar(r.recibe, ref, q) end
    for _, a in ipairs(m.antes) do agregar(r.siguientes, a < 0 and -a or a, q) end
    for _, g in ipairs(m.antesUna or {}) do for _, a in ipairs(g) do agregar(r.siguientes, a, q) end end
    if m.exclusiva and m.exclusiva > 0 then agregar(r.exclusivas, m.exclusiva, q) end
    local o = m.objetivos
    for i = 1, #o - 1, 3 do
      if o[i + 1] == 0 then -- (1.7.2: una de Forever de la que no se sabe qué pide)
      elseif o[i] == 1 then agregar(r.pnj, o[i + 1], q) elseif o[i] == 2 then agregar(r.objeto, o[i + 1], q) end
    end
    for _, it in ipairs(m.conObjeto) do agregar(r.empieza, it, q) end
  end)
  local function igual(a, b)
    if #a ~= #(b or {}) then return false end
    for i = 1, #a do if a[i] ~= b[i] then return false end end
    return true
  end
  local malas, n = {}, 0
  local function comparar(que, t, fn)
    for k, l in pairs(t) do
      n = n + 1
      if not igual(l, fn(k)) and #malas < 5 then malas[#malas + 1] = que .. " " .. tostring(k) end
    end
  end
  comparar("da", r.da, AD.DaMisiones)
  comparar("recibe", r.recibe, AD.RecibeMisiones)
  comparar("siguientes", r.siguientes, AD.Siguientes)
  comparar("objeto", r.objeto, AD.PideObjeto)
  comparar("pnj", r.pnj, AD.ObjetivosDePnj)
  if AD.EmpiezanCon then comparar("empieza", r.empieza, AD.EmpiezanCon) end
  print("MEDIDA R1: " .. n .. " listas comparadas")
  REVISA(#malas == 0, "los índices del paquete no dicen lo mismo: " .. table.concat(malas, ", "))
  local da = {}
  for ref in pairs(r.da) do if ref > 0 then da[#da + 1] = ref end end
  table.sort(da)
  REVISA(igual(da, AD.ConRol("da")), "AD.ConRol(\"da\") no da los mismos PNJ")
  REVISA(AD.EmpiezanCon ~= nil and AD.MisionesDeZona ~= nil and AD.MisionesSinZona ~= nil, "faltan AD.EmpiezanCon / MisionesDeZona / MisionesSinZona")
end)

PASO("A1: «De dónde sale» en el globo sin abrir la Enciclopedia", function()
  local Go = E and E.GloboOrigen
  if not Go then REVISA(false, "no está GloboOrigen") return end
  -- (una sesión nueva, sin abrir la Enciclopedia: el catálogo de objetos aún no está; el globo lo pide
  -- en segundo plano y desde ahí cada globo lo dice)
  REVISA(not (AD.ObjetosListos and AD.ObjetosListos()), "el catálogo de objetos ya estaba cargado al entrar (la prueba no vale)")
  local antes = #Go.LineasObjeto(2589)
  RUN_TIMERS(5)
  local ids, con = { 2589, 2770, 765, 2447, 4306 }, 0
  local ms = medir(function() for _, id in ipairs(ids) do if #Go.LineasObjeto(id) > 0 then con = con + 1 end end end)
  print(string.format("MEDIDA A1: %d de %d objetos con «de dónde sale» (el primero: %d líneas); %.1f ms los 5 globos", con, #ids, antes, ms))
  REVISA(con >= 3, "el globo no dice de dónde sale (" .. con .. " de " .. #ids .. ")")
end)

PASO("A1: sin la Enciclopedia abierta, el primer globo pide los datos en segundo plano (nunca en el globo)", function()
  local Go = E and E.GloboOrigen
  REVISA(Go and Go.PedirDatos ~= nil, "falta GloboOrigen.PedirDatos")
  if not (Go and Go.PedirDatos and AD.Olvidar) then return end
  -- Otra sesión: sin datos de objetos. El globo no los carga en su cuadro.
  local cargo = 0
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  CA.LoadAddOn = function(n, ...) if n == "Alfa_Datos_Objetos" then cargo = cargo + 1 end return carga(n, ...) end
  local real = AD.ObjetosListos
  local listo = false
  AD.ObjetosListos = function() return listo end
  local antes = cargo
  Go.LineasObjeto(2770)
  REVISA(cargo == antes, "el globo cargó el catálogo en su mismo cuadro")
  AD.ObjetosListos = real
  CA.LoadAddOn = carga
end)

-- La Enciclopedia: cada paso de cada tarea, medido (tiempo y basura), y lo que pasa al terminar.
local pasos = {}
local function vigilar()
  local Tarea = E.Tarea
  E.Tarea = function(nombre, paso, fin, primero)
    local envuelto = paso and function(...)
      collectgarbage("stop")
      local m0, t0 = collectgarbage("count"), reloj()
      local a, b = paso(...)
      pasos[#pasos + 1] = { nombre, (reloj() - t0) * 1000, collectgarbage("count") - m0 }
      collectgarbage("restart")
      return a, b
    end
    return Tarea(nombre, envuelto, fin, primero)
  end
  return function() E.Tarea = Tarea end
end

PASO("R2: abrir la Enciclopedia sin esperar ni tirones (registros e índices hechos)", function()
  if not (E and E.Cat and E.V) then REVISA(false, "no está la Enciclopedia") return end
  -- (como en el juego tras A1: el catálogo de objetos ya se cargó en segundo plano)
  if AD.CargarObjetos then AD.CargarObjetos() end
  -- 1.7.0 (docs/notas-1.7.0/ceder.md): el mapa del juego cerrado, como en el juego (en el banco todo marco nace
  -- a la vista: con «el mapa abierto» sus índices corrían como si lo estuvieras mirando; perfil.lua y
  -- medir_entrada.lua ya lo cierran). Lo que el mapa se arma en un rato libre cede a la Enciclopedia.
  if WorldMapFrame and WorldMapFrame:IsShown() then WorldMapFrame:Hide() end
  -- 1.5.8 (integración): y la flecha ya tiene su camino. Con el buscador nuevo la búsqueda de la flecha (el
  -- destino de siempre del banco, una caminata larga en Kalimdor) ya no se rinde a los pocos cuadros («lejos»,
  -- «después»): busca hasta hallarlo, con sus 3 ms por cuadro anotados en N.Tarea (es lo urgente: lo que ves).
  -- Abrir la Enciclopedia justo mientras busca deja a sus índices menos de cada cuadro (la lista salía en el
  -- cuadro 48-59 en vez de 33: medido, la búsqueda tomaba 257 ms de N.Tarea en esos cuadros). R2 mide la
  -- Enciclopedia, como en la 1.5.6 y la 1.5.7: se abre con la flecha quieta, un rato después de entrar.
  local Vj = N.Viaje
  local esperaFlecha = 0
  for i = 1, 900 do
    local g = Vj and Vj.CaminoFlecha and Vj.CaminoFlecha()
    if not g or not (g.estado == "buscando" or g.estado == "forma" or g.estado == "espera") then break end
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    esperaFlecha = i
  end
  print(string.format("MEDIDA R2: la flecha halló su camino en %d cuadros antes de abrir la Enciclopedia", esperaFlecha))
  local soltar = vigilar()
  local fichas = 0
  local F = E.F
  local construir = F and F.Construir
  if construir then F.Construir = function(...) fichas = fichas + 1 return construir(...) end end
  SlashCmdList.ALFA("enciclopedia")
  local cuadros, lista = 0, nil
  for i = 1, 600 do
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    cuadros = i
    if not lista and E.Cat.Listo("objeto") then lista = i end
    if next(E.tareas) == nil and i > 5 then break end
  end
  soltar()
  if construir then F.Construir = construir end
  local total, basura, peor, cual = 0, 0, 0, ""
  for _, p in ipairs(pasos) do
    total, basura = total + p[2], basura + p[3]
    if p[2] > peor then peor, cual = p[2], p[1] end
  end
  print(string.format("MEDIDA R2: lista de objetos en el cuadro %s; cola vacía en %d cuadros; %d pasos, %.0f ms, %.0f KB de basura; el paso más largo %.1f ms (%s)",
    tostring(lista), cuadros, #pasos, total, basura, peor, cual))
  REVISA(lista and lista <= 45, "la lista de objetos tardó " .. tostring(lista) .. " cuadros en salir (antes ~70: «Preparando…»)")
  REVISA(basura < 60000, string.format("abrirla dejó %.0f MB de basura (antes 150-250 MB)", basura / 1024))
  REVISA(peor <= 16, string.format("un paso de «%s» tardó %.0f ms en un cuadro (tirón)", cual, peor))
  local regs = false
  for _, p in ipairs(pasos) do if p[1] == "registros" then regs = true end end
  REVISA(not regs, "se armaron los registros de los objetos en el juego (vienen hechos en el paquete)")
  REVISA(E.Indices.Listo("objetos"), "lo que suelta, da o contiene cada quien no quedó listo")
  -- Al terminar el catálogo no se arma la ficha de la primera fila en ese cuadro (sin nada escrito).
  REVISA(fichas == 0, "al terminar el catálogo se armó una ficha sin que la pidieras (" .. fichas .. ")")
  -- Las fichas leen lo hecho: lo que suelta un PNJ incluye un objeto que el paquete dice que suelta.
  local f = AD.FuentesDe and AD.FuentesDe(2589)
  local npc = f and f.pnj and f.pnj[1] and f.pnj[1].id
  if npc then
    local hay = false
    for _, v in ipairs(E.Indices.Suelta(npc)) do if math.floor(v / 10000) == 2589 then hay = true end end
    REVISA(hay, "la ficha del PNJ " .. npc .. " no dice que suelta el objeto 2589")
  end
end)

PASO("R2: los nombres que llegan se ordenan por partes, sin rehacer todo", function()
  local Cat = E and E.Cat
  local c = Cat and Cat.Col("objeto")
  if not c then REVISA(false, "no hay catálogo de objetos") return end
  -- Llegan 400 nombres (como del servidor) a filas sin nombre.
  local n = 0
  for i = 1, c.n do
    if n >= 400 then break end
    if (c.nom[i] or "") == "" then
      n = n + 1
      Cat.PonerNombre("objeto", Cat.Kind(c, i), c.id[i], "Prueba " .. string.char(65 + (i * 7) % 26) .. tostring(i))
    end
  end
  pasos = {}
  local soltar = vigilar()
  local ordenar = Cat.Ordenar
  local peorOrdenar = 0
  Cat.Ordenar = function(...)
    local t0 = reloj()
    local a = ordenar(...)
    peorOrdenar = math.max(peorOrdenar, (reloj() - t0) * 1000)
    return a
  end
  local listo = false
  if Cat.Reordenar then
    Cat.Reordenar("objeto", function() listo = true end)
  else
    Cat.Ordenar(c)
    listo = true
  end
  for _ = 1, 200 do if listo then break end RUN_TIMERS(1) end
  soltar()
  Cat.Ordenar = ordenar
  local peor = peorOrdenar
  for _, p in ipairs(pasos) do if p[2] > peor then peor = p[2] end end
  print(string.format("MEDIDA R2: reordenar con %d nombres nuevos: el cuadro más largo %.1f ms", n, peor))
  REVISA(listo, "no terminó de reordenar")
  REVISA(peor <= 10, string.format("reordenar tardó %.0f ms en un cuadro (antes 22-25 ms cada 30 s)", peor))
  -- Y el orden es el de siempre: por nombre plegado (lo que no tiene nombre, al final, por fila).
  local function clave(i)
    local s = c.nom[i] or ""
    local corte = string.find(s, "\1", 2, true)
    if corte then s = string.sub(s, corte + 1) end
    if s == "" or s == " " then s = "\255" end
    return s .. "\0" .. string.format("%06d", i)
  end
  -- (1.7.2: los nombres que siguen llegando mientras se ordena entran en el siguiente orden: c.cambiadas. Antes no
  -- llegaba ninguno en esta escena porque las misiones se pedían primero; ahora cada quien tiene su fila.)
  local tarde = {}
  for _, i in ipairs(c.cambiadas or {}) do tarde[i] = true end
  local bien, o, antes = true, c.orden or {}, nil
  for k = 1, #o do
    if not tarde[o[k]] then
      local s = clave(o[k])
      if antes and antes > s then bien = false break end
      antes = s
    end
  end
  REVISA(bien and #o == c.n, "el catálogo no quedó en orden por nombre")
end)

PASO("A2: «¿dónde se consigue…?» con una tecla y el buscador listo", function()
  REVISA(type(rawget(_G, "BINDING_NAME_ALFA_ENCICLOPEDIA")) == "string", "no hay tecla para la Enciclopedia")
  local API = rawget(_G, "AlfaEnciclopedia")
  REVISA(API and API.Tecla, "falta AlfaEnciclopedia.Tecla")
  if not (API and API.Tecla) then return end
  if API.Visible() then API.Cerrar() end
  API.Tecla()
  RUN_TIMERS(2)
  local b = E.V.ui.buscador
  REVISA(API.Visible(), "la tecla no abrió la Enciclopedia")
  REVISA(b and b.Campo and b.Campo:HasFocus(), "el buscador no quedó listo para escribir")
  API.Tecla()
  REVISA(not API.Visible(), "la tecla otra vez no la cerró")
  -- «Buscar en todo Alfa» encuentra objetos (con el catálogo armado).
  local c = E.Cat.Col("objeto")
  local nombre
  for i = 1, c and c.n or 0 do
    local s = c.nom[i]
    if s and #s > 6 then nombre = s:sub(2) break end
  end
  local r = nombre and API.Resultados("objeto", nombre, 5)
  REVISA(r and #r > 0, "buscar un objeto por su nombre no encontró nada (" .. tostring(nombre) .. ")")
end)

PASO("F2: las líneas de historia de Forever (del juego instalado)", function()
  REVISA(AD.LineasHistoria ~= nil, "falta AlfaDatos.LineasHistoria")
  if not AD.LineasHistoria then return end
  local l = AD.LineasHistoria()
  local n = 0
  for _, x in ipairs(l) do n = n + #x.misiones end
  print("MEDIDA F2: " .. #l .. " líneas, " .. n .. " misiones")
  REVISA(#l == 3 and n == 22, "se esperaban 3 líneas y 22 misiones; hay " .. #l .. " y " .. n)
  local linea, pos = AD.LineaDeMision(92745)
  REVISA(linea == 6026 and pos == 3, "la 92745 no es la 3.ª de la línea 6026: " .. tostring(linea) .. ", " .. tostring(pos))
  local z = AD.ZonasMision(92742)
  local ini, fin, obj = false, false, false
  for _, x in ipairs(z) do
    if x.objetivo == "inicio" and x.mapa == 1436 then ini = true end
    if x.objetivo == "entrega" and x.mapa == 1436 then fin = true end
    if x.objetivo == 1 and #x.puntos >= 1 and x.wx < 0 then obj = true end
  end
  REVISA(ini and fin and obj, "la 92742 no trae dónde empieza, dónde se entrega y su objetivo en los Páramos (1436)")
  -- La entrega de cada misión es donde empieza la siguiente (así se leyó «inicio» y «entrega»).
  local bien = true
  for _, x in ipairs(l) do
    for i = 1, #x.misiones - 1 do
      -- (una misión puede traer dos puntos de entrega o de inicio: basta que uno coincida)
      local entrega, junta = {}, false
      for _, zz in ipairs(AD.ZonasMision(x.misiones[i])) do if zz.objetivo == "entrega" then entrega[zz.wx .. ":" .. zz.wy] = true end end
      for _, zz in ipairs(AD.ZonasMision(x.misiones[i + 1])) do if zz.objetivo == "inicio" and entrega[zz.wx .. ":" .. zz.wy] then junta = true end end
      if not junta then bien = false print("F2: no se junta " .. x.misiones[i] .. " -> " .. x.misiones[i + 1]) end
    end
  end
  REVISA(bien, "la entrega de una misión no es donde empieza la siguiente")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

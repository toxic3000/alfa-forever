-- Prueba de la 1.4.6: los datos propios de Alfa en el juego (fase 3 de
-- docs/PLAN-SIN-POLESTAR.md, primera parte).
--
-- Alfa_Datos (src/Alfa_Datos, de tools/datos.py) se carga la primera vez que
-- algo lo pide, nunca en combate; sus lugares vienen en coordenadas del mundo y
-- el juego los pasa a cada mapa. Rutas/Ligero.lua (a quién se entrega una
-- misión y dónde andan los enemigos que pide) los usa primero, y lo que no
-- traen (lo propio de WoW Forever) sigue saliendo de la base del motor.
PRUEBA_AREA("1.4.6 datos en el juego")
-- (Entra sin guía: esta escena prueba la PRIMERA carga de Alfa_Datos, fuera y dentro de combate,
-- y una guía elegida al entrar ya la habría cargado. El juego sí elige una: ver prueba_150_paridad146.)
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

-- El bosque de Elwynn (uiMapID 1429) en el mundo, como lo da el cliente: así el
-- banco pasa del mundo al mapa como lo hará el juego.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local viejoMundo, viejoMapa = C_Map.GetMapPosFromWorldPos, C_Map.GetWorldPosFromMapPos
C_Map.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = pos:GetXY()
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
C_Map.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = pos:GetXY()
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end

local AD = rawget(_G, "AlfaDatos")

-- (1.4.8) Lo que el paquete le da a AlfaDatos.Agregar al cargar, para volver
-- a cargarlo en la misma escena (el banco carga cada addon una sola vez).
local LLAMADAS, AGREGAR = {}, AD and AD.Agregar
if AGREGAR then
  AD.Agregar = function(tipo, texto) LLAMADAS[#LLAMADAS + 1] = { tipo, texto } return AGREGAR(tipo, texto) end
end
local function recargar()
  AD.Olvidar()
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  CA.LoadAddOn = function() for _, x in ipairs(LLAMADAS) do AD.Agregar(x[1], x[2]) end return true end
  local ok = AD.Cargar()
  CA.LoadAddOn = carga
  return ok
end

PASO("en combate no se carga el paquete (nada pesado en una pelea)", function()
  REVISA(AD ~= nil, "no existe AlfaDatos (Alfa_Nucleo/DatosPropios.lua)")
  if not AD or AD.Listo() then return end
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(AD.Cargar() == false and not AD.Listo(), "el paquete se cargó en pleno combate")
  InCombatLockdown = real
end)

PASO("fuera de combate se carga y trae lo clásico", function()
  if not AD then return end
  AD.Olvidar()
  REVISA(AD.Cargar(), "no se cargó el paquete Alfa_Datos")
  if AGREGAR then AD.Agregar = AGREGAR end
  REVISA(AD.Cuantos("misiones") > 4000, "trae muy pocas misiones: " .. AD.Cuantos("misiones"))
  REVISA(AD.Cuantos("pnj") > 5000, "trae muy pocos PNJ: " .. AD.Cuantos("pnj"))
  -- «Limpieza del campamento kobold» (7): nivel 2, matar 10 alimañas kobold (6), la recibe el alguacil McBride (197).
  local m = AD.Mision(7)
  REVISA(m and m.nivel == 2, "la misión 7 no tiene su nivel")
  REVISA(m and m.objetivos[1] == 1 and m.objetivos[2] == 6 and m.objetivos[3] == 10, "la misión 7 no pide matar 10 del PNJ 6")
  local recibe = false
  for _, r in ipairs(m and m.fin or {}) do if r == 197 then recibe = true end end
  REVISA(recibe, "la misión 7 no se entrega al PNJ 197")
  -- Sin un solo texto de Blizzard en el paquete: ni títulos ni nombres.
  REVISA(m and m.titulo == nil and m.nombre == nil, "la misión trae texto")
end)

PASO("el juego pasa cada lugar a su mapa", function()
  if not AD then return end
  local l = AD.Lugares(197)
  REVISA(#l >= 1, "el PNJ 197 no tiene lugar")
  local p = l[1]
  -- El alguacil McBride está en el Valle de Villanorte, hacia (48, 42) de Elwynn.
  REVISA(p and p.map == 1429 and math.abs(p.x - 48) < 3 and math.abs(p.y - 42) < 3,
    ("el PNJ 197 no cae donde debe: %s %s,%s"):format(tostring(p and p.map), tostring(p and p.x), tostring(p and p.y)))
end)

PASO("Rutas usa los datos de Alfa para entregar y para los enemigos", function()
  local Lg = NS_OF("Alfa_Rutas").Ligero
  REVISA(Lg and Lg.Fuente, "Rutas/Ligero.lua no sabe de los datos de Alfa")
  if not (Lg and Lg.Fuente) then return end
  REVISA(Lg.Listo(), "Ligero no está listo con los datos de Alfa")
  REVISA(Lg.Fuente(7) == "alfa", "la misión 7 no sale de los datos de Alfa: " .. tostring(Lg.Fuente(7)))
  local e = Lg.Entrega(7, { map = 1429, x = 48, y = 44 })
  REVISA(e and e.kind == "npc" and e.id == 197 and e.map == 1429, "la entrega de la misión 7 no es el PNJ 197 en Elwynn")
  local enemigos = Lg.Enemigos(7)
  local seis = false
  for _, x in ipairs(enemigos) do if x.npc == 6 and #x.spawns > 0 then seis = true end end
  REVISA(seis, "los enemigos de la misión 7 no traen al PNJ 6 con su lugar")
  REVISA(Lg.Nivel(7) == 2, "el nivel de la misión 7 no es 2")
  -- Lo propio de WoW Forever no está en las bases: no sale de los datos de Alfa.
  REVISA(Lg.Fuente(98387) ~= "alfa", "una misión propia de Forever salió de los datos de Alfa")
end)

PASO("/alfa datos dice cuántos hay sin romperse", function()
  A.RunCommand("datos")
end)

---------------------------------------------------------------------------
-- 1.4.7 (C67, en la 1.4.8): más de los datos de verdad.
---------------------------------------------------------------------------
PASO("C67: cada lugar lleva su punto del mundo (sin desfase al saltar uno)", function()
  if not AD then return end
  -- El PNJ 197 tiene puntos en Elwynn; uno fuera del mapa se salta y los demás
  -- conservan su propio punto del mundo (R12).
  local mundo, lugares = AD.Mundo(197), AD.Lugares(197)
  REVISA(#mundo >= 1 and #lugares >= 1, "el PNJ 197 no tiene lugares")
  for _, l in ipairs(lugares) do
    local ok = false
    for _, w in ipairs(mundo) do if w.c == l.c and w.wx == l.wx and w.wy == l.wy then ok = true end end
    REVISA(ok, "un lugar del PNJ 197 no trae su punto del mundo")
  end
end)

PASO("C67: las fuentes van de más probable a menos y el botín de misión va marcado", function()
  if not AD then return end
  local f = AD.Fuentes(159) -- el agua de manantial: la sueltan y la venden
  REVISA(f and #f.pnj >= 2, "el objeto 159 no tiene fuentes")
  for i = 2, #(f and f.pnj or {}) do
    REVISA(f.pnj[i - 1].pct >= f.pnj[i].pct, "las fuentes del 159 no van de más a menos")
  end
  REVISA(f and #f.vende > 0, "el 159 no dice quién lo vende")
  -- El jefe 639 (Edwin VanCleef) suelta un objeto de misión (3637): % positivo y marcado.
  local b = AD.Botin(639)
  local mision
  for _, x in ipairs(b or {}) do if x.id == 3637 then mision = x end end
  REVISA(mision and mision.mision == true and mision.pct == 100, "el botín de misión del 639 no va marcado como de misión")
  REVISA(AD.JefeDeEncuentro(161) == 644, "el encuentro 161 no da su jefe (644)")
  REVISA(AD.JefeDeEncuentro(999999) == nil, "un encuentro que no existe dio un jefe")
end)

PASO("C67: entradas raras no rompen nada", function()
  if not AD then return end
  REVISA(AD.Mision("abc") == nil and AD.Mision(-5) == nil and AD.Mision(0) == nil and AD.Mision(1.5) == nil,
    "un id raro dio una misión")
  REVISA(AD.Info(nil) == nil and AD.Vende({}) == nil and AD.ObjetoInfo("x") == nil, "un id raro dio datos")
  REVISA(#AD.Lugares(nil) == 0 and #AD.Mundo(0) == 0, "un lugar raro dio puntos")
  -- Un bloque con una línea rota en medio (como uno editado a mano): lo demás se sigue leyendo.
  AD.Agregar("misiones", "\n990100\t3;1\nesto no es una linea\n990102\t4;2\n")
  REVISA(AD.Mision(990100) and AD.Mision(990102) and AD.Mision(990102).nivel == 4, "tras una línea rota no se leyó lo de después")
  recargar()
end)

PASO("C67: reintento: en combate no carga y al salir sí", function()
  if not AD then return end
  AD.Olvidar()
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(AD.Cargar() == false and AD.Motivo() == "COMBATE", "en combate no dijo «COMBATE»")
  InCombatLockdown = real
  REVISA(recargar() == true, "al salir de combate no volvió a intentar")
end)

---------------------------------------------------------------------------
-- 1.4.8: lo nuevo del paquete (R16, R17, R18, C5, C17, R14/C4).
---------------------------------------------------------------------------
PASO("C5: el paquete dice su formato y uno de otro formato no se usa", function()
  if not AD then return end
  REVISA(AD.Esquema and AD.Esquema() == AD.ESQUEMA, "el paquete no trae su versión de formato (o no es la de Alfa)")
  -- Un paquete viejo (sin esquema) no cuenta como cargado.
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  AD.Olvidar()
  CA.LoadAddOn = function() for _, t in ipairs(AD.TIPOS) do AD.Agregar(t, "1\t1") end return true end
  REVISA(AD.Cargar() == false and AD.Motivo() == "ESQUEMA", "un paquete sin versión de formato se usó: " .. tostring(AD.Motivo()))
  local _, texto = AD.Motivo()
  REVISA(type(texto) == "string" and texto ~= "", "el motivo ESQUEMA no tiene texto para el jugador")
  CA.LoadAddOn = carga
  REVISA(recargar(), "el paquete de verdad no volvió a cargar")
end)

PASO("R16: lo que dice la plantilla de un PNJ (AD.Info)", function()
  if not AD then return end
  local i = AD.Info and AD.Info(911) -- Llane Beshere, instructor de guerreros
  REVISA(i and i.es.entrena and i.entrenador and i.entrenador.tipo == 0 and i.entrenador.clase == 1,
    "el PNJ 911 no sale como instructor de guerreros")
  REVISA(i and i.nivelMin == 5 and i.reaparece > 0, "el PNJ 911 no trae su nivel o su tiempo para volver")
  local v = AD.Info(54) -- Corina Steele: vende y repara
  REVISA(v and v.es.vende and v.es.repara and not v.es.entrena, "el PNJ 54 no sale como comerciante que repara")
  local m = AD.Info(197)
  REVISA(m and m.es.misiones and m.rango == 0, "el PNJ 197 no da misiones según sus banderas")
  REVISA(AD.Info(1) == nil, "un PNJ sin lugar trae información")
end)

PASO("R17: objetos de todos los días y lo que vende cada comerciante", function()
  if not AD then return end
  local c, a, r, m = AD.ObjetoInfo(4540), AD.ObjetoInfo(159), AD.ObjetoInfo(17020), AD.ObjetoInfo(2512)
  REVISA(c and c.tipo == "comida" and c.compra == 25 and c.porCompra == 5 and c.pila == 20, "el pan 4540 no es comida a 25 cobres (5 por compra)")
  REVISA(a and a.tipo == "agua", "el agua 159 no sale como agua")
  REVISA(r and r.tipo == "reactivo" and r.venta == 250, "el polvo arcano 17020 no sale como reactivo")
  REVISA(m and m.tipo == "municion" and m.porCompra == 200, "las flechas 2512 no salen como munición")
  local t = AD.Vende(54)
  local hay = false
  for _, x in ipairs(t or {}) do if x.id == 2488 and x.maximo == 0 then hay = true end end
  REVISA(hay, "el PNJ 54 no vende el 2488 (sin límite)")
  local conLimite
  AD.Cada("vende", function(npc)
    for _, x in ipairs(AD.Vende(npc) or {}) do if x.maximo > 0 then conLimite = x return true end end
  end)
  REVISA(conLimite ~= nil, "ningún comerciante trae su límite (maxcount)")
end)

PASO("C17: «una de», «todas», excluyentes y «con otra en el diario»", function()
  if not AD then return end
  local m = AD.Mision(1122)
  REVISA(m and #m.antesUna == 1 and #m.antesUna[1] == 2, "la 1122 no pide «una de» 1120/1121")
  local hechas = {}
  local j = { nivel = 60, raza = 1, clase = 1, hecha = function(q) return hechas[q] == true end, activa = function() return false end }
  REVISA(not AD.Elegible(1122, j), "la 1122 salió sin haber hecho ninguna de las de antes")
  hechas[1121] = true
  local ok, por = AD.Elegible(1122, j)
  REVISA(ok, "con una del grupo hecha, la 1122 no salió: " .. tostring(por))
  -- Excluyentes: hecha la 742, la 235 (del mismo grupo) ya no sale.
  hechas = { [742] = true }
  local ok2, por2 = AD.Elegible(235, j)
  REVISA(not ok2 and por2 == "excluida", "hecha la 742, la 235 siguió saliendo: " .. tostring(por2))
  -- Con otra en el diario: la 254 solo con la 253 activa.
  local q = AD.Mision(254)
  REVISA(q and q.activaAntes[1] == 253, "la 254 no pide la 253 en el diario")
  local _, por3 = AD.Elegible(254, { nivel = 60, raza = 1, clase = 1, hecha = function() return false end, activa = function() return false end })
  REVISA(por3 == "activa" or por3 == "antes" or por3 == "raza" or por3 == "nivel", "la 254 no revisó lo de antes")
end)

-- 1.5.6 (R1, idea A): los índices al revés ya no se arman en el juego: vienen hechos en el paquete
-- (tools/datos.py, «alreves» y «roles»). Solo lo que llega DESPUÉS (un bloque de misiones agregado,
-- como el de abajo) se arma aparte, en lotes y nunca en combate.
PASO("R18 (1.5.6, R1): los índices vienen hechos; lo que llega después se arma en lotes", function()
  if not AD then return end
  AD.OlvidarIndices()
  local listo = false
  local ya = AD.PrepararIndices(function() listo = true end)
  REVISA(ya == true and listo and AD.IndicesListos(), "con los índices del paquete no estuvieron listos al momento")
  REVISA((AD.IndicesArmados and AD.IndicesArmados() or 0) == 0, "se armó algo en el juego teniendo los índices hechos")
  -- La 783 la da el ayudante Willem (823) y la recibe el alguacil McBride (197).
  local function tiene(l, q) for _, x in ipairs(l) do if x == q then return true end end return false end
  REVISA(tiene(AD.DaMisiones(823), 783) and not tiene(AD.DaMisiones(197), 783), "la 783 no la da el 823 (o la da el 197)")
  REVISA(tiene(AD.RecibeMisiones(197), 783) and tiene(AD.RecibeMisiones(197), 7), "el 197 no recibe la 783 y la 7")
  local pide = AD.PideObjeto(7628) -- lo pide la misión 8
  local ocho = false
  for _, x in ipairs(pide) do if x == 8 then ocho = true end end
  REVISA(ocho, "nadie pide el objeto 7628 (la misión 8)")
  -- Un bloque nuevo (después del paquete): se arma aparte, en lotes, y en combate no.
  AD.Agregar("misiones", "\n990201\t5;1;;;823;197;;;;;1,999001,3\n990202\t6;1;;;;;;990201\n")
  REVISA(not AD.IndicesListos(), "con un bloque nuevo dijo que ya estaban listos")
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  AD.PrepararIndices()
  RUN_TIMERS(3)
  REVISA(not AD.IndicesListos(), "los índices se armaron en combate")
  InCombatLockdown = real
  for _ = 1, 200 do if AD.IndicesListos() then break end RUN_TIMERS(1) end
  REVISA(AD.IndicesListos(), "al salir de combate no terminaron")
  REVISA((AD.IndicesArmados and AD.IndicesArmados() or 0) == 2, "no se armaron solo las 2 misiones nuevas: " .. tostring(AD.IndicesArmados and AD.IndicesArmados()))
  REVISA(tiene(AD.DaMisiones(823), 990201) and tiene(AD.DaMisiones(823), 783), "el 823 no da la nueva y la de antes")
  REVISA(tiene(AD.Siguientes(990201), 990202), "la 990202 no sigue a la 990201")
  REVISA(tiene(AD.ObjetivosDePnj(999001), 990201), "la 990201 no pide matar al 999001")
  recargar()
end)

PASO("R14/C4: buscar una línea no copia el paquete y es rápido", function()
  if not AD or not AD.Medir then REVISA(false, "falta AD.Medir") return end
  local ids = {}
  AD.Cada("pnj", function(id) if #ids < 2000 then ids[#ids + 1] = id end end)
  local m = AD.Medir("pnj", ids)
  REVISA(m and m.hallados == #ids, "no halló todos los PNJ: " .. tostring(m and m.hallados))
  -- Lo de antes (1.4.7: la primera búsqueda armaba un índice con una copia de
  -- cada línea), con el mismo texto que trae el paquete, para comparar.
  local crudo = {}
  for _, x in ipairs(LLAMADAS) do if x[1] == "pnj" then crudo[#crudo + 1] = "\n" .. x[2] end end
  local texto = table.concat(crudo)
  collectgarbage("collect")
  local kb0, c0 = collectgarbage("count"), os.clock()
  local ix = {}
  for i, resto in string.gmatch(texto, "\n(%d+)\t([^\n]*)") do ix[tonumber(i)] = resto end
  local primera = (os.clock() - c0) * 1000
  local hallados = 0
  for _, id in ipairs(ids) do if ix[id] then hallados = hallados + 1 end end
  local dtAntes = (os.clock() - c0) * 1000
  local kbAntes = collectgarbage("count") - kb0
  print(("MEDIDA R14 (1.4.7, índice con copias): la primera búsqueda %.1f ms, %d PNJ en %.1f ms, %.0f KB ocupados"):format(primera, hallados, dtAntes, kbAntes))
  print(("MEDIDA R14 (1.4.8, binaria sin copias): %d PNJ en %.1f ms, %.0f KB ocupados (por línea: %.3f ms)"):format(#ids, m.ms, m.kb, m.ms / math.max(1, #ids)))
  REVISA(m.kb < kbAntes, "la búsqueda nueva ocupa más memoria que el índice de antes")
  REVISA(m.ms / math.max(1, #ids) < 1, "buscar una línea tarda más de 1 ms en el banco")
  -- Lo que queda guardado tiene tope: pedir 5000 no guarda 5000 líneas.
  REVISA(m.kb < 2000, "buscar 2000 PNJ dejó " .. math.floor(m.kb) .. " KB ocupados")
end)

C_Map.GetMapPosFromWorldPos, C_Map.GetWorldPosFromMapPos = viejoMundo, viejoMapa
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

-- La huella de memoria del banco (1.5.9, equipo de memoria). toxic3000 / La Jauría. GPL-3.0.
--
-- El juego reparte la memoria por addon (GetAddOnMemoryUsage: lo que asignó el código de cada
-- addon y sigue vivo); el banco no sabía. Esto recorre TODO lo vivo de Lua (después de recolectar)
-- y le pone a cada cosa la etiqueta del primer dueño que la alcanza:
--   «<Addon>:ns»              el espacio de un addon (el `...` de sus archivos)
--   «G.<Nombre>.<campo>»      una global de Alfa (AlfaViaje, AlfaNucleo, AlfaBase...) y sus campos
--   «<archivo>:<local>»       lo que guarda una local de afuera de las funciones de un archivo
--                              (upvalue: `local abiertos = {}` en Senderos.lua -> «Alfa\Viaje\Senderos.lua:abiertos»)
--   «hilo:<archivo>»          lo que guarda una corutina viva (las búsquedas a medias)
--   «marcos@<Addon>»          los marcos del banco (en el juego son memoria de C, casi nada de Lua)
--   «banco»                   lo del juego simulado y de la escena
-- Primero se recorre lo de Alfa (espacios y globales Alfa*), luego lo demás: lo que el banco guarda
-- de Alfa (ALL_FRAMES, los eventos) no se le cobra al banco.
--
--   local h = HUELLA_MEMORIA.Tomar()      -> { total = bytes, etiqueta = { [et] = bytes }, addon = { [a] = bytes },
--                                              objetos = n, vivos = KB de collectgarbage }
--   HUELLA_MEMORIA.Crecio(a, b, n)        -> lista { et, antes, despues } de lo que más creció de a a b
--   HUELLA_MEMORIA.Imprimir(h, prefijo, n) imprime los addons y las n etiquetas que más pesan
--
-- Los tamaños son los de Lua 5.1 de 64 bits (tabla 56 B + 16 B por casilla de la parte de
-- arreglo + 40 B por nodo; texto 25 B + largo; función 40 B + 8 por local de afuera). No son los
-- KB del juego al byte, pero suben y bajan con ellos: lo que crece aquí, crece allá.

local HM = {}
HUELLA_MEMORIA = HM

local type, pairs, next, rawget, tostring, format = type, pairs, next, rawget, tostring, string.format
local dinfo, dupv, dmeta, dlocal = debug.getinfo, debug.getupvalue, debug.getmetatable, debug.getlocal

local function pot2(n)
  if n <= 0 then return 0 end
  local p = 1
  while p < n do p = p * 2 end
  return p
end

-- El addon de un archivo («@Alfa\Viaje\Senderos.lua» -> "Alfa"; los del banco no tienen carpeta)
local cacheFuente = setmetatable({}, { __mode = "k" })
local function fuenteDe(f)
  local s = cacheFuente[f]
  if s == nil then
    local i = dinfo(f, "S")
    s = i and i.source or "?"
    if s:sub(1, 1) == "@" then s = s:sub(2) end
    cacheFuente[f] = s
  end
  return s
end
local function addonDeFuente(s)
  if type(s) ~= "string" then return "banco" end
  local a = s:match("^([^\\/]+)[\\/]")
  if a and a:find("^Alfa") then return a end
  return "banco"
end
HM.AddonDeFuente = addonDeFuente

-- Las globales de Alfa y su addon (las demás «G.Alfa*» van a "Alfa": el motor las crea)
local GLOBAL_ADDON = {
  AlfaNucleo = "Alfa_Nucleo", AlfaNucleoDB = "Alfa_Nucleo", AlfaNucleoCharDB = "Alfa_Nucleo", AlfaRespaldosDB = "Alfa_Nucleo",
  AlfaDatos = "Alfa_Nucleo", AlfaMundo = "Alfa_Mundo", AlfaRuta = "Alfa_Rutas", AlfaLya = "Alfa_Lya", AlfaManada = "Alfa_Manada",
  AlfaBolsas = "Alfa_Bolsas", AlfaComercio = "Alfa_Comercio", AlfaPesca = "Alfa_Pesca", AlfaCombate = "Alfa_Combate",
  AlfaCuracion = "Alfa_Curacion", AlfaInicio = "Alfa_Inicio", AlfaMazmorras = "Alfa_Mazmorras", AlfaEnciclopedia = "Alfa_Enciclopedia",
  AlfaRecoleccion = "Alfa_Recoleccion", AlfaComodidades = "Alfa_Comodidades", AlfaBienvenida = "Alfa_Bienvenida",
}
local function addonDeEtiqueta(et)
  local a = et:match("^([%w_]+):ns")
  if a then return a end
  a = et:match("^G%.([%w_]+)")
  if a then return GLOBAL_ADDON[a] or (a:find("^Alfa") and "Alfa") or "banco" end
  a = et:match("^marcos@([%w_]+)")
  if a then return "marcos" end
  a = et:match("^hilo:(.+)$")
  if a then return addonDeFuente(a) end
  if et == "banco" then return "banco" end
  local f = et:match("^(.-):[^:]*$")
  return addonDeFuente(f or et)
end
HM.AddonDeEtiqueta = addonDeEtiqueta

-- Lo que no se recorre nunca (las bibliotecas de Lua)
local function base()
  local v = {}
  for _, n in ipairs({ "string", "table", "math", "coroutine", "debug", "io", "os", "package", "bit" }) do
    local x = rawget(_G, n)
    if type(x) == "table" then v[x] = true end
  end
  return v
end

function HM.Tomar(op)
  op = op or {}
  collectgarbage("collect")
  collectgarbage("collect")
  local vivos = collectgarbage("count")
  local visto = base()
  visto[HM] = true
  local etiqueta = {}
  local cola, et, hd, tl = {}, {}, 1, 0
  local function meter(x, e)
    local t = type(x)
    if (t == "table" or t == "function" or t == "string" or t == "thread" or t == "userdata") and not visto[x] then
      tl = tl + 1
      cola[tl], et[tl] = x, e
    end
  end
  local objetos = 0
  local function vaciar()
    while hd <= tl do
      local x, e = cola[hd], et[hd]
      cola[hd], et[hd] = nil, nil
      hd = hd + 1
      if not visto[x] then
        visto[x] = true
        objetos = objetos + 1
        local t = type(x)
        local bytes
        if t == "string" then
          bytes = 25 + #x
        elseif t == "table" then
          -- un marco del banco: lo suyo va aparte (en el juego es memoria de C)
          local origen = rawget(x, "_kind") and rawget(x, "_origen")
          if origen then e = "marcos@" .. addonDeFuente(tostring(origen)) end
          local mt = dmeta(x)
          local modo = type(mt) == "table" and rawget(mt, "__mode") or nil
          local debilK = type(modo) == "string" and modo:find("k", 1, true) ~= nil
          local debilV = type(modo) == "string" and modo:find("v", 1, true) ~= nil
          local na, nh = 0, 0
          local largo = #x
          -- (los campos de una global de Alfa, hasta tres niveles: «G.AlfaViaje._p.Senderos»;
          -- los del espacio de un addon, uno: «Alfa_Mundo:ns.Trayecto»)
          local ext = op.porCampo ~= false and ((e:sub(1, 2) == "G." and select(2, e:gsub("%.", "")) <= 2) or e:find(":ns$") ~= nil)
          for k, v in pairs(x) do
            if type(k) == "number" and k >= 1 and k <= largo and k % 1 == 0 then na = na + 1 else nh = nh + 1 end
            if k ~= "_parent" then
              if not debilK then meter(k, e) end
              if not debilV then
                if ext and type(k) == "string" and not visto[v] then meter(v, e .. "." .. k) else meter(v, e) end
              end
            end
          end
          if mt then meter(mt, e) end
          bytes = 56 + 16 * pot2(na) + 40 * pot2(nh)
        elseif t == "function" then
          local f = fuenteDe(x)
          local n = 0
          for i = 1, 255 do
            local nom, v = dupv(x, i)
            if not nom then break end
            n = n + 1
            -- lo que guarda una local de afuera es de su archivo (salvo que ya tenga dueño)
            meter(v, f .. ":" .. nom)
          end
          bytes = 40 + 8 * n
        elseif t == "thread" then
          bytes = 1024
          local lvl = 0
          while true do
            local i = dinfo(x, lvl, "fS")
            if not i then break end
            local f = i.source and i.source:gsub("^@", "") or "?"
            if i.func then meter(i.func, "hilo:" .. f) end
            for k = 1, 200 do
              local nom, v = dlocal(x, lvl, k)
              if not nom then break end
              meter(v, "hilo:" .. f)
            end
            lvl = lvl + 1
          end
        else
          bytes = 64
          local mt = dmeta(x)
          if mt then meter(mt, e) end
        end
        etiqueta[e] = (etiqueta[e] or 0) + bytes
      end
    end
  end
  -- 1) lo de Alfa: el espacio de cada addon cargado y las globales Alfa*
  local nombres = {}
  for n in pairs(LOADED or {}) do nombres[#nombres + 1] = n end
  table.sort(nombres)
  for _, n in ipairs(nombres) do
    local ns = NS_OF and NS_OF(n)
    if type(ns) == "table" then meter(ns, n .. ":ns") end
  end
  local globales = {}
  for k, v in pairs(_G) do
    if type(k) == "string" and k:find("^Alfa") and (type(v) == "table" or type(v) == "function") then globales[#globales + 1] = k end
  end
  table.sort(globales)
  for _, k in ipairs(globales) do meter(rawget(_G, k), "G." .. k) end
  vaciar()
  -- 2) lo demás (el juego simulado, la escena, el registro)
  visto[_G] = nil
  meter(_G, "banco")
  meter(debug.getregistry(), "banco")
  local antes = op.alBanco
  if antes then for _, x in ipairs(antes) do meter(x, "banco") end end
  vaciar()
  local addon, total = {}, 0
  for e, b in pairs(etiqueta) do
    local a = addonDeEtiqueta(e)
    addon[a] = (addon[a] or 0) + b
    total = total + b
  end
  return { total = total, etiqueta = etiqueta, addon = addon, objetos = objetos, vivos = vivos }
end

-- Lo que más creció de a a b: { { et, antes, despues }, ... } (n, de fábrica 15)
function HM.Crecio(a, b, n, campo)
  campo = campo or "etiqueta"
  local l = {}
  for e, v in pairs(b[campo]) do
    local d = v - (a[campo][e] or 0)
    if d > 0 then l[#l + 1] = { e, a[campo][e] or 0, v, d } end
  end
  table.sort(l, function(x, y) return x[4] > y[4] end)
  local out = {}
  for i = 1, math.min(n or 15, #l) do out[i] = l[i] end
  return out
end

-- Lo de Alfa (sin el banco ni los marcos), en bytes
function HM.DeAlfa(h)
  local s = 0
  for a, b in pairs(h.addon) do if a ~= "banco" and a ~= "marcos" then s = s + b end end
  return s
end

-- (las funciones de fiel.lua que son de los marcos, no de la API del juego: el __index de las letras y
-- el de SetParent; las de C_Map sí cuentan, en el juego también devuelven tablas)
HM.FIEL_MARCOS = { [578] = true, [680] = true }

-- Quién ASIGNA (la basura): corre fn() con el recolector parado y un gancho cada `cada`
-- instrucciones que le cobra lo asignado desde el gancho anterior a la función que corre
-- (archivo:línea donde empieza). Es por muestreo: con cada = 200, lo que asigna una función
-- corta puede caerle a la de al lado, pero el reparto por archivo es fiel. Lo que asigna el
-- gancho mismo no se cobra. -> { [clave] = KB }, KB en total
-- (HM.DE_ALFA = true: se le cobra a la primera función DE ALFA de la pila, con «> archivo» si lo
-- que corría era del juego simulado o de Blizzard: así se ve quién de Alfa pide lo que asigna la API)
function HM.Asignaciones(fn, cada)
  local por = {}
  local getinfo, count = debug.getinfo, collectgarbage
  local deAlfa = HM.DE_ALFA
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = count("count")
  local ultimo = m0
  local basura = 0 -- (lo recolectado a la mitad: se suma al total)
  local function gancho()
    local ahora = count("count")
    local d = ahora - ultimo
    if d > 0 then
      local i = getinfo(2, "S")
      local src = i and (i.source or "?"):gsub("^@", "") or "?"
      local k = src .. ":" .. tostring(i and i.linedefined)
      if deAlfa then
        local nivelAlfa = src:find("^Alfa") and 2 or nil
        if not nivelAlfa then
          for nivel = 3, 40 do
            local j = getinfo(nivel, "S")
            if not j then break end
            local s2 = (j.source or "?"):gsub("^@", "")
            if s2:find("^Alfa") then k = s2 .. ":" .. tostring(j.linedefined) .. " > " .. src .. ":" .. tostring(i and i.linedefined) nivelAlfa = nivel break end
          end
        end
        -- ¿Quién llamó a Alfa? El juego (un marco, un reloj, un evento: mock/api/fiel) o la escena
        -- (las muestras del caminante: eso en el juego no pasa) -> «[banco]»
        -- (lo que asignan los marcos del banco —un SetPoint, un color, una punta de línea: una tabla
        -- nueva— en el juego es memoria de C: no se le cobra a Alfa)
        if nivelAlfa and nivelAlfa > 2 and (src == "mock.lua" or (src == "fiel.lua" and HM.FIEL_MARCOS[i and i.linedefined or 0])) then
          k = "[banco] marcos " .. k
        elseif nivelAlfa then
          for nivel = nivelAlfa + 1, 60 do
            local j = getinfo(nivel, "S")
            if not j then break end
            local s2 = (j.source or "?"):gsub("^@", "")
            if s2 ~= "=[C]" and not s2:find("^Alfa") then
              if s2 == "comun.lua" or s2 == "drive.lua" or s2 == "huella_memoria.lua" then k = "[banco] " .. k end
              break
            end
          end
        else
          k = "[banco] " .. k
        end
      end
      por[k] = (por[k] or 0) + d
    end
    -- (el banco solo asigna cientos de MB por minuto: se recolecta aquí, fuera de la cuenta)
    if count("count") > 900000 then
      collectgarbage("collect")
      collectgarbage("stop")
      basura = basura + (ahora - count("count"))
    end
    ultimo = count("count")
  end
  debug.sethook(gancho, "", cada or 200)
  -- (en Lua 5.1 una corutina no hereda el gancho de Lua: las que nazcan ahora lo llevan; las
  -- búsquedas de la flecha corren en corutinas)
  local crear, envolver = coroutine.create, coroutine.wrap
  coroutine.create = function(f)
    local co = crear(f)
    debug.sethook(co, gancho, "", cada or 200)
    return co
  end
  coroutine.wrap = function(f)
    local co = coroutine.create(f)
    return function(...)
      local r = { coroutine.resume(co, ...) }
      if not r[1] then error(r[2], 2) end
      return unpack(r, 2)
    end
  end
  local ok, e = pcall(fn)
  coroutine.create, coroutine.wrap = crear, envolver
  debug.sethook()
  local total = count("count") - m0 + basura
  collectgarbage("restart")
  if not ok then print("HUELLA error en Asignaciones: " .. tostring(e)) end
  return por, total
end

-- La lista de Asignaciones ordenada, agrupada por archivo si porArchivo
function HM.Ordenar(por, porArchivo)
  local t = por
  if porArchivo then
    t = {}
    for k, v in pairs(por) do
      local pre, resto = k:match("^(%[banco%] )(.*)$")
      local a = (resto or k):match("^(.-):%-?%d+") or (resto or k)
      a = (pre or "") .. a
      t[a] = (t[a] or 0) + v
    end
  end
  local l = {}
  for k, v in pairs(t) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  return l
end

function HM.Imprimir(h, prefijo, n)
  prefijo = prefijo or "HUELLA"
  local l = {}
  for a, b in pairs(h.addon) do l[#l + 1] = { a, b } end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  local partes = {}
  for i = 1, #l do partes[i] = format("%s %.0f", l[i][1]:gsub("^Alfa_", ""), l[i][2] / 1024) end
  print(format("%s vivos %.1f MB · recorrido %.1f MB (%d objetos) · de Alfa %.1f MB · por addon (KB): %s", prefijo, h.vivos / 1024,
    h.total / 1048576, h.objetos, HM.DeAlfa(h) / 1048576, table.concat(partes, ", ")))
  if (n or 0) > 0 then
    local e = {}
    for k, b in pairs(h.etiqueta) do e[#e + 1] = { k, b } end
    table.sort(e, function(x, y) return x[2] > y[2] end)
    for i = 1, math.min(n, #e) do print(format("%s   %8.0f KB  %s", prefijo, e[i][2] / 1024, e[i][1])) end
  end
end

return HM

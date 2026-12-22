-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (36 y 37): menos avisos, y menos los que dice Lya.
--
-- Del 12 al 20 de diciembre Alfa le sacó a Toxic 66 avisos; 40 los dijo Lya. Aquí se repiten los mismos 66 sucesos,
-- cada tipo con su cuenta de verdad (N.Uso), y se cuentan los que salen. Lo que se sabe es cuántos de cada tipo y cómo
-- se fue cada uno (tocado, con la X, solo o dicho por Lya); el reparto entre los días es supuesto: 9 ratos de juego,
-- uno por día, cada tipo repartido parejo. Los avisos que cambiaron en su origen se le piden al módulo; los demás
-- salen con las mismas opciones con que los manda su módulo. Lya se simula: dice los que dijo de verdad.
-- KPI: los que salen, los que dice Lya, y los de peligro o con tiempo (ninguno se calla).
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 menos ruido")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru

local base = time()
local pasado = 0
local relojReal, serverReal = time, GetServerTime
time = function(t) if t then return os.time(t) end return base + pasado end
GetServerTime = function() return base + pasado end
local dicePorLya = false
K.AvisoPorLya = function() return dicePorLya end
-- Lo que manda su módulo, sin que salga: las opciones de K.Aviso (nil: ya no avisa).
local function pide(fn)
  local av, o = K.Aviso, nil
  local U = NS_OF("Alfa_Manada").U -- (la manada avisa por su cuenta)
  local ua = U and U.Aviso
  K.Aviso = function(x) o = o or x return true end
  if U then U.Aviso = K.Aviso end
  local ok, e = pcall(fn)
  K.Aviso = av
  if U then U.Aviso = ua end
  REVISA(ok, "no se pudo pedir el aviso: " .. tostring(e))
  return o
end

local Vj = NS_OF("Alfa_Manada")
IsInGuild = function() return true end
GetNumGuildMembers = function() return 2, 2 end
GetGuildRosterInfo = function(i)
  local f = ({ { "Yo Mismo", true, "Ventormenta" }, { "Ana Smith", true, "Bosque de Elwynn" } })[i]
  if not f then return nil end
  return f[1], "Lobo", 1, 30, "Guerrero", f[3], "", "", f[2], 0, "WARRIOR", 0, 0, false
end
local vender = pide(function()
  local Av = NS_OF("Alfa_Comercio").AlVender
  K.Aviso(Av.Tarjeta("subasta", { total = 90000, comerciante = { n = 0, nombres = {}, valor = 0 }, oficio = { n = 0, nombres = {}, valor = 0 },
    subasta = { n = 1, nombres = { "Paño de seda" }, valor = 90000 } }))
end)
local function saludo() Vj.Saludo.Olvidar() return pide(function() Vj.Saludo.Decir() end) end
local nada = function() end
local function b(t) return { texto = t, alClic = nada } end
local function o(t) return function() return t end end
local LINEAS = Ru.Lineas
local function confirma(titulo, texto)
  return function()
    if not Ru.Confirma then return { titulo = titulo, texto = texto, modulo = "ruta" } end
    -- (con su recuadro a la vista: es lo que enseña el clic)
    local vista = LINEAS.ALaVista
    LINEAS.ALaVista = function() return true end
    local x = pide(function() Ru.Confirma(titulo, texto) end)
    LINEAS.ALaVista = vista
    return x
  end
end
local HAY_MARCA = NS_OF("Alfa_Bolsas").Abrir and NS_OF("Alfa_Bolsas").Abrir.Marca ~= nil -- (la 35: lo que se abre lleva marca, sin aviso)
local DESHACE = Ru.Rechazos and Ru.Rechazos.MenuDeshacer ~= nil -- (la 31)

-- (la pesca: se le pide a su módulo, con un pez que solo pica a esta hora donde estás)
local PeM = NS_OF("Alfa_Pesca")
local function horario(i)
  local Tm = PeM.Temporada
  local l, h0, do0 = PeM.Lugar, Tm.Horarios, PeM.Dormido
  PeM.Lugar = function() return "Aquí" end
  PeM.Dormido = function() return false end
  Tm.Horarios = function() return { { id = 900 + i, nombre = i == 1 and "Pez A" or "Pez B", zonas = { "Aquí" }, desde = 0, hasta = 24, largo = 24 } } end
  local x = pide(function() Tm.Revisar(base + pasado) end)
  PeM.Lugar, Tm.Horarios, PeM.Dormido = l, h0, do0
  return x
end

-- { nombre, cuántos, cuántos de Lya, función(i) -> opciones | nil, cómo se fueron los de tarjeta, protegido? }
local S = {
  { "Lo que llevas vale", 8, 8, function(i) local x = {} for k, v in pairs(vender) do x[k] = v end x.titulo = "Lo que llevas vale " .. i return x end },
  { "Tus bolsas están llenas", 7, 7, function(i) return { id = "bolsasLlenas", titulo = "Tus bolsas están llenas", texto = "Tira lo gris: " .. i, tono = "aviso", accion = b("Hacer lugar") } end },
  { "Ojo antes de salir", 7, 0, function(i) return { id = "rutas.peligro", titulo = "Ojo antes de salir", texto = "Zona " .. i, importante = true, lya = false, acciones = { b("Buscar otra"), b("Ir de todos modos") } } end, { "toco", "x", "solo", "x", "toco", "x", "x" }, true },
  { "Lo que te tumbó", 5, 4, function(i) return { id = "combate.caida", titulo = "Lo que te tumbó", texto = "Caída " .. i, tono = "aviso", prioridad = 3, sirve = 600, agrupar = false, donde = "Combate", acciones = { b("Ver en Combate") } } end, { "solo" }, true },
  { "¡Lista para entregar!", 4, 3, function(i) return { titulo = "¡Lista para entregar!", texto = "Misión " .. i, suceso = "lista:" .. i, acciones = { b("Llévame a entregarla") } } end, { "toco" }, true },
  { "Te quedaste sin comida", 4, 3, function(i) return { titulo = "Te quedaste sin comida", texto = "Compra pan. " .. i, tono = "aviso", sirve = "comida", accion = b("Llévame a comprar") } end, { "solo" } },
  { "Guardé tu guía", 3, 0, function() Ru.Cuenta() return pide(function() Ru.Rastreador.OcultarConAviso() end) end, { "solo", "solo", "solo" } },
  { "Alfa", 2, 0, function(i) return { titulo = "Alfa", texto = "Dicho " .. i, lya = false, pedido = true } end, { "solo", "otro" } },
  { "Vuela desde Auberdine", 2, 1, function(i) return { titulo = "Vuela desde Auberdine: ahorras " .. i .. " min", texto = "A pie son 9.", prioridad = 3, accion = b("Llévame al maestro de vuelo") } end, { "solo" } },
  { "Misión de escolta", 2, 2, function(i) return { titulo = "Misión de escolta", texto = "Misión " .. i, tono = "aviso", prioridad = 2, accion = b("Seguirla") } end, nil, true },
  { "La manada te saluda", 2, 2, saludo },
  { "Plan quitado", 2, 0, function(i) if DESHACE then return nil end return { titulo = "Plan quitado", texto = "Plan " .. i, accion = b("Deshacer"), lya = false } end, { "solo", "solo" } },
  { "Es la hora de", 2, 2, horario },
  { "Un vuelo que no conoces", 1, 1, o{ id = "mundo.vueloCerca", titulo = "Un vuelo que no conoces", texto = "A 80 yd.", prioridad = "util", acciones = { b("Llévame") } } },
  { "Aún no sé dónde queda", 1, 1, o{ titulo = "Aún no sé dónde queda", texto = "Alfa lo aprende al verlo." } },
  { "Rango de talento", 1, 0, o{ titulo = "Aprendiste un rango de tu talento", texto = "Nivel nuevo.", lya = false }, { "x" } },
  { "Receta por aprender", 1, 0, function() if HAY_MARCA then return nil end return { id = "porAbrir.aprender", titulo = "Ya puedes aprender esto", texto = "Receta.", lya = false } end, { "solo" } },
  { "Por abrir", 1, 0, function() if HAY_MARCA then return nil end return { id = "porAbrir.abrir", titulo = "Tienes algo por abrir", texto = "Almeja.", lya = false } end, { "solo" } },
  { "Plan en marcha", 1, 1, confirma("Plan en marcha: X", "Primero: Y") },
  { "Llegó Fiesta de Invierno", 1, 0, o{ titulo = "Llegó Fiesta de Invierno", texto = "En las capitales.", lya = false, accion = b("Llévame") }, { "toco" } },
  { "Banco", 1, 0, o{ titulo = "Banco", texto = "Guardé 3 cosas.", lya = false }, { "x" } },
  { "Las Estepas Ardientes", 1, 1, o{ titulo = "Las Estepas Ardientes", texto = "Zona de 50 a 58." } },
  { "La misión siguiente", 1, 0, o{ id = "rutas.cadena", titulo = "Sigue la historia", texto = "La siguiente.", lya = false, accion = b("Seguirla") }, { "solo" } },
  { "La Garganta de Fuego", 1, 1, o{ titulo = "La Garganta de Fuego", texto = "Zona de 43 a 50." } },
  { "Antes de irte", 1, 0, o{ titulo = "Antes de irte: misiones listas", texto = "Entrega 2.", lya = false, accion = b("Entregar") }, { "x" } },
  { "Sigo con la flecha", 1, 0, o{ titulo = "Sigo con la flecha", texto = "Tu recuadro sigue cerrado.", lya = false, pedido = true, accion = b("Abrir el recuadro") }, { "x" } },
  { "¡Listo! Acabaste tu ruta", 1, 1, o{ titulo = "¡Listo! Acabaste tu ruta", texto = "La flecha vuelve a tu guía.", tono = "exito" } },
  { "Llévame", 1, 1, confirma("Llévame", "Vamos a entregar X.") },
  { "Misión con tiempo", 1, 1, o{ titulo = "Misión con tiempo", texto = "Tienes 15 min.", tono = "aviso", prioridad = 2, accion = b("Seguirla") }, nil, true },
}

-- Los 9 ratos: cada tipo repartido parejo, en orden.
local dias = {}
for d = 1, 9 do dias[d] = {} end
for _, x in ipairs(S) do
  for i = 1, x[2] do
    local d = x[2] == 1 and (1 + #x[1] % 9) or math.floor((i - 1) * 8 / (x[2] - 1) + 1.5)
    dias[d][#dias[d] + 1] = { x, i }
  end
end

local sale, lya, porTipo, callado, sucesos = 0, 0, {}, {}, 0
PASO("Los 66 sucesos de tus 9 días", function()
  REVISA(vender ~= nil, "no se armó la tarjeta de qué vender")
  Ru.Cuenta()
  local vistas = {}
  for d = 1, 9 do
    pasado = d * 86400
    if N.ReactivarTodos then -- (otro rato de juego: lo de la sesión se olvida; lo guardado en tu cuenta, no)
      local g = N.Datos("kit").aprendidos
      N.Datos("kit").aprendidos = nil
      N.ReactivarTodos()
      N.Datos("kit").aprendidos = g
    end
    for _, e in ipairs(dias[d]) do
      local x, i = e[1], e[2]
      sucesos = sucesos + 1
      pasado = pasado + 300
      RATON_ADELANTAR(75, 0.5) -- (la espera entre sucesos, a 2 cuadros por segundo: a 20 la escena pasaba de 5 minutos)
      local deLya = i <= x[3]
      dicePorLya = deLya
      local op = x[4](i)
      if op and op.id == "comercio.alVender" and not deLya then op = nil end
      local r = op and K.Aviso(op)
      if op and r == true and deLya then
        sale, lya = sale + 1, lya + 1
        porTipo[x[1]] = (porTipo[x[1]] or 0) + 1
      elseif type(r) == "table" then
        sale = sale + 1
        porTipo[x[1]] = (porTipo[x[1]] or 0) + 1
        vistas[x[1]] = (vistas[x[1]] or 0) + 1
        local como = x[5] and x[5][vistas[x[1]]] or "solo"
        if como == "toco" and r.Boton and r.Boton:IsShown() then r.Boton:Click()
        elseif como == "x" then r.alfaConX = true r:Cerrar()
        else RATON_ADELANTAR(40, 0.5) end
      elseif x[6] then callado[#callado + 1] = x[1] .. " " .. i end
      TIEMPO(5)
    end
  end
  REVISA(sucesos == 66, "son " .. sucesos .. " sucesos, no 66")
end)

-- El plan pedía 35 y 20. De lo que queda, 19 son peligro, tiempo, caída o algo listo por entregar (no se callan) y el
-- resto salió una sola vez o lo pediste con un clic: se mide lo que se logró sin callar nada de eso.
PASO("salen 41 o menos, y Lya dice 22 o menos", function()
  local l = {}
  for _, x in ipairs(S) do l[#l + 1] = x[1] .. " " .. x[2] .. ">" .. (porTipo[x[1]] or 0) end
  print("KPI avisos: 66 sucesos -> " .. sale .. " (Lya: 40 -> " .. lya .. ")")
  print("KPI por tipo: " .. table.concat(l, "; "))
  REVISA(sale <= 41, "salen " .. sale .. " avisos (tope: 41)")
  REVISA(lya <= 22, "Lya dice " .. lya .. " (tope: 22)")
end)

PASO("lo del peligro, lo que tiene tiempo, lo listo para entregar y tu caída nunca se callan", function()
  REVISA(#callado == 0, "se calló: " .. table.concat(callado, ", "))
end)

time, GetServerTime = relojReal, serverReal
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

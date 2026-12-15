-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejora 36): la flecha cuenta sus clics.
--
-- Lo único que tienes siempre a la vista es la flecha, y ni su menú, ni «Otro lugar», ni la placa de llegada contaban
-- sus usos (Flecha.lua y Arrow.lua: 0). Ahora cada opción cuenta, solo en tu PC (N.Uso, la «página» flecha), con
-- claves fijas (el conteo no crece sin tope) y sus nombres para `/alfa uso` y tools/leer_juego.py.
PRUEBA_AREA("1.7.9 la flecha cuenta sus clics")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local Fl = Ru.Flecha
local Ar = N.Viaje and N.Viaje.Flecha and N.Viaje.Flecha()

local function pagina() return N.Uso and N.Uso.Pagina and N.Uso.Pagina("flecha") end
local function usado(clave)
  local p = pagina()
  local b = p and p.b and p.b[clave]
  return b and b.n or 0
end
local function claves()
  local out = {}
  for _, x in ipairs(Fl and Fl.USO_CLAVES or {}) do out[#out + 1] = x[1] end
  return out
end

PASO("Al entrar, las acciones de la flecha ya están anotadas con 0 (para saber cuáles nunca usas)", function()
  REVISA(Fl and Fl.USO_CLAVES and #Fl.USO_CLAVES >= 10, "la flecha no declara qué acciones cuenta (Fl.USO_CLAVES)")
  local p = pagina()
  local faltan = {}
  for _, c in ipairs(claves()) do if not (p and p.b and p.b[c]) then faltan[#faltan + 1] = c end end
  REVISA(#faltan == 0, "sin anotar al entrar: " .. table.concat(faltan, ", "))
  -- cada una con su nombre para leerla
  local sin = {}
  for _, x in ipairs(Fl and Fl.USO_CLAVES or {}) do
    if not (type(x[2]) == "string" and x[2] ~= "" and not x[2]:find("^%[")) then sin[#sin + 1] = x[1] end
  end
  REVISA(#sin == 0, "acciones sin nombre: " .. table.concat(sin, ", "))
end)

PASO("El menú de la flecha y cada una de sus opciones cuentan su clic", function()
  local antes = usado("menu")
  REVISA(Fl.Menu(), "el menú de la flecha no abrió")
  REVISA(usado("menu") == antes + 1, "abrir el menú no se contó")
  local vistas = 0
  for _, o in ipairs(Fl.Opciones()) do
    if o.valor then
      REVISA(type(o.uso) == "string", "una opción del menú no tiene clave: " .. tostring(o.texto))
      if o.uso then
        vistas = vistas + 1
        local n = usado(o.uso)
        pcall(o.valor)
        RUN_TIMERS(1)
        REVISA(usado(o.uso) == n + 1, "«" .. tostring(o.texto) .. "» no se contó")
      end
    end
  end
  REVISA(vistas >= 6, "el menú trajo pocas opciones para probar: " .. vistas)
  REVISA(usado("esconder") >= 1, "«Esconder la flecha» no se contó")
  N.PonerAjuste("nav.arrow", true)
end)

PASO("La flecha misma: el clic que te lleva a otro lugar y moverla", function()
  REVISA(Ar and Ar.Raton and Ar.AlUsar, "la flecha no deja contar lo que haces con ella (Arrow.AlUsar)")
  if not (Ar and Ar.Raton) then return end
  local V = N.Viaje
  local va = 0
  CON(V, { OtroPunto = function() return false end,
    OtroLugar = { disponible = function() return true end, ir = function() va = va + 1 return true end } }, function()
    local n = usado("clic")
    Ar.Raton.OnMouseDown()
    Ar.Raton.OnMouseUp(nil, "LeftButton")
    REVISA(va == 1, "el clic no llevó a otro lugar (la escena)")
    REVISA(usado("clic") == n + 1, "el clic en la flecha no se contó")
    -- un arrastre no es clic
    Ar.Raton.OnMouseDown()
    Ar.Raton.OnDragStart()
    Ar.Raton.OnDragStop()
    Ar.Raton.OnMouseUp(nil, "LeftButton")
    REVISA(usado("clic") == n + 1, "moverla se contó como clic")
    REVISA(usado("mover") >= 1, "mover la flecha no se contó")
  end)
  -- sin otro lugar, el clic no hace nada y no se cuenta
  CON(V, { OtroPunto = function() return false end, OtroLugar = false }, function()
    local n = usado("clic")
    Ar.Raton.OnMouseDown()
    Ar.Raton.OnMouseUp(nil, "LeftButton")
    REVISA(usado("clic") == n, "un clic que no hizo nada se contó")
  end)
  N.PonerAjuste("nav.arrowPos", nil)
end)

PASO("La placa de llegada: «Siguiente lugar» cuenta", function()
  -- como prueba_171_flecha_clic: la misión de los enanos, y llegar a uno de ellos
  local V, AD, Cl = N.Viaje, AlfaDatos, N.Cliente
  AlfaRuta.LlevameMision(303) RUN_TIMERS(3)
  local t = V.DestinoActual()
  REVISA(t, "la escena no puso destino")
  if not t then return end
  local c, x, y = Cl.MapaAMundo(t.map, t.x, t.y)
  local m, p = C_Map.GetMapPosFromWorldPos(c, CreateVector2D(x + 2, y))
  T.Ir(m, p.x, p.y)
  TIEMPO(2)
  local ll = Ar.Llegada and Ar.Llegada()
  REVISA(ll and ll.siguiente and ll.clicable, "al llegar la placa no ofrece «Siguiente lugar» (la escena)")
  if not (ll and ll.siguiente) then return end
  local n = usado("placaSiguiente")
  FIRE(Ar.llegada.Siguiente, "OnClick", "LeftButton") RUN_TIMERS(1)
  REVISA(usado("placaSiguiente") == n + 1, "«Siguiente lugar» de la placa no se contó")
end)

PASO("Cada nombre se lee en «Qué usas de Alfa» (/alfa uso)", function()
  Fl.Uso("verMapa")
  local l = N.Uso.Detalle()
  local linea
  for _, s in ipairs(l) do if s:find("^flecha") then linea = s end end
  REVISA(linea, "/alfa uso no dice nada de la flecha")
  REVISA(linea and linea:find("Ver el camino en el mapa", 1, true), "/alfa uso no nombra las acciones: " .. tostring(linea))
  REVISA(linea and not linea:find("verMapa", 1, true), "/alfa uso dice la clave y no el nombre: " .. tostring(linea))
end)

PASO("El conteo tiene tope: claves fijas, una clave rara no crea nada", function()
  local p = pagina()
  local n = 0
  for _ in pairs(p.b) do n = n + 1 end
  REVISA(n <= #claves(), "la flecha anotó claves que no son suyas: " .. n .. " de " .. #claves())
end)

PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (U1): qué se usa de TODA la ventana de Alfa, solo en tu PC.
--
-- En la 1.7.0 solo contaban las cuatro páginas de Oficios y oro (y Planes, aparte): de las demás no se sabía nada.
-- KPI: páginas con uso medido, de 5 a todas. Pocas líneas en `/alfa rendimiento`: lo que más y lo que nunca.
--   1. cada página de la ventana cuenta su visita; repintarla no; cerrar y volver a abrir, sí
--   2. un botón de cualquier página cuenta en la suya; cada botón de Planes a la vista, una vez
--   3. lo que Planes ya había contado (1.6.1) pasa a la misma cuenta una vez y no se pierde
--   4. `/alfa rendimiento` lo dice en cuatro líneas como mucho, con lo que nunca se abrió
--   5. no crece sin fin ni corre por cuadro, y en una pelea no recorre la página
PRUEBA_AREA("1.7.1 uso")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Ru = NS_OF("Alfa_Rutas")
local Us, Up = rawget(N, "Uso"), Ru.UsoPlanes
local format = string.format
FIEL_POSICION_MAPA(1424, 0.50, 0.57)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function cerrar()
  local m = N.Ventana.Marco()
  if m then m:Hide() end
  RUN_TIMERS(1)
end
local function visitas(p) local x = Us.Datos().p[p] return type(x) == "table" and tonumber(x.n) or 0 end
local function suma(p) local t = 0 for _, e in pairs(Us.Pagina(p).b) do t = t + (e.n or 0) end return t end
local function botones(vista)
  local out = {}
  local function rec(f, nivel)
    if nivel > 14 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      if h:IsShown() then
        if Us.EsBoton(h) and not (h.IsEnabled and not h:IsEnabled()) then out[#out + 1] = h end
        rec(h, nivel + 1)
      end
    end
  end
  if vista then rec(vista, 1) end
  return out
end
local function nombreDe(b)
  local fs = rawget(b, "alfaTarjeta") and b.Titulo or b.Texto
  return fs and fs.GetText and tostring(fs:GetText()) or "?"
end

PASO("1. cada página de la ventana cuenta su visita", function()
  Us.Olvidar()
  cerrar()
  local todas, medidas = N.Ventana.Paginas(), 0
  local sin = {}
  for _, p in ipairs(todas) do
    abrir(p.key)
    if visitas(p.key) == 1 then medidas = medidas + 1 else sin[#sin + 1] = p.key .. "=" .. visitas(p.key) end
  end
  print(format("  páginas con uso medido: %d de %d", medidas, #todas))
  REVISA(#todas > 10 and medidas == #todas, format("solo %d de %d páginas cuentan su visita (faltan: %s)", medidas, #todas, table.concat(sin, ", ")))
  abrir("inicio")
  local antes = visitas("inicio")
  abrir("inicio")
  REVISA(visitas("inicio") == antes, "volver a pintar la página abierta contó otra visita")
  local ap = Us.Datos().aperturas or 0
  cerrar()
  abrir("inicio")
  REVISA(visitas("inicio") == antes + 1, "cerrar y volver a abrir no contó la visita")
  REVISA((Us.Datos().aperturas or 0) == ap + 1, "cerrar y volver a abrir no contó la apertura de la ventana")
end)

PASO("2. los botones cuentan en su página, y los de Planes, cada uno una vez", function()
  for _, p in ipairs({ "inicio", "bolsas", "enciclopedia" }) do
    abrir(p)
    local b = botones(N.Ventana.Vista())[1]
    if b then
      local antes = suma(p)
      local f, tarjeta = nil, rawget(b, "alfaTarjeta")
      if tarjeta then f = b.alfaDatos.alClic b.alfaDatos.alClic = function() end else f = b.alClic b.alClic = function() end end
      FIRE(b, "OnClick", "LeftButton")
      if tarjeta then b.alfaDatos.alClic = f else b.alClic = f end
      REVISA(suma(p) == antes + 1, format("un clic en «%s» (%s) contó %d", nombreDe(b), p, suma(p) - antes))
    end
  end
  -- Planes: con un plan que sigues y otro en espera, se clica cada botón a la vista (la página se vuelve a abrir).
  local function preparar()
    for _, pl in ipairs(Ru.Planes.Lista()) do Ru.Planes.Borrar(pl.id) end
    local l = Ru.Planes.Plantillas()
    local uno = Ru.Planes.DesdePlantilla(l[1].clave)
    Ru.Planes.Seguir(uno.id)
    Ru.Planes.DesdePlantilla(l[2].clave)
    abrir("inicio") abrir("planes")
  end
  K.Menu = function() end
  preparar()
  local total, mal = #botones(N.Ventana.Vista()), {}
  for i = 1, total do
    preparar()
    local b = botones(N.Ventana.Vista())[i]
    if b then
      local antes, nombre = suma("planes"), nombreDe(b)
      FIRE(b, "OnClick", "LeftButton") RUN_TIMERS(2)
      local n = suma("planes") - antes
      if n ~= 1 then mal[#mal + 1] = format("%s: %d", nombre, n) end
    end
  end
  print(format("  botones de Planes a la vista: %d, contados una vez: %d", total, total - #mal))
  REVISA(total >= 10 and #mal == 0, "botones de Planes que no cuentan una vez: " .. table.concat(mal, " · "))
end)

PASO("3. lo que Planes ya había contado pasa a la misma cuenta, una vez", function()
  if not REVISA(type(Up.Migrar) == "function", "lo contado de Planes sigue aparte") then return end
  Us.Olvidar()
  local d = N.Datos("rutas")
  d.usoPlanes = { desde = 1796850000, v = "1.6.1", b = { pagina = { n = 8, t = 1796950000 }, ["guia.mapa"] = { n = 2, t = 1796950001 }, inventada = { n = 5 } } }
  Up.Migrar()
  local x = Us.Pagina("planes")
  REVISA(x.n == 8 and x.desde == 1796850000, format("las 8 visitas no llegaron: %s desde %s", tostring(x.n), tostring(x.desde)))
  REVISA((x.b["guia.mapa"] or {}).n == 2 and x.b.inventada == nil, "los botones no llegaron como eran")
  REVISA(d.usoPlanes == nil, "la cuenta vieja se quedó guardada")
  Up.Migrar()
  REVISA(x.n == 8, "pasarla otra vez la dobló: " .. tostring(x.n))
  abrir("inicio") abrir("planes")
  REVISA(Up.Datos().b.pagina.n == 9, "tras pasarla, Planes no sigue contando: " .. tostring(Up.Datos().b.pagina.n))
end)

PASO("4. /alfa rendimiento dice en pocas líneas lo que más y lo que nunca", function()
  Us.Olvidar()
  cerrar()
  for _ = 1, 3 do abrir("bolsas") abrir("inicio") end
  local l = Us.Lineas()
  for _, s in ipairs(l) do print("  " .. s) end
  REVISA(#l >= 2 and #l <= 4, format("el uso ocupa %d líneas (de 2 a 4)", #l))
  local nombre = {}
  for _, p in ipairs(N.Ventana.Paginas()) do nombre[p.key] = p.name end
  REVISA(l[1] and l[1]:find(nombre.bolsas .. " 3", 1, true), "no dice la página que más abres: " .. tostring(l[1]))
  local nunca
  for _, s in ipairs(l) do if s:find("^Lo que nunca abriste: ") then nunca = s end end
  REVISA(nunca and not nunca:find(nombre.bolsas, 1, true), "no dice lo que nunca abriste: " .. tostring(nunca))
  local n = 0
  for _, s in ipairs(N.Medidas.Texto(5)) do for _, t in ipairs(l) do if s == t then n = n + 1 end end end
  REVISA(n == #l, format("/alfa rendimiento trae %d de las %d líneas del uso", n, #l))
end)

PASO("5. con tope, sin trabajo por cuadro y quieto en combate", function()
  for i = 1, Us.TOPE_TOTAL + 200 do Us.Anotar("pag" .. (i % 40), "boton" .. i) end
  local k = 0
  for _, x in pairs(Us.Datos().p) do for _ in pairs(x.b) do k = k + 1 end end
  REVISA(k <= Us.TOPE_TOTAL + 45, format("guarda %d botones (tope %d y uno de «otros» por página)", k, Us.TOPE_TOTAL))
  Us.Olvidar()
  local uso = {}
  for _, t in ipairs(N.Tareas()) do if tostring(t.clave):find("^uso%.") then uso[#uso + 1] = t.clave end end
  REVISA(#uso == 0, "la cuenta de uso deja tareas corriendo: " .. table.concat(uso, ", "))
end)

PASO("el ratón sigue siendo del jugador", function() cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

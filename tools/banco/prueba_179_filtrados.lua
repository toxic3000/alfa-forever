-- Prueba de la 1.7.9 (mejora 50): la Enciclopedia filtra sin trabarse.
--
-- El juego midió tirones de 35-74 ms con la Enciclopedia abierta: al escribir y al terminar una tarea de fondo,
-- filtrar() buscaba en todo el catálogo del tipo a la vista, contaba lo escrito en los siete catálogos y, sin nada
-- igual, buscaba lo parecido; todo en el mismo cuadro (Ventana.lua filtrar, Catalogo.lua Cat.Contar). Ahora cada
-- parte avanza unos milisegundos por cuadro (Cat.Busqueda, Cat.Cuenta, Cat.ParecidosPorPartes) y una búsqueda nueva
-- deja la vieja. Aquí el reloj (debugprofilestop) avanza 1 ms en cada mirada: en un cuadro cabe poco y siempre igual.
PRUEBA_AREA("1.7.9 filtrados: buscar por partes")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Enciclopedia")
local Cat, V = M.Cat, M.V
local est, ui = V.est, V.ui

local real = debugprofilestop
local vt = 0
local function relojLento(si)
  if si then debugprofilestop = function() vt = vt + 1 return vt end else debugprofilestop = real end
end
local function ocupada() return (V.Buscando and V.Buscando()) or (V.Contando and V.Contando()) end
-- -> cuántos cuadros tardó
local function esperar()
  for n = 1, 400 do
    if not ocupada() then return n end
    RUN_TIMERS(1)
  end
  return 400
end
local function iguales(a, b)
  if #a ~= #b then return false end
  for k = 1, #a do if a[k] ~= b[k] then return false end end
  return true
end
local function buscar(tipo, texto)
  est.texto = texto
  V.Filtrar()
end

PASO("la Enciclopedia abierta con sus catálogos", function()
  SlashCmdList.ALFA("enciclopedia")
  for _ = 1, 400 do
    RUN_TIMERS(5)
    local todos = true
    for _, t in ipairs(M.TIPOS) do if not Cat.Listo(t.clave) then todos = false end end
    if todos then break end
  end
  REVISA(V.Visible(), "no se abrió")
  REVISA(Cat.Listo("objeto") and Cat.Total("objeto") > 5000, "el catálogo de objetos no está listo")
  -- (el banco no sabe los nombres del juego: unos inventados, todos distintos, como si el juego ya los hubiera dicho)
  local PALABRAS = { "espada", "lobo", "cuero", "tela", "anillo", "capa", "botas", "piedra", "hierro", "plata", "pellejo", "colmillo", "hacha", "escudo" }
  for _, t in ipairs(M.TIPOS) do
    local c = Cat.Col(t.clave)
    for i = 1, (c and c.n or 0) do
      if (c.nom[i] or "") == "" then
        local id = c.id[i]
        local n = tonumber(id) or i
        c.nom[i] = Cat.Plegar(PALABRAS[n % #PALABRAS + 1] .. " de " .. PALABRAS[math.floor(n / 7) % #PALABRAS + 1] .. " " .. tostring(id))
      end
    end
    if c then c.sinNombre = {} end
  end
  V.SetTipo("objeto")
  buscar("objeto", "")
  esperar()
end)

PASO("escribir no busca ni cuenta todo el catálogo en el mismo cuadro", function()
  local esperado = Cat.Buscar("objeto", "a", {}, {})
  local cuentas = Cat.Contar("a")
  relojLento(true)
  buscar("objeto", "a")
  local aMedias = V.Buscando and V.Buscando()
  local cuadros = esperar()
  relojLento(false)
  REVISA(aMedias, "la búsqueda de «a» (" .. #esperado .. " de " .. Cat.Total("objeto") .. " objetos) y las cuentas de todos los tipos se hicieron en el cuadro en que escribiste")
  REVISA(cuadros > 1, "todo salió en un solo cuadro")
  REVISA(iguales(est.resultados.objeto or {}, esperado), "por partes no dio lo mismo: " .. #(est.resultados.objeto or {}) .. " filas, de un jalón " .. #esperado)
  local mal = {}
  for _, t in ipairs(M.TIPOS) do
    if cuentas[t.clave] and (est.cuentas or {})[t.clave] ~= cuentas[t.clave] then mal[#mal + 1] = t.clave .. " " .. tostring((est.cuentas or {})[t.clave]) .. "/" .. cuentas[t.clave] end
  end
  REVISA(#mal == 0, "las cuentas de los tipos no son las de antes: " .. table.concat(mal, ", "))
  REVISA(ui.lf.Lista.datos == est.resultados.objeto, "la lista no enseña lo encontrado")
  print("PRUEBA: «a» en " .. cuadros .. " cuadros (" .. #esperado .. " objetos)")
end)

PASO("otra letra deja la búsqueda vieja", function()
  local esperado = Cat.Buscar("objeto", "ar", {}, {})
  local vistas = {}
  local poner = ui.lf.SetDatos
  ui.lf.SetDatos = function(self, datos, ...) vistas[#vistas + 1] = #(datos or {}) return poner(self, datos, ...) end
  relojLento(true)
  buscar("objeto", "e")
  RUN_TIMERS(1)
  buscar("objeto", "ar")
  esperar()
  relojLento(false)
  ui.lf.SetDatos = poner
  REVISA(iguales(est.resultados.objeto or {}, esperado), "quedó otra búsqueda: " .. #(est.resultados.objeto or {}) .. " filas, «ar» da " .. #esperado)
  REVISA(#vistas == 1 and vistas[1] == #esperado, "la lista se pintó " .. #vistas .. " veces (" .. table.concat(vistas, ", ") .. "): la de «e» no debía llegar")
end)

PASO("lo parecido a un error de dedo también va por partes", function()
  -- un nombre de objeto con dos letras al revés (sin nada igual en ningún tipo)
  local c = Cat.Col("objeto")
  local mal
  for k = 1, #c.orden do
    local s = (c.nom[c.orden[k]] or ""):match("^ ([^\1]+)") or ""
    local w
    for x in s:gmatch("%l+") do if #x >= 7 then w = x break end end
    if w then
      local x = w:sub(1, 2) .. w:sub(4, 4) .. w:sub(3, 3) .. w:sub(5)
      local cu = Cat.Contar(x) or {}
      local nada = true
      for _, n in pairs(cu) do if n > 0 then nada = false end end
      if nada and select(2, Cat.Parecidos("objeto", x, {}, {})) > 0 then mal = x break end
    end
  end
  if not REVISA(mal, "no hay un nombre con qué probarlo") then return end
  local esperado = Cat.Parecidos("objeto", mal, {}, {})
  relojLento(true)
  buscar("objeto", mal)
  local cuadros = esperar()
  for _ = 1, 50 do if est.aprox then break end RUN_TIMERS(1) cuadros = cuadros + 1 end
  relojLento(false)
  REVISA(est.aprox == true, "«" .. mal .. "»: no salió lo parecido")
  REVISA(iguales(est.resultados.objeto or {}, esperado), "lo parecido no es lo mismo: " .. #(est.resultados.objeto or {}) .. " de " .. #esperado)
  REVISA(ui.lf.Lista.datos == est.resultados.objeto and #ui.lf.Lista.datos > 0, "lo parecido no se ve en la lista")
  print("PRUEBA: «" .. mal .. "»: " .. #esperado .. " parecidos en " .. cuadros .. " cuadros")
end)

PASO("lo que ibas a ver sigue elegido aunque llegue otra búsqueda", function()
  buscar("objeto", "")
  esperar()
  local id = 2589 -- paño de lino
  relojLento(true)
  V.Abrir({ kind = "item", id = id })
  -- (algo de fondo terminó y pide filtrar otra vez, sin fila que elegir)
  V.Filtrar()
  esperar()
  relojLento(false)
  local _, i = ui.lf.Lista:Elegida()
  local c = Cat.Col("objeto")
  REVISA(i and c.id[i] == id, "quedó elegida otra fila: " .. tostring(i and c.id[i]))
end)

PASO("buscar y contar: pedazos cortos con el reloj del juego", function()
  -- El banco corre unas ESCALA veces más rápido que el juego en lo que es solo Lua (buscar y contar): el reloj se
  -- estira para que el presupuesto sea el del juego. Lo que cuesta pintar la lista no se mide aquí: en el banco
  -- los marcos son de Lua y cuestan mucho más que en el juego.
  local clock = os.clock
  local ESCALA = 8
  local function ms(t0) return (clock() - t0) * 1000 * ESCALA end
  -- antes: todo de un jalón
  local antes = 0
  for _, q in ipairs({ "a", "lobo", "espada" }) do
    local t0 = clock()
    Cat.Buscar("objeto", q, {}, {})
    Cat.Contar(q)
    antes = math.max(antes, ms(t0))
  end
  -- ahora: cada pedazo
  local peor, pedazos = 0, 0
  local metas = {}
  for _, t in ipairs({ Cat.Busqueda("objeto", "a", {}, {}, true), Cat.Cuenta("a"), Cat.ParecidosPorPartes("objeto", "comlillo", {}, {}) }) do
    local mt = getmetatable(t)
    local seguir = mt.Seguir
    metas[#metas + 1] = { mt, seguir }
    mt.Seguir = function(...)
      local t0 = clock()
      local r = seguir(...)
      peor, pedazos = math.max(peor, ms(t0)), pedazos + 1
      return r
    end
  end
  debugprofilestop = function() return clock() * 1000 * ESCALA end
  for _, q in ipairs({ "a", "lobo", "espada", "comlillo" }) do
    buscar("objeto", q)
    for _ = 1, 200 do
      if not ocupada() and (q ~= "comlillo" or est.aprox) then break end
      RUN_TIMERS(1)
    end
  end
  relojLento(false)
  for _, m in ipairs(metas) do m[1].Seguir = m[2] end
  print(string.format("PRUEBA: buscar y contar de un jalón %.1f ms; por partes, %d pedazos, el más largo %.1f ms (ms del juego, x%d)", antes, pedazos, peor, ESCALA))
  REVISA(pedazos > 3, "no se partió: " .. pedazos .. " pedazos")
  REVISA(peor <= 16, string.format("un pedazo de %.1f ms (la meta es 16 o menos)", peor))
end)

PASO("el ratón sigue siendo del jugador", function() V.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

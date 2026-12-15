-- Análisis 1.7.9 (mejora 50, filtrados): cuánto cuesta buscar y contar en la Enciclopedia, en un cuadro.
-- Solo mide (no es prueba de tools/prueba.py). Con todos los catálogos listos, lo que corre en un cuadro al escribir
-- y al terminar una tarea de fondo: Cat.Buscar del tipo a la vista, Cat.Contar de todos y filtrar() entero.
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Enciclopedia")
local Cat, V = M.Cat, M.V
local clock = os.clock
SlashCmdList.ALFA("enciclopedia")
for _ = 1, 400 do RUN_TIMERS(5) end
local PALABRAS = { "espada", "lobo", "cuero", "tela", "anillo", "capa", "botas", "piedra", "hierro", "plata", "pellejo", "colmillo", "hacha", "escudo" }
if os.getenv("SIN_NOMBRES") ~= "1" then
for _, t in ipairs(M.TIPOS) do
  local c = Cat.Col(t.clave)
  for i = 1, (c and c.n or 0) do
    if (c.nom[i] or "") == "" then
      local n = tonumber(c.id[i]) or i
      c.nom[i] = Cat.Plegar(PALABRAS[n % #PALABRAS + 1] .. " de " .. PALABRAS[math.floor(n / 7) % #PALABRAS + 1] .. " " .. tostring(c.id[i]))
    end
  end
end
end
for _, t in ipairs(M.TIPOS) do print(string.format("CATALOGO %-8s listo=%s filas=%d", t.clave, tostring(Cat.Listo(t.clave)), Cat.Total(t.clave))) end
local function medir(nombre, fn, veces)
  veces = veces or 5
  local mejor, peor = 1e9, 0
  for _ = 1, veces do
    local t0 = clock() fn() local dt = (clock() - t0) * 1000
    mejor, peor = math.min(mejor, dt), math.max(peor, dt)
  end
  print(string.format("MIDE %-34s %6.1f ms (peor %6.1f)", nombre, mejor, peor))
end
for _, q in ipairs({ "a", "ar", "lobo", "espada", "zz" }) do
  medir("Contar «" .. q .. "»", function() Cat.Contar(q) end)
  for _, t in ipairs(M.TIPOS) do medir("Buscar " .. t.clave .. " «" .. q .. "»", function() Cat.Buscar(t.clave, q, {}, {}) end, 3) end
end
local est = V.est
for _, q in ipairs({ "a", "lobo" }) do
  est.texto = q
  -- lo que corre en un cuadro (lo que no se reparte):
  local t0 = clock() V.Filtrar() local dt = (clock() - t0) * 1000
  print(string.format("MIDE filtrar() «%s» en el cuadro: %.1f ms", q, dt))
  for _ = 1, 30 do RUN_TIMERS(1) end
end

-- Con el reloj del juego (el banco corre unas ESCALA veces más rápido que el juego): cada cuadro, lo que tarda, en ms
-- del juego. Antes de la 1.7.9 todo iba en el primer cuadro.
local ESCALA = tonumber(os.getenv("BANCO_ESCALA_JUEGO") or "") or 8
debugprofilestop = function() return clock() * 1000 * ESCALA end
for _, q in ipairs({ "a", "lobo", "espada", "zzq" }) do
  est.texto = q
  local t0 = clock() V.Filtrar() local peor = (clock() - t0) * 1000 * ESCALA
  local cuadros, primero = 1, peor
  while (V.Buscando and V.Buscando()) or (V.Contando and V.Contando()) do
    local t1 = clock() RUN_TIMERS(1) local dt = (clock() - t1) * 1000 * ESCALA
    cuadros = cuadros + 1
    if dt > peor then peor = dt end
    if cuadros > 200 then break end
  end
  print(string.format("JUEGO «%s»: %d cuadros, primero %.1f ms, el más largo %.1f ms (ms del juego, x%d)", q, cuadros, primero, peor, ESCALA))
end

-- Quién se lleva el cuadro más largo
local partes = {}
local function envolver(t, k, nombre)
  local f = t[k]
  if type(f) ~= "function" then return end
  t[k] = function(...)
    local t0 = clock()
    local r = { f(...) }
    local dt = (clock() - t0) * 1000 * ESCALA
    local x = partes[nombre] or { n = 0, max = 0 }
    partes[nombre] = x
    x.n = x.n + 1
    if dt > x.max then x.max = dt end
    return unpack(r)
  end
end
local ui = V.ui
local bq = Cat.Busqueda("objeto", "a", {}, {}, true)
envolver(getmetatable(bq), "Seguir", "Busqueda:Seguir")
envolver(getmetatable(bq), "Acabar", "Busqueda:Acabar")
local cu = Cat.Cuenta("a")
envolver(getmetatable(cu), "Seguir", "Cuenta:Seguir")
envolver(ui.lf, "SetDatos", "lf:SetDatos")
envolver(ui.lf, "Elegir", "lf:Elegir")
envolver(ui.lf, "MostrarFicha", "lf:MostrarFicha")
envolver(ui.tipos, "SetOpciones", "tipos:SetOpciones")
envolver(V, "acomodarArriba", "acomodarArriba")
envolver(Cat, "Parecidos", "Cat.Parecidos")
envolver(V, "SetTipo", "V.SetTipo")
envolver(ui.lf.Lista, "Refrescar", "Lista:Refrescar")
envolver(ui.lf, "Acomodar", "lf:Acomodar")
envolver(ui.lf.Lista.Vacio, "Set", "Vacio:Set")
envolver(M.Nombres, "Buscar", "Nombres.Buscar")
local RT = RUN_TIMERS
RUN_TIMERS = function(n) local t0 = clock() RT(n) local dt = (clock()-t0)*1000*ESCALA local x = partes["RUN_TIMERS"] or {n=0,max=0} partes["RUN_TIMERS"]=x x.n=x.n+1 if dt > x.max then x.max = dt end end
for _, q in ipairs({ "lobo", "espada" }) do
  est.texto = q
  V.Filtrar()
  local n = 0
  while ((V.Buscando and V.Buscando()) or (V.Contando and V.Contando())) and n < 200 do RUN_TIMERS(1) n = n + 1 end
end
for k, x in pairs(partes) do print(string.format("PARTE %-22s veces %3d  la más larga %.1f ms del juego", k, x.n, x.max)) end

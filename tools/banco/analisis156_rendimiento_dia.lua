-- Análisis 1.5.6 (rendimiento): los tirones de un día de juego.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- Corre prueba_140_dia.lua (un día completo: guía, misiones, barco, recolectar, combate, mazmorra,
-- morir, bolsas, pesca, /reload...) y anota cada llamada de Alfa que pasa de 16 ms (un cuadro
-- entero a 60 fps), con su manejador y, para las de más de 40 ms, la pila de Alfa que la causó.
-- Los temporizadores del banco corren de una vez (RUN_TIMERS): una tarea por lotes sin reloj puede
-- verse más larga que en el juego; con BANCO_FIEL los presupuestos usan el reloj de verdad.
local LARGAS, PILAS = {}, {}
do
  local sumar0 = PERFIL_SUMAR
  PERFIL_SUMAR = function(clave, dt, m0)
    sumar0(clave, dt, m0)
    if clave == "reloj N.Reloj (todo)" or (clave:find("^OnEvent ") and clave:find("Base[/\\]Eventos%.lua:")) then return end
    if dt >= 0.016 then
      local x = LARGAS[clave] or { n = 0, max = 0, kb = 0 }
      LARGAS[clave] = x
      x.n = x.n + 1
      if dt > x.max then x.max = dt x.kb = m0 and (collectgarbage("count") - m0) or 0 end
    end
  end
end
-- Las funciones de los datos que arman los índices al revés de una vez: quién las llama en frío.
local AD = rawget(_G, "AlfaDatos")
local function espiarIndices()
  if not AD then return end
  for _, n in ipairs({ "Pnj", "ObjetoMundo", "DaMisiones", "RecibeMisiones", "Siguientes", "ObjetivosDeObjeto", "ObjetivosDePnj" }) do
    local f = AD[n]
    if type(f) == "function" and not PILAS["_" .. n] then
      PILAS["_" .. n] = true
      AD[n] = function(...)
        local frio = AD.Listo and AD.Listo() and AD.IndicesListos and not AD.IndicesListos()
        local t0 = PERFIL_RELOJ()
        local r = { f(...) }
        local dt = PERFIL_RELOJ() - t0
        if frio and dt > 0.02 then
          local pila = {}
          for nivel = 2, 12 do
            local i = debug.getinfo(nivel, "Sl")
            if not i then break end
            if (i.short_src or ""):find("Alfa") then pila[#pila + 1] = (i.short_src:gsub("^.-(Alfa[^/\\]*[/\\])", "%1")) .. ":" .. i.currentline end
          end
          PILAS[#PILAS + 1] = string.format("AD.%s en frío: %.0f ms <- %s", n, dt * 1000, table.concat(pila, " < "))
          AD[n] = f
        end
        return unpack(r)
      end
    end
  end
end
espiarIndices()
do
  -- (Aprende.lua cambia AD.Siguientes y compañía al conectarse: se espían otra vez después)
  local B = rawget(_G, "AlfaBase")
  if B and B.AlConectar then B.AlConectar(function() for k in pairs(PILAS) do if type(k) == "string" then PILAS[k] = nil end end espiarIndices() end) end
end
-- Lo que espera al fin de la pelea (N.FueraDeCombate) corre con N.Correr: cada cosa con su clave.
local COLA = {}
do
  local N = AlfaNucleo
  local correr0 = N and N.Correr
  if correr0 then
    N.Correr = function(fn, ...)
      local t0 = PERFIL_RELOJ()
      local r = { correr0(fn, ...) }
      local dt = PERFIL_RELOJ() - t0
      if dt >= 0.008 then COLA[#COLA + 1] = string.format("%.1f ms  %s", dt * 1000, PERFIL_CLAVE(fn)) end
      return unpack(r)
    end
  end
end
local f = assert(io.open("tools/banco/prueba_140_dia.lua", "rb"))
local codigo = f:read("*a")
f:close()
local ok, e = pcall(assert(loadstring(codigo, "@prueba_140_dia.lua")))
if not ok then print("(el día se cortó: " .. tostring(e):sub(1, 200) .. ")") end
local l = {}
for k, x in pairs(LARGAS) do l[#l + 1] = { k, x } end
table.sort(l, function(a, b) return a[2].max > b[2].max end)
print("== LLAMADAS DE 16 ms O MÁS EN EL DÍA (manejador, veces, la más larga)")
for i = 1, math.min(25, #l) do print(string.format("   LARGA x%-3d %6.1f ms %7.0f KB  %s", l[i][2].n, l[i][2].max * 1000, l[i][2].kb, l[i][1])) end
for _, p in ipairs(PILAS) do print("   " .. p) end
print("== N.Correr de 8 ms o más (lo que espera al fin de la pelea, tareas del reloj de Alfa)")
for i = 1, math.min(20, #COLA) do print("   CORRER " .. COLA[i]) end

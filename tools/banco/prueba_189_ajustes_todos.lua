-- Prueba de la 1.8.9 (batería): los ajustes de TODAS las páginas, de ida y vuelta.
--
-- Cada ajuste de cada página (los interruptores, los deslizadores y las listas que dan los módulos en `controles`, y los
-- interruptores de las páginas del motor) se cambia, se guarda, se recarga y se lee igual; «Restablecer todos» lo devuelve.
-- tools/prueba.py la corre en dos fases con lo guardado entre una y otra, como un /reload:
--   fase 1: cambia todo y lo lee al momento (que ningún cambio dé error de Lua);
--   fase 2 (tras recargar): todo sigue como se cambió; y «Restablecer todos» lo deja todo como de fábrica.
-- Lo que no es un ajuste de verdad (una tecla del juego, algo con get/set propios) se cuenta aparte y no se prueba aquí.
SNAPSHOTS = {}
BANCO_LETRA = 0.64
local FASE = os and os.getenv and os.getenv("BANCO_FASE") or "1"
local pasos = 0
local function step(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 700)) end
  end
end
local function T(n) RUN_TIMERS(n or 2) end

Alfa.Hidden = function() return false end
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
T(10)
local A, N = Alfa, AlfaNucleo
print("errores al entrar:", #ERRORS)
for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 400)) end
local O = A.UI and A.UI.Options

-- Lo que no se toca: se guarda aparte o no es un ajuste de la cuenta (O.GUARDAR_AL_RESTABLECER y compañía).
local NO_TOCAR = { ["nucleo.escalaVentanas"] = true, ["nucleo.estilo"] = true, ["nucleo.acento"] = true,
  ["nucleo.idioma"] = true, ["bienvenida.modo"] = true, ["nucleo.modo"] = true }

local function valorDeFabrica(k)
  local ok, v = pcall(function() return N.AjusteDeFabrica and N.AjusteDeFabrica(k) end)
  if ok and v ~= nil then return v end
  ok, v = pcall(A.GetDefault, k)
  if ok then return v end
end

-- Qué valor distinto del de fábrica se le pone a cada ajuste. nil = no se puede (se cuenta aparte).
local function otroValor(c, fabrica)
  local kind = c.kind
  if kind == "toggle" then
    if type(fabrica) ~= "boolean" then return nil end
    return not fabrica
  elseif kind == "slider" then
    local mn, mx = tonumber(c.min), tonumber(c.max)
    if not (mn and mx and type(fabrica) == "number") then return nil end
    return (fabrica ~= mn) and mn or mx
  elseif kind == "dropdown" then
    local ch = c.choices
    if type(ch) == "function" then local ok, r = pcall(ch) ch = ok and r or nil end
    if type(ch) ~= "table" then return nil end
    for _, o in ipairs(ch) do
      if o.value ~= nil and o.value ~= fabrica and type(o.value) == type(fabrica) then return o.value end
    end
  end
  return nil
end

-- La lista de lo que se prueba: { clave, otro, fabrica, de } (siempre en el mismo orden).
local function lista()
  local out, visto, aparte = {}, {}, 0
  local mods = {}
  for _, m in ipairs(N.modulos or {}) do mods[#mods + 1] = m end
  table.sort(mods, function(a, b) return tostring(a.id) < tostring(b.id) end)
  for _, m in ipairs(mods) do
    for _, c in ipairs(m.controles or {}) do
      local k = c.key
      if type(k) == "string" and not visto[k] and not NO_TOCAR[k] then
        visto[k] = true
        if c.get or c.set or c.kind == "button" then
          aparte = aparte + 1
        else
          local f = valorDeFabrica(k)
          local o = otroValor(c, f)
          if o ~= nil then out[#out + 1] = { k, o, f, m.id } else aparte = aparte + 1 end
        end
      end
    end
  end
  -- Las páginas del motor: sus claves que de fábrica son un sí o un no.
  local paginas = O and O.PaginasDeAjustes and O.PaginasDeAjustes() or {}
  table.sort(paginas)
  for _, pk in ipairs(paginas) do
    local est = O.Estructura(pk)
    local claves = {}
    for _, t in ipairs(est and est.tabs or {}) do for k in pairs(t.keys or {}) do claves[#claves + 1] = k end end
    table.sort(claves)
    for _, k in ipairs(claves) do
      if type(k) == "string" and not visto[k] and not NO_TOCAR[k] then
        visto[k] = true
        local f = valorDeFabrica(k)
        if type(f) == "boolean" then out[#out + 1] = { k, not f, f, pk } else aparte = aparte + 1 end
      end
    end
  end
  return out, aparte
end

local function leer(k) return N.Ajuste(k) end
local function igual(a, b)
  if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-6 end
  return a == b
end

if FASE == "1" then
  step("fase 1: cada ajuste de cada página se cambia y se lee igual", function()
    local L, aparte = lista()
    print("ajustes que se prueban: " .. #L .. " (y " .. aparte .. " que no son un valor suelto)")
    if #L < 150 then error("la lista trae solo " .. #L .. " ajustes (150 o más): ¿cambió cómo se dan los de las páginas?") end
    local mal = {}
    for _, x in ipairs(L) do
      local antes = #ERRORS
      local ok, e = pcall(N.PonerAjuste, x[1], x[2])
      if not ok then mal[#mal + 1] = x[1] .. ": " .. tostring(e):sub(1, 120) end
      if #ERRORS > antes then
        mal[#mal + 1] = x[1] .. " dio error: " .. tostring(ERRORS[#ERRORS]):sub(1, 160)
      elseif not igual(leer(x[1]), x[2]) then
        mal[#mal + 1] = x[1] .. " quedó en " .. tostring(leer(x[1])) .. " (puesto " .. tostring(x[2]) .. ")"
      end
    end
    T(3)
    if #mal > 0 then error(#mal .. " ajustes mal:\n  " .. table.concat(mal, "\n  ", 1, math.min(#mal, 25))) end
  end)
  print("FASE 1 lista: todos los ajustes cambiados")
else
  step("fase 2: tras recargar, todo sigue como se cambió", function()
    local L = lista()
    local mal = {}
    for _, x in ipairs(L) do
      if not igual(leer(x[1]), x[2]) then mal[#mal + 1] = x[1] .. " volvió como " .. tostring(leer(x[1])) .. " (se guardó " .. tostring(x[2]) .. ")" end
    end
    if #mal > 0 then error(#mal .. " ajustes no sobrevivieron:\n  " .. table.concat(mal, "\n  ", 1, math.min(#mal, 25))) end
  end)
  step("fase 2: «Restablecer todos» los devuelve", function()
    local L = lista()
    local n = O.RestablecerTodo()
    T(3)
    if not n then error("Restablecer todos no corrió (¿combate?)") end
    local mal = {}
    for _, x in ipairs(L) do
      if not igual(leer(x[1]), x[3]) then mal[#mal + 1] = x[1] .. " quedó en " .. tostring(leer(x[1])) .. " (de fábrica " .. tostring(x[3]) .. ", página " .. tostring(x[4]) .. ")" end
    end
    if #mal > 0 then error(#mal .. " ajustes no volvieron a fábrica:\n  " .. table.concat(mal, "\n  ", 1, math.min(#mal, 25))) end
  end)
  print("FASE 2 lista")
end

print("PRUEBA: ajustes de todas las páginas fase " .. FASE .. ", " .. pasos .. " pasos, " .. #ERRORS .. " errores")

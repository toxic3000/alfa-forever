-- Prueba de la 1.5.0 (C72): ~20 entregas de misiones medidas contra su referencia
-- (tools/banco/referencia/entregas.json, medida con tools/banco/medir_entregas.lua;
-- todo «por confirmar en el juego»). Falla si los datos de Alfa cambian quién da
-- o quién recibe una misión, si quien la recibe se movió más de 5 yardas, o si el
-- viaje de uno al otro (N.Viaje.Estimar) cambió más de un 25 % (y 10 s).
PRUEBA_AREA("1.5.0 entregas")
PRUEBA_ENTRAR()
MEDIR_SOLO_FUNCIONES = true
local f = loadfile and loadfile("tools/banco/medir_entregas.lua")
if f then f() end
local AD = AlfaDatos
local V = AlfaNucleo.Viaje

-- La referencia: un objeto por línea (números y textos sueltos).
local function leer()
  local h = io and io.open("tools/banco/referencia/entregas.json", "rb")
  if not h then return nil end
  local s = h:read("*a")
  h:close()
  local out = {}
  for linea in s:gmatch("[^\n]+") do
    if linea:find('"qid"', 1, true) then
      local e = {}
      for k, v in linea:gmatch('"(%w+)":%s*([^,}]+)') do
        local n = tonumber(v)
        if n then e[k] = n else e[k] = (v:gsub('^%s*"', ""):gsub('"%s*$', "")) end
      end
      out[#out + 1] = e
    end
  end
  return out
end

PASO("la referencia trae 20 entregas o más, cada una por confirmar en el juego", function()
  local r = leer()
  REVISA(r and #r >= 20, "la referencia no tiene 20 entregas: " .. tostring(r and #r))
  for _, e in ipairs(r or {}) do
    REVISA(e.confirmar == "por confirmar en el juego", "la entrega " .. tostring(e.qid) .. " no dice que está por confirmar")
  end
end)

PASO("las entregas medidas otra vez dicen lo mismo", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no se cargó Alfa_Datos")
  if V and V.Cargar then V.Cargar() end
  RUN_TIMERS(5)
  for _, ref in ipairs(leer() or {}) do
    local e = MEDIR_ENTREGA and MEDIR_ENTREGA(ref.qid)
    if not REVISA(e, "la misión " .. ref.qid .. " ya no tiene datos") then
    else
      REVISA(e.inicio == ref.inicio and e.fin == ref.fin, ref.qid .. ": quien la da o la recibe cambió: " .. tostring(e.inicio) .. " -> " .. tostring(e.fin))
      local mov = math.sqrt((e.wx - ref.wx) ^ 2 + (e.wy - ref.wy) ^ 2)
      REVISA(e.c == ref.c and mov <= 5, ref.qid .. ": quien la recibe se movió " .. string.format("%.0f", mov) .. " yardas")
      if ref.segundos and e.segundos then
        local dif = math.abs(e.segundos - ref.segundos)
        REVISA(dif <= math.max(10, ref.segundos * 0.25), ref.qid .. ": el viaje pasó de " .. ref.segundos .. " s a " .. e.segundos .. " s")
      end
    end
  end
end)

PRUEBA_FIN()

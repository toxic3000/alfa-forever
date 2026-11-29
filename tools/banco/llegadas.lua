-- Vuelca todos los ajustes de fábrica de Alfa (1.4.3, mejora 99): una línea
-- «AJUSTE ruta tipo» por valor. La corre tools/llegadas.py, que busca en qué
-- versión llegó cada uno y arma src/Alfa_Nucleo/Llegadas.lua.
local A = Alfa
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(5)
local defaults
-- 1.5.0: sin el motor, los valores de fábrica los da AlfaBase.Fabricas() (como prueba_147_fabrica).
local B = rawget(_G, "AlfaBase")
if type(B) == "table" and type(B.Fabricas) == "function" then defaults = B.Fabricas() end
for i = 1, 20 do
  if defaults or type(A) ~= "table" or type(A.GetDefault) ~= "function" then break end
  local n, v = debug.getupvalue(A.GetDefault, i)
  if not n then break end
  if n == "defaults" then defaults = v end
end
if type(defaults) ~= "table" then print("ERROR: sin tabla de ajustes de fábrica") return end
local n = 0
local function volcar(t, ruta, prof)
  if prof > 6 then return end
  for k, v in pairs(t) do
    if type(k) == "string" and k:match("^[%w_]+$") then
      local r = ruta and (ruta .. "." .. k) or k
      if type(v) == "table" then
        -- (una lista o un lugar {x, y}: un solo ajuste)
        if #v > 0 or next(v) == nil then
          print("AJUSTE " .. r .. " tabla") n = n + 1
        else
          volcar(v, r, prof + 1)
        end
      else
        print("AJUSTE " .. r .. " " .. type(v)) n = n + 1
      end
    end
  end
end
volcar(defaults, nil, 0)
print("AJUSTES: " .. n)

-- Prueba de la 1.7.9: el ícono de quien no puso su rol, y el orden cuando solo cambia un rol.
--
--   1. Sin rol: cazador, pícaro, mago y brujo llevan el de daño, tenue (es por su clase); las cinco que pueden hacer
--      dos cosas, nada. El tanque principal, el de tanque. Con rol puesto, manda el rol.
--   2. Por rol, si a alguien le cambian el rol, la banda se reacomoda; en pelea, al terminar y una sola vez.
--   3. Con otro orden, un cambio de rol no mueve nada.
PRUEBA_AREA("1.7.9 banda: roles")
dofile("tools/banco/banda179.lua")
local R = B179
R.Entrar()
local N, Cu = AlfaNucleo, R.Cu
local CLASES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local PEGAN = { HUNTER = true, ROGUE = true, MAGE = true, WARLOCK = true }
local function cuerpo(nombre) for _, x in ipairs(R.Visibles()) do if x.nombre == nombre then return x.b.cuerpo, x.b end end end
local function lista(extra)
  local t = {}
  for i, c in ipairs(CLASES) do t[i] = { c, c, grupo = math.ceil(i / 5) } for k, v in pairs(extra and extra[c] or {}) do t[i][k] = v end end
  return t
end

PASO("sin rol puesto: solo las cuatro clases seguras, y tenue", function()
  R.Banda(lista())
  for _, c in ipairs(CLASES) do
    local cu, b = cuerpo(c)
    REVISA(cu.rol:IsShown() == (PEGAN[c] or false), c .. (PEGAN[c] and " no lleva ícono" or " lleva un ícono inventado"))
    if PEGAN[c] then
      REVISA(cu.rol:GetAlpha() < 0.8, c .. ": su ícono no va tenue")
      local dicho
      local real = GameTooltip.AddLine
      GameTooltip.AddLine = function(self, t, ...) if t == "Daño (por su clase)" then dicho = true end return real(self, t, ...) end
      FIRE(b, "OnEnter")
      GameTooltip.AddLine = real
      FIRE(b, "OnLeave")
      REVISA(dicho, c .. ": al pasar el ratón no dice que es por su clase")
    end
  end
end)

PASO("el tanque principal y el rol puesto mandan", function()
  R.Banda(lista({ WARRIOR = { mt = true }, MAGE = { rol = "HEALER" }, HUNTER = { mt = true } }))
  REVISA(cuerpo("WARRIOR").rol:IsShown() and cuerpo("WARRIOR").rol:GetAlpha() == 1, "el tanque principal no lleva su ícono entero")
  REVISA(cuerpo("HUNTER").rol:GetAlpha() == 1, "un cazador de tanque principal sale como daño")
  REVISA(cuerpo("MAGE").rol:GetAlpha() == 1, "con su rol puesto, sale tenue")
  -- Solo, nada: no hay con quién distinguirse.
  N.Set("curacion", "solo", true)
  R.Banda(nil)
  N.Set("curacion", "solo", false)
end)

PASO("le cambian el rol: la banda se reacomoda", function()
  R.Banda(R.Gente(16))
  Cu.Tamanos.PonerAcomodo("rol")
  TIEMPO(1)
  REVISA(R.Leidos()[1] == "Lobo09", "de entrada no va primero el tanque: " .. tostring(R.Leidos()[1]))
  R.B.miembros[4].rol = "TANK"
  FIRE_EVENT("PLAYER_ROLES_ASSIGNED")
  TIEMPO(1)
  REVISA(R.Leidos()[1] == "Lobo04", "el tanque nuevo no pasó adelante: " .. tostring(R.Leidos()[1]))
  REVISA(not R.Encimados(), tostring(R.Encimados()))
end)

PASO("en pelea, al terminar y una vez", function()
  R.pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local antes = R.vueltas
  R.B.miembros[4].rol = "DAMAGER"
  for _ = 1, 5 do FIRE_EVENT("PLAYER_ROLES_ASSIGNED") end
  TIEMPO(1)
  REVISA(R.vueltas == antes, "en pelea tocó la cabecera")
  R.pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(1)
  REVISA(R.vueltas == antes + 1, "al terminar se rehízo " .. (R.vueltas - antes) .. " veces")
  REVISA(R.Leidos()[1] == "Lobo09", "al terminar no se reacomodó: " .. tostring(R.Leidos()[1]))
end)

PASO("con otro orden, un rol no mueve nada", function()
  Cu.Tamanos.PonerAcomodo("grupos")
  TIEMPO(1)
  local antes = R.vueltas
  FIRE_EVENT("PLAYER_ROLES_ASSIGNED")
  TIEMPO(1)
  REVISA(R.vueltas == antes, "se rehízo sin falta")
end)

PRUEBA_FIN()

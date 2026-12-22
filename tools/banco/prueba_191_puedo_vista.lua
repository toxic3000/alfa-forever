-- Prueba de la 1.8.2 (mejora 11): «¿Puedo con esto?».
--
-- Toxic (guerrero 38, solo) cayó 3,7 veces por hora en sus días malos; muchas, por jalar a uno y que llegaran tres.
-- Al apuntar a un enemigo FUERA de pelea, UNA línea en su cuadro: «Cerca de él: 3 (nivel 36-38) · peligroso» (rojo
-- si la suma pasa de lo que aguanta; gris si no) o «Va solo» (gris). Nunca dice «fácil». El juego no da la posición de
-- un enemigo: «cerca» es la cercanía EN PANTALLA de las placas de nombre de enemigos (así lo dice la línea). Dentro de
-- una instancia los niveles y estados pueden llegar en secreto: ese enemigo no se cuenta. Con el código de antes no
-- hay línea: falla.
--   E1  solo: «Va solo», gris. Tres cerca: peligroso, en rojo, con el rango de sus niveles
--   E2  uno de tu nivel cerca: sin «peligroso»; en grupo, tres tampoco; un élite o una calavera sí pesan
--   E3  en pelea, apagado, un amigo, sin placa del objetivo o cuadro de otro: nada
--   E4  en secreto no se compara ni se cuenta (y se anota)
PRUEBA_AREA("1.9.1 puedo a la vista")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Combate")
local Pc = M.PuedoCon

local yo = 37
local grupo = 1
local combate = false
-- Enemigos: unidad -> { nivel, clase, x, y, secretoNivel, secretoAtaca }. Las posiciones, en unidades de UIParent.
local E = {}
local objetivoEs = "nameplate1"
local H = UIParent:GetHeight()
local function ficha(u) if u == "target" then return E[objetivoEs] end return E[u] end
UnitExists = function(u) return u == "player" or ficha(u) ~= nil end
UnitCanAttack = function(a, u)
  local e = ficha(u)
  if not e then return false end
  if e.secretoAtaca then return SECRETO(true) end
  return not e.amigo
end
UnitIsDead = function(u) local e = ficha(u) return e and e.muerto or false end
UnitIsPlayer = function(u) return false end
UnitLevel = function(u)
  if u == "player" then return yo end
  local e = ficha(u)
  if not e then return nil end
  if e.secretoNivel then return SECRETO(e.nivel) end
  return e.nivel
end
UnitClassification = function(u) local e = ficha(u) return e and e.clase or "normal" end
UnitIsUnit = function(a, b)
  if a == b then return true end
  local ua = a == "target" and objetivoEs or a
  local ub = b == "target" and objetivoEs or b
  return ua == ub
end
UnitGUID = function(u) return "Creature-0-1-0-0-1-" .. tostring(u == "target" and objetivoEs or u) end
UnitAffectingCombat = function(u) return combate and u == "player" end
InCombatLockdown = function() return combate end
IsInGroup = function() return grupo > 1 end
GetNumGroupMembers = function() return grupo end
local placas = {}
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlateForUnit = function(u)
  local clave = u == "target" and objetivoEs or u
  local e = E[clave]
  if not e or e.sinPlaca then return nil end
  local p = placas[clave]
  if not p then
    p = { IsVisible = function() return true end, GetEffectiveScale = function() return UIParent:GetEffectiveScale() end }
    placas[clave] = p
  end
  p.GetCenter = function() return e.x, e.y end
  return p
end

local function limpiar() for k in pairs(E) do E[k] = nil end placas = {} end
local function enemigo(u, nivel, dx, dy, op)
  E[u] = { nivel = nivel, x = 600 + dx * H, y = 400 + dy * H, clase = op and op.clase, secretoNivel = op and op.secretoNivel,
    secretoAtaca = op and op.secretoAtaca, amigo = op and op.amigo, sinPlaca = op and op.sinPlaca }
end
local function globo()
  local g = { lineas = {}, colores = {} }
  g.AddLine = function(self, t, r, gg, b) self.lineas[#self.lineas + 1] = tostring(t) self.colores[#self.colores + 1] = { r, gg, b } end
  g.AddDoubleLine = function(self, a, b) self.lineas[#self.lineas + 1] = tostring(a) .. " | " .. tostring(b) end
  return g
end
local function ver(unidad)
  Pc.Olvidar()
  local g = globo()
  Pc.AlGlobo(g, unidad or "target")
  return g.lineas, g.colores
end
local function color(tono) local r, g, b = K.Color(tono) return r, g, b end
local function igual(c, tono)
  local r, g, b = color(tono)
  return c and math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01
end

PASO("E1: solo, «Va solo» en gris; con tres cerca, peligroso, en rojo y con el rango de sus niveles", function()
  REVISA(Pc and Pc.Contar and Pc.AlGlobo, "no existe M.PuedoCon (¿Puedo con esto?)")
  if not (Pc and Pc.AlGlobo) then return end
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.60, 0.1) -- (lejos en pantalla)
  local l, c = ver()
  REVISA(#l == 1 and l[1] == "Va solo", "no dice «Va solo»: " .. tostring(l[1]))
  REVISA(igual(c[1], "textoTenue"), "«Va solo» no va en gris")
  enemigo("nameplate3", 36, 0.05, 0.02)
  enemigo("nameplate4", 38, -0.06, 0.03)
  enemigo("nameplate5", 37, 0.02, -0.07)
  l, c = ver()
  print("   " .. tostring(l[1]))
  REVISA(#l == 1 and l[1] == "Cerca de él: 3 (nivel 36-38) · peligroso", "dice otra cosa: " .. tostring(l[1]))
  REVISA(igual(c[1], "peligro"), "no va en rojo")
  REVISA(not tostring(l[1]):lower():find("fácil", 1, true), "dice «fácil»")
end)

PASO("E2: uno de tu nivel no es peligroso; en grupo tres tampoco; un élite o una calavera sí", function()
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.05, 0.02)
  local l, c = ver()
  REVISA(l[1] == "Cerca de él: 1 (nivel 37)", "uno de tu nivel dice: " .. tostring(l[1]))
  REVISA(igual(c[1], "textoTenue"), "uno de tu nivel va en rojo")
  enemigo("nameplate3", 37, -0.05, 0.02)
  enemigo("nameplate4", 37, 0.03, -0.04)
  grupo = 5
  l = ver()
  REVISA(l[1] == "Cerca de él: 3 (nivel 37)", "en grupo de 5 tres iguales dicen: " .. tostring(l[1]))
  grupo = 1
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.05, 0.02, { clase = "elite" })
  l = ver()
  REVISA(l[1] and l[1]:find("peligroso", 1, true) and l[1]:find("con élite", 1, true), "un élite cerca no pesa: " .. tostring(l[1]))
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", -1, 0.05, 0.02) -- calavera (??)
  l = ver()
  REVISA(l[1] and l[1]:find("peligroso", 1, true), "una calavera cerca no pesa: " .. tostring(l[1]))
  REVISA(l[1] and not l[1]:find("nivel", 1, true), "con calavera inventa un nivel: " .. tostring(l[1]))
end)

PASO("E3: en pelea, apagado, un amigo, sin placa o el cuadro de otro: nada", function()
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.05, 0.02)
  combate = true
  REVISA(#ver() == 0, "sale en pelea")
  combate = false
  M.SetOpt("puedoCon", false)
  REVISA(#ver() == 0, "sale con el ajuste apagado")
  M.SetOpt("puedoCon", true)
  REVISA(#ver() == 1, "no vuelve al prender el ajuste")
  limpiar()
  enemigo("nameplate1", 37, 0, 0, { amigo = true })
  REVISA(#ver() == 0, "sale con un amigo apuntado")
  limpiar()
  enemigo("nameplate1", 37, 0, 0, { sinPlaca = true })
  enemigo("nameplate2", 37, 0.05, 0.02)
  -- (1.9.1, 6: sin poder medir la placa dice lo que ve, nunca «cerca» ni «peligroso»)
  local lv = tostring(ver()[1])
  REVISA(not lv:find("Cerca", 1, true) and not lv:find("peligroso", 1, true), "inventa algo sin la placa del objetivo: " .. lv)
  local s = N.DatosPersonaje(M.ID).puedoCon
  REVISA(s and s.sinPlaca >= 1, "no anota que faltó la placa")
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.05, 0.02)
  REVISA(#ver("mouseover") == 0, "sale en el cuadro de otro (no el objetivo)")
end)

PASO("E4: en secreto no se compara ni se cuenta (y se anota)", function()
  limpiar()
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 37, 0.05, 0.02, { secretoNivel = true })
  enemigo("nameplate3", 37, -0.05, 0.02, { secretoAtaca = true })
  local l = ver()
  -- el de nivel secreto cuenta (pesa como uno de tu nivel) pero sin nivel; el de estado secreto no se cuenta
  REVISA(l[1] == "Cerca de él: 1", "con secretos dice: " .. tostring(l[1]))
  local s = N.DatosPersonaje(M.ID).puedoCon
  REVISA(s and s.secretos >= 1, "no anota lo que llegó en secreto")
  REVISA(rawget(_G, "BLOQUEOS_BANCO") == nil or #BLOQUEOS_BANCO == 0, "el juego bloquearía algo")
end)

PASO("el orden del cuadro y el ratón", function()
  local B = AlfaBase or {}
  local primero = B.ORDEN_GLOBO and B.ORDEN_GLOBO[1]
  REVISA(primero == "Alfa_Combate:puedo", "la línea no va primero entre las de Alfa en el cuadro: " .. tostring(primero))
  TIEMPO(5) RATON_LIMPIO("al final")
end)


PASO("1.9.1 (6): el juego no deja medir la placa: cuenta los hostiles a la vista y no dice «peligroso»", function()
  combate, grupo = false, 1
  limpiar()
  local neutral = {}
  UnitReaction = function(u) return neutral[u] and 4 or 2 end
  enemigo("nameplate1", 37, 0, 0)
  enemigo("nameplate2", 38, 0.05, 0)
  enemigo("nameplate3", 36, 0.06, 0)
  enemigo("nameplate4", 37, 0.07, 0)
  neutral.nameplate4 = true
  C_NamePlate.GetNamePlateForUnit = function() return { IsVisible = function() return true end, GetCenter = function() return nil end } end
  local l = ver()
  REVISA(l[1] and l[1]:find("Otros a la vista: 2", 1, true), "la línea: " .. tostring(l[1]))
  REVISA(not tostring(l[1]):find("peligroso", 1, true), "afirma un peligro que no puede medir")
  E.nameplate2, E.nameplate3 = nil, nil
  l = ver()
  REVISA(l[1] == "No veo a otros enemigos", "sin otros hostiles: " .. tostring(l[1]))
end)

PRUEBA_FIN()

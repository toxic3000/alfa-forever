-- Prueba de la 1.8.2 (mejora 39): las mejoras de equipo que sí ayudan, y por qué no salió una.
--
-- Toxic (guerrero 38 de armas, solo, con un arma de dos manos y malla) recibió 6 piezas y ninguna se le ofreció: 4
-- «peor» y 2 «no es para tu clase o aún no sabes usarla». El registro solo decía «peor», sin decir por qué. Aquí se
-- rehacen esas piezas (lo de su juego: unas botas de tela gris, dos escudos, una daga gris, una maza de dos manos que no
-- sabe usar, una máscara solo para otra clase y unos guantes de tela) y se revisa:
--   1. que el juicio no castigue de más (unos guantes de tela con fuerza ganan a unos de malla sin nada);
--   2. que cada «peor» diga por qué, en el registro y en la línea del globo («-3 Fuerza», «quitas tu arma de dos
--      manos»), y los «no puedes», su motivo (la habilidad, la clase).
-- Con el código de antes no hay N.Equipo.PorQue ni motivo en el registro: falla.
PRUEBA_AREA("1.8.2 por qué no te conviene")
dofile("tools/banco/equipo177.lua")
-- Los nombres de las estadísticas son del juego (sus GlobalStrings, en tu idioma).
ITEM_MOD_STRENGTH_SHORT, ITEM_MOD_STAMINA_SHORT, ITEM_MOD_SPIRIT_SHORT = "Fuerza", "Aguante", "Espíritu"
ITEM_MOD_AGILITY_SHORT, ITEM_MOD_INTELLECT_SHORT = "Agilidad", "Intelecto"
RESISTANCE0_NAME, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "Armadura", "Daño por segundo"
Q177.Nivel(38)
Q177.PoderAtaque(400)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo
local Mj = NS_OF("Alfa_Comodidades").Mejoras

-- Las habilidades de armas que sabe (sin Mazas de dos manos, 160).
local SABE = { [44] = true, [172] = true, [43] = true, [55] = true, [54] = true, [173] = true, [176] = true, [45] = true, [46] = true, [226] = true, [136] = true, [229] = true, [473] = true }
local skill = C_SkillInfo.GetSkillLineInfoByID
C_SkillInfo.GetSkillLineInfoByID = function(id)
  if SABE[id] then return { rank = 150, maxRank = 190, isHeader = false, name = "L" .. id } end
  if id == 160 then return { rank = 0, maxRank = 0, isHeader = false, name = "L160" } end
  return skill and skill(id)
end
-- La máscara de los Defias es solo para pícaros (el juego lo dice al preguntarle).
local CP = rawget(_G, "C_PlayerInfo") or {}
C_PlayerInfo = CP
local puede = CP.CanUseItem
CP.CanUseItem = function(id, ...) if id == 7997 then return false end if puede then return puede(id, ...) end return true end

-- Lo que lleva puesto: un mandoble (DPS 25, +8 fuerza), botas de malla (+3 fuerza) y guantes de malla sin nada.
Q177.Objeto(97801, "INVTYPE_2HWEAPON", 2, 8, 30, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 25, ITEM_MOD_STRENGTH_SHORT = 8 }, 3300)
Q177.Objeto(97802, "INVTYPE_FEET", 4, 3, 30, { RESISTANCE0_NAME = 110, ITEM_MOD_STRENGTH_SHORT = 3 })
Q177.Objeto(97803, "INVTYPE_HAND", 4, 3, 30, { RESISTANCE0_NAME = 100 })
-- Lo que le llegó (con los ids de su juego).
Q177.Objeto(1772, "INVTYPE_FEET", 4, 1, 10, { RESISTANCE0_NAME = 20 })                                     -- botas de tela gris
Q177.Objeto(7465, "INVTYPE_SHIELD", 4, 6, 34, { RESISTANCE0_NAME = 900, ITEM_MOD_STAMINA_SHORT = 6 })        -- escudo
Q177.Objeto(6828, "INVTYPE_SHIELD", 4, 6, 30, { RESISTANCE0_NAME = 700, ITEM_MOD_STAMINA_SHORT = 4, ITEM_MOD_SPIRIT_SHORT = 7 }) -- rodela
Q177.Objeto(3786, "INVTYPE_WEAPON", 2, 15, 15, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 8 }, 1800)             -- daga gris
Q177.Objeto(3782, "INVTYPE_2HWEAPON", 2, 5, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15 }, 3500)           -- maza de dos manos
Q177.Objeto(7997, "INVTYPE_HEAD", 4, 2, 15, { RESISTANCE0_NAME = 60, ITEM_MOD_AGILITY_SHORT = 3 })          -- máscara de pícaro
Q177.Objeto(7433, "INVTYPE_HAND", 4, 1, 30, { RESISTANCE0_NAME = 30, ITEM_MOD_INTELLECT_SHORT = 5, ITEM_MOD_SPIRIT_SHORT = 5 }) -- guantes de tela del búho
Q177.Objeto(97804, "INVTYPE_HAND", 4, 1, 30, { RESISTANCE0_NAME = 30, ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 4 }) -- guantes de tela del oso
Q177.Poner(16, 97801)
Q177.Poner(8, 97802)
Q177.Poner(10, 97803)
N.PonerAjuste("gear.spec.WARRIOR", "auto")
N.PonerAjuste("qol.wearOffer", true)
Q177.Reiniciar()

local function registro() local d = N.DatosPersonaje("builds") return d and d.decisionEquipo end
local function de(id)
  local r = registro()
  for _, x in ipairs(r and r.l or {}) do if x.id == id then return x end end
  return nil
end
local function llega(ids)
  Q177.Bolsa(ids)
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(3)
end
local function globo(id)
  local izq, der = Mj.Linea(Q177.Enlace(id))
  return der
end

PASO("el juicio no castiga de más: la tela con fuerza gana a la malla sin nada", function()
  REVISA(E.Rama() == "arms", "la rama no es armas: " .. tostring(E.Rama()))
  local si, _, pct = E.EsMejora(Q177.Enlace(97804))
  REVISA(si, "unos guantes de tela con +4 fuerza y +4 aguante no le ganan a unos de malla sin nada (" .. tostring(pct) .. " %)")
  local r = E.Comparar(Q177.Enlace(7433))
  REVISA(r and r.delta and r.delta < 0, "unos guantes de intelecto y espíritu salen como mejora para un guerrero")
end)

PASO("cada pieza peor dice por qué (en el registro y en el globo)", function()
  REVISA(type(E.PorQue) == "function", "N.Equipo no sabe decir por qué una pieza no te conviene (falta N.Equipo.PorQue)")
  if type(E.PorQue) ~= "function" then return end
  llega({ 1772, 7465, 6828, 3786, 3782, 7997, 7433 })
  TIEMPO(1)
  local esperado = {
    [1772] = { "peor", "-3 Fuerza" },
    [7465] = { "peor", "quitas tu arma de dos manos" },
    [6828] = { "peor", "quitas tu arma de dos manos" },
    [3786] = { "peor", "quitas tu arma de dos manos" },
    [3782] = { "nopuedes", "te falta entrenar esa arma" },
    [7997] = { "nopuedes", "no es para tu clase" },
    [7433] = { "peor", "-70 Armadura" },
  }
  for id, e in pairs(esperado) do
    local x = de(id)
    REVISA(x and x.q == e[1], id .. ": la decisión no es «" .. e[1] .. "»: " .. tostring(x and x.q))
    REVISA(x and x.p ~= nil, id .. ": la decisión «" .. tostring(x and x.q) .. "» no guarda por qué")
    local t = E.PorQue(Q177.Enlace(id))
    REVISA(t == e[2], id .. ": dice «" .. tostring(t) .. "» y debía decir «" .. e[2] .. "»")
    local g = globo(id)
    REVISA(g and g:find(e[2], 1, true), id .. ": el globo no lo dice: «" .. tostring(g) .. "»")
    print(("   %d  %s: %s  ·  globo: %s"):format(id, tostring(x and x.q), tostring(t), tostring(g)))
  end
end)

PASO("lo guardado es corto y no depende del idioma", function()
  local x = de(1772)
  REVISA(x and x.p == "str:-3", "las botas guardan «" .. tostring(x and x.p) .. "» (debía ser «str:-3»)")
  x = de(7465)
  REVISA(x and x.p == "2m", "el escudo guarda «" .. tostring(x and x.p) .. "» (debía ser «2m»)")
  x = de(3782)
  REVISA(x and x.p == "skill", "la maza guarda «" .. tostring(x and x.p) .. "» (debía ser «skill»)")
end)

PASO("una mejora no lleva motivo, y la que pide nivel dice desde cuál", function()
  if type(E.PorQue) ~= "function" then return end
  REVISA(E.PorQue(Q177.Enlace(97804)) == nil, "una mejora dice que no conviene: " .. tostring(E.PorQue(Q177.Enlace(97804))))
  Q177.Objeto(97805, "INVTYPE_HAND", 4, 3, 41, { RESISTANCE0_NAME = 150, ITEM_MOD_STRENGTH_SHORT = 9 })
  Q177.Reiniciar()
  REVISA(E.PorQueNo(Q177.Enlace(97805)) == "nivel", "la que pide el 41 no dice «nivel»")
  REVISA(E.PorQue(Q177.Enlace(97805)) == "desde el nivel 41", "la que pide el 41 dice: " .. tostring(E.PorQue(Q177.Enlace(97805))))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

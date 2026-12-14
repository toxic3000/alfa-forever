-- Prueba de la 1.7.7 (talentos, 25, 26 y 27): tu arma, tu plan y tu habilidad.
--
--   25: con un plan de Armas (dos manos) y un arma de una mano con escudo, Talentos lo dice y, al cambiar de
--       arma, un aviso tranquilo (uno al día por combinación). Nada con «Tanque», nada con la caña en la mano.
--   26: la línea de una oferta de equipo dice «no es la de tu plan» (AlfaBuilds.LineaArma).
--   27: el aviso de habilidad baja mira la otra mano y la de distancia, no solo la mano; y la línea de una
--       oferta dice «fallarás más hasta subirla (Mazas 40/185)».
PRUEBA_AREA("1.7.7 talentos: tu arma y tu plan")
JUGADOR({ clase = "WARRIOR", nivel = 37 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")

local ESPADA2, ESPADA1, MAZA1, ESCUDO, CANA, ARCO = 9001, 9002, 9003, 9004, 9005, 9006
-- id -> equipLoc, clase, subclase
local FORMA = {
  [ESPADA2] = { "INVTYPE_2HWEAPON", 2, 8 }, [ESPADA1] = { "INVTYPE_WEAPON", 2, 7 }, [MAZA1] = { "INVTYPE_WEAPON", 2, 4 },
  [ESCUDO] = { "INVTYPE_SHIELD", 4, 6 }, [CANA] = { "INVTYPE_2HWEAPON", 2, 20 }, [ARCO] = { "INVTYPE_RANGED", 2, 2 },
}
local puesto = {}
local habilidad = { { 43, "Espadas", 180, 185 }, { 55, "Espadas de dos manos", 180, 185 }, { 54, "Mazas", 40, 185 }, { 45, "Arcos", 30, 185 } }

local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function hay(trozo)
  for _, o in ipairs(avisos) do
    if ((o.titulo or "") .. " " .. (o.texto or "")):find(trozo, 1, true) then return o end
  end
end
local function limpiar() for k in pairs(avisos) do avisos[k] = nil end end

local function conArmas(fn)
  local info = function(x)
    local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
    local f = FORMA[id]
    if not f then return nil end
    return id, "Arma", "x", f[1], 134400, f[2], f[3]
  end
  local CI = setmetatable({ GetItemInfoInstant = info }, { __index = C_Item })
  local SI = setmetatable({
    GetNumSkillLines = function() return #habilidad end,
    GetSkillLineInfo = function(i) local h = habilidad[i] return h and { skillID = h[1], skillName = h[2], rank = h[3], maxRank = h[4] } end,
  }, { __index = C_SkillInfo })
  CON(_G, { C_Item = CI, GetItemInfoInstant = info, C_SkillInfo = SI,
    GetInventoryItemID = function(u, r) return puesto[r] end }, fn)
end

local function equipar(r, id)
  puesto[r] = id
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", r, id == nil)
end

PASO("25: plan de dos manos con escudo en la mano: Talentos lo dice y avisa una vez", function()
  REVISA(M.ArmaPlan and M.LlevasArmas, "falta M.ArmaPlan / M.LlevasArmas (Builds.lua)") if not M.ArmaPlan then return end
  local b
  for _, x in ipairs(M.Builds()) do if x.armas == "2h" and x.objetivo == "solo" then b = x break end end
  REVISA(b, "no hay un plan de guerrero de dos manos para subir") if not b then return end
  M.UsarBuild(b.id)
  conArmas(function()
    puesto = { [16] = ESPADA2 }
    REVISA(M.LlevasArmas() == "2h" and M.ArmaPlan(b) == nil, "con la de dos manos dice que no va con el plan")
    limpiar()
    equipar(16, ESPADA1) equipar(17, ESCUDO)
    TIEMPO(4)
    local a = M.ArmaPlan(b)
    REVISA(a and a.llevas == "escudo" and (a.texto or ""):find("arma y escudo", 1, true), "no dice que llevas arma y escudo con un plan de dos manos")
    local o = hay("Tu arma y tu plan no van juntos")
    REVISA(o and o.detalle == true, "no avisó al cambiar de arma (o el aviso no es de los tranquilos)")
    REVISA(o and o.accion and o.accion.texto == "Buscar mi arma", "el aviso no trae «Buscar mi arma»")
    -- otra vez la misma combinación el mismo día: nada
    limpiar()
    equipar(16, ESPADA2) equipar(17, nil)
    TIEMPO(4)
    equipar(16, ESPADA1) equipar(17, ESCUDO)
    TIEMPO(4)
    REVISA(not hay("Tu arma y tu plan no van juntos"), "avisó dos veces el mismo día por lo mismo")
    -- con la caña de pescar en la mano, nada
    puesto = { [16] = CANA }
    REVISA(M.LlevasArmas() == nil and M.ArmaPlan(b) == nil, "con la caña de pescar dice que tu arma no va con el plan")
  end)
end)

PASO("25: con objetivo «Tanque» no se dice nada", function()
  local t
  for _, x in ipairs(M.Builds()) do if x.objetivo == "tanque" then t = x break end end
  if not t then return end
  conArmas(function()
    puesto = { [16] = ESPADA2 }
    REVISA(M.ArmaPlan(t) == nil, "con «Tanque» dice que tu arma no va con el plan")
  end)
end)

PASO("26: la línea de una oferta: «no es la de tu plan»", function()
  REVISA(AlfaBuilds.LineaArma, "falta AlfaBuilds.LineaArma") if not AlfaBuilds.LineaArma then return end
  conArmas(function()
    puesto = { [16] = ESPADA2 }
    local t = AlfaBuilds.LineaArma(ESPADA1) or ""
    REVISA(t:find("no es la de tu plan", 1, true), "una de una mano con plan de dos manos no dice «no es la de tu plan»: " .. t)
    REVISA(AlfaBuilds.LineaArma(ESPADA2) == nil, "una de dos manos con plan de dos manos dice algo: " .. tostring(AlfaBuilds.LineaArma(ESPADA2)))
  end)
end)

PASO("27: la oferta de una maza con Mazas baja: «fallarás más hasta subirla»", function()
  conArmas(function()
    puesto = { [16] = ESPADA2 }
    local a = AlfaArmas.OfertaBaja and AlfaArmas.OfertaBaja(MAZA1)
    REVISA(a and a.r == 40, "no ve que Mazas está baja para la maza que te ofrecen")
    local t = AlfaBuilds.LineaArma(MAZA1) or ""
    REVISA(t:find("fallarás más hasta subirla (Mazas 40/185)", 1, true), "la línea no dice la habilidad baja: " .. t)
  end)
end)

PASO("27: la otra mano y la de distancia también avisan su habilidad baja", function()
  REVISA(AlfaArmas.EnRanura, "falta AlfaArmas.EnRanura") if not AlfaArmas.EnRanura then return end
  conArmas(function()
    puesto = { [16] = ESPADA1 }
    local d = N.DatosPersonaje("inicio")
    d.armasAvisadas = {}
    limpiar()
    equipar(18, ARCO)
    TIEMPO(3)
    REVISA(hay("Arcos 30/185"), "al ponerte un arco con Arcos baja no avisó")
    limpiar()
    equipar(17, MAZA1)
    TIEMPO(3)
    REVISA(hay("Mazas 40/185"), "al ponerte una maza en la otra mano con Mazas baja no avisó")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso = avisoReal
PRUEBA_FIN()

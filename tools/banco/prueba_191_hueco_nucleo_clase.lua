-- Prueba de la 1.9.1 (huecos): las tarjetas «Para tu clase» de «Cómo voy» con cada clase, y el cuadro de la barra de experiencia.
--   El banco casi siempre es un guerrero: venenos, munición, mascota, tótems, agua, fragmentos, demonio, sello, forma y
--   arma encantada no los leía ninguna escena. Aquí se abre «Cómo voy» con cada clase y se lee lo que la tarjeta dice.
PRUEBA_AREA("1.9.1 hueco clase")
PRUEBA_ENTRAR()
local N, O = AlfaNucleo, Alfa.UI.Options
local In = NS_OF("Alfa_Inicio")
local P, S = In.Pagina, In.Sesion
N.Set("inicio", "diaTodo", true) -- («Ver» en «Cómo voy»: la página completa)

-- Lo que el juego dice en cada momento.
local E = { sabe = {}, aura = {}, tiene = {}, puesto = {} }
local clase, nivel = "ROGUE", 30
UnitClass = function() return clase, clase, 1 end
UnitLevel = function() return nivel end
UnitExists = function(u) return u ~= "pet" or E.mascota ~= nil end
local nombreDe = UnitName
UnitName = function(u, ...) if u == "pet" then return E.mascota end return nombreDe(u, ...) end
UnitCreatureFamily = function() return E.familia end
C_PetInfo = { GetPetHappiness = function() return E.feliz end }
INVSLOT_AMMO = 0 -- (como el juego)
UnitUsesAmmo = function() return E.usaMunicion ~= false end
GetInventoryItemID = function(_, r) return E.puesto[r] end
GetTotemInfo = function(i) local t = (E.totems or {})[i] return t ~= nil, t end
C_Item.GetWeaponEnchantInfo = nil
GetWeaponEnchantInfo = function() return E.mh ~= nil, E.mh, 0, 0, E.oh ~= nil, E.oh, 0, 0 end
C_UnitAuras.GetPlayerAuraBySpellID = function(id) return E.aura[id] end
C_UnitAuras.GetAuraDataBySpellName = function() return nil end
N.Cliente.ConoceHechizo = function(id) return E.sabe[id] == true end
N.Cliente.HechizoDelJugador = function(id) return E.sabe[id] == true end
N.Cliente.CuantosObjetos = function(id) return E.tiene[id] or 0 end
N.Equipo.Rama = function() return E.rama or "arms", E.rama or "Armas", "talentos" end

local function limpio(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local function letras(f, out)
  out = out or {}
  if not f:IsVisible() then return out end
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsVisible() and r:GetText() and r:GetText() ~= "" then out[#out + 1] = limpio(r:GetText()) end
  end
  for _, h in ipairs({ f:GetChildren() }) do letras(h, out) end
  return out
end
-- «Cómo voy» como la ve esta clase: todo lo que se lee en «Para tu clase».
local function pagina(c, estado)
  clase = c
  E = estado
  for _, k in ipairs({ "sabe", "aura", "tiene", "puesto" }) do E[k] = E[k] or {} end
  In.Clase.Sucio()
  N.Abrir("dia") TIEMPO(3)
  P.Relayout() TIEMPO(2)
  return table.concat(letras(P.clase), " | ")
end
local function dice(t, ...)
  for _, x in ipairs({ ... }) do REVISA(t:find(x, 1, true), "no dice «" .. x .. "»: " .. t) end
end

PASO("pícaro: venenos en ninguna, una y las dos armas", function()
  local t = pagina("ROGUE", { puesto = { [16] = 1, [17] = 2 } })
  dice(t, "Venenos", "Sin veneno")
  t = pagina("ROGUE", { puesto = { [16] = 1, [17] = 2 }, mh = 1500000 })
  dice(t, "Falta en un arma", "Principal: 25 min", "Secundaria: —")
  t = pagina("ROGUE", { puesto = { [16] = 1, [17] = 2 }, mh = 1500000, oh = 1200000 })
  dice(t, "En las dos armas", "Secundaria: 20 min")
  t = pagina("ROGUE", { puesto = { [16] = 1 }, mh = 1500000 })
  dice(t, "En tu arma")
end)

PASO("cazador: munición por acabarse, mascota contenta y sin llamar", function()
  local t = pagina("HUNTER", { puesto = { [0] = 2512 }, tiene = { [2512] = 1200 }, mascota = "Colmillo", familia = "Lobo", feliz = 1, sabe = { [883] = true } })
  dice(t, "Munición", "1,200", "Tu mascota", "Descontenta", "Colmillo", "Lobo")
  t = pagina("HUNTER", { sabe = { [883] = true } })
  dice(t, "Sin munición", "Cómprala con un vendedor.", "Sin mascota", "Llámala antes de pelear.")
  t = pagina("HUNTER", { usaMunicion = false })
  dice(t, "No la usas")
end)

PASO("chamán: tótems puestos y, en mejora, su arma", function()
  local t = pagina("SHAMAN", { rama = "enhancement", sabe = { [8071] = true, [8017] = true }, totems = { [1] = "Tótem abrasador", [3] = "Tótem de piel de piedra" }, mh = 600000 })
  dice(t, "2 tótems puestos", "Tótem abrasador, Tótem de piel de piedra", "Encantada", "Quedan 10 min")
  t = pagina("SHAMAN", { rama = "enhancement", sabe = { [8071] = true, [8017] = true } })
  dice(t, "Ninguno puesto", "Sin encantar")
end)

PASO("mago, brujo y paladín", function()
  local t = pagina("MAGE", { sabe = { [5504] = true }, tiene = { [5350] = 4, [2288] = 6, [5349] = 3 } })
  dice(t, "Agua y comida", "10 agua · 3 comida")
  t = pagina("WARLOCK", { sabe = { [688] = true, [1120] = true }, tiene = { [6265] = 1 } })
  dice(t, "1 fragmento", "Tu demonio", "Sin demonio", "Invócalo antes de pelear.")
  t = pagina("WARLOCK", { sabe = { [688] = true }, tiene = { [6265] = 7 }, mascota = "Jhuzom", familia = "Diablillo" })
  dice(t, "7 fragmentos", "Diablillo", "Jhuzom")
  t = pagina("PALADIN", { rama = "retribution", sabe = { [21084] = true }, aura = { [21084] = { name = "Sello de rectitud", expirationTime = GetTime() + 1000 } } })
  dice(t, "Sello de rectitud", "Quedan 1")
end)

PASO("la barra de experiencia: cuánto falta, tus misiones listas y el descanso", function()
  clase, nivel = "WARRIOR", 34
  rawset(_G, "MainMenuExpBar", nil)
  local barra = CreateFrame("StatusBar", "MainMenuExpBar", UIParent)
  barra:SetScript("OnEnter", function() end)
  barra:EnableMouse(true)
  In.Barras.Enganchar()
  local e = { nivel = 34, falta = 6000, descanso = 5000, xpAhora = 4000, xpMax = 10000, ritmoBase = 12000, ritmo = 20000 }
  local listas = { n = 2, xp = 2000 }
  -- (el cuadro del juego sabe de quién es: el del banco dice que sí a todo)
  local dueno, abierto
  local tip = { SetOwner = function(_, f) dueno, abierto = f, true end, GetOwner = function() return dueno end, IsOwned = function(_, f) return dueno == f end,
    IsShown = function() return abierto == true end, Hide = function() dueno, abierto = nil, false end, NumLines = function() return 0 end }
  local function cuadro()
    local l = {}
    tip.AddLine = function(_, t) l[#l + 1] = t end
    CON(S, { Estado = function() return e end }, function()
      CON(AlfaRuta, { XPListas = function() return listas end }, function()
        CON(GameTooltip, tip, function()
          FIRE(barra, "OnEnter")
          FIRE(barra, "OnLeave")
        end)
      end)
    end)
    REVISA(not abierto, "el cuadro se quedó abierto al quitar el ratón")
    return table.concat(l, " | ")
  end
  local t = cuadro()
  -- 6000 que faltan, menos 2000 de las misiones; el descanso alcanza: se cazan 2000 a 12000 por hora = 10 min.
  dice(t, "Nivel 35 en ≈ 10 min a tu ritmo", "Tus 2 misiones listas dan unos 2,000 XP", "hasta el 90 % del nivel 34")
  e.falta, e.xpAhora, e.descanso, listas = 1500, 8500, 4000, { n = 1, xp = 1800 }
  t = cuadro()
  dice(t, "Entrega tus misiones listas y llegas al nivel 35", "Tu misión lista da unos 1,800 XP", "hasta el 25 % del nivel 35")
  N.Set("inicio", "barraXP", false)
  REVISA(cuadro() == "", "apagado en ajustes y aun así escribe en la barra")
  N.Set("inicio", "barraXP", true)
end)
PRUEBA_FIN()

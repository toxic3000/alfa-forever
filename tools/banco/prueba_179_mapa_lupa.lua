-- Prueba de la 1.7.9 (mejora 45): la lupa del mapa encuentra PNJ, mazmorras y coordenadas.
--
-- Antes la lupa del mapa de Alfa solo buscaba continentes, zonas, ciudades y tus marcadores; /alfa ir
-- ya encontraba PNJ y /way entendía coordenadas. Ahora la lupa usa la misma búsqueda de /alfa ir,
-- suma las entradas de mazmorras por nombre y entiende «45 60». Clic: el mapa va ahí; Mayús+clic: la flecha.
PRUEBA_AREA("1.7.9 mapa lupa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Bu = Mu and Mu.Buscar
local W = Mu and Mu.Ventana
local Mk = Mu and Mu.Marcadores

local function deTipo(lista, tipo)
  for _, r in ipairs(lista or {}) do if r.tipo == tipo then return r end end
  return nil
end

-- Lo que hace el clic, sin mover nada de verdad.
local function clic(r, flecha)
  local fue = {}
  CON(W, { IrAMarcador = function(m) fue.mapa = m end, IrAZona = function(z) fue.zona = z end }, function()
    CON(Mk, { SeguirPunto = function(mapa, x, y, nombre) fue.flecha = { mapa, x, y, nombre } return true end }, function()
      Bu.Ir(r, flecha)
    end)
  end)
  return fue
end

PASO("coordenadas: solo si todo el texto son dos números", function()
  if not REVISA(Bu and Bu.Coordenadas, "la lupa no entiende coordenadas (Bu.Coordenadas)") then return end
  local x, y = Bu.Coordenadas("45 60")
  REVISA(x == 45 and y == 60, "«45 60» no son coordenadas")
  x, y = Bu.Coordenadas("45,5 60,2")
  REVISA(x == 45.5 and y == 60.2, "«45,5 60,2» no son coordenadas: " .. tostring(x) .. " " .. tostring(y))
  x, y = Bu.Coordenadas("45, 60")
  REVISA(x == 45 and y == 60, "«45, 60» no son coordenadas")
  REVISA(Bu.Coordenadas("Ventormenta 45") == nil, "«Ventormenta 45» salió como coordenadas")
  REVISA(Bu.Coordenadas("45") == nil, "un número solo salió como coordenadas")
  REVISA(Bu.Coordenadas("150 20") == nil, "150 salió como coordenada")
  CON(N, { MiPosicion = function() return 1429, 40, 60 end }, function()
    local l = Bu.Buscar("45 60")
    local r = deTipo(l, "coordenadas")
    if not REVISA(r and r.mapa == 1429 and r.x == 45 and r.y == 60, "«45 60» no da un punto de tu zona") then return end
    local fue = clic(r, false)
    REVISA(fue.mapa and fue.mapa.mapa == 1429 and fue.mapa.x == 45 and not fue.flecha, "clic en las coordenadas no llevó el mapa ahí")
    fue = clic(r, true)
    REVISA(fue.flecha and fue.flecha[1] == 1429 and fue.flecha[2] == 45, "Mayús+clic en las coordenadas no puso la flecha")
  end)
end)

PASO("una mazmorra por su nombre", function()
  if not Bu then return end
  local AD = AlfaDatos
  if AD and AD.Cargar then AD.Cargar() end
  local Mz = AlfaMazmorras
  if not REVISA(Mz and Mz.Entradas, "no hay lista de entradas (AlfaMazmorras.Entradas)") then return end
  local MzNs = NS_OF("Alfa_Mazmorras")
  if MzNs and MzNs.D and MzNs.D.Lista then MzNs.D.Lista() end
  -- (el banco no pasa las entradas del mundo al mapa: una entrada guardada en la cuenta, como en el juego)
  local ent = MzNs and MzNs.D and MzNs.D.Entradas and MzNs.D.Entradas() or {}
  local e0 = ent["stormwind-stockade"]
  if type(e0) == "table" then e0.m, e0.x, e0.y, e0.nombre = 1453, 50.5, 66.2, "Las Mazmorras de Ventormenta" end
  local lista = Mz.Entradas()
  if not REVISA(#lista > 0, "ninguna entrada de mazmorra con nombre") then return end
  local e = lista[1]
  for _, x in ipairs(lista) do if x.key == "stormwind-stockade" then e = x end end
  local palabra = "mazmorras de vent"
  local r
  for _, x in ipairs(Bu.Buscar(palabra)) do if x.tipo == "mazmorra" and x.key == e.key then r = x end end
  if not REVISA(r, "la lupa no encuentra «" .. palabra .. "» (" .. e.nombre .. ")") then return end
  local fue = clic(r, false)
  REVISA(fue.mapa and fue.mapa.mapa == e.mapa, "clic en la mazmorra no llevó el mapa a su entrada")
  fue = clic(r, true)
  REVISA(fue.flecha and fue.flecha[1] == e.mapa, "Mayús+clic en la mazmorra no puso la flecha")
end)

PASO("un PNJ que Alfa conoce por nombre", function()
  if not Bu then return end
  local AD = AlfaDatos
  -- Un PNJ con lugares en los datos de Alfa.
  local id = 240
  local Ap = N.Aprende
  -- (el banco no pasa los puntos del mundo al mapa: su lugar, como lo daría el juego)
  CON(AD, { Lugares = function(ref) return ref == id and { { map = 1429, x = 42.1, y = 65.9, c = 0, wx = -9466, wy = 74 } } or {} end }, function()
  CON(Ap, { Datos = function() return { p = { [id] = { n = "Capitán Zorroalba" } } } end }, function()
    local lista = Bu.Buscar("zorroal")
    local r = deTipo(lista, "pnj")
    if not REVISA(r and r.id == id, "la lupa no encuentra al PNJ «Capitán Zorroalba»") then return end
    local fue = clic(r, false)
    REVISA(fue.mapa and fue.mapa.mapa, "clic en el PNJ no llevó el mapa a donde está")
    fue = clic(r, true)
    REVISA(fue.flecha and fue.flecha[4] == "Capitán Zorroalba", "Mayús+clic en el PNJ no puso la flecha")
    -- Dos letras no buscan PNJ (la lista se llenaría de nombres)
    REVISA(not deTipo(Bu.Buscar("zo"), "pnj"), "con dos letras ya busca PNJ")
  end)
  end)
end)

PASO("el panel de la lupa pinta lo nuevo sin tronar", function()
  if not (Bu and W) then return end
  pcall(W.Abrir)
  TIEMPO(1)
  local ok, e = pcall(Bu.Abrir, UIParent, "45 60")
  REVISA(ok, "la lupa truena con coordenadas: " .. tostring(e))
  TIEMPO(1)
  ok, e = pcall(Bu.Abrir, UIParent, "minas")
  REVISA(ok, "la lupa truena con una mazmorra: " .. tostring(e))
  TIEMPO(1)
  if Bu.Marco and Bu.Marco() then Bu.Marco():Hide() end
  pcall(W.Cerrar)
  TIEMPO(1)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

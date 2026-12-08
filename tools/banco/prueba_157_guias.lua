-- Prueba de la 1.5.7: las guías por caminos de verdad (equipo «guías», idea D1 del plan).
--
-- Lo que encontró el análisis (docs/notas-1.5.7/analisis-guias.md) y se revisa aquí:
--   H1  «La guía me manda de Menethil a Forjaz y la flecha da una vuelta enorme»: el paso
--       siguiente «está ahí» (970 yd en el mapa) pero se camina por Loch Modan (7 500 yd). Las
--       guías de la Alianza pasaban 5-11 veces de Los Humedales a Dun Morogh o Forjaz sin grifo.
--   H3  «≈ X h» que se queda corto: esos pasos planeaban 1-5 min (la recta, por encima de la
--       montaña); ahora planean la caminata de verdad.
-- La revisión completa (en cada ruta, a lo más 12 caminatas con un rodeo grande contadas con el
-- camino de verdad; hoy 24-44) es `python -I tools/guias.py --revisar` (línea GUIAS de
-- tools/prueba.py), con tools/guias_caminos.json.
-- Falla con HEAD: las guías de la 1.5.6 se planearon en línea recta.
PRUEBA_AREA("1.5.7 guias")
PRUEBA_ENTRAR()
local G = rawget(_G, "AlfaGuia")
local P = G and G._p
local format = string.format

PASO("cargan las guías de nivel", function()
  REVISA(type(G) == "table" and P, "no hay AlfaGuia")
  local CA = rawget(_G, "C_AddOns")
  local cargar = (CA and CA.LoadAddOn) or rawget(_G, "LoadAddOn")
  REVISA(cargar and cargar("Alfa_Guias"), "no cargó Alfa_Guias")
end)
if not (type(G) == "table" and P) then PRUEBA_FIN() return end

local function generadas()
  local out = {}
  for _, f in ipairs(G.Lista({ categoria = "nivel" })) do
    if f.paquete and f.paquete:find("^Alfa_Guias_") then out[#out + 1] = f end
  end
  return out
end
local function cadena(id)
  local out, visto = {}, {}
  while id and not visto[id] do
    visto[id] = true
    out[#out + 1] = id
    local f = G.Ficha(id)
    id = f and f.siguiente and f.siguiente[1] or nil
  end
  return out
end
local function primeras()
  local siguen, out = {}, {}
  for _, f in ipairs(generadas()) do for _, s in ipairs(f.siguiente or {}) do siguen[s] = true end end
  for _, f in ipairs(generadas()) do if not siguen[f.id] then out[#out + 1] = f.id end end
  table.sort(out)
  return out
end
local function texto(id)
  P.Cargar(id)
  local g = P.guias[id]
  return g and type(g.def.pasos) == "string" and g.def.pasos or ""
end

-- Los pasos que pasan directo (sin grifo, barco ni piedra en el paso de antes) de una zona de
-- `de` a una de `a` (o al revés): { id, paso, segundos que planeó el generador }.
local function directos(id0, de, a)
  local out, zona, salto = {}, nil, false
  for _, id in ipairs(cadena(id0)) do
    local t = texto(id)
    local seg = G.Segundos and G.Segundos(id) or {}
    local k = 0
    for linea in t:gmatch("[^\n]+") do
      local z = linea:match("^Z(%d+) %d+")
      if z then
        z = tonumber(z)
        if zona and not salto and ((de[zona] and a[z]) or (a[zona] and de[z])) then
          out[#out + 1] = { id = id, paso = k + 1, seg = seg[k + 1] }
        end
        zona, salto = z, false
      elseif linea:find("%S") and not linea:find("^%-%-") then
        k = k + 1
        salto = false
        for tok in linea:gmatch("%S+") do
          local l = tok:sub(1, 1)
          if l == "V" or l == "B" or l == "P" then salto = true end
        end
        -- (1.5.9: el viaje va ya bajo la zona a la que llegas: si el primer paso de la zona es el grifo, no fue a pie)
        local u = out[#out]
        if salto and u and u.id == id and u.paso == k then out[#out] = nil end
      end
    end
  end
  return out
end

local HUMEDALES = { [1437] = true }
local FORJAZ = { [1426] = true, [1455] = true } -- Dun Morogh y Forjaz

PASO("H1: de Los Humedales a Dun Morogh o Forjaz a pie, a lo más 3 veces por ruta de la Alianza", function()
  local n = 0
  for _, id0 in ipairs(primeras()) do
    if id0:find("^a/") then
      n = n + 1
      local l = directos(id0, HUMEDALES, FORJAZ)
      print(format("   %s: %d pasos de Los Humedales a Dun Morogh/Forjaz (o al revés) sin grifo", id0, #l))
      REVISA(#l <= 3, format("%s pasa %d veces a pie entre Los Humedales y Dun Morogh/Forjaz (por encima de la montaña; tope 3)", id0, #l))
    end
  end
  REVISA(n >= 4, "no encontré las rutas de la Alianza (" .. n .. ")")
end)

PASO("H3: esos pasos planean la vuelta de verdad por Loch Modan (al menos 400 s), no la recta", function()
  local cortos = {}
  for _, id0 in ipairs(primeras()) do
    if id0:find("^a/") then
      for _, x in ipairs(directos(id0, HUMEDALES, FORJAZ)) do
        if not x.seg or x.seg < 400 then cortos[#cortos + 1] = format("%s paso %d: %s s", x.id, x.paso, tostring(x.seg)) end
      end
    end
  end
  REVISA(#cortos == 0, #cortos .. " pasos entre Los Humedales y Dun Morogh/Forjaz planean menos de 400 s: "
    .. table.concat(cortos, "; ", 1, math.min(#cortos, 6)))
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

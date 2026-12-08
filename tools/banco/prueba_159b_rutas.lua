-- Prueba de la 1.5.9 (equipo «rutas»): las guías de nivel, como las jugaría quien ya sabe.
--
-- Lo que pasaba: la guía brincaba de zona cada dos o tres pasos (358 estancias del 1 al 60 en la de humano, 210 de
-- ellas de 3 pasos o menos), mandaba a tomar misiones que nadie puede tomar subiendo (donar telas, las que piden
-- reputación) y ponía nombres de zona de al lado (un paso de Arathi bajo «Trabalomas»).
-- Falla con las guías de antes.
PRUEBA_AREA("1.5.9 rutas")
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

-- cada ruta entera (de la primera guía de una raza a la del 60): sus renglones
local rutas = {}
do
  local siguen = {}
  for _, f in ipairs(generadas()) do for _, s in ipairs(f.siguiente or {}) do siguen[s] = true end end
  for _, f in ipairs(generadas()) do
    if not siguen[f.id] then
      local r, id, visto = { id = f.id }, f.id, {}
      while id and not visto[id] do
        visto[id] = true
        P.Cargar(id)
        local g = P.guias[id]
        for linea in ((g and type(g.def.pasos) == "string" and g.def.pasos) or ""):gmatch("[^\n]+") do r[#r + 1] = linea end
        local ficha = G.Ficha(id)
        id = ficha and ficha.siguiente and ficha.siguiente[1]
      end
      rutas[#rutas + 1] = r
    end
  end
  table.sort(rutas, function(a, b) return a.id < b.id end)
end

-- las estancias (pasos seguidos bajo una misma «Z»): { zona, pasos }
local function estancias(r)
  local out = {}
  for _, linea in ipairs(r) do
    local z = tonumber(linea:match("^Z(%d+)"))
    if z then
      if not out[#out] or out[#out].z ~= z then out[#out + 1] = { z = z, n = 0 } end
    elseif linea:find("%S") and not linea:find("^%-%-") and out[#out] then
      out[#out].n = out[#out].n + 1
    end
  end
  return out
end

PASO("hay una ruta por raza", function()
  REVISA(#rutas == 10, format("hay %d rutas (10: 8 razas y los dos Skyborne)", #rutas))
end)

PASO("se acaba una zona antes de irse a otra", function()
  for _, r in ipairs(rutas) do
    local es, chicas = estancias(r), 0
    for _, e in ipairs(es) do if e.n <= 3 then chicas = chicas + 1 end end
    print(format("  %s: %d estancias, %d de 3 pasos o menos", r.id, #es, chicas))
    REVISA(#es < 150, format("%s cambia de zona %d veces (menos de 150)", r.id, #es))
    REVISA(chicas < 30, format("%s hace %d estancias de 3 pasos o menos (menos de 30)", r.id, chicas))
  end
end)

-- Donar telas, las de centauros de Desolace (piden reputación), los campos de batalla y las del 60
local NUNCA = { 1367, 1368, 1369, 1370, 1371, 1375, 1382, 1384, 1385, 1386, 7791, 7792, 7793, 7794, 7795, 7798, 7799,
  7800, 7802, 7803, 7807, 7808, 7820, 7821, 7822, 7823, 7824, 7826, 7827, 7831, 7833, 7834, 7835, 7836, 7864, 7866,
  8262, 8263, 8266, 8268, 9124, 9126, 9128 }

PASO("nada que no puedas tomar subiendo de nivel", function()
  local nunca = {}
  for _, q in ipairs(NUNCA) do nunca[q] = true end
  for _, r in ipairs(rutas) do
    local malas = {}
    for _, linea in ipairs(r) do
      for q in (" " .. linea):gmatch(" A(%d+)") do
        if nunca[tonumber(q)] then malas[#malas + 1] = q end
      end
    end
    REVISA(#malas == 0, format("%s manda a tomar %s", r.id, table.concat(malas, ", ")))
  end
end)

-- misión = la zona donde está quien la da (las de antes las ponían en la de al lado)
local ZONA = { [657] = 1417, [658] = 1417, [660] = 1417, [661] = 1417, [1396] = 1435, [1421] = 1435, [94] = 1429,
  [883] = 1413, [884] = 1413, [1062] = 1413, [1063] = 1413, [2784] = 1435, [2621] = 1435 }

PASO("cada paso, bajo la zona donde está", function()
  local vistas = 0
  for _, r in ipairs(rutas) do
    local z
    for _, linea in ipairs(r) do
      z = tonumber(linea:match("^Z(%d+)")) or z
      for q in (" " .. linea):gmatch(" A(%d+)") do
        local buena = ZONA[tonumber(q)]
        if buena then
          vistas = vistas + 1
          REVISA(z == buena, format("%s: la misión %s sale en la zona %s y es de la %d", r.id, q, tostring(z), buena))
        end
      end
    end
  end
  REVISA(vistas >= 10, "ya no está ninguna de las misiones de ejemplo: pon otras en ZONA")
end)

PRUEBA_FIN()

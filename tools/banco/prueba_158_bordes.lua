-- Prueba de la 1.5.8 (equipo 6, bordes): pedido de Toxic con dos capturas del mapa de Alfa
-- (Kalimdor, modo limpio): «mira cómo se ve el borde». La costa salía con cuadros negros
-- escalonados sobre el agua de Alfa.
-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
--
-- La causa (medida con los mosaicos del juego instalado, tools/bordes.py costa): el minimapa
-- pinta el mar hondo casi negro (el canal más claro en 4-7). 486 de los 1724 mosaicos de los
-- dos continentes son puro mar negro y los de la costa traen su mar negro hasta su orilla; el
-- estilo «terreno» los cargaba todos y solo fundía el lado de un mosaico que da a un hueco:
-- sobre el agua de Alfa quedaban bloques negros en escalones de 533 yardas (un mosaico).
--
-- La verdad de esta prueba es src/Alfa_Mundo/CostaDatos.lua (lo que se midió en el juego), leída
-- aquí aparte, sin el código del mapa: así falla con la 1.5.7 aunque su build no la traiga.
--   1. la vista de las capturas de Toxic (Kalimdor, modo limpio): ningún mosaico de puro mar se
--      carga, y todo mosaico con mar lleva su máscara de costa (su mar negro no se pinta sobre el
--      agua de Alfa), puesta sobre el mosaico entero y medio texel más allá (sin raya en su orilla);
--   2. lo mismo en los Reinos del Este;
--   3. las islas (mosaicos con tierra rodeados de mar) se ven, con su costa;
--   4. de cerca en la costa de Feralas: cada máscara del terreno, la de costa y la de los lados
--      abiertos, cubre su mosaico medio texel más allá (la orilla del mosaico nunca a medias);
--   5. cada máscara de costa existe en el build, de 32 x 32 y 32 bits;
--   6. el rendimiento: al recorrer Kalimdor al zoom de la captura, menos mosaicos cargados y el
--      mismo o menos tiempo por cuadro (MEDIDA; el tope de prueba_150_terreno sigue).
-- Con BANCO_FOTOS_MAPA=sufijo deja tools/banco/shot-158-bordes-<vista>-<sufijo>.png (con las
-- vistas de fuentes/terreno, el terreno de verdad: render.py).
PRUEBA_AREA("1.5.8 bordes: la costa del mapa")

---------------------------------------------------------------------------
-- La verdad: CostaDatos.lua del código de ahora (no la del build que se prueba)
---------------------------------------------------------------------------
local VERDAD, LADO = nil, nil
do
  local f = io.open("src/Alfa_Mundo/CostaDatos.lua", "rb")
  if f then
    local src = f:read("*a")
    f:close()
    local M = {}
    local fn = loadstring(src, "@CostaDatos.lua")
    if fn then
      pcall(fn, "Alfa_Mundo", M)
      VERDAD, LADO = M.COSTA, M.COSTA_LADO
    end
  end
end
-- -> { [cont] = { mar = { [k] = fid }, costa = { [k] = fid } } }
local function verdad()
  local out = {}
  for cont, d in pairs(VERDAD or {}) do
    local o = { mar = {}, costa = {} }
    for _, campo in ipairs({ "mar", "costa" }) do
      -- (en texto, en rachas «clave:fileID:n»: al entrar pesa 3 KB)
      for k, fid, n in tostring(d[campo] or ""):gmatch("(%d+):(%d+):(%d+)") do
        for j = 0, tonumber(n) - 1 do o[campo][tonumber(k) + j] = tonumber(fid) + j end
      end
    end
    out[cont] = o
  end
  return out
end
local V = verdad()

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Lz, Geo = Mu.Lienzo, Mu.Geo
local foto = os.getenv("BANCO_FOTOS_MAPA")
SNAPSHOTS = SNAPSHOTS or {}
local W
local function snap(nombre)
  if not foto or not W then return end
  local entries, l, b, w, h = DUMP(W)
  SNAPSHOTS["158-bordes-" .. nombre .. "-" .. foto] = { entries = entries, l = l, b = b, w = w, h = h }
end
N.Datos("mundo").atajosVistos = true -- (la tarjeta «Así se usa» no tapa las capturas)

local function registro(cont)
  for _, reg in ipairs(Lz.Terreno and Lz.Terreno() or {}) do if reg.cont == cont then return reg end end
end

-- Los mosaicos cargados y a la vista ahora: { t, reg, k, col, fila }
local function aLaVista()
  local out, a = {}, Lz.Ahora()
  for _, reg in ipairs(Lz.Terreno and Lz.Terreno() or {}) do
    for k, t in pairs(reg.tex or {}) do
      if t.alfaCargado and t:IsShown() then
        local cx, cy = t.alfaCx or 0, t.alfaCy or 0
        if cx > a.x0 - math.abs(reg.bx) and cx < a.x1 + math.abs(reg.bx) and cy > a.y0 - math.abs(reg.by) and cy < a.y1 + math.abs(reg.by) then
          out[#out + 1] = { t = t, reg = reg, k = k, col = math.floor(k / 64), fila = k % 64 }
        end
      end
    end
  end
  return out
end

-- El rectángulo de una textura o máscara en el lienzo (TOPLEFT sobre el marco del continente).
local function rect(t)
  local p = rawget(t, "_points") and rawget(t, "_points")[1]
  if not p then return nil end
  local x0, y0 = p[4], -p[5]
  local w, h = rawget(t, "_w") or t:GetWidth(), rawget(t, "_h") or t:GetHeight()
  return x0, y0, x0 + w, y0 + h
end

-- El rectángulo entero del mosaico (col, fila) en el lienzo (la fórmula de la 1.4.6).
local function rectMosaico(reg, col, fila)
  local x0, y0 = reg.ax + reg.bx * col, reg.ay + reg.by * fila
  local x1, y1 = x0 + reg.bx, y0 + reg.by
  return math.min(x0, x1), math.min(y0, y1), math.max(x0, x1), math.max(y0, y1)
end

local function archivoCosta(cont, k)
  return ("Interface\\AddOns\\Alfa_Mundo\\Media\\Costa\\%d_%d_%d"):format(cont, math.floor(k / 64), k % 64)
end

-- Revisa los mosaicos a la vista contra la verdad. -> cargados, deMar, sinCosta, malPuesta, ejemplos
local function revisarVista()
  local lista = aLaVista()
  local deMar, sinCosta, malPuesta, conCosta = 0, 0, 0, 0
  local ej = {}
  for _, m in ipairs(lista) do
    local v = V[m.reg.cont]
    local fid = m.t.alfaId
    if v and v.mar[m.k] and v.mar[m.k] == fid then
      deMar = deMar + 1
      ej.mar = ej.mar or ("%d:%d_%d"):format(m.reg.cont, m.col, m.fila)
    elseif v and v.costa[m.k] and v.costa[m.k] == fid then
      local mk = rawget(m.t, "_mascaras") and m.t._mascaras[1]
      local tex = mk and rawget(mk, "_tex")
      if tex ~= archivoCosta(m.reg.cont, m.k) then
        sinCosta = sinCosta + 1
        ej.costa = ej.costa or ("%d:%d_%d (máscara %s)"):format(m.reg.cont, m.col, m.fila, tostring(tex))
      else
        conCosta = conCosta + 1
        -- sobre el mosaico entero y medio texel (de la máscara) más allá de cada lado
        local x0, y0, x1, y1 = rectMosaico(m.reg, m.col, m.fila)
        local hx, hy = (x1 - x0) * 0.5 / ((LADO or 32) - 1), (y1 - y0) * 0.5 / ((LADO or 32) - 1)
        local a0, b0, a1, b1 = rect(mk)
        local tol = (x1 - x0) * 1e-4
        if not (a0 and math.abs(a0 - (x0 - hx)) <= tol and math.abs(b0 - (y0 - hy)) <= tol and math.abs(a1 - (x1 + hx)) <= tol and math.abs(b1 - (y1 + hy)) <= tol) then
          malPuesta = malPuesta + 1
          ej.puesta = ej.puesta or ("%d:%d_%d en %s,%s-%s,%s (esperada %.2f,%.2f-%.2f,%.2f)"):format(m.reg.cont, m.col, m.fila,
            tostring(a0), tostring(b0), tostring(a1), tostring(b1), x0 - hx, y0 - hy, x1 + hx, y1 + hy)
        end
      end
    end
  end
  return #lista, deMar, sinCosta, malPuesta, conCosta, ej
end

-- La vista de la ventana fija en un lugar y un zoom exactos (como si el jugador la hubiera dejado
-- ahí): su centro y su zoom son locales de Ventana.lua (los que da V.Vista y la meta del zoom que
-- mira V.YaCentrado); la prueba los pone y la ventana se repinta sola, con sus pines.
local function upvalue(fn, nombre)
  for i = 1, 80 do
    local n, v = debug.getupvalue(fn, i)
    if not n then return nil end
    if n == nombre then return i, v end
  end
end
local function fijarVista(cu, cv, z)
  local V = Mu.Ventana
  for nombre, valor in pairs({ cu = cu, cv = cv, z = z }) do
    local i = upvalue(V.Vista, nombre)
    if i then debug.setupvalue(V.Vista, i, valor) end
  end
  local _, meta = upvalue(V.YaCentrado, "meta")
  if type(meta) == "table" then meta.z, meta.cu, meta.cv, meta.u, meta.x, meta.y = z, nil, nil, nil, nil, nil end
  V.Repintar()
end

-- La vista sobre el mosaico (col, fila) de un continente, con `anchoMosaicos` mosaicos a lo ancho.
local function mirar(cont, col, fila, anchoMosaicos)
  local reg = registro(cont)
  if not reg then return false end
  local Wl, Hl = Lz.Tamano()
  local a = Lz.Ahora()
  local cu = (reg.ax + reg.bx * (col + 0.5)) / Wl
  local cv = (reg.ay + reg.by * (fila + 0.5)) / Hl
  local k = a.vw / (anchoMosaicos * math.abs(reg.bx))
  fijarVista(cu, cv, k / math.min(a.vw / Wl, a.vh / Hl))
  TIEMPO(2.5)
  local _, _, z = Mu.Ventana.Vista()
  return math.abs(Lz.Ahora().k - k) < k * 0.01, cu, cv, k, z
end

---------------------------------------------------------------------------
PASO("0. la costa medida en el juego (CostaDatos.lua)", function()
  REVISA(VERDAD and V[1414] and V[1415], "falta src/Alfa_Mundo/CostaDatos.lua (python -I tools/bordes.py costa)")
  local n = { mar = 0, costa = 0 }
  for _, d in pairs(V) do
    for _ in pairs(d.mar) do n.mar = n.mar + 1 end
    for _ in pairs(d.costa) do n.costa = n.costa + 1 end
  end
  print(("MEDIDA costa: %d mosaicos de puro mar, %d con costa"):format(n.mar, n.costa))
  REVISA(n.mar > 300 and n.costa > 300, "CostaDatos.lua casi vacío: " .. n.mar .. " de mar, " .. n.costa .. " con costa")
  Mu.Ventana.Abrir()
  W = rawget(_G, "AlfaMundoMapa")
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  TIEMPO(1.5)
  REVISA(Lz.Estilo() == "terreno" and not Lz.TerrenoRoto(), "el mapa no está en el estilo terreno de fábrica")
  -- como en las capturas: modo limpio, la interfaz de 1920x1080 y la ventana de su tamaño
  if Mu.Capas and Mu.Capas.PonerLimpio then Mu.Capas.PonerLimpio(true) end
  UIParent:SetScale(768 / 1080)
  W:SetSize(1120, 761)
  Mu.Ventana.Repintar()
  TIEMPO(1)
end)

---------------------------------------------------------------------------
local function vistaRevisada(nombre, cont, col, fila, ancho)
  local ok = mirar(cont, col, fila, ancho)
  REVISA(ok, "no pude poner la vista sobre " .. cont .. " (" .. col .. "_" .. fila .. ")")
  if not ok then return end
  local n, deMar, sinCosta, malPuesta, conCosta, ej = revisarVista()
  print(("MEDIDA %s: %d mosaicos a la vista (%d de puro mar, %d con costa y %d de ellos sin su máscara)"):format(nombre, n, deMar, conCosta + sinCosta, sinCosta))
  REVISA(n > 50, nombre .. ": casi no hay terreno a la vista (" .. n .. " mosaicos)")
  REVISA(deMar == 0, ("%s: %d mosaicos de puro mar cargados (bloques negros sobre el agua de Alfa), p. ej. %s"):format(nombre, deMar, tostring(ej.mar)))
  REVISA(sinCosta == 0, ("%s: %d mosaicos de costa pintan su mar negro sobre el agua de Alfa (sin su máscara de costa), p. ej. %s"):format(nombre, sinCosta, tostring(ej.costa)))
  REVISA(malPuesta == 0, ("%s: %d máscaras de costa mal puestas (no cubren el mosaico entero y medio texel más allá: la orilla del mosaico a medias), p. ej. %s"):format(nombre, malPuesta, tostring(ej.puesta)))
  snap(nombre)
end

-- La vista de las capturas de Toxic: Kalimdor de Vallefresno a Tanaris, ~44 mosaicos a lo ancho.
PASO("1. Kalimdor como en la captura: sin mar negro ni escalones", function()
  vistaRevisada("kalimdor", 1414, 33, 36, 44)
end)

PASO("2. los Reinos del Este", function()
  vistaRevisada("reinos", 1415, 34, 42, 44)
end)

---------------------------------------------------------------------------
-- Las islas: a 533 yardas por mosaico ninguna queda sola (el agua de su orilla las une a la
-- costa), así que van por nombre: mosaicos con tierra y mucha agua (medidos en sus máscaras).
local ISLAS = {
  { 1414, 24, 40, "las islas frente a Feralas (norte)" }, { 1414, 24, 43, "las islas frente a Feralas (sur)" },
  { 1414, 41, 36, "la isla frente al Marjal Revolcafango" }, { 1414, 42, 45, "el islote frente a Tanaris" },
  { 1415, 26, 56, "la isla al suroeste de Tuercespina" }, { 1415, 33, 59, "el islote al sur de Tuercespina" },
}

PASO("3. las islas se ven, con su costa", function()
  local vistas, sin = 0, {}
  for _, isla in ipairs(ISLAS) do
    local cont, col, fila, nombre = isla[1], isla[2], isla[3], isla[4]
    local reg, k = registro(cont), col * 64 + fila
    REVISA(V[cont] and V[cont].costa[k], nombre .. " (" .. col .. "_" .. fila .. ") no tiene costa en CostaDatos.lua")
    if reg then
      mirar(cont, col, fila, 10)
      local t = reg.tex[k]
      local mk = t and rawget(t, "_mascaras") and t._mascaras[1]
      if t and t.alfaCargado and t:IsShown() and mk and rawget(mk, "_tex") == archivoCosta(cont, k) then
        vistas = vistas + 1
        if vistas == 3 then snap("isla") end
      else
        sin[#sin + 1] = nombre .. (" (%d_%d)"):format(col, fila)
      end
    end
  end
  REVISA(#sin == 0, #sin .. " islas sin verse o sin su costa (su mar negro sobre el agua de Alfa): " .. table.concat(sin, ", "))
end)

---------------------------------------------------------------------------
PASO("4. de cerca en la costa de Feralas: ninguna orilla de mosaico a medias", function()
  mirar(1414, 25, 41, 3)
  local revisadas, malas, ej = 0, 0, nil
  for _, m in ipairs(aLaVista()) do
    local mk = rawget(m.t, "_mascaras") and m.t._mascaras[1]
    if mk then
      revisadas = revisadas + 1
      local tex = tostring(rawget(mk, "_tex"))
      local lado = tex:find("Costa", 1, true) and (LADO or 32) or 64
      local x0, y0, x1, y1 = rectMosaico(m.reg, m.col, m.fila)
      local hx, hy = (x1 - x0) * 0.5 / (lado - 1), (y1 - y0) * 0.5 / (lado - 1)
      local a0, b0, a1, b1 = rect(mk)
      local tol = (x1 - x0) * 1e-4
      if not (a0 and math.abs(a0 - (x0 - hx)) <= tol and math.abs(b0 - (y0 - hy)) <= tol and math.abs(a1 - (x1 + hx)) <= tol and math.abs(b1 - (y1 + hy)) <= tol) then
        malas = malas + 1
        ej = ej or ("%d_%d (%s)"):format(m.col, m.fila, tex)
      end
    end
  end
  REVISA(revisadas > 0, "de cerca en la costa no hay mosaicos con máscara")
  REVISA(malas == 0, ("%d de %d máscaras del terreno no cubren su mosaico medio texel más allá (raya a medias en su orilla): %s"):format(malas, revisadas, tostring(ej)))
  snap("cerca")
end)

---------------------------------------------------------------------------
PASO("5. cada máscara de costa existe en el build", function()
  local dist = os.getenv("ALFA_DIST") or "dist"
  local f0 = io.open(dist .. "/Alfa_Mundo/Lienzo.lua", "rb")
  if not f0 then
    print("NOTA: no encuentro el build en «" .. dist .. "» (ALFA_DIST): no reviso los archivos")
    return
  end
  f0:close()
  local faltan, malas, n, ej = 0, 0, 0, nil
  for cont, d in pairs(V) do
    for k in pairs(d.costa) do
      n = n + 1
      local ruta = ("%s/Alfa_Mundo/Media/Costa/%d_%d_%d.tga"):format(dist, cont, math.floor(k / 64), k % 64)
      local f = io.open(ruta, "rb")
      if not f then
        faltan = faltan + 1
        ej = ej or ruta
      else
        local cab = f:read(18) or ""
        f:close()
        local w = (cab:byte(13) or 0) + 256 * (cab:byte(14) or 0)
        local h = (cab:byte(15) or 0) + 256 * (cab:byte(16) or 0)
        if cab:byte(3) ~= 2 or cab:byte(17) ~= 32 or w ~= (LADO or 32) or h ~= (LADO or 32) then malas = malas + 1 end
      end
    end
  end
  REVISA(faltan == 0, faltan .. " de " .. n .. " máscaras de costa no están en el build (en el juego, el mosaico saldría mal): " .. tostring(ej))
  REVISA(malas == 0, malas .. " máscaras de costa no son TGA de 32 bits sin comprimir de " .. tostring(LADO) .. " x " .. tostring(LADO))
end)

---------------------------------------------------------------------------
-- El rendimiento al recorrer Kalimdor al zoom de la captura: 5 x 4 lugares, dos cuadros de
-- carga en cada uno. Se compara con la 1.5.7 (python -I tools/falla_antes.py --ver ...).
PASO("6. rendimiento: menos mosaicos al recorrer Kalimdor", function()
  local reg = registro(1414)
  if not reg then return end
  local Wl, Hl = Lz.Tamano()
  local a = Lz.Ahora()
  local k = a.vw / (44 * math.abs(reg.bx))
  local z = k * Wl / a.vw
  local function vuelta()
    if Lz.PicoMosaicos then Lz.PicoMosaicos(true) end
    local reloj, cuadros = os.clock(), 0
    for j = 0, 3 do
      for i = 0, 4 do
        local cu = (reg.ax + reg.bx * (20 + i * 6)) / Wl
        local cv = (reg.ay + reg.by * (14 + j * 10)) / Hl
        Lz.Colocar(cu, cv, k, a.vw, a.vh, z)
        Lz.Prueba.Cargar()
        Lz.Prueba.Cargar()
        cuadros = cuadros + 1
      end
    end
    return (os.clock() - reloj) * 1000 / cuadros, Lz.PicoMosaicos and Lz.PicoMosaicos() or -1
  end
  -- la primera vuelta arma las texturas (y sus máscaras); la segunda ya las tiene
  local ms1, pico = vuelta()
  local ms2 = math.huge
  for _ = 1, 7 do ms2 = math.min(ms2, (vuelta())) end -- (el mejor de 7: el banco comparte la máquina)
  local texturas, mascaras = 0, 0
  for _, r in ipairs(Lz.Terreno()) do
    for _, t in pairs(r.tex or {}) do
      texturas = texturas + 1
      if rawget(t, "_mascaras") and #t._mascaras > 0 then mascaras = mascaras + 1 end
    end
  end
  print(("MEDIDA recorrido de Kalimdor (zoom de la captura): pico de %d mosaicos cargados; %d texturas de mosaico armadas, %d con máscara; %.2f ms por lugar la primera vez y %.2f después, el mejor de 7 (banco)")
    :format(pico, texturas, mascaras, ms1, ms2))
  REVISA(pico > 0, "al recorrer Kalimdor no se cargó ningún mosaico")
end)

UIParent:SetScale(1)
if Mu.Capas and Mu.Capas.PonerLimpio then Mu.Capas.PonerLimpio(false) end
if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() elseif W then W:Hide() end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

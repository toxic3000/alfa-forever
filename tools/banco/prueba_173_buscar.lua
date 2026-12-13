-- banco: BANCO_FIEL=1
-- 1.7.3 (2): buscar en Alfa sin tirón. Toxic: «hoy 80-130 ms al dejar de teclear». Escribir en la caja revisaba los 1 300
-- ajustes y armaba todas las filas en el mismo cuadro. Ahora va por partes, con lo que veías intacto hasta que la nueva
-- está lista, y con los MISMOS resultados.
--   El reloj de la prueba no es el de la máquina: cada pieza creada y cada ajuste revisado cuestan siempre lo mismo.
PRUEBA_AREA("1.7.3 buscar")
local TOPE_MS = 16
local fmt = string.format
local gasto = 0
debugprofilestop = function() return gasto end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 30)
local cf = CreateFrame
CreateFrame = function(...) gasto = gasto + 0.12 return cf(...) end
local Ba = AlfaBase.BuscarAjustes
local puntaje, palabras = Ba.Puntaje, Ba.Palabras
Ba.Puntaje = function(...) gasto = gasto + 0.03 return puntaje(...) end
Ba.Palabras = function(...) gasto = gasto + 0.08 return palabras(...) end
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local N = AlfaNucleo
N.Ventana.Abrir("inicio")
CUADROS_JUEGO(2, 30)
local win = O.frame
local caja = win.Search
local function escribir(q) caja:SetText(q) local f = caja:GetScript("OnTextChanged") if f then f(caja, true) end end

-- Lo que quedó pintado: cada fila con su lugar y su texto (lo que ves, de arriba abajo).
local function pintado()
  local v = O.VistaBusqueda and O.VistaBusqueda()
  local l = {}
  local function ver(f, hondo)
    for _, r in ipairs({ f:GetRegions() }) do
      local t = r.GetText and r:GetText()
      if type(t) == "string" and t ~= "" and r:IsShown() then l[#l + 1] = t end
    end
    for _, h in ipairs({ f:GetChildren() }) do
      if h:IsShown() then
        l[#l + 1] = fmt("%d@%d", hondo, math.floor((h:GetHeight() or 0) + 0.5))
        ver(h, hondo + 1)
      end
    end
  end
  if v then ver(v, 0) end
  return table.concat(l, "|"), v and v:IsShown()
end
local function quien()
  local l = {}
  for _, g in ipairs(O.results and O.results.groups or {}) do
    for _, c in ipairs(g.controls) do l[#l + 1] = g.title .. ">" .. tostring(type(c.label) == "function" and c.label() or c.label) end
  end
  return table.concat(l, "|")
end

-- -> el cuadro más largo (ms), en cuántos cuadros se vieron los primeros
local function buscarEscribiendo(q)
  O.results = nil
  local peor, sale = 0, nil
  local va = O.VistaBusqueda and O.VistaBusqueda()
  if va and va:IsShown() then escribir("") CUADROS_JUEGO(1, 30) end
  escribir(q)
  for i = 1, 90 do
    local g = gasto
    CUADROS_JUEGO(1 / 30, 30)
    peor = math.max(peor, gasto - g)
    local v = O.VistaBusqueda and O.VistaBusqueda()
    if (v and v:IsShown() or O.results) and not sale then sale = i end
  end
  return peor, sale
end

PASO("ningún cuadro pasa del tope al escribir", function()
  local peores = {}
  FIRE(caja, "OnEditFocusGained")
  CUADROS_JUEGO(0.5, 30) -- (lo que tardas en empezar a escribir)
  for _, q in ipairs({ "mision", "cobre", "mapa", "lobo", "minimapa", "zzqqxx" }) do
    local peor, sale = buscarEscribiendo(q)
    print(fmt("BUSCAR «%s»: el cuadro más largo %.0f ms; salió %s cuadros después", q, peor, tostring(sale)))
    REVISA(sale, "«" .. q .. "» no salió")
    REVISA((sale or 99) <= 20, "«" .. q .. "» tardó " .. tostring(sale) .. " cuadros en salir")
    if peor > TOPE_MS then peores[#peores + 1] = fmt("«%s» %.0f ms", q, peor) end
  end
  REVISA(#peores == 0, fmt("un cuadro pasa de %d ms: %s", TOPE_MS, table.concat(peores, ", ")))
end)

PASO("con los mismos resultados que de un jalón, y pintados igual", function()
  if not O.VistaBusqueda then REVISA(false, "no hay búsqueda por partes") return end
  for _, q in ipairs({ "mision", "cobre", "mapa", "zzqqxx", "m", "botin" }) do
    buscarEscribiendo(q)
    local a, pa = quien(), pintado()
    O.SetQuery(q)
    CUADROS_JUEGO(2, 30)
    local b, pb = quien(), pintado()
    REVISA(a == b, "«" .. q .. "» por partes no da lo mismo")
    REVISA(pa == pb, "«" .. q .. "» por partes no se ve igual")
  end
end)

PASO("escribir otra cosa, borrar o irte a una página a medias no deja restos", function()
  if not O.VistaBusqueda then return end
  local errores = #ERRORS
  for cuadros = 0, 14 do
    -- otra palabra a medias
    escribir("mapa") CUADROS_JUEGO(0.2, 30)
    for _ = 1, cuadros do CUADROS_JUEGO(1 / 30, 30) end
    escribir("cobre") CUADROS_JUEGO(3, 30)
    local a, pa = quien(), pintado()
    O.SetQuery("cobre") CUADROS_JUEGO(2, 30)
    REVISA(a == quien() and pa == pintado(), fmt("tras %d cuadros de «mapa», «cobre» salió distinto", cuadros))
    -- lo borras a medias
    escribir("mapa") CUADROS_JUEGO(0.2, 30)
    for _ = 1, cuadros do CUADROS_JUEGO(1 / 30, 30) end
    escribir("") CUADROS_JUEGO(2, 30)
    REVISA(not O.VistaBusqueda():IsShown(), fmt("borraste a los %d cuadros y la búsqueda sigue ahí", cuadros))
    REVISA(O.view and O.view:IsShown(), fmt("borraste a los %d cuadros y no volvió tu página", cuadros))
    -- te vas a una página a medias
    escribir("mision") CUADROS_JUEGO(0.2, 30)
    for _ = 1, cuadros do CUADROS_JUEGO(1 / 30, 30) end
    O.Select("bolsas", nil, true) CUADROS_JUEGO(2, 30)
    REVISA(not O.VistaBusqueda():IsShown() and O.page and O.page.key == "bolsas" and O.view:IsShown(), fmt("a los %d cuadros te fuiste a Bolsas y se quedó la búsqueda", cuadros))
    REVISA((caja:GetText() or "") == "", "la caja no quedó limpia")
  end
  REVISA(#ERRORS == errores, "dejó errores: " .. tostring(ERRORS[#ERRORS]))
end)

PASO("«N más» y Enter siguen", function()
  if not O.VistaBusqueda then return end
  buscarEscribiendo("mapa")
  local mas
  local function bajar(f) for _, h in ipairs({ f:GetChildren() }) do local c = rawget(h, "psControl") if c and c.psMore and h:IsShown() then mas = mas or c end bajar(h) end end
  bajar(O.VistaBusqueda())
  REVISA(mas, "no salió «N más»")
  if mas then
    local antes = #pintado()
    mas.onClick() CUADROS_JUEGO(1, 30)
    REVISA(#pintado() > antes, "«Ver todos» no enseñó más")
  end
  REVISA(O.IrAlMejor("mapa"), "Enter no llevó a nada")
end)
PRUEBA_FIN()

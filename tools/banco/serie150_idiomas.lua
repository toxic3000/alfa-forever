-- Serie 1.5.0, escenario 8: los 10 idiomas, de punta a punta.
--
-- tools/serie150.py corre esta escena una vez por idioma (esMX, esES, enUS, deDE, frFR, ptBR,
-- ruRU, koKR, zhCN, zhTW), con Alfa en ese idioma como lo elige el jugador (AlfaIdiomaDB en
-- BANCO_GUARDADAS). En cada uno: entra, abre cada página, sigue un paso de una guía con el
-- rastreador y le sale un aviso. Falla si:
--   * hay un error de Lua;
--   * se ve un texto en inglés donde ese idioma tiene su traducción (o, en español, un texto
--     en inglés);
--   * un texto no cabe en su caja (el detector de render.py, con las letras de verdad: run.py
--     lo dice como «CORTADO»; las capturas van a BANCO_CAPTURAS, una carpeta temporal).
-- Cobertura nueva de punta a punta (con HEAD, oleadas 1-2, los textos del motor seguían en Alfa_<idioma>)
-- y su detector de inglés colado es nuevo.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
local LOC = (type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma) or "esMX"
S.Escenario(8, "idioma " .. LOC)
SNAPSHOTS = {}
local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[LOC .. "-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
BANCO_LETRA = 0.64

PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
local G = rawget(_G, "AlfaGuia")
local errAntes = #ERRORS
REVISA(AlfaIdioma() == LOC, "Alfa no quedó en " .. LOC .. " (está en " .. tostring(AlfaIdioma()) .. ")")

-- Lo que dice cada texto en inglés (para ver si se coló donde no va).
local ES = LOC == "esMX" or LOC == "esES"
if ES and not rawget(_G, "AlfaNucleoIngles") then C_AddOns.LoadAddOn("Alfa_Ingles") end
local dic = (rawget(_G, "AlfaNucleoIdiomas") or {})[LOC] or {}
local ingles = {} -- texto en inglés -> { clave, ... }
local tablas = {}
for _, t in pairs(rawget(_G, "AlfaNucleoIngles") or {}) do tablas[#tablas + 1] = t end
tablas[#tablas + 1] = NS_OF("Alfa").EN -- (los de la ventana: motor/Alfa/Interfaz)
for _, t in ipairs(tablas) do
  if type(t) == "table" then
    for k, en in pairs(t) do
      if type(k) == "string" and type(en) == "string" and #en >= 4 then
        ingles[en] = ingles[en] or {}
        table.insert(ingles[en], k)
      end
    end
  end
end
REVISA(next(ingles) ~= nil, "no están los textos en inglés para comparar")
REVISA(ES or LOC == "enUS" or next(dic) ~= nil, "no cargó el diccionario de " .. LOC)
local colados, vistos = {}, {}
local function revisarIngles(donde)
  if LOC == "enUS" then return end
  for _, t in ipairs(S.Textos()) do
    local claves = ingles[t]
    if claves and not vistos[t] then
      -- (el mismo inglés puede venir de varias claves: solo se colaría si NINGUNA dice eso en este idioma)
      local otro, bien = nil, false
      for _, k in ipairs(claves) do
        local propio = ES and (k:gsub(" %[[^%]]-%]$", "")) or dic[k]
        if type(propio) ~= "string" or propio == t then bien = true break end
        otro = otro or propio
      end
      if not bien and otro then
        vistos[t] = true
        colados[#colados + 1] = ("«%s» en %s (tiene «%s»)"):format(t, donde, otro)
      end
    end
  end
end

PASO("1. cada página en " .. LOC, function()
  local n = 0
  for _, p in ipairs(O.Pages() or {}) do
    local k = type(p) == "table" and (p.key or p.id) or p
    O.Abrir(k)
    TIEMPO_CORTO(0.4)
    n = n + 1
    revisarIngles("la página " .. tostring(k))
    if O.Marco() then SNAP("pagina-" .. tostring(k), O.Marco()) end
  end
  O.Cerrar()
  REVISA(n >= 15, "solo " .. n .. " páginas")
end)

PASO("2. un paso de una guía en el rastreador", function()
  local s = G and G.Sugerencias(1)[1]
  REVISA(s, "no hay guía que sugerir")
  if not s then return end
  G.Abrir(s.id)
  for _ = 1, 3 do TIEMPO(1) end
  local r = rawget(_G, "AlfaRastreador")
  REVISA(r and r:IsVisible(), "el rastreador no salió con la guía")
  REVISA(r and #S.Textos(r) >= 2, "el rastreador no dice nada")
  revisarIngles("el rastreador")
  if r then SNAP("rastreador", r) end
end)

PASO("3. un aviso", function()
  local a0 = #S.avisos
  SlashCmdList.ALFA("llevame Durotar")
  TIEMPO_CORTO(0.5)
  local v = rawget(_G, "AlfaRutasLlevame")
  if v and v:IsVisible() then
    revisarIngles("«Llévame a…»")
    SNAP("llevame", v)
    local b = S.Clic("Durotar", v)
    TIEMPO_CORTO(0.5)
    v:Hide()
  end
  REVISA(#S.avisos > a0 or S.Dicho("Durotar") > 0 or NS_OF("Alfa_Rutas").Lineas.ALaVista(), "no salió el aviso del viaje")
  revisarIngles("el aviso")
  local K = N.Kit
  local vivos = K.AvisosVivos and K.AvisosVivos()
  if type(vivos) == "table" then for i, a in ipairs(vivos) do if i <= 2 and a.IsVisible and a:IsVisible() then SNAP("aviso" .. i, a) end end end
  TIEMPO(3)
end)

PASO("4. nada en inglés donde hay traducción, ningún error", function()
  local ni, nd = 0, 0
  for _ in pairs(ingles) do ni = ni + 1 end
  for _ in pairs(dic) do nd = nd + 1 end
  print(("   comparados con %d textos en inglés y %d de %s"):format(ni, nd, LOC))
  for i = 1, math.min(#colados, 12) do print("   INGLÉS " .. colados[i]) end
  REVISA(#colados == 0, #colados .. " textos en inglés donde " .. LOC .. " tiene el suyo: " .. table.concat(colados, "; ", 1, math.min(3, #colados)))
  local lua = 0
  for i = errAntes + 1, #ERRORS do if not tostring(ERRORS[i]):find("^serie 1%.5%.0") then lua = lua + 1 end end
  REVISA(lua == 0, lua .. " errores de Lua en " .. LOC)
end)

S.Fin(("%d capturas"):format((function() local n = 0 for _ in pairs(SNAPSHOTS) do n = n + 1 end return n end)()))

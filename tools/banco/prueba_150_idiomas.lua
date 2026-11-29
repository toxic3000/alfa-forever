-- Prueba de la 1.5.0 (C75): números, duraciones, plurales y dinero en los 10 idiomas.
--   Por idioma (su diccionario de src/Alfa_Nucleo/Idiomas y el inglés del Núcleo):
--   el separador de miles y de decimales de N.Numero; N.Duracion con sus textos
--   («%d h %02d min» de cada idioma, sin «h»/«min» en español); N.Plural con la
--   regla de cada idioma (francés 0 y 1 en singular; ruso 1 / 2-4 / 5+); y el
--   dinero en letras con las letras de cada idioma (antes salía «g s c» en
--   alemán, francés, ruso, coreano y chino), nunca con un hueco sin llenar.
PRUEBA_AREA("1.5.0 idiomas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

local IDIOMAS = { "esMX", "enUS", "deDE", "frFR", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }

-- El diccionario de un idioma (el generado, como lo carga el juego).
local function diccionario(loc)
  if loc == "esMX" then return {} end
  if loc == "enUS" then
    local M2 = {}
    local f = loadfile and loadfile("src/Alfa_Nucleo/Textos.lua")
    if f then pcall(f, "Alfa_Nucleo", M2) end
    return M2.EN or {}
  end
  local d = {}
  local f = loadfile and loadfile("src/Alfa_Nucleo/Idiomas/" .. loc .. ".lua")
  if f then
    local gl, prev = GetLocale, rawget(_G, "AlfaNucleoIdiomas")
    GetLocale = function() return loc end
    AlfaNucleoIdiomas = {}
    pcall(f)
    d = AlfaNucleoIdiomas[loc] or {}
    GetLocale, AlfaNucleoIdiomas = gl, prev
  end
  return d
end

-- Con el idioma `loc`: N.locale y los textos del Kit (que lee N.Duracion).
local function conIdioma(loc, fn)
  local d = diccionario(loc)
  local L = setmetatable({}, { __index = function(_, k) local v = d[k] if type(v) == "string" then return v end return (tostring(k):gsub(" %[[^%]]-%]$", "")) end })
  local antes = N.locale
  N.locale = loc
  CON(K, { L = L }, function() fn(d, L) end)
  N.locale = antes
end

local function huecos(s)
  local t = {}
  for h in tostring(s):gmatch("%%%d*[ds]") do t[#t + 1] = h end
  return table.concat(t, ",")
end

local MILES = { deDE = "1.234.567", ptBR = "1.234.567", frFR = "1\194\160234\194\160567", ruRU = "1\194\160234\194\160567" }
local DECIMAL = { deDE = "12,5", ptBR = "12,5", frFR = "12,5", ruRU = "12,5" }

PASO("N.Numero: miles y decimales de cada idioma", function()
  for _, loc in ipairs(IDIOMAS) do
    conIdioma(loc, function()
      local m = N.Numero(1234567)
      REVISA(m == (MILES[loc] or "1,234,567"), loc .. ": 1234567 sale «" .. m .. "»")
      local d = N.Numero(12.5)
      REVISA(d == (DECIMAL[loc] or "12.5"), loc .. ": 12.5 sale «" .. d .. "»")
      REVISA(N.Numero(-0.01) == "0", loc .. ": -0.01 no sale «0»")
    end)
  end
end)

PASO("N.Duracion: con los textos de cada idioma, sin huecos ni letras de otro idioma", function()
  local CLAVES = { "%d h %02d min", "%d h", "%d min %02d s", "%d min", "%d s" }
  for _, loc in ipairs(IDIOMAS) do
    conIdioma(loc, function(d, L)
      for _, k in ipairs(CLAVES) do
        if d[k] then REVISA(huecos(d[k]) == huecos(k), loc .. ": «" .. k .. "» se tradujo con otros huecos: «" .. d[k] .. "»") end
        if loc ~= "esMX" and loc ~= "enUS" then REVISA(d[k], loc .. ": falta la traducción de «" .. k .. "»") end
      end
      local casos = { { 3725, L["%d h %02d min"], 1, 2 }, { 7200, L["%d h"], 2 }, { 125, L["%d min %02d s"], 2, 5 }, { 120, L["%d min"], 2 }, { 9, L["%d s"], 9 } }
      for _, c in ipairs(casos) do
        local t = N.Duracion(c[1])
        local esperado = string.format(c[2], c[3], c[4])
        REVISA(t == esperado and not t:find("%%"), loc .. ": " .. c[1] .. " s sale «" .. t .. "» (se esperaba «" .. esperado .. "»)")
      end
      REVISA(N.Duracion(40, true) == string.format(L["%d min"], 1), loc .. ": 40 s redondeado no es «1 min»")
    end)
  end
end)

PASO("N.Plural: la regla de cada idioma y sus traducciones", function()
  REVISA(N.FormaPlural(0, "frFR") == 1 and N.FormaPlural(1, "frFR") == 1 and N.FormaPlural(2, "frFR") == 3, "francés: 0 y 1 no van en singular")
  REVISA(N.FormaPlural(21, "ruRU") == 1 and N.FormaPlural(22, "ruRU") == 2 and N.FormaPlural(25, "ruRU") == 3 and N.FormaPlural(11, "ruRU") == 3
    and N.FormaPlural(12, "ruRU") == 3, "ruso: 21 / 22 / 25 / 11 / 12 mal")
  REVISA(N.FormaPlural(0, "deDE") == 3 and N.FormaPlural(1, "deDE") == 1, "alemán: solo el 1 es singular")
  REVISA(N.Plural(22, "%d tarea", "%d задания||%d заданий", "ruRU") == "22 задания" and N.Plural(25, "%d tarea", "%d задания||%d заданий", "ruRU") == "25 заданий",
    "ruso: las dos formas del plural («||») no se eligen bien")
  for _, loc in ipairs(IDIOMAS) do
    conIdioma(loc, function(_, L)
      for _, n in ipairs({ 0, 1, 2, 5, 11, 21, 22, 25 }) do
        local t = N.Plural(n, L["%d misión"], L["%d misiones"])
        REVISA(t:find(tostring(n), 1, true) and not t:find("%%") and not t:find("||", 1, true), loc .. ": " .. n .. " misiones sale «" .. t .. "»")
      end
    end)
  end
end)

PASO("El dinero en letras: las de cada idioma y el oro con sus miles", function()
  REVISA(N.LetrasDinero, "falta N.LetrasDinero (Nucleo.lua)")
  local LETRAS = { esMX = "o", enUS = "g", deDE = "g", frFR = "po", ptBR = "o", ruRU = "з", zhCN = "金", zhTW = "金" }
  local COBRE = { esMX = "c", enUS = "c", deDE = "k", frFR = "pc", ptBR = "c", ruRU = "м", zhCN = "铜", zhTW = "銅" }
  for _, loc in ipairs(IDIOMAS) do
    conIdioma(loc, function()
      local t = N.DineroTexto(123456789):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      local oro = loc == "deDE" or loc == "ptBR" and "12.345" or (loc == "frFR" or loc == "ruRU") and "12\194\160345" or "12,345"
      if loc == "deDE" then oro = "12.345" end
      REVISA(t:find(oro, 1, true), loc .. ": el oro no tiene los miles de su idioma: «" .. t .. "»")
      if LETRAS[loc] then
        REVISA(t:find(oro .. LETRAS[loc], 1, true) and t:find("89" .. COBRE[loc], 1, true), loc .. ": las letras del dinero no son las de su idioma: «" .. t .. "»")
      end
      REVISA(not t:find("%%"), loc .. ": el dinero quedó con un hueco: «" .. t .. "»")
    end)
  end
end)

PRUEBA_FIN()

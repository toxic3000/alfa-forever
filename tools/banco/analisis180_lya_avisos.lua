-- Análisis de la 1.8.0 (equipo voz de Lya): qué avisos de Alfa salen más y cuáles dice Lya, en el día de
-- juego del banco (prueba_140_dia.lua, 7 días). No es una prueba: cuenta y lo imprime.
--   python -I tools/escena.py analisis180_lya_avisos.lua   (ANALISIS_ESCENA=prueba_170_dia.lua: otra escena de juego)
-- Imprime: «AVISO <n> <firma> · <clave>» (llamadas a K.Aviso por tipo), «LYA_AVISO <n> ...» (los que salieron
-- por su globo), «GLOBO <n> <de>» (globos de Lya por su origen) y los globos por hora del reloj del banco.
-- También: «REPETIDA» (la misma frase dos veces en la semana, sin pedirla), «ASTERISCOS» (globos con *acción*),
-- «LARGOS» (globos de más de 120 letras) y el largo medio de los avisos que dijo Lya.
--   ANALISIS_LYA_FRECUENCIA=normal: Lya platica como en «Normal» (para ver repetirse lo que nunca sale en «Lo importante»).
local N = AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")

local llamadas, porLya, globos, largos = {}, {}, {}, {}
local porId, porTexto, asteriscos, masDe120, avisoLargo = {}, {}, 0, 0, {}
local enAviso = false
local Ce = Ly.Cerebro
local frec = os.getenv("ANALISIS_LYA_FRECUENCIA")
if frec and Ce then Ce.Frecuencia = function() return frec end end
-- Letras que se ven (sin colores ni íconos); una letra china o coreana cuenta doble.
local function letras(s)
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", "")
  local n = 0
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local b = ch:byte()
    n = n + ((b >= 0xE3 and b <= 0xED) and 2 or 1)
  end
  return n
end
local t0 = GetTime()
local function clave(o)
  local U = N.Uso
  if U and U.ClaveAviso then
    local ok, c = pcall(U.ClaveAviso, o)
    if ok and c then return c end
  end
  return tostring(o.alfaFirma or "?") .. " · " .. tostring(o.id or o.clave or o.titulo or "?")
end
local function sumar(t, k) t[k] = (t[k] or 0) + 1 end

local kAviso = K.Aviso
K.Aviso = function(o, ...)
  if type(o) == "table" then
    local r = { kAviso(o, ...) }
    if o.alfaFirma == nil and K.FirmaDe then local _, c = K.FirmaDe(o) o.alfaFirma = c or false end
    sumar(llamadas, clave(o) .. (o.pedido and " (pedido)" or ""))
    return unpack(r)
  end
  return kAviso(o, ...)
end
local porLyaAntes = K.AvisoPorLya
K.AvisoPorLya = function(o, ...)
  enAviso = true
  local ok, dijo = pcall(porLyaAntes, o, ...)
  enAviso = false
  if not ok then error(dijo) end
  if dijo == true and type(o) == "table" then sumar(porLya, clave(o)) end
  return dijo
end
local UI = Ly.UI
local hablar = UI.Hablar

UI.Hablar = function(c, ...)
  if enAviso and type(c) == "table" then c.alfaAviso = true end
  if type(c) == "table" then
    local de = c.pedido and "pedido" or (c.importante and "importante" or "suelto")
    sumar(globos, de)
    local t = type(c.texto) == "string" and c.texto or ""
    largos[#largos + 1] = #t
    if t:find("%*[^%*]+%*") then asteriscos = asteriscos + 1 end
    if letras(t) > 120 then masDe120 = masDe120 + 1 print("LARGO " .. letras(t) .. " " .. t) end
    if not c.pedido then
      if c.id then sumar(porId, c.id) end
      sumar(porTexto, t)
    end
    if c.alfaAviso then avisoLargo[#avisoLargo + 1] = letras(t) end
  end
  return hablar(c, ...)
end

local escena = os.getenv("ANALISIS_ESCENA") or "prueba_140_dia.lua"
print("ESCENA " .. escena)
dofile("tools/banco/" .. escena)

local function imprimir(nombre, t)
  local l = {}
  for k, n in pairs(t) do l[#l + 1] = { k, n } end
  table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  for i = 1, math.min(#l, 40) do print(("%s %d %s"):format(nombre, l[i][2], l[i][1])) end
end
imprimir("AVISO", llamadas)
imprimir("LYA_AVISO", porLya)
imprimir("GLOBO", globos)
local horas = math.max(1 / 60, (GetTime() - t0) / 3600)
local total = 0
for _, n in pairs(globos) do total = total + n end
local sinPedir = (globos.importante or 0) + (globos.suelto or 0)
local rep = 0
for k, n in pairs(porId) do if n > 1 then rep = rep + n - 1 print(("REPETIDA %d veces la frase %s"):format(n, k)) end end
for k, n in pairs(porTexto) do if n > 1 then print(("REPETIDO %d veces el texto: %s"):format(n, k)) end end
local suma = 0
for _, n in ipairs(avisoLargo) do suma = suma + n end
print(("AVISOS_LYA %d, largo medio %.1f letras"):format(#avisoLargo, #avisoLargo > 0 and suma / #avisoLargo or 0))
print(("REPETIDAS %d · ASTERISCOS %d · LARGOS %d"):format(rep, asteriscos, masDe120))
print(("GLOBOS %d en %.1f h del banco: %.2f por hora (sin pedir: %.2f)"):format(total, horas, total / horas, sinPedir / horas))

-- banco: BANCO_LENGUA=ruRU
-- Prueba de la 1.9.0 (textos, mejora 7): la tarjeta de aviso (K.Aviso) con los textos MÁS largos de lo traducido en la 1.8.2 a la 1.8.9.
--
-- De cada lista de tools/banco/referencia/textos190.lua (títulos, botones y cuerpos; la hace tools/textos_largos.py) toma, en la lengua de
-- la escena, los 4 más largos ya traducidos y arma tarjetas con ellos: título largo, cuerpo largo, botón largo y una segunda acción.
-- Con la letra normal y con la enorme. El detector del banco (render.py) dice CORTADO / SALE si algo no cabe en la tarjeta.
-- En las 10 lenguas: python -I tools/lenguas.py --escenas prueba_190_avisos_largos.lua
dofile("tools/banco/referencia/textos190.lua")
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
BANCO_LETRA = nil
PRUEBA_AREA("1.9.0 avisos con los textos más largos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
for _, n in ipairs({ "AlfaLyaLoba", "AlfaInicioAviso", "AlfaRastreador", "AlfaNavArrow" }) do
  local f = rawget(_G, n)
  if type(f) == "table" and f.Hide then f:Hide() end
end
local LOC = (type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma) or "esMX"
local function largo(s) local n = 0 for _ in tostring(s):gmatch("[^\128-\191]") do n = n + 1 end return n end
local function rellenar(s) return (s:gsub("%%s", "Mariscal Dughan"):gsub("%%d", "12")) end
-- los k más largos de una lista, por lo que mide su traducción (los huecos ya llenos)
local function masLargos(lista, k)
  local v = {}
  for _, clave in ipairs(lista) do
    local t = N.TextoDe(clave)
    local ok, lleno = pcall(function() return rellenar(t) end)
    if ok and lleno and lleno ~= "" then v[#v + 1] = { lleno, largo(lleno) } end
  end
  table.sort(v, function(a, b) return a[2] > b[2] end)
  local out = {}
  for i = 1, math.min(k, #v) do out[i] = v[i][1] end
  return out
end
local T, B, C = masLargos(TEXTOS190.titulos, 4), masLargos(TEXTOS190.botones, 4), masLargos(TEXTOS190.cuerpos, 4)
local function cerrarTodos()
  for _, a in ipairs(K.Avisos and K.Avisos() or {}) do if a.alfaVivo and a.Cerrar then a:Cerrar() end end
end
local function fondo()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(980, 760)
  f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints(f)
  t:SetColorTexture(0.18, 0.24, 0.16, 1)
  f:Show()
  return f
end
for _, modo in ipairs({ "normal", "enorme" }) do
  PASO("avisos con lo más largo, letra " .. modo, function()
    K.PonerNivelLetra(modo == "normal" and 0 or 2)
    RUN_TIMERS(2)
    cerrarTodos()
    local f = fondo()
    local ancla = K.AnclaAvisos()
    ancla:ClearAllPoints()
    ancla:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -30)
    local lista = {}
    for i = 1, 3 do
      local a = K.Aviso({ pedido = true, lya = false, modulo = ({ "ruta", "bolsas", "mazmorras" })[i], titulo = T[i] or "T", texto = C[i] or "C",
        accion = { texto = B[i] or "B", alClic = function() end }, acciones = { { texto = B[i + 1] or "B", alClic = function() end } }, duracion = 600 })
      if type(a) == "table" then
        if not a:IsShown() then a:Show() end
        a:SetAlpha(1)
        lista[#lista + 1] = a
      end
    end
    if K.RecolocarAvisos then K.RecolocarAvisos() end
    REVISA(#lista == 3, "no salieron los tres avisos (" .. #lista .. ")")
    SNAP("190-avisos-" .. modo, f, lista)
    f:Hide()
    cerrarTodos()
    if K.MovibleVolver then pcall(K.MovibleVolver, "avisos") end
  end)
end
K.PonerNivelLetra(0)
PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- Análisis (1.8.4, datos): cuadros largos de la Enciclopedia al abrirla, escribir en su buscador y cambiar de tipo.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.8.4 enciclopedia")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local Me = AlfaNucleo.Medidas
local causas = {}
local causa = Me.Causa
Me.Causa = function(que, t) causas[#causas + 1] = string.format("%s %.1f", tostring(que), t) return causa(que, t) end
local umbral = tonumber(os.getenv("ALFA_UMBRAL") or "9")
local function cuadros(titulo, n)
  local peor = 0
  for i = 1, n do
    causas = {}
    local b = ms()
    CUADROS_JUEGO(1 / 60, 60)
    local d = ms() - b
    if d > peor then peor = d end
    if d > umbral then print(string.format("  [%s] cuadro %d: %.1f ms  %s", titulo, i, d, table.concat(causas, " | "))) end
  end
  print(string.format("%s: peor cuadro %.1f ms", titulo, peor))
end
local function hallar(f, nombre)
  if f:GetObjectType() == "EditBox" then return f end
  for _, h in ipairs({ f:GetChildren() }) do local r = hallar(h) if r then return r end end
end
local function escribir(caja, q)
  caja:SetText(q)
  local fn = caja:GetScript("OnTextChanged") if fn then fn(caja, true) end
end
local t0 = ms()
AlfaEnciclopedia.Abrir("pnj")
print(string.format("Abrir: %.1f ms", ms() - t0))
cuadros("abrir pnj", 400)
local caja = hallar(rawget(_G, "AlfaEnciclopediaVentana"))
for _, q in ipairs({ "l", "lo", "lob", "lobo", "ra", "rat" }) do
  escribir(caja, q)
  cuadros("escribir «" .. q .. "»", 120)
end
for _, tipo in ipairs({ "objeto", "mision", "raro", "montura", "mascota", "pnj" }) do
  t0 = ms()
  AlfaEnciclopedia.Abrir(tipo)
  print(string.format("Abrir %s: %.1f ms", tipo, ms() - t0))
  cuadros("tipo " .. tipo, 300)
end
escribir(caja, "")
cuadros("limpiar", 120)
PRUEBA_FIN()

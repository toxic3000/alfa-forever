-- banco: BANCO_FIEL=1
-- Análisis (1.8.4, datos): cuadros largos al abrir fichas de la Enciclopedia y sus datos de botín (reloj de la máquina).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.8.4 fichas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local Me = AlfaNucleo.Medidas
local causas = {}
local causa = Me.Causa
Me.Causa = function(que, t) causas[#causas + 1] = string.format("%s %.1f", tostring(que), t) return causa(que, t) end
local umbral = tonumber(os.getenv("ALFA_UMBRAL") or "10")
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
  print(string.format("%-34s peor cuadro %.1f ms", titulo, peor))
end
AlfaEnciclopedia.Abrir("pnj") cuadros("calentar", 500)
local casos = {
  { "pnj", 11520 }, { "pnj", 7800 }, { "pnj", 1 }, { "objeto", 2589 }, { "objeto", 12000 }, { "objeto", 19019 }, { "objeto", 4625 },
  { "mision", 1 }, { "mision", 783 }, { "raro", 3 }, { "montura", 458 }, { "mascota", 4 },
}
for _, c in ipairs(casos) do
  local t0 = ms()
  local ok, e = pcall(AlfaEnciclopedia.Abrir, c[1], c[2])
  print(string.format("Abrir %s %s: %.1f ms %s", c[1], tostring(c[2]), ms() - t0, ok and "" or tostring(e)))
  cuadros("ficha " .. c[1] .. " " .. tostring(c[2]), 120)
end
if AlfaEnciclopedia.BotinZona then
  for _, z in ipairs({ 1429, 1411, 1519, "m36" }) do
    local t0 = ms()
    pcall(AlfaEnciclopedia.BotinZona, z)
    print(string.format("BotinZona %s: %.1f ms", tostring(z), ms() - t0))
    cuadros("botinZona " .. tostring(z), 200)
  end
end
PRUEBA_FIN()

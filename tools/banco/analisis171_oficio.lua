-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): la misión de cada rango de oficio y los grupos excluyentes, para comparar el antes y el después.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.1 misión del rango")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local AD, Of = AlfaDatos, NS_OF("Alfa_Rutas").OficiosGuia
for _, fac in ipairs({ "A", "H" }) do
  for _, linea in ipairs({ 129, 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393 }) do
    for _, tope in ipairs({ 75, 150, 225 }) do
      local a = debugprofilestop()
      local q = Of.MisionRango(AD, linea, tope, { fac = fac })
      local d = debugprofilestop() - a
      print(string.format("RANGO %s %d %d -> %s", fac, linea, tope, q and q.id or "nada"))
      if d > 5 then print(string.format("TARDA %.1f ms", d)) end
    end
  end
end
local Mi = NS_OF("Alfa_Comodidades").Misiones or NS_OF("Alfa_Comodidades")
local f = Mi.CierraOtras or NS_OF("Alfa_Comodidades").CierraOtras
print("CierraOtras", f and "sí" or "no")
if f then
  local a = debugprofilestop()
  f(2) print(string.format("TARDA cierraOtras %.1f ms", debugprofilestop() - a))
  local n = 0
  AD.Cada("misiones", function(q) local m = AD.Mision(q) if m and m.exclusiva and m.exclusiva > 0 then local r = f(q) if r then n = n + 1 print("CIERRA " .. q .. " " .. r) end end end)
  print("CIERRAN", n)
end
PRUEBA_FIN()

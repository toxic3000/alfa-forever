-- Análisis 1.5.6 (economia-mundo, mapa): cuántas capas y ajustes tiene el mapa, por grupo. Solo mide.
--   ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_mapa_capas.lua
PRUEBA_AREA("analisis 1.5.6 capas")
PRUEBA_ENTRAR()
PASO("capas", function()
  local l = AlfaMundo.Capas()
  local por, on = {}, 0
  for _, c in ipairs(l) do
    por[c.grupo or "?"] = (por[c.grupo or "?"] or 0) + 1
    print(string.format("   capa %-26s %-20s %s %s", tostring(c.id), tostring(c.grupo), c.activa and "ON " or "off", tostring(c.nombre)))
    if c.activa then on = on + 1 end
  end
  print("CAPAS: " .. #l .. " en total, " .. on .. " encendidas de fábrica")
  for g, n in pairs(por) do print(string.format("   grupo %-22s %d", tostring(g), n)) end
  local O = AlfaNucleo.Ventana
  local n = 0
  for _, pag in ipairs({ "mundo" }) do
    if O and O.ControlesDe then local cs = O.ControlesDe(pag) n = cs and #cs or 0 end
  end
  print("CONTROLES página mundo (O.ControlesDe): " .. tostring(n))
end)
PRUEBA_FIN()

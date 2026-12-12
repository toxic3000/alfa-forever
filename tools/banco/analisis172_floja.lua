-- Análisis de la 1.7.2 (34): la pieza más floja de muchos personajes, y cuánto tarda. FLOJA_SALIDA=archivo (ids y lugares).
PRUEBA_AREA("analisis 1.7.2 floja")
local CASOS = {
  { "Alianza", "Humano", "WARRIOR", 35 }, { "Alianza", "Humano", "WARRIOR", 12 }, { "Horda", "Orco", "WARRIOR", 22 }, { "Horda", "Orco", "HUNTER", 45 },
  { "Alianza", "Enano", "PRIEST", 18 }, { "Horda", "Trol", "MAGE", 28 }, { "Alianza", "Elfo de la noche", "DRUID", 40 }, { "Horda", "No-muerto", "ROGUE", 52 },
  { "Alianza", "Humano", "PALADIN", 60 }, { "Horda", "Tauren", "SHAMAN", 60 }, { "Alianza", "Gnomo", "WARLOCK", 6 },
}
local k = tonumber(os.getenv("FLOJA_CASO") or 1)
local c = CASOS[k]
JUGADOR({ bando = c[1], raza = c[2], clase = c[3], nivel = c[4], oficios = os.getenv("FLOJA_OFICIO") and { [tonumber(os.getenv("FLOJA_OFICIO"))] = { c[4] * 5, 300 } } or {} })
debugprofilestop = function() return os.clock() * 1000 end
GetMoney = function() return c[4] * c[4] * 400 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
PASO("busca", function()
  for _, f in ipairs({ 3, 7, 16, 0 }) do
    F172.Vestir({ floja = f, vacias = c[4] < 30 and { 2, 13, 14 } or nil })
    local r, seg, peor, n, listo, quien = F172.Buscar()
    print(("FLOJA caso %d %s %s %d floja=%d: %s en %.2f s, %d cuadros, peor pedazo %.1f ms (%s)"):format(k, c[3], c[1], c[4], f, listo and "listo" or "SIN ACABAR", seg, n, peor or -1, tostring(quien)))
    if type(r) == "table" then
      local s = {}
      for a, b in pairs(r) do s[#s + 1] = a .. "=" .. tostring(b) end
      table.sort(s)
      print("FLOJA   " .. table.concat(s, " "))
      print("FLOJA   " .. tostring(NS_OF("Alfa_Builds").Floja.Texto(r)))
    else print("FLOJA   " .. tostring(r)) end
  end
end)
PRUEBA_FIN()

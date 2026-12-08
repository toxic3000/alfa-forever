-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): las caminatas de verdad de las guías de un bando (metas seguidas a pie), para la auditoría
-- de la flecha. NAV_BANDO=Alianza|Horda. Escribe NAV_SALIDA (una tabla de Lua). Solo lee.
PRUEBA_AREA("1.5.9b caminatas")
local format, floor, sqrt = string.format, math.floor, math.sqrt
local BANDO = os.getenv("NAV_BANDO") or "Alianza"
JUGADOR({ bando = BANDO, nivel = 60, vuelos = {} })
local cam = CAMINANTE({ c = BANDO == "Alianza" and 0 or 1, wx = BANDO == "Alianza" and -8949 or -618, wy = BANDO == "Alianza" and -132 or -4251, fps = 30 })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local G, P = AlfaGuia, AlfaGuia._p
local AD = AlfaDatos
AD.Cargar()
local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
cargar("Alfa_Guias")
for k = 1, 3 do cargar("Alfa_Guias_" .. BANDO .. "_" .. k) end
local fa = BANDO == "Alianza" and "A" or "H"
local vistos, out = {}, {}
local n = 0
for _, f in ipairs(G.Lista({ categoria = "nivel", todas = true })) do
  if f.faccion == fa then
    local pasos = P.Pasos(f.id) or {}
    local c, x, y, ant
    for i, p in ipairs(pasos) do
      for _, o in ipairs(p.objetivos) do
        local ok, w = pcall(P.Lugar, o, c or cam.c, x or cam.x, y or cam.y)
        if ok and type(w) == "table" and w.c and w.wx then
          if c and (c == w.c or os.getenv("NAV_LEJOS")) then
            local d = sqrt((w.wx - x) ^ 2 + (w.wy - y) ^ 2)
            local c2 = w.c
            if os.getenv("NAV_LEJOS") and (d >= 900 or c2 ~= c) or not os.getenv("NAV_LEJOS") and d >= 30 and d <= 1500 then
              local k = format("%d:%d:%d:%d:%d:%d", w.c, c, floor(x / 25), floor(y / 25), floor(w.wx / 25), floor(w.wy / 25))
              if not vistos[k] then
                vistos[k] = true
                n = n + 1
                out[n] = format("{ %q, %d, %q, %d, %.1f, %.1f, %.1f, %.1f, %s, %d, %d },", f.id, i, o.tipo, c, x, y, w.wx, w.wy, w.alt and format("%.1f", w.alt) or "false", floor(d), w.c)
              end
            end
          end
          c, x, y = w.c, w.wx, w.wy
        end
      end
    end
  end
end
print("CAMINATAS", BANDO, n)
local fh = io.open(os.getenv("NAV_SALIDA"), "wb")
fh:write("return {\n" .. table.concat(out, "\n") .. "\n}\n")
fh:close()
PRUEBA_FIN("1.5.9b caminatas")

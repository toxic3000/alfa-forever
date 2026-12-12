-- banco: BANCO_FIEL=1
-- Análisis de la 1.7.2 (no es una prueba): las misiones que escoge un plan para subir de nivel (P.SubirHasta), con lo que dan y
-- lo que tardan. RINDE_BANDO=Alianza|Horda. SUBIR_DE=archivo: además mide, con esta versión, los planes de otra (sus líneas PLAN|).
PRUEBA_AREA("1.7.2 planes para subir")
local BANDO = os.getenv("RINDE_BANDO") or "Alianza"
local CASOS = BANDO == "Alianza" and {
  { 1429, 0.48, 0.42, 2, "Villanorte" }, { 1429, 0.43, 0.65, 6, "Villadorada" }, { 1436, 0.56, 0.47, 12, "Colina del Centinela" },
  { 1433, 0.28, 0.46, 18, "Villa del Lago" }, { 1431, 0.75, 0.46, 24, "Villa Oscura" }, { 1437, 0.10, 0.58, 25, "Menethil" },
  { 1432, 0.36, 0.48, 12, "Thelsamar" }, { 1426, 0.47, 0.52, 5, "Kharanos" }, { 1439, 0.37, 0.44, 13, "Auberdine" },
  { 1440, 0.35, 0.49, 21, "Astranaar" }, { 1417, 0.46, 0.46, 34, "Refugio de la Zaga" }, { 1446, 0.52, 0.28, 43, "Gadgetzan" },
} or {
  { 1411, 0.43, 0.68, 2, "Valle de los Retos" }, { 1411, 0.52, 0.42, 6, "Cerrotajo" }, { 1412, 0.46, 0.59, 7, "Poblado Pezuna" },
  { 1420, 0.61, 0.52, 6, "Rémol" }, { 1421, 0.45, 0.41, 13, "El Sepulcro" }, { 1413, 0.52, 0.30, 14, "El Cruce" },
  { 1413, 0.45, 0.59, 21, "Campamento Taurajo" }, { 1440, 0.74, 0.60, 24, "Avanzada Espolon" }, { 1424, 0.62, 0.20, 25, "Molino Tarren" },
  { 1441, 0.45, 0.50, 28, "Poblado Viento Libre" }, { 1417, 0.74, 0.36, 35, "Sentencia" }, { 1446, 0.52, 0.28, 43, "Gadgetzan" },
}
local NIVEL = 35
JUGADOR({ bando = BANDO, raza = BANDO == "Alianza" and "Humano" or nil, clase = "WARRIOR", nivel = NIVEL })
local ulAntes = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return NIVEL end return ulAntes(u, ...) end
UnitEffectiveLevel = UnitLevel
C_QuestLog.IsQuestFlaggedCompleted = function() return false end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)
AlfaDatos.Cargar()
if N.Viaje.Cargar then N.Viaje.Cargar() end
N.Viaje._p.sincrono = true
local Ru = NS_OF("Alfa_Rutas")
local P, Cr, I, C = Ru.Plan, Ru.Cerrar, Ru.Indice, Ru.BD
local function nada() end
local otra = {}
if os.getenv("SUBIR_DE") then
  for l in io.lines(os.getenv("SUBIR_DE")) do
    local caso, ids = l:match("^PLAN|([^|]+)|([%d ]*)")
    if caso then otra[caso] = ids end
  end
end
local function medir(ids, desde)
  local partes, xp, sin = {}, 0, 0
  for q in ids:gmatch("%d+") do
    q = tonumber(q)
    local r = C.Mision(q)
    local pm = r and I.PasosMision(r, desde)
    if pm then pm.q = r partes[#partes + 1] = pm xp = xp + (tonumber(Ru.XPMision(q)) or 0) else sin = sin + 1 end
  end
  local _, _, calc = Cr.EnOrden(partes, desde, nada, { cupo = Ru.Cupo() })
  return #partes, xp, calc.segundos, sin
end
for _, c in ipairs(CASOS) do
  PASO(c[5], function()
    NIVEL = c[4]
    FIEL_POSICION_MAPA(c[1], c[2], c[3])
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(3)
    local desde, idx = Ru.Aqui(), nil
    I.Pedir(function(x) idx = x end)
    for _ = 1, 4000 do if idx then break end CUADROS_JUEGO(0.5, 20) end
    local ctx = { p = I.Jugador(), nivel = c[4], real = c[4], pos = desde, ancla = desde, usadas = {}, puntos = {}, xp = 0, oro = 0 }
    local pt = { quests = {}, notas = {} }
    P.SubirHasta(ctx, c[4] + 2, pt, idx, nada)
    local ids = table.concat(pt.antes, " ")
    print(("PLAN|%s|%s"):format(c[5], ids))
    for _, x in ipairs({ { "esta", ids }, { "otra", otra[c[5]] } }) do
      if x[2] then
        local n, xp, seg, sin = medir(x[2], desde)
        print(("MIDE|%s|%s|misiones %d|xp %d|min %.0f|xph %.0f|sin %d"):format(c[5], x[1], n, xp, seg / 60, xp / math.max(1, seg) * 3600, sin))
      end
    end
  end)
end
PRUEBA_FIN("1.7.2 subir")

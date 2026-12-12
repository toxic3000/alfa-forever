-- banco: BANCO_FIEL=1
-- Analisis de la 1.7.2 (no es una prueba): cuanto da cada mision que «Misiones cerca» mete sola, y por cuanto tiempo.
-- RINDE_BANDO=Alianza|Horda. Saca, por caso, la ruta de hoy y cada mision: xp, enemigos, segundos que suma y xp por hora.
PRUEBA_AREA("1.7.2 lo que rinde cada mision")
local BANDO = os.getenv("RINDE_BANDO") or "Alianza"
local CASOS = BANDO == "Alianza" and {
  { 1429, 0.43, 0.65, 7, "Villadorada" }, { 1436, 0.56, 0.47, 13, "Colina del Centinela" }, { 1433, 0.28, 0.46, 18, "Villa del Lago" },
  { 1431, 0.75, 0.46, 26, "Villa Oscura" }, { 1437, 0.10, 0.58, 25, "Menethil" }, { 1432, 0.36, 0.48, 14, "Thelsamar" },
  { 1417, 0.46, 0.46, 36, "Refugio de la Zaga" }, { 1434, 0.36, 0.11, 35, "Nesingwary" }, { 1439, 0.37, 0.44, 14, "Auberdine" },
  { 1440, 0.35, 0.49, 23, "Astranaar" }, { 1443, 0.66, 0.10, 34, "Punta de Nijel" }, { 1446, 0.52, 0.28, 44, "Gadgetzan" },
} or {
  { 1411, 0.52, 0.42, 7, "Cerrotajo" }, { 1412, 0.46, 0.59, 8, "Poblado Pezuna" }, { 1420, 0.61, 0.52, 8, "Rémol" },
  { 1421, 0.45, 0.41, 14, "El Sepulcro" }, { 1413, 0.52, 0.30, 15, "El Cruce" }, { 1413, 0.45, 0.59, 22, "Campamento Taurajo" },
  { 1442, 0.47, 0.61, 23, "Roca del Sol" }, { 1440, 0.74, 0.60, 25, "Avanzada Espolon" }, { 1424, 0.62, 0.20, 26, "Molino Tarren" },
  { 1441, 0.45, 0.50, 29, "Poblado Viento Libre" }, { 1417, 0.74, 0.36, 36, "Sentencia" }, { 1446, 0.52, 0.28, 44, "Gadgetzan" },
}
local NIVEL = 35
JUGADOR({ bando = BANDO, raza = BANDO == "Alianza" and "Humano" or nil, clase = "WARRIOR", nivel = NIVEL })
local ulAntes = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return NIVEL end return ulAntes(u, ...) end
UnitEffectiveLevel = UnitLevel
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function() return false end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)
AlfaDatos.Cargar()
if N.Viaje.Cargar then N.Viaje.Cargar() end
N.Viaje._p.sincrono = true
local Ru = NS_OF("Alfa_Rutas")
local H, Cr, I, R = Ru.Hacer, Ru.Cerrar, Ru.Indice, Ru.Rinde
local function nada() end
local visto
local orig = Cr.EnOrden
Cr.EnOrden = function(partes, desde, ceder, op)
  local a, b, calc, costo, e = orig(partes, desde, ceder, op)
  visto = { partes = partes, desde = desde, calc = calc, costo = costo }
  return a, b, calc, costo, e
end
for _, c in ipairs(CASOS) do
  PASO(c[5], function()
    NIVEL = c[4]
    FIEL_POSICION_MAPA(c[1], c[2], c[3])
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(3)
    H.Olvidar()
    visto = nil
    local res = H.Armar({ cerca = true }, nada)
    if not visto then return print(("CASO|%s|%d|sin ruta: %s"):format(c[5], c[4], tostring(res.porque))) end
    local cu = R.Cuentas(visto.calc, visto.desde, visto.costo)
    print(("CASO|%s|%d|%s|%s|seg %d|xp %s"):format(c[5], c[4], tostring(res.titulo), tostring(res.texto), visto.calc.segundos, tostring(R.XP(visto.partes))))
    local l = {}
    for _, x in pairs(cu) do l[#l + 1] = x end
    table.sort(l, function(a, b) return (a.porHora or 0) > (b.porHora or 0) end)
    for _, x in ipairs(l) do
      print(("M|%d|%s|xp %d|ene %d|seg %s|ph %s"):format(x.qid, (N.TituloMision(x.qid, "?")), x.xp, x.enemigos, tostring(x.seg and math.floor(x.seg)), tostring(x.porHora and math.floor(x.porHora))))
    end
  end)
end
PRUEBA_FIN("1.7.2 rinde")

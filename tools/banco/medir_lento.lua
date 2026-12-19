-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Medición (no es prueba): los cuadros más largos de una sesión en una PC lenta (BANCO_LENTO=2): entrar, abrir cada
-- página, pelear, subir de nivel, abrir banco. Dice los 12 peores con quién fue.
--   BANCO_PERFIL=1 python -I tools/escena.py medir_lento.lua
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
print("ENTRAR: cuadro mas largo", LENTO.Peor(0))
for _, c in ipairs(LENTO.Largos(0, 8)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
LENTO.Reiniciar()
local claves = {}
for _, p in ipairs(O.Pages()) do claves[#claves + 1] = p.key end
Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(1, 60)
LENTO.Reiniciar()
for _, k in ipairs(claves) do
  LENTO.Etiquetar("pagina " .. k)
  LENTO.EnCuadro("Select " .. k, O.Select, k, nil, true)
  local i = 0
  while O.ArmandoPagina and O.ArmandoPagina() and i < 200 do CUADROS_JUEGO(1 / 60, 60) i = i + 1 end
  CUADROS_JUEGO(0.5, 60)
end
print("PAGINAS")
for _, c in ipairs(LENTO.Largos(0, 12)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
LENTO.Reiniciar()
LENTO.Etiquetar("pelea")
FIRE_EVENT("PLAYER_REGEN_DISABLED")
CUADROS_JUEGO(3, 60)
FIRE_EVENT("PLAYER_REGEN_ENABLED")
CUADROS_JUEGO(3, 60)
print("PELEA")
for _, c in ipairs(LENTO.Largos(0, 6)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
LENTO.Reiniciar()
LENTO.Etiquetar("nivel")
local nivel = UnitLevel()
UnitLevel = function() return nivel + 1 end
FIRE_EVENT("PLAYER_LEVEL_UP", nivel + 1, 50, 20, 1, 0, 1, 1, 1, 1, 1)
CUADROS_JUEGO(8, 60)
print("NIVEL")
for _, c in ipairs(LENTO.Largos(0, 6)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
LENTO.Reiniciar()
LENTO.Etiquetar("banco")
FIRE_EVENT("BANKFRAME_OPENED")
CUADROS_JUEGO(3, 60)
FIRE_EVENT("BANKFRAME_CLOSED")
CUADROS_JUEGO(2, 60)
print("BANCO")
for _, c in ipairs(LENTO.Largos(0, 6)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
LENTO.Reiniciar()
LENTO.Etiquetar("pantalla de carga")
LENTO.BorrarCuentas()

local antesCargados = {} for n in pairs(LOADED) do antesCargados[n] = true end
PANTALLA_DE_CARGA(0, -3809, -829)
CUADROS_JUEGO(5, 60)
print("CARGA", LENTO.MasLlamadas(12))
do
  table.sort(LENTO.Muestras, function(a, b) return a[1] > b[1] end)
  local m = LENTO.Muestras[1]
  if m then
    print("MUESTRA propios", m[1], m[2], m[4])
    local k = 0
    for _, v in ipairs(m[3]) do if v[1]:find("^propio") and not v[1]:find("banco/") and not v[1]:find("mock") then print(string.format("   %4d %s", v[2], v[1])) k = k + 1 if k > 16 then break end end end
  end
end
for n in pairs(LOADED) do if not antesCargados[n] then print("   CARGO", n) end end
for _, c in ipairs(LENTO.Largos(0, 6)) do print(string.format("   %6.1f ms  %s", c.d, c.que)) end
PRUEBA_FIN()

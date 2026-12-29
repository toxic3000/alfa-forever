-- Prueba de la 2.0.0 (punto 7): Alfa se ajusta sola a una PC lenta, y solo hacia abajo.
--
-- El modo ligero era un interruptor que había que conocer. Ahora el mismo renglón dice Automático, Siempre o Nunca; en
-- automático entra con el juego lento varios minutos y sale solo. Lo que ya habías elegido se respeta. Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 modo ligero solo")
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local fps, cvars, cargando = 60, {}, false
GetFramerate = function() return fps end
C_CVar.GetCVar = function(k) return cvars[k] or "0" end
local cargandoDe = N.Cargando
N.Cargando = function() return cargando or cargandoDe() end
local function minutos(m) for _ = 1, m * 12 do RUN_TIMERS(5) end end
local anuncios = 0

PASO("de fábrica es automático, y con la PC bien no hace nada", function()
  REVISA(N.LigeroModo and N.LigeroModo() == "auto", "de fábrica no es automático")
  minutos(6)
  REVISA(N.Ligero() == false, "entró el modo ligero con 60 cuadros por segundo")
end)

PASO("lento varios minutos: entra solo y baja el tope; un rato corto, no", function()
  N.Tarea.Reiniciar()
  local normal = N.Tarea.Queda()
  fps = 17
  minutos(1)
  REVISA(N.Ligero() == false, "un minuto lento ya lo prendió")
  fps = 60 minutos(4) fps = 17
  minutos(1.5)
  REVISA(N.Ligero() == false, "minuto y medio lento ya lo prendió")
  minutos(2.5)
  REVISA(N.Ligero() == true, "4 minutos a 17 cuadros por segundo y el modo ligero no entró")
  REVISA(math.abs(N.Tarea.Queda() - normal / 2) < 0.01, "el tope de trabajo por cuadro no bajó: " .. N.Tarea.Queda() .. " de " .. normal)
  REVISA(N.Ajuste("nucleo.ligero") == false, "cambió tu ajuste")
end)

PASO("sale solo al recuperarse, no por un respiro", function()
  fps = 55 minutos(1) fps = 17 minutos(1)
  REVISA(N.Ligero() == true, "un minuto bueno ya lo apagó")
  fps = 45 minutos(4)
  REVISA(N.Ligero() == false, "el juego se recuperó y el modo ligero se quedó")
  REVISA(N.Tarea.Queda() <= 8, "el tope subió por encima de lo de siempre: " .. N.Tarea.Queda())
end)

PASO("un límite de cuadros tuyo no es una PC lenta", function()
  for _, f in ipairs({ 30, 24, 20 }) do
    fps, cvars = f - 0.3, { useMaxFPS = "1", maxFPS = tostring(f) }
    minutos(6)
    REVISA(N.Ligero() == false, "un límite de " .. f .. " cuadros lo prendió")
  end
  fps, cvars = 8, { useMaxFPSBk = "1", maxFPSBk = "8" }
  minutos(6)
  REVISA(N.Ligero() == false, "el juego en segundo plano lo prendió")
  fps, cvars = 12, { useMaxFPS = "1", maxFPS = "60" }
  minutos(4)
  REVISA(N.Ligero() == true, "12 cuadros con el límite en 60 no lo prendió")
  fps = 60 minutos(4)
  cvars = {}
end)

PASO("bajo una pantalla de carga no cuenta", function()
  fps, cargando = 5, true
  minutos(6)
  cargando = false
  REVISA(N.Ligero() == false, "contó los cuadros de la pantalla de carga")
  fps = 60 minutos(1)
end)

PASO("Siempre y Nunca mandan; lo ya elegido se respeta", function()
  fps = 60
  N.PonerAjuste("nucleo.ligero", true) -- (lo que ya era prenderlo)
  REVISA(N.LigeroModo() == "siempre" and N.Ligero() == true, "quien lo tenía prendido lo perdió")
  minutos(6)
  REVISA(N.Ligero() == true, "«Siempre» se apagó solo")
  N.PonerLigeroModo("nunca")
  fps = 12 minutos(6)
  REVISA(N.LigeroModo() == "nunca" and N.Ligero() == false, "«Nunca» se prendió solo")
  N.PonerLigeroModo("auto")
  minutos(4)
  REVISA(N.Ligero() == true, "de vuelta en automático no entró")
  N.PonerLigeroModo("nunca") RUN_TIMERS(6)
  REVISA(N.Ligero() == false, "pasar a «Nunca» no lo quitó")
  N.PonerLigeroModo("auto")
end)

PASO("un valor secreto o sin la función del juego: se queda quieto", function()
  local es = issecretvalue
  issecretvalue = function(v) return v == 3 or (es and es(v)) or false end
  fps = 3 minutos(5)
  issecretvalue = es
  REVISA(N.Ligero() == false, "leyó un valor secreto")
  local g = GetFramerate
  GetFramerate = nil minutos(1) GetFramerate = g
  fps = 60
end)

PASO("un solo renglón en Ajustes, con las tres opciones", function()
  local fila, cuantas = nil, 0
  Alfa.Fire("SHOW_OPTIONS", "bienvenida")
  for _ = 1, 20 do CUADRO_JUEGO(0.1) end
  for _, c in ipairs(ALL_FRAMES()) do
    if rawget(c, "alfaClave") == "nucleo.ligero" and rawget(c, "opciones") then fila, cuantas = c, cuantas + 1 end
  end
  if not REVISA(fila and #fila.opciones == 3, "no hay un renglón con tres opciones") then return end
  fila:Leer()
  REVISA(fila:Valor() == "auto", "el renglón no dice Automático: " .. tostring(fila:Valor()))
  REVISA(fila.opciones[1].texto == "Automático", "el texto de la opción")
end)

PASO("/alfa rendimiento lo dice", function()
  local t = table.concat(N.Medidas.Texto(1), "\n")
  REVISA(t:find("Modo ligero", 1, true), "no dice cómo está el modo ligero")
end)
PRUEBA_FIN()

-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): de quién es «EVENTO #n» en los tirones de /alfa rendimiento (el lugar del oyente en su evento; el
-- orden de carga es el mismo en el juego). ALFA_EVENTO=PLAYER_ENTERING_WORLD (o varios, con comas). Con ALFA_DIST=<build de
-- esa versión>.
PRUEBA_AREA("1.7.1 oyente")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local B = AlfaBase
local oyentes
for i = 1, 60 do local n, v = debug.getupvalue(B.Evento, i) if not n then break end if n == "oyentes" then oyentes = v end end
for ev in (os.getenv("ALFA_EVENTO") or "PLAYER_ENTERING_WORLD"):gmatch("[%w_]+") do
  for i, o in ipairs(oyentes and oyentes[ev] or {}) do
    local inf = debug.getinfo(o.fn, "S")
    print(string.format("OYENTE %s #%d  %s:%d", ev, i, inf.source:gsub("^@", ""):match("([%w_]+[/\\][%w_]+%.lua)$") or inf.source, inf.linedefined))
  end
end
PRUEBA_FIN()

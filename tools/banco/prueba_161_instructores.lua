-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.1 (rama «Calma y aguante»): el índice de instructores (AlfaDatos.Instructores) sin el tirón.
--
-- Medido: el 07/12 el trabajo de fondo más largo del juego fue de 105 y 113,5 ms (AlfaNucleoDB.medidas); la 1.5.9 lo
-- encontró en indiceInstructores (DatosPropios.lua), que partía en campos las ~7 900 líneas de pnj_info al abrir Inicio
-- (74-78 ms en el banco). Debe dar los mismos instructores, en una fracción del tiempo. Falla con la 1.6.0.
PRUEBA_AREA("1.6.1 instructores")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local AD = AlfaDatos
local format = string.format

-- La cuenta de antes (la de la 1.6.0, tal cual): la referencia de lo que debe salir y de cuánto tardaba.
local function comoAntes(crudo)
  local t = {}
  for _, b in ipairs(crudo) do
    for id, resto in string.gmatch(b, "\n(%d+)\t([^\n]*)") do
      local c, i, p = {}, 0, 1
      while true do
        local e = string.find(resto, ";", p, true)
        i = i + 1
        c[i] = string.sub(resto, p, (e or (#resto + 1)) - 1)
        if not e then break end
        p = e + 1
      end
      local f = tonumber(c[4]) or 0
      if f > 0 and math.floor(f / 16) % 2 == 1 then
        t[#t + 1] = { id = tonumber(id), tipo = tonumber(c[5]) or 0, clase = tonumber(c[6]) }
      end
    end
  end
  return t
end

PASO("los mismos instructores, sin el tirón", function()
  REVISA(AD.Cargar(), "no cargó Alfa_Datos")
  local crudo
  for i = 1, 80 do
    local n, v = debug.getupvalue(AD.Info, i)
    if not n then break end
    if n == "crudo" then crudo = v break end
  end
  -- (AD.Info no siempre ve «crudo» como upvalue: se busca en la función que arma los instructores)
  if not crudo then
    for i = 1, 80 do
      local n, v = debug.getupvalue(AD.Instructores, i)
      if not n then break end
      if n == "indiceInstructores" then
        for j = 1, 80 do
          local m, w = debug.getupvalue(v, j)
          if not m then break end
          if m == "crudo" then crudo = w break end
        end
        break
      end
    end
  end
  REVISA(type(crudo) == "table" and type(crudo.pnj_info) == "table", "no encontré pnj_info")
  if not (type(crudo) == "table" and crudo.pnj_info) then return end
  local t0 = debugprofilestop()
  local ref = comoAntes(crudo.pnj_info)
  local antes = debugprofilestop() - t0
  t0 = debugprofilestop()
  local todos = AD.Instructores()
  local ahora = debugprofilestop() - t0
  print(format("MEDIDA instructores: %d (antes %d); %.1f ms (como antes, %.1f ms)", #todos, #ref, ahora, antes))
  REVISA(#ref > 20 and #todos == #ref, format("salieron %d instructores; antes %d", #todos, #ref))
  local porId = {}
  for _, e in ipairs(ref) do porId[e.id] = e end
  local distintos = 0
  for _, id in ipairs(todos) do
    if not porId[id] then distintos = distintos + 1 end
  end
  REVISA(distintos == 0, distintos .. " instructores que antes no salían")
  -- por tipo y clase, igual que antes
  for _, q in ipairs({ { 0, 1 }, { 0, 8 }, { 1 }, { 2 }, { 3 } }) do
    local a = AD.Instructores(q[1], q[2])
    local b = 0
    for _, e in ipairs(ref) do if e.tipo == q[1] and (q[2] == nil or e.clase == q[2]) then b = b + 1 end end
    REVISA(#a == b, format("tipo %s clase %s: %d, antes %d", tostring(q[1]), tostring(q[2]), #a, b))
  end
  -- el tiempo: contra la cuenta de antes en la misma corrida (la PC puede ir cargada)
  REVISA(ahora < antes / 2, format("armar el índice tardó %.1f ms; la cuenta de antes, %.1f", ahora, antes))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()

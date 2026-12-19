-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (mejora 6): una sola voz cuando una misión queda lista.
--
-- Antes, en «Tranquilo», una misión lista salía en tu chat y además como aviso pequeño que iba a la campanita
-- (dos veces lo mismo). Ahora:
--   1. En «Tranquilo», solo la línea de tu chat (ningún aviso).
--   2. Fuera de Tranquilo se queda el aviso (trae «Llévame a entregarla») y dice que la línea ya salió en tu chat
--      (yaEnChat), para no repetirlo en la campanita.
PRUEBA_AREA("1.7.7 una sola voz")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ru = NS_OF("Alfa_Rutas")
local La = Ru and Ru.ListaAviso
-- 1.8.5: con el recuadro a la vista, la misión lista es una línea suya (prueba_185_lista_linea): aquí, el aviso de la
-- campanita, con el recuadro escondido.
if Ru and Ru.Rastreador then Ru.Rastreador.Ocultar() RUN_TIMERS(1) end

local LISTAS = {}
local function conCliente(fn)
  CON(N.Cliente, {
    MisionesDelDiario = function() local t = {} for q in pairs(LISTAS) do t[#t + 1] = q end return t end,
    ListaParaEntregar = function(q) return LISTAS[q] == true end,
    EnMision = function(q) return LISTAS[q] ~= nil end,
  }, fn)
end
local function conAvisos(fn)
  local avisos = {}
  local av, pl = K.Aviso, K.PorLya
  K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
  K.PorLya = function() return false end
  local ok, e = pcall(fn)
  K.Aviso, K.PorLya = av, pl
  if not ok then error(e, 0) end
  return avisos
end
-- Lo que pasa en el juego al quedar lista: la línea de tu chat (PartyChat) y luego el registro (ListaAviso).
local function quedaLista(q)
  local Cg = AlfaBase.ChatGrupo
  Cg.Lista("[Misión " .. q .. "]", q)
  Cg.SoltarListas()
  LISTAS[q] = true
  La.Revisar()
end

PASO("1. En «Tranquilo», solo la línea de tu chat", function()
  REVISA(La, "no existe Rutas/ListaAviso.lua")
  if not La then return end
  TIEMPO(10) -- pasado el rato de entrar (solo se aprende)
  conCliente(function() La.Revisar() end)
  local antes = #CHAT_LINEAS(1)
  local av
  CON(N, { Tranquilo = function() return true end }, function()
    conCliente(function() av = conAvisos(function() quedaLista(701) end) end)
  end)
  local listas = 0
  for _, a in ipairs(av) do if tostring(a.titulo):find("Lista para entregar", 1, true) then listas = listas + 1 end end
  REVISA(#CHAT_LINEAS(1) == antes + 1, "en Tranquilo no salió la línea de tu chat")
  REVISA(listas == 0, "en Tranquilo, además de tu chat, salió el aviso «¡Lista para entregar!» (dos veces lo mismo)")
end)

PASO("2. Fuera de Tranquilo, el aviso sabe que ya lo leíste en tu chat", function()
  if not La then return end
  local av
  CON(N, { Tranquilo = function() return false end }, function()
    conCliente(function() av = conAvisos(function() quedaLista(702) end) end)
  end)
  local a
  for _, x in ipairs(av) do if tostring(x.titulo):find("Lista para entregar", 1, true) then a = x end end
  REVISA(a, "fuera de Tranquilo no salió el aviso con «Llévame a entregarla»")
  REVISA(a and a.yaEnChat == true, "el aviso no dice que su línea ya salió en tu chat (yaEnChat)")
end)

-- (revisión 1.7.7) En el juego el orden es el contrario: el registro avisa a los 0,8 s (ListaAviso) y la línea de
-- tu chat sale a los 3 s (PartyChat junta las listas). El aviso tiene que saber que la línea viene en camino.
local function quedaListaComoElJuego(q)
  local Cg = AlfaBase.ChatGrupo
  Cg.Lista("[Misión " .. q .. "]", q) -- la línea espera JUNTAR (3 s)
  LISTAS[q] = true
  La.Revisar() -- el aviso, antes que la línea
end

PASO("3. En el orden del juego (aviso antes que la línea), fuera de Tranquilo el aviso sabe que la línea viene", function()
  if not La then return end
  local av
  CON(N, { Tranquilo = function() return false end }, function()
    conCliente(function() av = conAvisos(function() quedaListaComoElJuego(703) TIEMPO(5) end) end)
  end)
  local a
  for _, x in ipairs(av) do if tostring(x.titulo):find("Lista para entregar", 1, true) then a = x end end
  REVISA(a, "fuera de Tranquilo no salió el aviso")
  REVISA(a and a.yaEnChat == true, "en el orden del juego el aviso no sabe que su línea sale en tu chat (yaEnChat)")
end)

PASO("4. Un novato en «Tranquilo»: la primera misión lista sí se dice (en tu chat)", function()
  if not La then return end
  local antes = #CHAT_LINEAS(1)
  local av
  local guardado = AlfaCharDB and AlfaCharDB.listaDicha
  if type(AlfaCharDB) == "table" then AlfaCharDB.listaDicha = nil end
  CON(_G, { UnitLevel = function() return 3 end }, function()
    CON(N, { Tranquilo = function() return true end }, function()
      conCliente(function() av = conAvisos(function() quedaListaComoElJuego(704) TIEMPO(5) end) end)
    end)
  end)
  if type(AlfaCharDB) == "table" then AlfaCharDB.listaDicha = guardado end
  local listas = 0
  for _, a in ipairs(av) do if tostring(a.titulo):find("Lista para entregar", 1, true) then listas = listas + 1 end end
  REVISA(#CHAT_LINEAS(1) > antes or listas > 0,
    "un novato en Tranquilo no supo de su primera misión lista: ni aviso ni línea en su chat")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

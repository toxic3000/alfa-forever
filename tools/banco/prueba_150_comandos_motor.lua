-- Prueba de la 1.5.0 (paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md): los comandos que
-- hacían algo propio en la 1.4.6 vuelven con las piezas de Alfa.
--   /alfa tabs        tus guías abiertas, la que sigues con «>»
--   /alfa tab <n>     cambia a esa guía (o dice cuántas tienes)
--   /alfa where       dónde estás: zona, mapa y coordenadas
--   /alfa update      si la manada sabe de un Alfa más nuevo
--   /alfa guia        sin ninguna guía, te deja elegir una (el asistente), como el selector de la 1.4.6
-- Falla con HEAD: los cuatro primeros dicen «No conozco…» y /alfa guia solo esconde el rastreador.
PRUEBA_AREA("1.5.0 comandos del motor")
PRUEBA_ENTRAR()
local chat = {}
local am = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...) chat[#chat + 1] = tostring(m or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") return am(self, m, ...) end
local function dijo(trozo)
  for _, l in ipairs(chat) do if l:find(trozo, 1, true) then return l end end
  return nil
end
local function correr(c) chat = {} SlashCmdList.ALFA(c) RUN_TIMERS(2) end

PASO("/alfa tabs sin guías", function()
  CON(_G, { AlfaGuia = { Pestanas = function() return {} end, Actual = function() return nil end } }, function()
    correr("tabs")
  end)
  REVISA(not dijo("No conozco"), "/alfa tabs: «No conozco»")
  REVISA(dijo("No sigues ninguna guía"), "/alfa tabs sin guías no lo dice: " .. table.concat(chat, " | "))
end)

PASO("/alfa tabs y /alfa tab con dos guías", function()
  local elegida
  local G = {
    Pestanas = function()
      return { { id = "a", titulo = "Durotar (1-10)", hechos = 3, total = 20, activa = elegida == nil or elegida == 1 },
               { id = "b", titulo = "Los Baldíos (10-20)", hechos = 0, total = 40, activa = elegida == 2 } }
    end,
    ElegirPestana = function(i) elegida = i return true end,
    Actual = function() return { id = "a" } end,
  }
  CON(_G, { AlfaGuia = G }, function()
    correr("tabs")
    REVISA(dijo("1. Durotar (1-10) (3 de 20 pasos)") and dijo("2. Los Baldíos (10-20)"), "no lista las dos: " .. table.concat(chat, " | "))
    REVISA(dijo("> 1. Durotar"), "no marca la que sigues")
    correr("tab 2")
    REVISA(elegida == 2, "/alfa tab 2 no cambió de guía")
    correr("tab 9")
    REVISA(dijo("No tienes la guía 9 abierta: tienes 2."), "/alfa tab 9: " .. table.concat(chat, " | "))
  end)
end)

PASO("/alfa where", function()
  correr("where")
  REVISA(not dijo("No conozco"), "/alfa where: «No conozco»")
  REVISA(dijo("Estás en Durotar (mapa 1411), en 50.0, 50.0."), "/alfa where: " .. table.concat(chat, " | "))
end)

PASO("/alfa update", function()
  CON(_G, { AlfaManada = { VersionNueva = function() return nil end } }, function() correr("update") end)
  REVISA(dijo("No se conoce ningún Alfa más reciente"), "/alfa update sin nada nuevo: " .. table.concat(chat, " | "))
  CON(_G, { AlfaManada = { VersionNueva = function() return "1.5.1", "Toxic" end } }, function() correr("update") end)
  REVISA(dijo("Hay una versión nueva de Alfa: 1.5.1"), "/alfa update con una nueva: " .. table.concat(chat, " | "))
end)

PASO("/alfa guia sin guía abre el asistente", function()
  local R = rawget(_G, "AlfaRuta")
  REVISA(type(R) == "table" and R.Asistente, "no está AlfaRuta.Asistente")
  if not (type(R) == "table" and R.Asistente) then return end
  local pedido = false
  CON(R, { Asistente = function() pedido = true end }, function()
    CON(_G, { AlfaGuia = { Actual = function() return nil end, Pestanas = function() return {} end } }, function()
      correr("guia")
    end)
  end)
  REVISA(pedido, "/alfa guia sin guía no abrió el asistente")
end)

PRUEBA_FIN()

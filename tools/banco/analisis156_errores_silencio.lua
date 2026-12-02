-- Análisis 1.5.6 (área «errores»): un error dentro de un pcall de Alfa no
-- deja rastro. Se hace fallar a propósito una pieza que Alfa llama dentro de
-- un pcall (sin mirar el resultado) y otra que llama por un clic (K.Llamar),
-- y se cuenta qué llega a /alfa errores (N.Errores) y al manejador del juego.
--   1. Fi.Anotar (Alfa_Inicio/Ficha.lua:896, «Tus personajes»): pcall suelto.
--   2. Av.Revisar (Alfa_Comodidades/MisionesAvisos.lua:142): pcall suelto.
--   3. Un botón del Kit (K.Llamar, Kit/Tokens.lua:1762): sí avisa.
-- Hoy: 1 y 2 no dejan nada (0 en /alfa errores); 3 sí. Esta escena es la
-- prueba que debe pasar a «se anotan los tres» cuando los pcall sueltos
-- pasen por un ayudante que anote (propuesta del análisis).
-- Solo mide: no cambia nada de Alfa (lo que se rompe aquí se rompe en el banco).
PRUEBA_AREA("analisis 1.5.6 errores: lo que falla en silencio")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local manejados = 0
local h0 = geterrorhandler()
seterrorhandler(function(e, ...) manejados = manejados + 1 return h0(e, ...) end)
if N.PonerManejador then N.PonerManejador() end

local function errores() return #(N.Errores and N.Errores() or {}) end
local resultado = {}
llamadas = { ficha = 0, comerciante = 0, clic = 0 }
local function caso(nombre, romper, disparar)
  local e0, m0 = errores(), manejados
  local ok, err = pcall(romper)
  if not ok then resultado[#resultado + 1] = nombre .. ": no se pudo preparar (" .. tostring(err) .. ")" return end
  pcall(disparar)
  TIEMPO(3)
  resultado[#resultado + 1] = ("%s: /alfa errores +%d, manejador del juego +%d"):format(nombre, errores() - e0, manejados - m0)
end

local In = NS_OF("Alfa_Inicio")
caso("Ficha (Fi.Anotar en pcall suelto)", function()
  In.Ficha.Anotar = function() llamadas.ficha = llamadas.ficha + 1 error("Interface/AddOns/Alfa_Inicio/Ficha.lua:1: falla de prueba en Fi.Anotar", 0) end
end, function() SlashCmdList.ALFA("ficha") end)

local Co = NS_OF("Alfa_Comodidades")
caso("Comerciante (Av.Revisar en pcall suelto)", function()
  Co.MisionesAvisos.Revisar = function() llamadas.comerciante = llamadas.comerciante + 1 error("Interface/AddOns/Alfa_Comodidades/MisionesAvisos.lua:1: falla de prueba en Av.Revisar", 0) end
end, function()
  FIRE_EVENT("MERCHANT_SHOW")
  if Co.MisionesAvisos.Abierto then Co.MisionesAvisos.Abierto(true) end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(5)
  FIRE_EVENT("MERCHANT_CLOSED")
end)

caso("Botón del Kit (K.Llamar)", function() end, function()
  K.Llamar(function() llamadas.clic = llamadas.clic + 1 error("Interface/AddOns/Alfa_Nucleo/Kit/Tokens.lua:1: falla de prueba en un clic", 0) end)
end)

for _, l in ipairs(resultado) do print("== " .. l) end
print(("== llamadas a la pieza rota: ficha %d, comerciante %d, clic %d"):format(llamadas.ficha, llamadas.comerciante, llamadas.clic))
-- (los errores de prueba no son de Alfa: se quitan para que la escena termine limpia)
if N.BorrarErrores then N.BorrarErrores() end
for i = #ERRORS, 1, -1 do if tostring(ERRORS[i]):find("falla de prueba", 1, true) then table.remove(ERRORS, i) end end
seterrorhandler(h0)
PRUEBA_FIN()

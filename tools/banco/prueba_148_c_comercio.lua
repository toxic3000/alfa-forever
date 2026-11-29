-- Prueba de la 1.4.8 (paquete C): Comercio.
--   C57  el precio del comerciante también se lee con MERCHANT_UPDATE: los
--        objetos que el juego no tenía listos al abrir (id todavía nil) se
--        aprenden cuando llegan, sin cerrar y volver a abrir.
--   O45  las tareas largas (escaneo de la subasta, recetas) usan 3 ms por
--        cuadro y en combate se apagan de verdad (nada mira cada cuadro);
--        al terminar la pelea siguen donde iban.
--   U26  «Guíame», «Tomar todo» y «Preparar la carta» en combate ya no dicen
--        «Se puede al salir de combate.» y nada más: quedan en espera y lo
--        hacen al terminar la pelea.
--   U32  el subtítulo de la página: 60 letras o menos y punto final.
PRUEBA_AREA("1.4.8 comercio")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")

local function con(t, fn)
  local antes = {}
  for k, v in pairs(t) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(_G, k, a.v) end
  if not ok then error(e, 0) end
end

local combate = false
local icl = InCombatLockdown
local function pelea(si)
  combate = si
  InCombatLockdown = function() return combate end
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

PASO("C57: lo que llega tarde al comerciante también se aprende", function()
  local CARNE = 2672
  local listo = false
  con({
    GetMerchantNumItems = function() return 1 end,
    GetMerchantItemID = function() return listo and CARNE or nil end,
    C_MerchantFrame = { GetItemInfo = function() return listo and { price = 40, stackCount = 1 } or nil end },
    UnitName = function(u) if u == "npc" then return "Vendedor Lento" end return "Toxic" end,
    GetRealZoneText = function() return "Durotar" end,
  }, function()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(1)
    REVISA(Co.Datos().comprar[CARNE] == nil, "aprendió un precio que el juego aún no daba")
    listo = true
    FIRE_EVENT("MERCHANT_UPDATE")
    FIRE_EVENT("MERCHANT_UPDATE")
    TIEMPO(1)
    REVISA(Co.Datos().comprar[CARNE] == 40, "el objeto que llegó tarde no se aprendió con MERCHANT_UPDATE: " .. tostring(Co.Datos().comprar[CARNE]))
    FIRE_EVENT("MERCHANT_CLOSED")
  end)
end)

PASO("O45: 3 ms por cuadro y pausa en combate", function()
  REVISA(Co.PRESUPUESTO_MS == 3, "el presupuesto de las tareas no es 3 ms: " .. tostring(Co.PRESUPUESTO_MS))
  if not (Co.UsarReloj and Co.Tarea) then
    REVISA(false, "no se puede probar el presupuesto (falta Co.UsarReloj)")
    return
  end
  local t = 0
  Co.UsarReloj(function() t = t + 1 return t end) -- cada vistazo al reloj: 1 ms
  local hechos, porCuadro, cuadro = 0, {}, 0
  Co.Tarea("prueba148", function()
    for _ = 1, 30 do
      hechos = hechos + 1
      porCuadro[cuadro] = (porCuadro[cuadro] or 0) + 1
      Co.Ceder()
    end
  end)
  local function cuadroMas() cuadro = cuadro + 1 if Co.motorTareas:IsShown() then FIRE(Co.motorTareas, "OnUpdate", 0.02) end end
  cuadroMas()
  local mayor = 0
  for _, n in pairs(porCuadro) do if n > mayor then mayor = n end end
  REVISA(mayor <= 3, "una tarea usó más de 3 ms en un cuadro: " .. mayor .. " pasos de 1 ms")
  -- Pelea: el motor se apaga y la tarea no avanza.
  pelea(true)
  cuadroMas()
  local antes = hechos
  REVISA(not Co.motorTareas:IsShown(), "en combate las tareas siguen mirando cada cuadro")
  cuadroMas() cuadroMas()
  REVISA(hechos == antes, "la tarea avanzó en combate")
  pelea(false)
  REVISA(Co.motorTareas:IsShown(), "al terminar la pelea la tarea no siguió")
  for _ = 1, 40 do cuadroMas() end
  REVISA(hechos == 30, "la tarea no terminó tras la pelea: " .. hechos)
  Co.UsarReloj(debugprofilestop)
  InCombatLockdown = icl
end)

PASO("U26: en combate queda en espera y lo hace al terminar", function()
  local Li, Bz, En = Co.Lista, Co.Buzon, Co.Envios
  -- «Guíame» de la lista.
  local guiado
  pelea(true)
  Li.Guiar(2589)
  local viejo = Li.Guiar
  Li.Guiar = function(id) guiado = id end
  pelea(false)
  TIEMPO(1)
  Li.Guiar = viejo
  REVISA(guiado == 2589, "«Guíame» en combate no te guió al terminar la pelea")
  -- «Tomar todo» con el buzón abierto.
  FIRE_EVENT("MAIL_SHOW")
  local tomo = false
  pelea(true)
  Bz.Tomar()
  local vt = Bz.Tomar
  Bz.Tomar = function() tomo = true end
  pelea(false)
  TIEMPO(1)
  Bz.Tomar = vt
  REVISA(tomo, "«Tomar todo» en combate no se hizo al terminar la pelea")
  -- Si cerraste el buzón durante la pelea, nada.
  tomo = false
  pelea(true)
  Bz.Tomar()
  Bz.Tomar = function() tomo = true end
  FIRE_EVENT("MAIL_CLOSED")
  pelea(false)
  TIEMPO(1)
  Bz.Tomar = vt
  REVISA(not tomo, "con el buzón cerrado igual intentó tomar las cartas")
  InCombatLockdown = icl
end)

PASO("U32: el subtítulo de Comercio cabe y termina en punto", function()
  local sub
  for _, m in ipairs(N.modulos) do if m.id == "comercio" then sub = m.subtitulo end end
  REVISA(type(sub) == "string", "Comercio no tiene subtítulo")
  if type(sub) ~= "string" then return end
  local largo = #(sub:gsub("[\128-\191]", ""))
  REVISA(largo <= 60, ("el subtítulo de Comercio tiene %d letras (tope 60): %s"):format(largo, sub))
  REVISA(sub:sub(-1) == ".", "el subtítulo de Comercio no termina en punto: " .. sub)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN("148_c_comercio")

-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.1 (equipo de datos, punto 7): «Cómo conseguirlo» en la ficha de un objeto de la Enciclopedia.
--
-- Toxic aprobó cómo se ve: arriba «Recompensa de misión · nivel N» (y «Mejora +N % para tu rama» si te sirve); un
-- renglón por misión, de lo ya hecho (palomita) a la que te lo da, cada uno con su estado (en tu registro, te falta,
-- te falta nivel en aviso, no la puedes hacer con su razón); abajo «Seguir esta cadena» (un plan con cada misión, en
-- orden) y «Otra forma: N misiones en <Zona>», que cambia a esa cadena. Todo sale de AlfaRuta.CadenaDeObjeto, y nada
-- se repite: la cadena reemplaza la fila de misión de «Cómo se consigue» y la sección «Recompensa de misión».
-- Misiones de verdad de Arathi con un guerrero de la Alianza de nivel 36 (ruta170.lua), como prueba_181_datos_cadena:
--   4975 (a elegir de 697): 691 (en tu registro) -> 693 -> 694 -> 695 -> 696 -> 697
--   7001 (a elegir): 1200 (Alianza) o 6561 (Horda)
PRUEBA_AREA("1.8.1 datos: Cómo conseguirlo")
local TOPE_MS = 25 -- como prueba_172_paginas: lo más que puede hacer un cuadro
local gasto = 0
local cf = CreateFrame
CreateFrame = function(...) gasto = gasto + 0.12 return cf(...) end -- (lo mismo que cuesta un marco allá)
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[642] = true
T.Poner({ 1275, 303, 691 })
local N = T.Entrar()
local Ru = T.Ru
local E = NS_OF("Alfa_Enciclopedia")
local F, V = E.F, E.V

local function esperar(fn) for _ = 1, 4000 do if fn() then return true end RUN_TIMERS(1) end return fn() end
local function seccion(f, clave) for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end end
local function textos(s)
  local t = {}
  for i, fl in ipairs(s and s.filas or {}) do t[i] = tostring(fl.titulo) .. " [" .. tostring(fl.texto or "") .. "]" end
  return table.concat(t, " / ")
end
local function bloqueDe(clave)
  local B = V.Bloques()
  for _, b in ipairs(B.secciones or {}) do if b:IsShown() and b.alfaS and b.alfaS.clave == clave then return b end end
end

PASO("la ficha de 4975 dice su cadena, de lo tuyo a la que te lo da", function()
  REVISA(esperar(function() return E.DatosListos() end), "los datos de la Enciclopedia no cargaron")
  local f = F.Objeto(4975)
  local s = seccion(f, "cadena")
  REVISA(s ~= nil, "la ficha no tiene «Cómo conseguirlo»")
  if not s then return end
  REVISA(s.titulo == "Cómo conseguirlo", "el título no es «Cómo conseguirlo»: " .. tostring(s.titulo))
  REVISA(#s.filas == 6, "no son 6 renglones (691 y 693-697): " .. textos(s))
  local r1, ult = s.filas[1], s.filas[#s.filas]
  REVISA(r1 and r1.ir and r1.ir.id == 691 and r1.icono.ic == "record" and r1.icono.tono == "acento", "la primera no es la 691 en tu registro (punto, acento)")
  REVISA(r1 and tostring(r1.texto):find("en tu registro", 1, true), "la 691 no dice «en tu registro»: " .. tostring(r1 and r1.texto))
  REVISA(ult and ult.ir and ult.ir.id == 697, "la última no es la que te lo da (697)")
  for i = 2, #s.filas do
    local fl = s.filas[i]
    REVISA(fl.icono.ic == "skin-ring" and fl.icono.tono == "neutro" and tostring(fl.texto):find("te falta", 1, true),
      "un renglón que te falta no lleva su círculo o su «te falta»: " .. tostring(fl.texto))
  end
  REVISA(tostring(ult and ult.texto):find("nivel 39", 1, true) and tostring(ult.texto):find("Arathi", 1, true),
    "la 697 no dice su nivel y su zona («nivel 39 · Tierras Altas de Arathi»): " .. tostring(ult and ult.texto))
  REVISA(s.boton and s.boton.texto == "Seguir esta cadena", "no trae «Seguir esta cadena»")
  REVISA(s.otra == nil, "dice «Otra forma» y solo la da una misión")
  REVISA(tostring(f.subtitulo):find("^Recompensa de misión · nivel 39"), "arriba no dice «Recompensa de misión · nivel 39»: " .. tostring(f.subtitulo))
end)

PASO("nada repetido: ni «Recompensa de misión» ni la fila de misión de «Cómo se consigue» ni «Lo mejor» de misión", function()
  local f = F.Objeto(4975)
  REVISA(seccion(f, "quest") == nil, "sigue la sección «Recompensa de misión» con las mismas misiones")
  local o = seccion(f, "origen")
  for _, fl in ipairs(o and o.filas or {}) do
    REVISA(fl.cat ~= "mision" and fl.cat ~= "serie", "«Cómo se consigue» repite la misión: " .. tostring(fl.titulo))
  end
  REVISA(not (f.mejor and f.mejor.ir and f.mejor.ir.kind == "quest"), "«Lo mejor para ti» repite la misión")
  local vistas, repetidas = {}, 0
  for _, s in ipairs(f.secciones) do
    for _, fl in ipairs(s.filas) do
      if fl.ir and fl.ir.kind == "quest" then
        if vistas[fl.ir.id] then repetidas = repetidas + 1 end
        vistas[fl.ir.id] = true
      end
    end
  end
  REVISA(repetidas == 0, "una misión sale dos veces en la ficha: " .. repetidas)
  local primero = f.secciones[1] and f.secciones[1].clave
  REVISA(primero == "origen" or primero == "cadena", "la cadena no va arriba: va primero " .. tostring(primero))
end)

PASO("lo hecho va arriba con palomita, y con muchas, juntas", function()
  T.Entregar(691)
  for _, q in ipairs({ 693, 694, 695 }) do T.hechas[q] = true end
  Ru.Disp.Limpiar()
  local s = seccion(F.Objeto(4975), "cadena")
  REVISA(s and #s.filas == 4, "no son 4 renglones (3 hechas juntas, la 695, 696 y 697): " .. textos(s))
  if not s then return end
  REVISA(s.filas[1].icono.ic == "check" and s.filas[1].icono.tono == "exito" and s.filas[1].titulo == "3 misiones hechas antes",
    "lo hecho de antes no va junto con su palomita: " .. tostring(s.filas[1].titulo))
  REVISA(s.filas[2].ir and s.filas[2].ir.id == 695 and s.filas[2].icono.ic == "check" and tostring(s.filas[2].texto):find("hecha", 1, true),
    "la última hecha no se ve con su palomita")
  REVISA(s.filas[3].ir and s.filas[3].ir.id == 696, "la que sigue no es la 696")
  for _, q in ipairs({ 693, 694, 695 }) do T.hechas[q] = nil end
  T.hechas[691] = nil
  T.Poner({ 1275, 303, 691 })
  Ru.Disp.Limpiar()
end)

PASO("te falta nivel: en aviso, con cuántos", function()
  T.nivel = 26
  Ru.Disp.Limpiar()
  local s = seccion(F.Objeto(4975), "cadena")
  local fl = s and s.filas[2]
  REVISA(fl and fl.ir.id == 693 and fl.icono.tono == "aviso" and fl.textoTono == "aviso", "la 693 no va en aviso")
  REVISA(fl and tostring(fl.texto):find("te faltan 4 niveles", 1, true), "no dice «te faltan 4 niveles»: " .. tostring(fl and fl.texto))
  T.nivel = 36
  Ru.Disp.Limpiar()
end)

PASO("otra forma: la cambia y, si no la puedes hacer, lo dice sin botón", function()
  local f = F.Objeto(7001)
  local s = seccion(f, "cadena")
  REVISA(s and s.filas[#s.filas].ir.id == 1200 and s.boton, "7001 no empieza por la 1200 con su botón")
  REVISA(s and s.otra and tostring(s.otra.texto):find("^Otra forma: 1 misión"), "no dice «Otra forma: 1 misión…»: " .. tostring(s and s.otra and s.otra.texto))
  if not (s and s.otra) then return end
  s.otra.alClic()
  local s2 = seccion(F.Objeto(7001), "cadena")
  local ult = s2 and s2.filas[#s2.filas]
  REVISA(ult and ult.ir.id == 6561, "al clic no cambió a la 6561")
  REVISA(s2 and s2.boton == nil, "la 6561 (de la Horda) trae botón")
  REVISA(ult and ult.icono.ic == "cross" and ult.textoTono == "peligro" and (ult.texto or "") ~= "", "la que no puedes hacer no dice por qué (en peligro)")
  REVISA(s2 and s2.otra and s2.otra.texto:find("Otra forma", 1, true), "desde la 6561 no se puede volver a la otra")
  if s2 and s2.otra then s2.otra.alClic() end
  local s3 = seccion(F.Objeto(7001), "cadena")
  REVISA(s3 and s3.filas[#s3.filas].ir.id == 1200, "no volvió a la 1200")
end)

PASO("en la ventana: se ve, «Seguir esta cadena» arma el plan y la ficha cabe en un cuadro", function()
  V.Abrir({ kind = "item", id = 7001 }) RUN_TIMERS(5)
  local g0 = gasto
  V.Abrir({ kind = "item", id = 4975 })
  local costo = gasto - g0
  RUN_TIMERS(5)
  print(string.format("la ficha con su cadena: %.1f ms (tope %d)", costo, TOPE_MS))
  REVISA(costo <= TOPE_MS, string.format("abrir la ficha cuesta %.1f ms en un cuadro (tope %d)", costo, TOPE_MS))
  local b = bloqueDe("cadena")
  REVISA(b ~= nil, "la ventana no pinta «Cómo conseguirlo»")
  if not b then return end
  REVISA(b.Accion and b.Accion:IsShown(), "no se ve el botón «Seguir esta cadena»")
  REVISA(not (b.Otra and b.Otra:IsShown()), "se ve «Otra forma» sin otra forma")
  local filas = 0
  for _, r in ipairs(b.filas) do if r:IsShown() then filas = filas + 1 end end
  REVISA(filas == 6, "no se ven los 6 renglones: " .. filas)
  local r2 = b.filas[2]
  REVISA(r2 and r2.Glifo and r2.Texto:GetText() and r2.Texto:GetText():find("te falta", 1, true), "el renglón no dice su estado")
  FIRE(b.Accion, "OnClick", "LeftButton")
  RUN_TIMERS(5)
  local pl = Ru.Planes and Ru.Planes.Activo()
  REVISA(pl and pl.mision == 697, "«Seguir esta cadena» no armó el plan de la 697: " .. tostring(pl and pl.mision))
  -- la otra forma en la ventana
  V.Abrir({ kind = "item", id = 7001 }) RUN_TIMERS(5)
  local b2 = bloqueDe("cadena")
  REVISA(b2 and b2.Otra and b2.Otra:IsShown(), "en 7001 no se ve «Otra forma»")
  if b2 and b2.Otra then
    FIRE(b2.Otra, "OnClick", "LeftButton") RUN_TIMERS(5)
    local b3 = bloqueDe("cadena")
    REVISA(b3 and not b3.Accion:IsShown(), "tras cambiar a la de la Horda sigue el botón")
    F.cadenaVista[7001] = nil
  end
end)

PRUEBA_FIN()

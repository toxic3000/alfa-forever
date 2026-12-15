-- banco: BANCO_TEMPORIZADORES_REALES=1
-- Prueba de la 1.7.9 (errores, mejoras 2 y 3): aplicar talentos dice la verdad.
--
--   2: si el juego no confirma en 6 s, Alfa daba los talentos por aplicados («Listo: aprendiste…») sin mirar el árbol,
--      y olvidaba el pedido: un rechazo que llegara después ya no se veía. Ahora vuelve a leer los rangos: si nada
--      subió, dice que el juego no los confirmó; y sigue oyendo un rechazo tardío 20 s más.
--   3: con 3 puntos libres y una sola compra decía «Con tu punto libre…»; en el nivel máximo, sin puntos, decía
--      «te toca en el nivel 61».
PRUEBA_AREA("1.7.9 errores: aplicar talentos")
dofile("tools/banco/talentos177.lua")
JUGADOR({ clase = "WARRIOR", nivel = 37 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")

local b = M.BuildElegido()
REVISA(b ~= nil and #(b.talentos or {}) > 1, "el guerrero no tiene un plan de talentos")
-- Todo el plan puesto menos su último punto: lo que falta es una sola compra.
local activos = {}
for i = 1, #b.talentos - 1 do
  local t = b.talentos[i]
  activos[t[1]] = math.max(activos[t[1]] or 0, t[2])
end
local A = ARBOL177(M, "WARRIOR", b, { libres = 3, activos = activos })

local dialogos, avisos = {}, {}
local dialogoReal, avisoReal = K.Dialogo, K.Aviso
K.Dialogo = function(o) dialogos[#dialogos + 1] = o return dialogoReal(o) end
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
K.PorLya = function() return false end
local function ultimoDialogo() return dialogos[#dialogos] end
local function dijoListo(desde)
  for i = desde + 1, #avisos do
    local t = avisos[i].titulo or ""
    if t:find("Listo: aprendiste", 1, true) then return t end
  end
end
local function dijoNo(desde)
  for i = desde + 1, #dialogos do
    if dialogos[i].titulo == "No se aplicaron los talentos" then return dialogos[i] end
  end
end

PASO("3: con 3 puntos libres y una compra no dice «Con tu punto libre»", function()
  M.PedirAplicar()
  local d = ultimoDialogo()
  REVISA(d and d.titulo == "¿Aplicar estos talentos?", "no salió la vista previa de aplicar")
  local t = d and d.texto or ""
  print("PRUEBA: vista previa: " .. (t:match("^[^\n]*") or ""))
  REVISA(not t:find("Con tu punto libre", 1, true), "con 3 puntos libres dice «Con tu punto libre…»")
  REVISA(t:find("Con 1 de tus 3 puntos libres", 1, true), "no dice que usa 1 de tus 3 puntos libres: " .. (t:match("^[^\n]*") or ""))
end)

PASO("2: el juego no confirma y el árbol sigue igual: no dice «Listo»", function()
  local d = ultimoDialogo()
  if not (d and d.alAceptar) then REVISA(false, "no hay vista previa que aceptar") return end
  local compra = C_Traits.PurchaseRank
  C_Traits.PurchaseRank = function() return true end -- (el juego acepta la compra pero nunca la confirma)
  local nA, nD = #avisos, #dialogos
  d.alAceptar()
  TIEMPO(8)
  C_Traits.PurchaseRank = compra
  REVISA(not dijoListo(nA), "dice «" .. tostring(dijoListo(nA)) .. "» y ningún rango subió")
  local no = dijoNo(nD)
  REVISA(no ~= nil, "no avisa que los talentos no se aplicaron")
  REVISA(no and (no.texto or ""):find("no confirmó", 1, true), "el aviso no dice que el juego no los confirmó: " .. tostring(no and no.texto))
  TIEMPO(25)
end)

PASO("2: con el rango comprado de verdad sí dice «Listo», y un rechazo tardío se avisa", function()
  M.PedirAplicar()
  local d = ultimoDialogo()
  if not (d and d.alAceptar) then REVISA(false, "no salió la vista previa otra vez") return end
  local nA, nD = #avisos, #dialogos
  d.alAceptar()
  TIEMPO(8)
  REVISA(dijoListo(nA), "con el rango comprado no dice «Listo»")
  -- el juego lo rechaza tarde (antes de 20 s)
  FIRE_EVENT("CONFIG_COMMIT_FAILED", 1)
  TIEMPO(1)
  REVISA(dijoNo(nD), "un rechazo tardío del juego no se avisa")
  TIEMPO(25)
end)

PASO("3: en el nivel máximo sin puntos no dice «te toca en el nivel 61»", function()
  -- el último rango se deshace (el rechazo) y no quedan puntos
  local ultimo = b.talentos[#b.talentos]
  local n = A.porSpell[ultimo[1]]
  if n then n.activo = activos[ultimo[1]] or 0 end
  A.libres = 0
  M.Arbol.Invalidar()
  local nD = #dialogos
  CON(_G, { UnitLevel = function() return 60 end, GetMaxPlayerLevel = function() return 60 end }, function()
    M.PedirAplicar()
  end)
  local d = dialogos[#dialogos]
  local t = #dialogos > nD and d and d.texto or ""
  print("PRUEBA: sin puntos en el máximo: " .. t)
  REVISA(#dialogos > nD, "no dijo nada al pedir aplicar sin puntos")
  REVISA(not t:find("nivel 61", 1, true), "en el nivel máximo dice que te toca en el nivel 61")
  REVISA(t:find("nivel máximo", 1, true), "en el nivel máximo no dice que el plan pide más puntos de los que hay: " .. t)
end)

A.devolver()
K.Dialogo, K.Aviso = dialogoReal, avisoReal
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

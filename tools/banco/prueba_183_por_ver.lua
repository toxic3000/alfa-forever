-- Prueba de la 1.8.3 (frente compañía, mejora 47): lo que falta por ver, a su hora.
-- Antes: 5 cosas de /alfa confirmar esperaban a que el jugador se acordara. Ahora, donde se pueden ver, Alfa dice UNA
-- línea callada, una sola vez por cosa; fuera de ahí, nada; en combate, nada; lo ya visto no se repite.
-- Falla con el código de antes: no existe N.PorVer.
PRUEBA_AREA("1.8.3 lo que falta por ver")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local PV = N.PorVer
if not REVISA(type(PV) == "table", "no existe N.PorVer") then PRUEBA_FIN() return end
local dichas = {}
N.Datos("confirmar").abierto = true -- (1.8.3: quien abrió /alfa confirmar alguna vez; sin eso Alfa calla)
local imp = N.Imprimir
N.Imprimir = function(...) dichas[#dichas + 1] = (...) end

PASO("A: fuera de lugar, no dice nada", function()
  local grupo, dentro = false, false
  CON(_G, { IsInGroup = function() return grupo end, GetNumGroupMembers = function() return grupo and 5 or 1 end,
    IsInInstance = function() return dentro end }, function()
    REVISA(PV.Revisar() == 0 and #dichas == 0, "habló sin estar en ningún lugar")
    dentro = true
    CON(_G, { InCombatLockdown = function() return true end }, function()
      REVISA(PV.Revisar() == 0, "habló en combate")
    end)
    REVISA(PV.Revisar() == 1 and #dichas == 1, "dentro de una mazmorra no habló")
    REVISA(PV.Revisar() == 0 and #dichas == 1, "lo dijo dos veces")
    grupo = true
    local a = PV.Revisar()
    REVISA(a == 1 and #dichas == 2, "en grupo no dijo lo suyo (una a la vez)")
    print("MEDIDA LÍNEAS DICHAS: " .. PV.Dichas())
  end)
end)

PASO("B: lo ya visto no se dice", function()
  N.Probado("rutas.pidesela", "si", "ya")
  N.Probado("curacion.tonos", "si", "ya")
  local n = #dichas
  CON(_G, { IsInGroup = function() return true end, GetNumGroupMembers = function() return 5 end }, function()
    PV.Revisar() PV.Revisar()
    REVISA(#dichas == n, "repitió algo ya visto")
  end)
end)
N.Imprimir = imp
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

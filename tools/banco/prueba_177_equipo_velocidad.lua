-- Prueba de la 1.7.7: la velocidad del arma cuenta para golpes del arma (mejora 32).
--
-- Entre dos armas de dos manos con el mismo DPS, Alfa las daba iguales: `puntuar` solo suma DPS × peso. Para un guerrero de
-- armas, Golpe mortal y Torbellino pegan con el daño de un golpe del arma + poder de ataque / 14 por su velocidad: la lenta
-- pega más. Cuenta a mano (rama armas, nivel 23: peso del DPS 7, golpes 0,25; poder de ataque 600; DPS 40 las dos):
--   puesta (2,0 s): 40 × 7 = 280 puntos
--   nueva (3,6 s):  280 + 0,25 × (3,6 − 2,0) × (40 + 600 / 14) × 7 = 280 + 232,0 = 512,0  →  +82,9 %
-- La otra mano nunca cuenta la velocidad (furia con dos armas no cambia de orden en la izquierda), y si a una le falta la
-- velocidad se compara como antes.
PRUEBA_AREA("1.7.7 la velocidad del arma")
dofile("tools/banco/equipo177.lua")
Q177.PoderAtaque(600)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo
local ESPERADO = 0.25 * 1.6 * (40 + 600 / 14) * 7 / 280 * 100 -- 82,86 %

Q177.Objeto(97721, "INVTYPE_2HWEAPON", 2, 1, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 }, 2000)
Q177.Objeto(97722, "INVTYPE_2HWEAPON", 2, 1, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 }, 3600)
Q177.Objeto(97723, "INVTYPE_2HWEAPON", 2, 1, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 }, nil) -- de Forever: sin velocidad

PASO("armas: la lenta gana por lo calculado", function()
  N.PonerAjuste("gear.spec.WARRIOR", "auto")
  Q177.Poner(16, 97721)
  Q177.Bolsa({ 97722 })
  Q177.Reiniciar()
  local rama = E.Rama()
  REVISA(rama == "arms", "la rama no es armas (" .. tostring(rama) .. ")")
  local r = E.Comparar(Q177.Enlace(97722))
  local pct = r and r.pct
  REVISA(pct and math.abs(pct - ESPERADO) < 0.5, ("con el mismo DPS, la de 3,6 s no gana %.1f %% (sale %s)"):format(ESPERADO, tostring(pct)))
  REVISA(E.EsMejora(Q177.Enlace(97722)) == true, "la lenta no es mejora para Golpe mortal")
  local rv = E.Comparar(Q177.Enlace(97721))
  REVISA(rv and rv.puesto, "no sabe que la rápida es la puesta")
end)

PASO("al revés: la rápida pierde lo mismo", function()
  Q177.Poner(16, 97722)
  Q177.Bolsa({ 97721 })
  Q177.Reiniciar()
  local r = E.Comparar(Q177.Enlace(97721))
  local esperado = -232.0 / 512.0 * 100
  REVISA(r and r.pct and math.abs(r.pct - esperado) < 0.5, ("la rápida no pierde %.1f %% (sale %s)"):format(esperado, tostring(r and r.pct)))
end)

PASO("sin velocidad en una de las dos, como antes", function()
  Q177.Poner(16, 97721)
  Q177.Bolsa({ 97723 })
  Q177.Reiniciar()
  local r = E.Comparar(Q177.Enlace(97723))
  REVISA(r and r.pct and math.abs(r.pct) < 0.01, "un arma sin velocidad se compara con una cuenta a medias (" .. tostring(r and r.pct) .. ")")
end)

PASO("furia con dos armas: la izquierda no cambia de orden", function()
  N.PonerAjuste("gear.spec.WARRIOR", "fury")
  Q177.Objeto(97724, "INVTYPE_WEAPON", 2, 0, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 }, 3000)
  Q177.Objeto(97725, "INVTYPE_WEAPON", 2, 0, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20 }, 1500)
  Q177.Objeto(97726, "INVTYPE_WEAPON", 2, 0, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20 }, 2800)
  Q177.Poner(16, 97724)
  Q177.Poner(17, 97725)
  Q177.Bolsa({ 97726 })
  Q177.Reiniciar()
  local r = E.Comparar(Q177.Enlace(97726))
  REVISA(r and r.ranura == 17 and r.pct and math.abs(r.pct) < 0.01,
    "en la otra mano la velocidad cambió la cuenta (" .. tostring(r and r.ranura) .. ", " .. tostring(r and r.pct) .. ")")
  N.PonerAjuste("gear.spec.WARRIOR", "auto")
  Q177.Poner(16, nil) Q177.Poner(17, nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

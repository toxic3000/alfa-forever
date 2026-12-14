-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.7.7 (mejora 17): media hora como juega Toxic, con su cuenta de hoy y cuatro desconocidos.
--
-- Las escenas de grupo de hasta la 1.7.6 jugaban con lobos que tenían Alfa y con los ajustes de fábrica. Toxic juega
-- con sus ajustes (tools/banco/cuentas/cuenta_actual.lua: la cuenta del respaldo más nuevo, sin nombres; la arma
-- `python -I tools/fixture_wtf.py --actual`) y en grupos de gente que no tiene Alfa (GRUPO_DESCONOCIDOS de comun.lua):
-- nadie contesta por la Red y el juego solo dice qué misión lleva cada quien, a veces en secreto o con un «sí» a todo.
-- Media hora: avanza misiones que unos llevan y otros no, termina y entrega una que solo es suya, toma otra, recoge
-- botín, alguien se va y llega otro. Al final imprime
--   MEDIDA DESCONOCIDOS lineas=<al chat del grupo> solas=<de misiones que solo llevas tú> red=<ofertas por la Red que
--     nadie oye> repetidas=<tarjetas que salieron más de una vez> sinEfecto=<botones de aviso sin nada que hacer>
-- y falla si una cuenta sube contra la de la 1.7.6 (TOPE, medido con `tools/falla_antes.py --ver` en la 1.7.6).
PRUEBA_AREA("1.7.7 como tú")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar({ ajustes = false })
local K = N.Kit
local format = string.format

-- La 1.7.6, con lo mismo (cuántas salieron entonces). Una cuenta que sube es un mensaje de más.
-- (13/12, la 1.7.6 con esta escena: lineas=1 —«Misión completada» de una que también llevan party1 y party3, con el aviso
-- al grupo prendido en su cuenta—, red=1 —el saludo 1H de Alfa al grupo, que nadie oye—, lo demás 0.)
local TOPE = { lineas = 1, solas = 0, red = 1, repetidas = 0, sinEfecto = 0 }

local tarjetas, sinEfecto = {}, 0
do
  local av = K.Aviso
  K.Aviso = function(o, ...)
    if type(o) == "table" then
      local clave = tostring(o.id or "") .. " · " .. tostring(o.titulo or "") .. " · " .. tostring(o.texto or "")
      tarjetas[clave] = (tarjetas[clave] or 0) + 1
      for _, a in ipairs(type(o.acciones) == "table" and o.acciones or (type(o.accion) == "table" and { o.accion } or {})) do
        if type(a) ~= "table" or (type(a.alClic) ~= "function" and type(a.fn) ~= "function" and type(a.clic) ~= "function" and a.macro == nil and a.seguro == nil) then
          sinEfecto = sinEfecto + 1
        end
      end
    end
    return av(o, ...)
  end
end

-- Lo que lleva cada quien: 1275 la llevan party1 y party3; 204, party2 (en secreto); party4 dice «sí» a todo.
-- 657, 691 y 322 (lista) solo las llevas tú.
local SOLO_MIAS = { [657] = true, [691] = true, [322] = true, [79363] = true }
local g = GRUPO_DESCONOCIDOS(4, { [1275] = { "party1", "party3" }, [204] = { "party2" }, [1199] = "todos" },
  { secreto = { party2 = true }, siATodo = { party4 = true } })
RUN_TIMERS(3)

local function minuto(m)
  for _ = 1, m do
    TIEMPO_CORTO(30) RUN_TIMERS(1)
    TIEMPO_CORTO(30) RUN_TIMERS(1)
  end
end

PASO("media hora con cuatro desconocidos", function()
  -- (si la cuenta no entró, la escena jugaría de fábrica y no mediría lo suyo)
  REVISA(N.Ajuste and N.Ajuste("qol.hideQuestTracker") == true and N.Ajuste("qol.hideErrors") == true,
    "no juega con la cuenta de Toxic (BANCO_CUENTA_COPIA=cuenta_actual): sus ajustes no entraron")
  T.metas[657] = { { "Prisionero liberado", 0, 1, "event" } }
  T.metas[1275] = { { "Muestra corrupta", 1, 6, "item" } }
  for i = 2, 6 do
    T.metas[1275][1][2] = i
    T.Diario()
    FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player")
    FIRE_EVENT("LOOT_CLOSED")
    minuto(2)
  end
  T.Terminar(1275)
  minuto(2)
  T.metas[657][1][2] = 1
  T.Terminar(657) -- (solo tuya)
  minuto(2)
  T.Entregar(322) -- (solo tuya, lista desde antes)
  minuto(2)
  T.Entregar(657)
  minuto(2)
  T.Tomar(79363, false) -- (una nueva, solo tuya)
  minuto(3)
  g.Salir() -- (party4 se va y entran otros: el grupo se rehace)
  RUN_TIMERS(2)
  g = GRUPO_DESCONOCIDOS(3, { [1199] = "todos", [204] = { "party1" } }, {})
  minuto(3)
  T.Entregar(1275)
  minuto(5)
end)

local solas = 0
for _, l in ipairs(g.lineas) do
  for q in pairs(SOLO_MIAS) do
    local t = T.TITULOS[q]
    if t and l:find(t, 1, true) then solas = solas + 1 break end
  end
end
local repetidas = 0
for clave, n in pairs(tarjetas) do if n > 1 then repetidas = repetidas + (n - 1) print("  repetida: " .. clave:sub(1, 120) .. " x" .. n) end end
for _, l in ipairs(g.lineas) do print("  al grupo: " .. l:sub(1, 90)) end
for _, r in ipairs(g.red) do print("  a la Red: " .. r) end
local m = { lineas = #g.lineas, solas = solas, red = #g.red, repetidas = repetidas, sinEfecto = sinEfecto }
print(format("MEDIDA DESCONOCIDOS lineas=%d solas=%d red=%d repetidas=%d sinEfecto=%d", m.lineas, m.solas, m.red, m.repetidas, m.sinEfecto))

PASO("ninguna cuenta sube contra la 1.7.6", function()
  for _, k in ipairs({ "lineas", "solas", "red", "repetidas", "sinEfecto" }) do
    REVISA(m[k] <= TOPE[k], format("%s subió: %d (en la 1.7.6, %d)", k, m[k], TOPE[k]))
  end
  REVISA(m.solas == 0, "al chat del grupo salieron " .. m.solas .. " líneas de misiones que solo llevas tú")
end)

g.Salir()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

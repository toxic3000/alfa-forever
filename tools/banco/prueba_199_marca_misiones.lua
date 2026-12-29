-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9: Mis misiones marca la misión cuya recompensa te mejora, con la misma cuenta que tus bolsas.
--
-- Hasta la 1.9.8, para saberlo había que abrir el menú de cada misión («¿qué recompensa me conviene?»), y lo fijo no salía nunca.
--   M1  abrir la página no hace la cuenta (va aparte, por partes) y luego cada renglón que te mejora lo dice
--   M2  sale en las que de verdad mejoran (N.Equipo.QueMejora) y en ninguna otra
--   M3  la marca no cambia el orden de la lista
--   M4  te pones algo mejor: la marca se quita sola
--   M5  con el consejo de recompensas apagado, no hay marca; en pelea no se cuenta nada
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.9 la recompensa que te mejora")
local N = R170.Entrar()
dofile("tools/banco/floja172.lua")
local AD, E, Ru = AlfaDatos, N.Equipo, R170.Ru
local Rc = Ru.Recompensa
local ui
local function filas()
  local out = {}
  for _, l in ipairs({ ui and ui.listas, ui and ui.faltan }) do
    for _, e in ipairs(l and l.elementos or {}) do if e:IsShown() and e.alfaDatos and e.alfaDatos.qid then out[#out + 1] = e.alfaDatos end end
  end
  return out
end
local function orden() local t = {} for i, d in ipairs(filas()) do t[i] = tostring(d.qid) end return table.concat(t, " ") end
local function dice(d) return tostring(d.texto):find("Te mejora", 1, true) or tostring(d.texto):find("ranura vacía", 1, true) end
local function abrir()
  N.Emitir("SHOW_OPTIONS", "rutas")
  R170.Cuadros(function() ui = Ru.PaginaUI return ui and #filas() > 0 end, 10, 60)
end
-- ¿Mejora de verdad? (la cuenta pública, pieza por pieza)
local function mejora(q)
  local m = AD.Mision(q)
  for _, l in ipairs({ m and m.elegir or {}, m and m.recompensas or {} }) do
    for _, c in ipairs(l) do
      local r = E.QueMejora and E.QueMejora(type(c) == "table" and c.id or c)
      if r and r.mejora then return true end
    end
  end
  return false
end

F172.Vestir({ atras = 12 })
-- en su registro, además de lo suyo, dos misiones de verdad con equipo que le mejora
local puestas, lista = 0, {}
for _, q in ipairs(R170.REGISTRO) do lista[#lista + 1] = q end
AD.Cada("misiones", function(q)
  if puestas >= 2 then return true end
  local m = AD.Mision(q)
  if m and #(m.elegir or {}) >= 2 and (m.nivel or 0) >= 34 and (m.nivel or 0) <= 38 and AD.Elegible(q) and mejora(q) then
    puestas = puestas + 1
    lista[#lista + 1] = q
  end
end)
R170.Poner(lista)
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)

PASO("M1: abrir no hace la cuenta; luego lo dice", function()
  REVISA(E.QueMejora, "no hay una sola cuenta")
  local de, n = E.QueMejora, 0
  if de then E.QueMejora = function(...) if debug.traceback():find("Pagina.lua", 1, true) then n = n + 1 end return de(...) end end
  abrir()
  E.QueMejora = de
  REVISA(n == 0, "abrir la página hizo la cuenta " .. n .. " veces")
  R170.Cuadros(function() for _, d in ipairs(filas()) do if dice(d) then return true end end end, 30, 30)
  local con = 0
  for _, d in ipairs(filas()) do if dice(d) then con = con + 1 print("   " .. d.titulo .. " | " .. d.texto) end end
  REVISA(con >= 1, "ningún renglón dice que su recompensa te mejora")
end)

PASO("M2: en las que mejoran, y solo en esas", function()
  if not E.QueMejora then return end
  R170.Cuadros(nil, 3, 30)
  local hay = 0
  for _, d in ipairs(filas()) do
    local si = mejora(d.qid)
    if si then hay = hay + 1 end
    REVISA((dice(d) and true or false) == si, "«" .. d.titulo .. "» (" .. d.qid .. "): dice " .. tostring(dice(d)) .. " y es " .. tostring(si))
  end
  REVISA(hay >= 1 and hay < #filas(), "la prueba necesita de las dos: " .. hay .. " de " .. #filas())
end)

PASO("M3: la marca no mueve la lista", function()
  if not Rc.TextoMarca then return REVISA(false, "no hay marca") end
  local con = orden()
  local t = Rc.TextoMarca
  Rc.TextoMarca = function() return nil end
  Ru.Avisar("CERRAR") R170.Cuadros(nil, 2, 30)
  REVISA(orden() == con, "sin marcas el orden es otro: " .. con .. " -> " .. orden())
  Rc.TextoMarca = t
  Ru.Avisar("CERRAR") R170.Cuadros(nil, 2, 30)
end)

PASO("M4: con algo mejor puesto, se quita", function()
  if not Rc.Marca then return end
  local q
  for _, d in ipairs(filas()) do if dice(d) then q = d.qid end end
  if not REVISA(q, "sin marca que quitar") then return end
  -- te pones lo mejor de esa ranura: épicas de nivel 60 (la prueba no mira si puedes)
  local mejores = {}
  AD.CadaObjeto(function(id)
    local o = AD.Objeto(id)
    if o and o.calidad == 4 and (o.req or 0) == 60 then
      local r = E.DeCatalogo(id) and E.Puntuar(E.DeCatalogo(id))
      for _, s in ipairs(r and E.Ranuras(o.inv) or {}) do if not mejores[s] or r > mejores[s][1] then mejores[s] = { r, id } end end
    end
  end)
  for s, x in pairs(mejores) do F172.Poner(s, x[2]) end
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 5)
  RUN_TIMERS(2)
  N.Emitir("ALFA_EQUIPO")
  Ru.Avisar("CERRAR")
  local function sigue() for _, d in ipairs(filas()) do if dice(d) then return d end end end
  R170.Cuadros(function() return not sigue() end, 20, 30)
  local d = sigue()
  REVISA(not d, "sigue diciendo que te mejora: " .. tostring(d and d.texto))
end)

PASO("M5: apagado, sin marca; en pelea, sin cuentas", function()
  if not Rc.Marca then return end
  F172.Vestir({ atras = 12 })
  N.PonerAjuste("rutas.recompensaGuia", false)
  Rc.Olvidar()
  Ru.Avisar("CERRAR") R170.Cuadros(nil, 3, 30)
  for _, d in ipairs(filas()) do REVISA(not dice(d), "apagado y lo dice: " .. d.titulo) end
  N.PonerAjuste("rutas.recompensaGuia", true)
  local ic, de, n = InCombatLockdown, E.QueMejora, 0
  InCombatLockdown = function() return true end
  E.QueMejora = function(...) n = n + 1 return de(...) end
  Rc.Olvidar()
  for _, q in ipairs(R170.Vivas()) do Rc.TextoMarca(q) end
  R170.Cuadros(nil, 3, 30)
  InCombatLockdown, E.QueMejora = ic, de
  REVISA(n == 0, "en pelea contó " .. n)
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()

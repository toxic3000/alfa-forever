-- Prueba de la 1.7.0: el botín de cada criatura (D1, D3 y D4 de docs/PLAN-1.7.0.md).
--
-- Lo que pidió el jugador: «muéstrame un cerdo y dime: este cerdo puede soltar estos ítems con
-- porcentajes y todas las posibilidades». Hasta la 1.6.x Alfa tenía la tabla completa solo de 253
-- jefes (AD.Botin); de un Jabalí colmillo de piedra (113) decía un solo objeto (AD.LoQueSuelta, la
-- lista al revés con tope de 15 por objeto). Ahora el paquete a pedido Alfa_Datos_Botin (tools/botin.py)
-- trae 4 600 criaturas con todo: objetos y %, cuántos, lo de todo el mundo por calidad, oro, piel y robo.
-- Reglas que se revisan: no se carga al entrar ni en combate (y lo pedido en combate llega al salir),
-- carga en poco tiempo y memoria, y lo que viste tú se junta con lo de las bases (D3).
PRUEBA_AREA("1.7.0 botín de cada criatura")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local reloj = PERFIL_RELOJ or os.clock
local PAQ = "Alfa_Datos_Botin"

local function cargado() return C_AddOns.IsAddOnLoaded(PAQ) and true or false end
local function buscar(l, id) for i, o in ipairs(l or {}) do if o.id == id then return o, i end end end
local hay = AD and type(AD.CargarBotin) == "function" and type(AD.SueltaDe) == "function"

PASO("al entrar, el botín no se carga (pesa ~650 KB y casi nadie lo pide)", function()
  REVISA(hay, "AlfaDatos no sabe leer el botín de cada criatura (falta AD.CargarBotin / AD.SueltaDe)")
  TIEMPO(5)
  REVISA(not cargado(), "el paquete del botín se cargó solo al entrar")
end)

if not hay then
  PRUEBA_FIN()
  return
end

PASO("en combate no se carga; lo pedido en combate llega al salir", function()
  local antes = InCombatLockdown
  InCombatLockdown = function() return true end
  local corrio = 0
  REVISA(AD.CargarBotin() == false, "el botín se cargó en combate (un congelón en plena pelea)")
  REVISA(AD.MotivoBotin() == "COMBATE", "no dice que espera a que acabe la pelea (motivo: " .. tostring(AD.MotivoBotin()) .. ")")
  AD.ConBotin("prueba", function() corrio = corrio + 1 end)
  AD.ConBotin("prueba", function() corrio = corrio + 1 end) -- (la misma clave: una sola vez)
  REVISA(not cargado() and corrio == 0, "lo pedido en combate corrió en combate")
  InCombatLockdown = antes
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(1)
  REVISA(corrio == 1, "lo pedido en combate no llegó al salir de la pelea (corrió " .. corrio .. " veces)")
  REVISA(cargado() and AD.BotinListo(), "al salir de la pelea el botín no quedó cargado")
end)

PASO("cargarlo cuesta poco (tiempo y memoria)", function()
  -- Se mide en frío: se olvida todo lo cargado (también Alfa_Datos: así la memoria que queda es solo
  -- la del botín) y se vuelve a pedir.
  if AD.Olvidar then AD.Olvidar() end
  LOADED[PAQ], LOADED["Alfa_Datos"], LOADED["Alfa_Datos_Objetos"] = nil, nil, nil
  collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), reloj()
  local ok = AD.CargarBotin()
  local ms = (reloj() - t0) * 1000
  collectgarbage("collect")
  local kb = collectgarbage("count") - m0
  print(string.format("MEDIDA D4: cargar el botín de cada criatura: %.1f ms, %.0f KB que se quedan", ms, kb))
  REVISA(ok, "no cargó el botín (motivo: " .. tostring(AD.MotivoBotin()) .. ")")
  REVISA(ms < 120, string.format("cargar el botín tardó %.0f ms en el banco", ms))
  REVISA(kb < 1500, string.format("el botín se queda con %.0f KB (tope 1,5 MB)", kb))
  -- y volver a pedirlo no cuesta nada
  local t1 = reloj()
  AD.CargarBotin()
  REVISA((reloj() - t1) * 1000 < 1, "pedir el botín ya cargado vuelve a trabajar")
  -- AD.Cargar (lo de siempre) sigue cargando bien con el botín ya puesto.
  REVISA(AD.Cargar() and AD.Listo(), "Alfa_Datos dejó de cargar tras el botín")
end)

PASO("el cerdo: un Jabalí colmillo de piedra (113) dice todo lo que suelta", function()
  local r = AD.SueltaDe(113)
  REVISA(r ~= nil, "no hay botín del Jabalí colmillo de piedra (113)")
  if not r then return end
  local o = r.objetos[1]
  REVISA(o and o.id == 769 and math.abs(o.pct - 75.8) < 0.2, "lo primero no es el trozo de carne de jabalí (769, ~75,8 %)")
  REVISA(buscar(r.objetos, 3171) and buscar(r.objetos, 771), "faltan el colmillo (3171) o la crin (771)")
  for i = 2, #r.objetos do
    REVISA(r.objetos[i - 1].pct >= r.objetos[i].pct, "los objetos no van de más probable a menos")
  end
  REVISA(#r.mundo > 0 and r.mundo[1].pct > 0, "no dice lo que cae de todo el mundo (por calidad)")
  local verde = nil
  for _, m in ipairs(r.mundo) do if m.calidad == 2 then verde = m end end
  REVISA(verde and verde.nivelMin > 0 and verde.nivelMax >= verde.nivelMin, "no dice el nivel de los verdes de todo el mundo")
  REVISA(buscar(r.desuello, 2934) and buscar(r.desuello, 2318), "no dice su piel (2934, 2318)")
  REVISA(r.oro == nil, "un jabalí no suelta monedas, y dice que sí")
  REVISA(r.fuente == "bases", "no dice de dónde salen los %")
end)

PASO("oro, misión, cuántos y robo", function()
  local k = AD.SueltaDe(6) -- Alimaña kobold
  REVISA(k and k.oro and k.oro.min == 1 and k.oro.max == 4, "la alimaña kobold (6) no dice su oro (1-4 de cobre)")
  local d = AD.SueltaDe(38) -- Matón Defias
  local banda = d and buscar(d.objetos, 752)
  REVISA(banda and banda.mision and banda.pct == 80, "el pañuelo rojo (752) del matón Defias (38) no sale como de misión al 80 %")
  REVISA(d and #d.robo > 0, "no dice lo que se le roba al matón Defias")
  local b = AD.SueltaDe(116) -- Bandido Defias
  local lino = b and buscar(b.objetos, 159)
  REVISA(lino and lino.min == 1 and lino.max == 2, "el agua refrescante (159) del bandido Defias no dice 1-2")
  REVISA(AD.SueltaDe(999999) == nil and AD.SueltaDe("x") == nil and AD.SueltaDe(nil) == nil, "una criatura que no existe da algo")
end)

PASO("todas: más de 4 000 criaturas, cada % entre 0 y 100", function()
  local n = AD.Cuantos("suelta")
  REVISA(n >= 4000, "solo hay " .. n .. " criaturas con botín (antes 253 jefes; las bases traen 4 164)")
  local ids, malos, t0 = AD.Ids("suelta"), 0, reloj()
  for i = 1, #ids, 7 do
    local r = AD.SueltaDe(ids[i])
    if not r then malos = malos + 1 else
      for _, o in ipairs(r.objetos) do if not (o.pct > 0 and o.pct <= 100) then malos = malos + 1 end end
      for _, m in ipairs(r.mundo) do if not (m.pct > 0 and m.pct <= 100) then malos = malos + 1 end end
    end
  end
  local ms = (reloj() - t0) * 1000
  local leidas = math.floor((#ids + 6) / 7)
  print(string.format("MEDIDA D1: %d criaturas; leer %d: %.1f ms (%.3f ms cada una)", n, leidas, ms, ms / leidas))
  REVISA(malos == 0, malos .. " registros del botín con algo fuera de 0-100 %")
  REVISA(ms / leidas < 0.5, string.format("leer el botín de una criatura tarda %.2f ms", ms / leidas))
end)

PASO("lo que viste tú se junta (D3): tu % manda con 10 cuerpos o más", function()
  local Ap = N.Aprende
  REVISA(Ap and Ap.Datos, "no está lo aprendido (Alfa_Nucleo/Aprende.lua)")
  if not (Ap and Ap.Datos) then return end
  local d = Ap.Datos()
  d.b = d.b or {}
  d.b[113] = { k = 12, [769] = 6, [55555] = 3 }
  local r = AD.SueltaConLoVisto(113)
  REVISA(r and r.vistos == 12, "no dice cuántos cuerpos abriste")
  local carne = r and buscar(r.objetos, 769)
  REVISA(carne and carne.visto and carne.visto.n == 6 and carne.visto.k == 12, "no dice cuántas veces viste la carne")
  REVISA(carne and AD.PctBotin(carne) == 50, "con 12 cuerpos tu % (50) no manda")
  local nuevo = r and buscar(r.objetos, 55555)
  REVISA(nuevo and nuevo.fuente == "aprendido" and nuevo.pct == 25, "lo que viste y las bases no traen no sale")
  -- Con pocos cuerpos manda el de las bases.
  d.b[113] = { k = 3, [769] = 3 }
  local r2 = AD.SueltaConLoVisto(113)
  local c2 = r2 and buscar(r2.objetos, 769)
  REVISA(c2 and math.abs(AD.PctBotin(c2) - 75.8) < 0.2, "con 3 cuerpos tu 100 % pisó el de las bases")
  -- Lo de las bases nunca cambia.
  REVISA(math.abs(AD.SueltaDe(113).objetos[1].pct - 75.8) < 0.2 and AD.SueltaDe(113).vistos == nil, "lo aprendido cambió el botín de las bases")
  -- Una criatura de Forever (las bases no la traen): solo lo tuyo.
  d.b[200777] = { k = 4, [2589] = 2 }
  local f = AD.SueltaConLoVisto(200777)
  REVISA(f and f.fuente == "aprendido" and buscar(f.objetos, 2589), "una criatura de Forever no enseña lo que viste")
  d.b[113], d.b[200777] = nil, nil
end)

PASO("D3: dentro de una mazmorra y en combate el botín se cuenta; con secretos, nada", function()
  local Ap = N.Aprende
  if not (Ap and Ap.Datos and Ap.AlBotin) then return end
  local d = Ap.Datos()
  d.b = d.b or {}
  d.b[1985], d.b[200888] = nil, nil
  local function guid(tipo, id, extra) return tipo .. "-0-1-2-3-" .. id .. "-" .. (extra or "00AA") end
  local function abrir(g, enlaces, entorno)
    local antes = {}
    local campos = {
      GetNumLootItems = function() return #enlaces end,
      GetLootSlotLink = function(i) return enlaces[i] end,
      GetLootSourceInfo = function() return g, 1 end,
    }
    for k, v in pairs(entorno or {}) do campos[k] = v end
    for k, v in pairs(campos) do antes[k] = { v = rawget(_G, k) } rawset(_G, k, v) end
    local ok, e = pcall(FIRE_EVENT, "LOOT_OPENED")
    for k, a in pairs(antes) do rawset(_G, k, a.v) end
    REVISA(ok, "abrir el botín dio un error: " .. tostring(e))
  end
  local mazmorra = { IsInInstance = function() return true, "party" end }
  local pelea = { InCombatLockdown = function() return true end, UnitAffectingCombat = function() return true end }
  -- Una araña de mazmorra (1985) dentro, y otra estando en combate.
  abrir(guid("Creature", 1985, "A1"), { "item:7098", "item:4865" }, mazmorra)
  abrir(guid("Creature", 1985, "A2"), { "item:7098" }, pelea)
  abrir(guid("Creature", 1985, "A2"), { "item:7098" }, mazmorra) -- (el mismo cuerpo: no cuenta dos veces)
  local b = d.b[1985]
  REVISA(b and b.k == 2 and b[7098] == 2 and b[4865] == 1, "no contó el botín dentro de la mazmorra o en combate (k="
    .. tostring(b and b.k) .. ")")
  -- Con un enlace o un GUID secretos, esa ventana no cuenta nada (contar la mitad tuerce los %).
  abrir(guid("Creature", 1985, "A3"), { "item:7098", SECRETO("item:4865") }, mazmorra)
  abrir(SECRETO(guid("Creature", 1985, "A4")), { "item:7098" }, mazmorra)
  REVISA(b and b.k == 2 and b[7098] == 2, "contó una ventana de botín con valores secretos")
  -- Una criatura de Forever dentro de la mazmorra: su botín sí, su lugar no.
  abrir(guid("Creature", 200888, "F1"), { "item:2589" }, mazmorra)
  REVISA(d.b[200888] and d.b[200888].k == 1, "no contó el botín de una criatura de Forever en la mazmorra")
  REVISA(not (d.p[200888] and d.p[200888][1]), "guardó el lugar de una criatura dentro de una instancia")
  -- Y la ficha lo dice: «visto por ti».
  local r = AD.SueltaConLoVisto(1985)
  local seda = r and buscar(r.objetos, 4865)
  REVISA(r and r.vistos == 2 and seda and seda.visto and seda.visto.n == 1, "la ficha de la araña no dice lo que viste")
  d.b[1985], d.b[200888] = nil, nil
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

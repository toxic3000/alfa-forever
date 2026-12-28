-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (4): el oro que ya tienes en el banco.
--
-- A Toxic le faltaba oro para la montura y en su banco había 40 menas, 230 especias y 108 huevos que Alfa no contaba.
--   B1 la cuenta con el banquero: solo materiales que valen y no te hacen falta (ni misiones, ni plan, ni profesión, ni
--      candado), en un rango: el de abajo solo cuenta tantos como había a la venta, y los demás a lo del comerciante
--   B2 cerrado el banco, lo mismo con la foto y su fecha
--   B3 sale en «Listo para el 40» y en la tarjeta de la montura, y acorta las horas; sin nada que valga, no se dice nada
--   B4 con el banco abierto lleva su marca, y «Depositar» lo saca de un clic: montones enteros y hasta donde quepa
--   B6 un candado o un plan puestos después de contar mandan: «Sacar» no se lleva lo que acabas de proteger; y sin saber
--      qué te hace falta, no saca nada
--   B7 con el plan de la montura, diez botines no vuelven a armar las guías de tus profesiones; subir la habilidad, sí
--   B8 en pelea la cuenta se queda quieta, y con un solo montón la frase va en singular
--   B5 los materiales de tus profesiones salen de sus guías (solo hasta el siguiente rango); el plan, de sus metas
-- Con el código de antes no hay cuenta del banco: falla.
PRUEBA_AREA("1.9.4 oro en el banco")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 39 })
-- id = { nombre, clase, subclase, lo que paga el comerciante }
local COSAS = {
  [2772] = { "Mena de hierro", 7, 7, 150 }, [3713] = { "Especias relajantes", 7, 5, 10 }, [2319] = { "Cuero medio", 7, 6, 50 },
  [4306] = { "Paño de seda", 7, 5, 100 }, [2836] = { "Piedra basta", 7, 7, 15 }, [2592] = { "Paño de lana", 7, 5, 30 },
  [3860] = { "Barra de mitril", 7, 7, 250 }, [1015] = { "Espada", 2, 7, 5000 }, [765] = { "Hojaplata", 7, 9, 1 }, [3575] = { "Barra de hierro", 7, 7, 200 },
}
local instant, info = C_Item.GetItemInfoInstant, C_Item.GetItemInfo
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)") or "") end
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (COSAS[id] and COSAS[id][1] or "Objeto") .. "]|h|r" end
C_Item.GetItemInfoInstant = function(x) local id = idDe(x) local o = COSAS[id or 0] if not o then return instant(x) end return id, "Material", "Material", "", 134400, o[2], o[3] end
C_Item.GetItemInfo = function(x) local id = idDe(x) local o = COSAS[id or 0] if not o then return info(x) end
  return o[1], enlace(id), 1, 20, 0, "Material", "Material", 20, "", 134400, o[4], o[2], o[3], 0 end
GetItemInfoInstant, GetItemInfo = C_Item.GetItemInfoInstant, C_Item.GetItemInfo
C_Item.GetItemMaxStackSizeByID = function() return 20 end
for b = 0, 4 do BANCO_TAM[b] = 16 BANCO_BOLSAS[b] = BANCO_BOLSAS[b] or {} end
local BANCO = 6
BANCO_TAM[BANCO] = 98
local function llenar()
  BANCO_BOLSAS[BANCO] = {}
  local s = 0
  local function pon(id, ...)
    for _, n in ipairs({ ... }) do
      s = s + 1
      BANCO_BOLSAS[BANCO][s] = { itemID = id, stackCount = n, quality = 1, isLocked = false, isBound = false, iconFileID = 134400, hyperlink = enlace(id) }
    end
  end
  pon(2772, 20, 20) pon(3713, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20) -- 40 menas, 200 especias
  pon(2319, 20, 5) pon(4306, 20) pon(2836, 20, 20) pon(2592, 20) pon(1015, 1) pon(765, 20) pon(3860, 20)
end
llenar()
C_Container.UseContainerItem = function(b, s)
  local x = BANCO_BOLSAS[b] and BANCO_BOLSAS[b][s]
  if not x or b ~= BANCO then return end
  for bb = 0, 4 do for ss = 1, BANCO_TAM[bb] do
    if not BANCO_BOLSAS[bb][ss] then BANCO_BOLSAS[bb][ss] = x BANCO_BOLSAS[b][s] = nil FIRE_EVENT("BAG_UPDATE", bb) FIRE_EVENT("BAG_UPDATE", b) FIRE_EVENT("BAG_UPDATE_DELAYED") return end
  end end
end
local oro = 200000
GetMoney = function() return oro end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Bo, Co, Ru, In = NS_OF("Alfa_Bolsas"), NS_OF("Alfa_Comercio"), NS_OF("Alfa_Rutas"), NS_OF("Alfa_Inicio")
local Bb = Bo.BancoOro
if not REVISA(Bb and AlfaBolsas.OroDelBanco, "Alfa no cuenta lo que vale en el banco") then return PRUEBA_FIN("1.9.4 oro en el banco") end
local ahora = Co.Ahora()
Co.Anotar(2772, 1000, 500) -- mena: 10 de plata, 500 a la venta
Co.Anotar(3713, 200, 30)   -- especias: 2 de plata, pero solo 30 a la venta
for _, id in ipairs({ 2319, 4306, 2836, 2592 }) do Co.Anotar(id, 800, 500) end
Co.Anotar(765, 40, 500)
Co.Anotar(1015, 900000, 5)
Co.Anotar(3860, 9000, 500, 2, ahora - 20 * 86400) -- mitril: precio de hace 20 días, ya no cuenta
AlfaDatos.Cargar() AlfaDatos.PrepararIndices() RUN_TIMERS(5)
-- lo que te hace falta
local falta = Bo.FaltaDeMisiones
Bo.FaltaDeMisiones = function(id) if id == 2319 then return 6, "Pieles" end return 0 end -- 6 cueros: del montón de 20 no se toca, el de 5 sí
local materiales, plan = AlfaRuta.MaterialesOficio, AlfaRuta.PlanPide
AlfaRuta.MaterialesOficio = function() return { [2836] = 15 } end -- 15 piedras: queda un montón
AlfaRuta.PlanPide = function(id) return id == 4306 and 1 or 0 end -- la seda, para el plan
local protege = Bo.Candado.ProtegeID
Bo.Candado.ProtegeID = function(id) return id == 2592 or protege(id) end -- la lana lleva candado
local function de(r, id) for _, x in ipairs(r and r.lista or {}) do if x.id == id then return x end end end

local vivo
PASO("B1: la cuenta, con el banquero", function()
  FIRE_EVENT("BANKFRAME_OPENED") TIEMPO(3)
  vivo = Bb.Estado()
  if not REVISA(vivo, "con el banco abierto no cuenta nada") then return end
  local m, e = de(vivo, 2772), de(vivo, 3713)
  REVISA(m and m.cuantos == 40 and m.bajo == 38000 and m.alto == 38000, "las 40 menas valen 38000 (con la comisión fuera): " .. tostring(m and m.bajo) .. " a " .. tostring(m and m.alto))
  REVISA(e and e.cuantos == 200 and e.alto == 38000 and e.bajo == 30 * 190 + 170 * 10, "las especias: solo 30 a precio de subasta: " .. tostring(e and e.bajo) .. " a " .. tostring(e and e.alto))
  REVISA(de(vivo, 2836) and de(vivo, 2836).cuantos == 20, "las piedras de tu profesión: tenía que sobrar un montón: " .. tostring(de(vivo, 2836) and de(vivo, 2836).cuantos))
  REVISA(not de(vivo, 2319) or de(vivo, 2319).cuantos == 5, "tocó el montón que piden tus misiones")
  REVISA(not de(vivo, 4306), "contó la seda de tu plan")
  REVISA(not de(vivo, 2592), "contó lo que lleva candado")
  REVISA(not de(vivo, 1015), "contó equipo")
  REVISA(not de(vivo, 765), "contó lo que no vale el lugar")
  local mi = de(vivo, 3860)
  REVISA(mi and mi.donde == "comerciante" and mi.alto == 5000, "con un precio de hace 20 días tenía que contar lo del comerciante")
  REVISA(vivo.foto == nil, "en vivo no hay foto")
  -- a precio de costumbre más bajo que el de ahora: abajo, el de costumbre
  local normal = Co.Normal
  Co.Normal = function(id) return id == 2772 and 600 or normal(id) end
  local v = Co.ValorDeN(2772, 40)
  REVISA(v.bajo == 40 * 570 and v.alto == 38000, "el rango no baja al precio de costumbre: " .. v.bajo .. " a " .. v.alto)
  Co.Normal = normal
end)

PASO("B2: con la foto, y su fecha", function()
  FIRE_EVENT("BANKFRAME_CLOSED") TIEMPO(2)
  local r = Bb.Estado()
  if not REVISA(r and vivo, "sin el banquero no lo cuenta") then return end
  REVISA(r.bajo == vivo.bajo and r.alto == vivo.alto and r.montones == vivo.montones, "la foto no dice lo mismo que en vivo")
  REVISA(type(r.foto) == "number", "no trae la fecha de la foto")
  Bo.Datos.Actual().bancoVisto = time() - 14 * 86400
  Bb.Olvidar()
  local t = Bb.Linea(Bb.Estado())
  print("  " .. t:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  REVISA(t:find("hace 14 días", 1, true) and t:find("entre", 1, true), "no dice el rango o la fecha: " .. t)
  -- mientras no se sepa qué pide tu profesión, no inventa
  AlfaRuta.MaterialesOficio = function() return false end
  Bb.Olvidar()
  local nada, por = Bb.Estado()
  REVISA(nada == nil and por == "cargando", "contó sin saber qué te hace falta")
  AlfaRuta.MaterialesOficio = function() return { [2836] = 15 } end
end)

PASO("B3: en «Listo para el 40» y en la tarjeta de la montura", function()
  local Pl, Sh = Ru.Planes, N.SuHora
  Sh.Olvidar()
  local d = N.DatosPersonaje("suhora")
  d.v, d.zonas = 1, {}
  d.dias = { [date("%Y%m%d")] = { misiones = { s = 7200, x = 40000, c = 20000 } } }
  local r = Pl.Listo40()
  local t = r and Pl.TextoListo40(r, 1)
  REVISA(r and r.banco and r.banco.bajo == vivo.bajo, "el plan no trae lo del banco")
  REVISA(t and t:find("En tu banco", 1, true), "el plan no lo dice: " .. tostring(t))
  REVISA(r and r.horasPlan and math.abs((r.horasAhora - r.horasPlan) * r.ritmo - r.venta - vivo.bajo) < 2, "las horas con el plan no lo descuentan")
  In.Montura.Equitacion = function() return 0 end
  local c = In.Montura.Tarjeta()
  REVISA(c and c.texto:find("En tu banco", 1, true), "la tarjeta de la montura no lo dice")
  oro = 9000000
  REVISA(not Pl.Listo40().banco and not In.Montura.Tarjeta().texto:find("En tu banco", 1, true), "con el oro ya junto lo sigue diciendo")
  oro = 200000
end)

PASO("B4: marcado, y afuera de un clic", function()
  FIRE_EVENT("BANKFRAME_OPENED") TIEMPO(3)
  REVISA(Bb.Marca(BANCO, 1) == "subasta" and Bb.Marca(BANCO, 15) == nil, "las marcas no son las de la cuenta")
  local f = Bo.Ventana.MostrarBanco() or nil
  TIEMPO(3)
  local vistas = 0
  for b, p in pairs(Bo.Botones.Partes) do if p.separa and p.separa:IsShown() then vistas = vistas + 1 end end
  REVISA(vistas == Bb.Estado().montones, format("se ven %d marcas y valen %d montones", vistas, Bb.Estado().montones))
  -- 6 lugares libres en tus bolsas
  for b = 0, 4 do for s = 1, 16 do BANCO_BOLSAS[b][s] = BANCO_BOLSAS[b][s] or { itemID = 118, stackCount = 1, quality = 1, hyperlink = enlace(118) } end end
  for s = 1, 6 do BANCO_BOLSAS[4][s] = nil end
  FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(3)
  vistas = 0
  for _, p in pairs(Bo.Botones.Partes) do if p.separa and p.separa:IsShown() then vistas = vistas + 1 end end
  REVISA(vistas > 0 and Bb.Marca(BANCO, 1) == "subasta", "al cambiar algo en tus bolsas se borraron las marcas del banco")
  local dicho, impr = {}, N.Imprimir
  N.Imprimir = function(t) dicho[#dicho + 1] = t end
  -- el menú de «Depositar», como al pulsarlo
  local menu, pulsado = K.Menu, nil
  K.Menu = function(_, ops, _, alElegir) for _, o in ipairs(ops) do if o.valor == "sacarOro" then pulsado = o.texto alElegir(o.valor) return end end end
  local boton
  for _, w in pairs({ Bo.Ventana.DelBanco and Bo.Ventana.DelBanco() }) do boton = w.Depositar end
  if REVISA(boton, "no encuentro «Depositar»") then boton:GetScript("OnClick")(boton, "LeftButton") end
  TIEMPO(4)
  K.Menu, N.Imprimir = menu, impr
  REVISA(pulsado, "«Depositar» no lo ofrece")
  print("  " .. tostring(pulsado):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. " -> " .. tostring(dicho[1]))
  local menas, seda, cuero = 0, 0, 0
  for s = 1, 98 do local x = BANCO_BOLSAS[BANCO][s] if x then
    if x.itemID == 2772 then menas = menas + 1 elseif x.itemID == 4306 then seda = seda + 1 elseif x.itemID == 2319 and x.stackCount == 20 then cuero = cuero + 1 end end end
  REVISA(menas == 0, "lo más valioso no salió primero")
  REVISA(seda == 1 and cuero == 1, "sacó algo que te hace falta")
  local n = 0
  for s = 1, 6 do if BANCO_BOLSAS[4][s] then n = n + 1 end end
  REVISA(n == 6 and tostring(dicho[1]):find("6 montones", 1, true) and tostring(dicho[1]):find("No cupieron", 1, true), "no llenó los 6 lugares o no dijo lo que faltó")
  N.RevisarPorProbar()
  for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "bolsas.bancoOro" then
    REVISA(x.estado == "si", "no quedó para revisarlo")
    print("  " .. tostring(x.detalle))
    REVISA(tostring(x.detalle):find("6 de ", 1, true), "lo sacado se dice con el valor de todo: " .. tostring(x.detalle))
  end end
  FIRE_EVENT("BANKFRAME_CLOSED") TIEMPO(2)
end)

PASO("B5: lo de tu profesión y lo de tu plan, de donde salen", function()
  AlfaRuta.MaterialesOficio, AlfaRuta.PlanPide = materiales, plan
  Bo.FaltaDeMisiones, Bo.Candado.ProtegeID = falta, protege
  local Of, Pl = Ru.OficiosGuia, Ru.Planes
  local hab, mios = Of.Habilidad, Of.Mios
  Of.Habilidad = function(l) if l == 164 then return 130, 150 end return nil end -- Herrería 130 de 150
  Of.Mios = function() return { { linea = 164, rank = 130, max = 150 } } end
  Of.OlvidarVistas()
  local aviso = 0
  local m = AlfaRuta.MaterialesOficio(function() aviso = aviso + 1 end)
  if m == false then TIEMPO(20) REVISA(aviso > 0, "no avisó al terminar de armarla") m = AlfaRuta.MaterialesOficio() end
  local n, menos = 0, 0
  for id, c in pairs(type(m) == "table" and m or {}) do n = n + 1 REVISA(c > 0 and c == math.floor(c), "cuentas raras: " .. id .. " " .. c) end
  REVISA(n > 0, "la Herrería de 130 a 150 no pide nada")
  local def, todos = Of.Vista(164), {}
  for _, x in ipairs(def and def.pide or {}) do for id, c in pairs(x.d) do todos[id] = (todos[id] or 0) + c end end
  for _ in pairs(todos) do menos = menos + 1 end
  REVISA(menos > n, format("pide lo de toda la guía (%d materiales) y no solo lo del siguiente rango (%d)", menos, n))
  Of.Habilidad, Of.Mios = hab, mios
  local pl = Pl.Nuevo("Prueba", { { tipo = "objeto", item = 3575, cantidad = 12, nombre = "Barra de hierro" } })
  Pl.Seguir(pl.id)
  REVISA(AlfaRuta.PlanPide(3575) == 12, "tu plan pide 12 barras y dice " .. tostring(AlfaRuta.PlanPide(3575)))
  Pl.Dejar()
  REVISA(AlfaRuta.PlanPide(3575) == 0, "sin plan activo sigue pidiendo")
end)

local function cuantosEnBanco(id) local n = 0 for s = 1, 98 do local x = BANCO_BOLSAS[BANCO][s] if x and x.itemID == id then n = n + 1 end end return n end
local function deNuevo() -- el banco lleno otra vez y tus bolsas vacías, con el banquero
  FIRE_EVENT("BANKFRAME_CLOSED") TIEMPO(2)
  llenar()
  for b = 0, 4 do BANCO_BOLSAS[b] = {} end
  FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(2)
  FIRE_EVENT("BANKFRAME_OPENED") TIEMPO(3)
end

PASO("B6: un candado o un plan puestos después de contar", function()
  local Pl = Ru.Planes
  AlfaRuta.MaterialesOficio = function() return {} end
  deNuevo()
  REVISA(de(Bb.Estado(), 2772) and de(Bb.Estado(), 3713) and Bb.Marca(BANCO, 1) == "subasta", "la prueba quería las menas y las especias contadas")
  Bo.Candado.Poner(2772, nil, true)
  local pl = Pl.Nuevo("Especias", { { tipo = "objeto", item = 3713, cantidad = 200, nombre = "Especias relajantes" } })
  Pl.Seguir(pl.id)
  TIEMPO(3)
  REVISA(not de(Bb.Estado(), 2772), "con candado, sigue contando la mena")
  REVISA(not de(Bb.Estado(), 3713), "tu plan pide las especias y las sigue contando")
  REVISA(Bb.Marca(BANCO, 1) == nil, "la mena con candado conserva su marca")
  AlfaBolsas.SacarOro() TIEMPO(4)
  REVISA(cuantosEnBanco(2772) == 2, "sacó lo que tiene candado")
  REVISA(cuantosEnBanco(3713) == 10, "sacó lo que pide tu plan")
  REVISA(cuantosEnBanco(3860) == 0, "no sacó lo que sí vale (el mitril)")
  -- y con el clic justo después de poner el candado, sin esperar
  Bo.Candado.Poner(2772, nil, false) Pl.Dejar()
  deNuevo()
  REVISA(de(Bb.Estado(), 2772), "sin candado no volvió a contar la mena")
  Bo.Candado.Poner(2772, nil, true)
  AlfaBolsas.SacarOro() TIEMPO(4)
  REVISA(cuantosEnBanco(2772) == 2 and cuantosEnBanco(3713) == 0, "con el clic enseguida sacó lo del candado")
  Bo.Candado.Poner(2772, nil, false)
  -- sin saber qué piden tus profesiones, no mueve nada
  deNuevo()
  AlfaRuta.MaterialesOficio = function() return false end
  REVISA(not AlfaBolsas.SacarOro(), "sacó sin saber qué te hace falta")
  TIEMPO(3)
  REVISA(cuantosEnBanco(2772) == 2, "movió algo sin saber qué te hace falta")
  FIRE_EVENT("BANKFRAME_CLOSED") TIEMPO(2)
  AlfaRuta.MaterialesOficio = materiales
end)

PASO("B7: diez botines no rearman tus profesiones", function()
  local Of, Pl = Ru.OficiosGuia, Ru.Planes
  local hab, mios, fondo = Of.Habilidad, Of.Mios, Of.EnFondo
  local rango, armadas = 130, 0
  Of.Habilidad = function(l) if l == 164 then return rango, 150 end return nil end
  Of.Mios = function() return { { linea = 164, rank = rango, max = 150 } } end
  Of.EnFondo = function(...) armadas = armadas + 1 return fondo(...) end
  FIRE_EVENT("NEW_RECIPE_LEARNED", 1)
  local p = Pl.DesdePlantilla("montura")
  Pl.Seguir(p.id)
  Pl.Tarjeta() TIEMPO(20) Pl.Tarjeta() TIEMPO(5)
  REVISA(Bb.Estado(), "la prueba quería algo que contar en el banco")
  armadas = 0
  for _ = 1, 10 do FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(2) Pl.Tarjeta() TIEMPO(3) end
  print("  guías armadas en 10 botines: " .. armadas)
  REVISA(armadas == 0, "diez botines armaron " .. armadas .. " veces la guía de Herrería")
  rango = 131
  FIRE_EVENT("SKILL_LINES_CHANGED") TIEMPO(2) Pl.Tarjeta() TIEMPO(20) Pl.Tarjeta() TIEMPO(3)
  REVISA(armadas >= 1, "subió la habilidad y no volvió a mirar qué pide")
  Of.Habilidad, Of.Mios, Of.EnFondo = hab, mios, fondo
  Pl.Dejar()
end)

PASO("B8: en pelea no parpadea; un solo montón, en singular", function()
  AlfaRuta.MaterialesOficio = function() return {} end
  Bb.Olvidar()
  local antes = Bb.Estado()
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  local r = Bb.Estado()
  REVISA(antes and r and r.bajo == antes.bajo, "un botín en pelea borró la cuenta del banco")
  InCombatLockdown = pelea
  local t = Bb.Linea({ montones = 1, bajo = 20000, alto = 20000 })
  print("  " .. t:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  REVISA(t:find("1 montón que no te hace falta vale ", 1, true), "con un solo montón: " .. t)
  REVISA(Bb.Linea({ montones = 2, bajo = 20000, alto = 20000 }):find("2 montones que no te hacen falta valen ", 1, true), "con dos montones, mal")
  AlfaRuta.MaterialesOficio = materiales
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN("1.9.4 oro en el banco")

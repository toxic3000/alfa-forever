-- Prueba de la 1.5.0, paquete 4 (comodidades sin el motor).
--
-- Las comodidades que se quedaban en el motor (los botones del paso, el mapa
-- de vuelo, la piedra, comprar y reponer, las recompensas, «la charla de una
-- opción», «¿cuerpo o ángel?», la experiencia) ahora son de Alfa, con los
-- mismos ajustes «qol.*» y lo guardado de siempre; el equipo (globo, bolsas,
-- recompensas) lo juzga N.Equipo en todo Alfa. Y las mejoras R45, R48, R49,
-- R58, C59, C60, O46, O49, U69 y O75. Cada paso falla con el código de antes
-- (tools/falla_antes.py).
PRUEBA_AREA("1.5.0 comodidades")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MC = NS_OF("Alfa_Comodidades")
local MCo = NS_OF("Alfa_Comercio")
local MCu = NS_OF("Alfa_Curacion")
local MV = NS_OF("Alfa_Vista")
local Ca = MC.Calidad

local impreso = {}
local imprimirReal = N.Imprimir
N.Imprimir = function(...) impreso[#impreso + 1] = table.concat({ ... }, " ") return imprimirReal(...) end
local function dijo(trozo)
  for _, t in ipairs(impreso) do if tostring(t):find(trozo, 1, true) then return true end end
  return false
end

-- Una guía de Alfa de mentira con el formato de AlfaGuia.PasoVivo (Paso.lua);
-- la de verdad (src/Alfa_Rutas/Motor.lua) vuelve al final.
local GUIA_REAL = rawget(_G, "AlfaGuia")
local paso = { objetivos = {} }
local function guia(objetivos)
  paso = { objetivos = objetivos }
  rawset(_G, "AlfaGuia", { PasoVivo = function() return 1, paso end })
  N.Emitir("ALFA_GUIA_PASO")
  TIEMPO(1)
end

local FAB = {
  itemButton = true, targetButton = true, targetPlate = true, targetAnnounce = false, rareButton = true, hearthButton = true,
  markTarget = false, pingTarget = false, markMob = "8", markNpc = "1", buttonScale = 1, buttonTextSide = "right",
  xpTracker = true, xpTargetMark = true, boostedRest = true, buyGoals = false, restock = true,
  rewardHighlight = true, rewardAutoPick = false, rewardEquip = false, wearOffer = true,
  flightAutoOpen = true, flightHighlight = true, flightAutoTake = false, stepGossip = true, skipGossip = true,
  autoBind = false, deathHelper = true,
}

PASO("los ajustes de siempre, con sus valores de fábrica, y Alfa las hace", function()
  REVISA(Ca.FABRICA and Ca.FABRICA.itemButton ~= nil, "Calidad.lua no trae los ajustes de los botones")
  for k, v in pairs(FAB) do
    REVISA(N.AjusteDeFabrica("qol." .. k) == v, "qol." .. k .. " no vale de fábrica lo de siempre: " .. tostring(N.AjusteDeFabrica("qol." .. k)))
  end
  for _, k in ipairs({ "itemButton", "flightAutoOpen", "skipGossip", "rewardAutoPick", "deathHelper", "buyGoals", "restock" }) do
    REVISA(AlfaComodidades.PROPIAS[k], "qol." .. k .. " no es de Alfa")
    REVISA(Ca.Manda(k), "con la cesión del puente, Alfa no hace qol." .. k)
  end
  -- La cuenta de la experiencia y el equipo: el motor los hace aunque estén
  -- apagados para él; Alfa solo sin el motor (nunca dos a la vez).
  REVISA(Ca.SIN_PUERTA and Ca.SIN_PUERTA.xpTracker, "la experiencia no espera a que el motor se vaya")
  REVISA(not AlfaComodidades.PROPIAS.xpTracker, "xpTracker se le quita al motor mientras sigue (Hoy y la guía la leen)")
  CON(AlfaBase, { ComodidadesApagadas = { xpTracker = true } }, function()
    REVISA(Ca.Manda("xpTracker"), "con el motor apagado para eso, Alfa no cuenta la experiencia")
  end)
end)

PASO("el paso vivo sin el motor (AlfaGuia)", function()
  local Pa = MC.Paso
  REVISA(Pa and Pa.Actual, "falta Paso.lua") if not Pa then return end
  rawset(_G, "AlfaGuia", nil)
  REVISA(Pa.Actual() == nil and #Pa.Abiertos() == 0, "sin AlfaGuia hay paso")
  guia({ { tipo = "subir", nivel = 12.4 }, { tipo = "piedra", hecho = true }, { tipo = "usar", objeto = 5000 }, { tipo = "ir", estado = "na" } })
  REVISA(#Pa.Abiertos() == 2, "los abiertos no son 2: " .. #Pa.Abiertos())
  REVISA(Pa.Hay("usar") and not Pa.Hay("piedra"), "Hay() no ve lo que falta")
  local m, f = Pa.MetaNivel(12)
  REVISA(m == 12 and f and math.abs(f - 0.4) < 0.01, "la meta de nivel no es el 40 % del 12: " .. tostring(m) .. " " .. tostring(f))
  REVISA(Pa.MetaNivel(13) == nil, "con el nivel pasado hay meta")
end)

PASO("el botón del objeto, la piedra y la macro del de apuntar", function()
  local Bt = MC.Botones
  REVISA(Bt and Bt.Repasar, "falta Botones.lua") if not Bt then return end
  local Cl = N.Cliente
  CON(Cl, { CuantosObjetos = function(id) return (id == 5000 or id == 6948) and 3 or 0 end, EnVuelo = function() return false end }, function()
    guia({ { tipo = "usar", objeto = 5000 }, { tipo = "piedra" }, { tipo = "hacer", nombres = { "Jabalí", "Lobo" } } })
    Bt.Repasar()
    TIEMPO(1)
    local it = rawget(_G, "AlfaQuestItemButton")
    REVISA(it and it:GetAttribute("type") == "item" and it:GetAttribute("item") == "item:5000", "el botón del objeto no lleva el del paso")
    local pi = rawget(_G, "AlfaHearthButton")
    REVISA(pi and pi:GetAttribute("item") == "item:6948", "con «piedra» no sale la piedra de hogar")
    local bl = rawget(_G, "AlfaTargetButton")
    local mac = bl and bl:GetAttribute("macrotext") or ""
    REVISA(mac:find("/targetexact Jabalí", 1, true) and mac:find("/targetexact [noexists] Lobo", 1, true), "la macro no apunta a los del paso: " .. mac)
    REVISA(mac:find("/cleartarget [dead]", 1, true), "la macro no suelta los cadáveres")
    -- Un nombre con salto de línea no entra a la macro (sería otra línea).
    REVISA(not Bt.NombreSeguro("Uno\n/run x"), "un nombre con salto de línea pasa a la macro")
    -- Marcar: el ícono de los bichos al final.
    N.PonerAjuste("qol.markTarget", true)
    local con
    CON(_G, { IsInRaid = function() return false end, IsInGroup = function() return false end }, function()
      con = Bt.Macro({ "Jabalí" }, 1, Bt.LineaMarca("mob"))
    end)
    REVISA(con and con:find("/tm [@target] !8", 1, true), "con «Marcar» no pone la calavera: " .. tostring(con))
    N.PonerAjuste("qol.markTarget", nil)
  end)
end)

PASO("los botones seguros no se crean en combate (/reload en una pelea)", function()
  local Bt = MC.Botones
  if not Bt then return end
  -- (ya existen: se revisa que Repasar en combate deje el cambio para después)
  local pedidos = N.PendientesDeCombate()
  CON(_G, { InCombatLockdown = function() return true end }, function()
    guia({ { tipo = "usar", objeto = 5001 } })
    Bt.Repasar()
  end)
  REVISA(N.PendientesDeCombate() >= pedidos, "en combate cambió un botón seguro en vez de esperar")
end)

PASO("la charla: una sola opción, lo que pide el paso y el maestro de vuelo", function()
  local Di = MC.Dialogos
  REVISA(Di and Di.AlHablar, "falta Dialogos.lua") if not Di then return end
  local elegida
  local ops = { { gossipOptionID = 77, orderIndex = 1, icon = 132053 } }
  CON(_G, { C_GossipInfo = {
    GetOptions = function() return ops end, GetNumAvailableQuests = function() return 0 end, GetActiveQuests = function() return {} end,
    GetNumActiveQuests = function() return 0 end, ForceGossip = function() return false end,
    SelectOption = function(id) elegida = "id:" .. id end, SelectOptionByIndex = function(i) elegida = "i:" .. i end,
  } }, function()
    guia({})
    REVISA(Di.AlHablar() == "saltar" and elegida == "i:1", "con una sola opción no la eligió: " .. tostring(elegida))
    -- El paso pide la opción 88 de este PNJ.
    elegida = nil
    ops = { { gossipOptionID = 87, orderIndex = 1 }, { gossipOptionID = 88, orderIndex = 2 } }
    CON(N.Cliente, { IdPnj = function() return 4242 end }, function()
      guia({ { tipo = "hablar", pnj = 4242, dialogo = 88 } })
      REVISA(Di.AlHablar() == "paso" and elegida == "id:88", "no eligió la opción que pide el paso: " .. tostring(elegida))
    end)
    -- Un maestro de vuelo: su ícono abre el mapa.
    elegida = nil
    ops = { { gossipOptionID = 5, orderIndex = 1, icon = 132057 }, { gossipOptionID = 6, orderIndex = 2 } }
    REVISA(Di.AlHablar() == "vuelo" and elegida == "id:5", "no abrió el mapa de vuelo")
    -- Con Mayús, nada.
    elegida = nil
    CON(Ca, { Mayus = function() return true end }, function()
      REVISA(Di.AlHablar() == nil and elegida == nil, "con Mayús eligió algo")
    end)
  end)
end)

PASO("el mapa de vuelo: marca el destino del paso y el vuelo es tu clic", function()
  local V = MC.MapaVuelo
  REVISA(V and V.Destino, "falta MapaVuelo.lua") if not V then return end
  local tomado
  CON(_G, {
    GetTaxiMapID = function() return 1414 end, NumTaxiNodes = function() return 3 end,
    TaxiNodeName = function(i) return ({ "Orgrimmar, Durotar", "Encrucijada, Los Baldíos", "Cima del Trueno, Mulgore" })[i] end,
    TaxiNodeGetType = function() return "REACHABLE" end, TaxiNodeCost = function() return 150 end,
    TakeTaxiNode = function(i) tomado = i end,
    C_TaxiMap = { GetAllTaxiNodes = function() return { { nodeID = 23, slotIndex = 1 }, { nodeID = 25, slotIndex = 2 }, { nodeID = 22, slotIndex = 3 } } end },
  }, function()
    CON(N.Viaje, { Tramos = function() return nil end }, function()
      guia({ { tipo = "volar", nodo = 25 } })
      local _, nodo = V.Destino()
      REVISA(nodo == 25, "el destino no es el nodo del paso: " .. tostring(nodo))
      REVISA(V.CasillaDe(25) == 2, "no halló la casilla del nodo en el mapa abierto")
      FIRE_EVENT("TAXIMAP_OPENED")
      TIEMPO(1)
      REVISA(V.Marcado() == 2, "no marcó la casilla 2: " .. tostring(V.Marcado()))
      REVISA(tomado == nil, "tomó el vuelo sin tu clic")
      CON(N.Cliente, { Dinero = function() return 100 end }, function()
        REVISA(not V.Tomar() and dijo("No te alcanza para volar"), "sin dinero no dijo lo que cuesta")
      end)
      CON(N.Cliente, { Dinero = function() return 10000 end }, function()
        REVISA(V.Tomar() and tomado == 2, "tu clic no tomó el vuelo marcado")
      end)
      FIRE_EVENT("TAXIMAP_CLOSED")
    end)
  end)
end)

PASO("comprar lo del paso y reponer, sin pasar de lo que alcanza", function()
  local Co = MC.Compras
  REVISA(Co and Co.Plan, "falta Compras.lua") if not Co then return end
  local o, c, so, sc = Co.Plan(25, 100, 10, -1, 250)
  REVISA(o == 20 and c == 200 and so == 10 and sc == 100, "el plan de compra no cuadra: " .. table.concat({ o, c, so, sc }, ","))
  REVISA(select(1, Co.Plan(5, 100, 20, 1, 1000)) == 20, "con un paquete mayor que lo que falta no compra uno")
  local compradas = {}
  local enBolsas = 0
  CON(_G, {
    GetMerchantNumItems = function() return 1 end, GetMerchantItemID = function() return 159 end,
    C_MerchantFrame = { GetItemInfo = function() return { name = "Agua", price = 25, stackCount = 5, numAvailable = -1, hasExtendedCost = false, isUsable = true } end },
    GetMerchantItemMaxStack = function() return 20 end, BuyMerchantItem = function(i, n) compradas[#compradas + 1] = n enBolsas = enBolsas + n end,
  }, function()
    CON(N.Cliente, { CuantosObjetos = function(id) return id == 159 and enBolsas or 0 end, Dinero = function() return 100000 end }, function()
      N.PonerAjuste("qol.buyGoals", true)
      guia({ { tipo = "comprar", objeto = 159, cuantos = 12 } })
      Co.DelPaso()
      REVISA(#compradas == 1 and compradas[1] == 15, "no compró 15 aguas (3 paquetes de 5): " .. table.concat(compradas, ","))
      N.PonerAjuste("qol.buyGoals", nil)
    end)
  end)
end)

PASO("la mejor recompensa con N.Equipo y «Tomar la mejor recompensa»", function()
  local Rc = MC.Recompensas
  REVISA(Rc and Rc.Ordenar, "falta Recompensas.lua") if not Rc then return end
  local o, por = Rc.Ordenar({ { index = 1, value = 500 }, { index = 2, value = 100, upgrade = true, delta = 8 }, { index = 3, value = 900, upgrade = true, delta = 3 } })
  REVISA(o[1] == 2 and por == "upgrade", "no va primero la mayor mejora")
  o, por = Rc.Ordenar({ { index = 1, value = 500 }, { index = 2, value = 900 } })
  REVISA(o[1] == 2 and por == "value", "sin mejoras no va primero la que más vale")
end)

PASO("el globo de un objeto con el juicio de Alfa (N.Equipo)", function()
  local Mj = MC.Mejoras
  REVISA(Mj and Mj.Linea, "falta Mejoras.lua") if not Mj then return end
  local E0 = N.Equipo
  N.Equipo = {
    Activo = function() return true end, Rama = function() return "arms", "Armas", "talentos" end,
    Jugador = function() return { nivel = 10 } end,
    Comparar = function(l)
      if l == "item:1" then return { usable = true, delta = 5, pct = 12.4, ranura = 1, nivelMin = 5 } end
      if l == "item:2" then return { usable = false, razon = "armor" } end
      if l == "item:3" then return { usable = true, delta = 5, pct = 20, ranura = 1, nivelMin = 14 } end
      return nil
    end,
    -- (1.5.1: como el de verdad, Puntaje.lua: lo que no es mejora da solo «false», sin cuánto)
    EsMejora = function(l) if l == "item:1" then return true, 5, 12.4 end return false end,
    TextoGanancia = function(p) return "+" .. math.floor(p + 0.5) .. " %", false end,
    NombreRanura = function() return "Cabeza" end,
    -- (1.8.2 (39): el texto del motivo es uno solo, el de N.Equipo; este es el de verdad, Puntaje.lua)
    TextoMotivo = function(r) return ({ armor = "armadura que no puedes llevar" })[r] end,
  }
  local izq, der = Mj.Linea("item:1")
  REVISA(izq == "Alfa · Armas" and der and der:find("+12 %", 1, true) and der:find("Cabeza", 1, true), "la línea de mejora no es la de Alfa: " .. tostring(izq) .. " / " .. tostring(der))
  izq, der = Mj.Linea("item:2")
  REVISA(der == "armadura que no puedes llevar", "no dice por qué no puedes usarlo: " .. tostring(der))
  izq, der = Mj.Linea("item:3")
  REVISA(der and der:find("desde el nivel 14", 1, true), "no dice desde qué nivel: " .. tostring(der))
  N.Equipo = E0
end)

PASO("«¿cuerpo o ángel?»: lo más rápido, sin parpadear", function()
  local Ft = MC.Fantasma
  REVISA(Ft and Ft.Decidir, "falta Fantasma.lua") if not Ft then return end
  REVISA(Ft.Mareo(10) == 0 and Ft.Mareo(11) == 600, "el mareo de Forever no es 0 hasta el 10 y 10 min después")
  REVISA(Ft.Mareo(20, { level = 20, seconds = 300 }) == 300, "no usa el mareo que te dio el juego")
  local e = Ft.Decidir(700, 70, 7, 5)
  REVISA(e == "healer", "a nivel 5 (sin mareo) y el cuerpo lejos no conviene el ángel")
  e = Ft.Decidir(700, 70, 7, 30)
  REVISA(e == "corpse", "con mareo y el cuerpo a 100 s no conviene correr")
  e = Ft.Decidir(70, 98, 7, 5, "healer")
  REVISA(e == "healer", "cambió de idea por menos de 5 s (la flecha parpadea)")
end)

PASO("tu experiencia: muertes y misiones, la meta en la barra y el descanso", function()
  local Ex = MC.Experiencia
  REVISA(Ex and Ex.Etiqueta, "falta Experiencia.lua") if not Ex then return end
  REVISA(Ex.Etiqueta(11, 12) == "Guía: 12", "la meta del siguiente nivel no dice «Guía: 12»: " .. tostring(Ex.Etiqueta(11, 12)))
  REVISA(Ex.Etiqueta(10, 14) == "Guía: 14 (4 niveles)", "la meta lejana no dice los niveles")
  REVISA(Ex.Etiqueta(12, 12, 0.4) == "Guía: 40 % de este nivel", "la meta dentro del nivel no dice el %")
  REVISA(Ex.Etiqueta(12, 12) == nil, "sin meta hay marca")
  CON(AlfaBase, { ComodidadesApagadas = { xpTracker = true } }, function()
    local xp = 100
    CON(_G, { UnitLevel = function() return 10 end, UnitXP = function() return xp end, UnitXPMax = function() return 1000 end }, function()
      Ex.Empezar()
      Ex.Reiniciar()
      xp = 160
      Ex.AlMatar()
      Ex.AlGanar()
      local d = Ex.Datos()
      REVISA(d and d.sessionKills == 1 and d.sessionXP == 60, "no contó la muerte: " .. tostring(d and d.sessionKills))
    end)
  end)
end)

PASO("los ajustes: solo los que ninguna página trae", function()
  local Op = MC.Opciones
  REVISA(Op and Op.Registrar, "falta Opciones.lua") if not Op then return end
  -- Cada interruptor sale una sola vez: el de la página del motor mientras siga,
  -- o el de Alfa sin él.
  local veces, mias = {}, {}
  local propias = {}
  for _, s in ipairs(Op.registradas or {}) do propias[s] = true end
  for _, spec in ipairs(AlfaBase.Paginas()) do
    for _, c in ipairs(spec.controls or {}) do
      if c.key then
        veces[c.key] = (veces[c.key] or 0) + 1
        if propias[spec] then mias[c.key] = (mias[c.key] or 0) + 1 end
      end
    end
  end
  for _, k in ipairs({ "qol.itemButton", "qol.flightAutoOpen", "qol.rewardAutoPick", "qol.deathHelper", "qol.buyGoals", "qol.xpTargetMark" }) do
    REVISA((veces[k] or 0) >= 1, k .. " no sale en Ajustes")
    REVISA(not mias[k] or veces[k] == mias[k], k .. " sale dos veces: la de Alfa y la de otra página")
  end
  REVISA(type(Op.Secciones()) == "table" and #Op.Secciones() >= 6, "faltan las secciones de los ajustes")
end)

---------------------------------------------------------------------------
-- Las mejoras
---------------------------------------------------------------------------

PASO("R58: no toma sola una misión que cierra otra para siempre", function()
  local Mi = MC.Misiones
  REVISA(Mi and Mi.CierraOtras, "falta R58 en Misiones.lua") if not (Mi and Mi.CierraOtras) then return end
  local AD = AlfaDatos
  CON(AD, {
    Mision = function(q) if q == 901 or q == 902 then return { id = q, exclusiva = 77, objetivos = {} } end return nil end,
    Cada = function(tipo, fn) if tipo == "misiones" then fn(901) fn(902) end end,
    Elegible = function(q) return q == 902 end, Listo = function() return true end, Nombre = function() return nil end,
  }, function()
    CON(N.Cliente, { EnMision = function() return false end, MisionHecha = function() return false end,
      TituloMision = function(q) return q == 902 and "La otra" or nil end }, function()
      local c = Mi.CierraOtras(901)
      REVISA(c and c:find("La otra", 1, true), "no vio que cierra «La otra»: " .. tostring(c))
      REVISA(Mi.CierraOtras(903) == nil, "una sin grupo excluyente dice que cierra algo")
    end)
  end)
end)

PASO("R45: una receta de existencias limitadas es la que su vendedor tiene con tope", function()
  local Rz = MCo.RecetasZona
  REVISA(Rz and Rz.Tope, "falta R45 en RecetasZona.lua") if not (Rz and Rz.Tope) then return end
  local AD = { Vende = function(npc) if npc == 1 then return { { id = 10, maximo = 1 }, { id = 11, maximo = 0 } } end return nil end }
  Rz.Olvidar()
  REVISA(Rz.Tope(AD, 1, 10) == 1 and Rz.Tope(AD, 1, 11) == 0, "no lee el maxcount del vendedor")
  Rz.Olvidar()
end)

PASO("R49: la marca de misión de las placas con los datos de Alfa", function()
  local MM = NS_OF("Alfa_Combate").MarcaMision
  REVISA(MM and MM.ArmarFaltan, "falta R49 en MarcaMision.lua") if not (MM and MM.ArmarFaltan) then return end
  CON(AlfaDatos, {
    Listo = function() return true end,
    Mision = function(q) if q == 33 then return { id = 33, objetivos = { 1, 3001, 4, 2, 5005, 6 } } end return nil end,
    Fuentes = function(id) if id == 5005 then return { pnj = { { id = 3002, pct = 40 }, { id = 3003, pct = 0 } }, obj = {}, vende = {} } end return nil end,
  }, function()
    CON(N.Cliente, { MisionesDelDiario = function() return { 33 } end, ListaParaEntregar = function() return false end,
      ObjetivosMision = function() return { { type = "monster", finished = false }, { type = "item", finished = false } } end,
      CuantosObjetos = function() return 2 end }, function()
      local f = MM.ArmarFaltan()
      REVISA(f and f[3001] and f[3002] and not f[3003], "no marca al bicho de la misión y al que suelta lo que juntas")
    end)
  end)
end)

PASO("C59: la tendencia por la mediana; O46: anotar no arma tablas", function()
  local Co = MCo
  REVISA(Co.Mediana, "falta la mediana (C59)") if not Co.Mediana then return end
  REVISA(Co.Mediana({ 10, 1000, 12, 11 }, 1, 4) == 11.5, "la mediana no es 11,5")
  local r = Co.Reino()
  r.h[123456] = "20000:100,+1:100,+1:5000,+1:100,+1:110"
  local t = Co.Tendencia(123456)
  REVISA(t and math.abs(t - 0.1) < 0.001, "un día raro movió la tendencia: " .. tostring(t))
  r.h[123456] = nil
  REVISA(Co.LeerHistoriaEn, "anotar todavía arma una tabla por punto (O46)")
end)

PASO("C60: el día del historial es tu día", function()
  local Co = MCo
  REVISA(Co.DiaDe, "falta Co.DiaDe (C60)") if not Co.DiaDe then return end
  REVISA(type(Co.DiaDe(86400 * 20000)) == "number", "DiaDe no da un día")
end)

PASO("O49: la placa de «Mandar a tu alt» sin sondeo", function()
  local En = MCo.Envios
  REVISA(En and En.Enganchar, "Envios.lua sigue mirando cada medio segundo (O49)") if not (En and En.Enganchar) then return end
  FIRE_EVENT("MAIL_SHOW")
  TIEMPO(1)
  REVISA(not N.HayTarea("comercio.envios"), "con el buzón abierto sigue la tarea que mira cada medio segundo")
  FIRE_EVENT("MAIL_CLOSED")
end)

PASO("U69: los colores de Curación siguen al Kit (daltonismo)", function()
  REVISA(MCu.ColorTipo, "Curación no toma el color del perjuicio del Kit (U69)") if not MCu.ColorTipo then return end
  local real = K.ColorPerjuicio
  K.ColorPerjuicio = function(t) if t == "Magic" then return 0.1, 0.2, 0.3, 1 end return real(t) end
  local c = MCu.ColorTipo("Magic")
  REVISA(c and c[1] == 0.1 and c[2] == 0.2 and c[3] == 0.3, "el color de magia no es el del Kit")
  K.ColorPerjuicio = real
end)

PASO("O75: el grano de Paisaje con una animación del juego", function()
  local F = MV.Filtros
  REVISA(F and F.GranoEnMovimiento, "el grano todavía despierta el reloj de Alfa (O75)") if not (F and F.GranoEnMovimiento) then return end
  N.PonerAjuste("vista.grano", true)
  TIEMPO(1)
  REVISA(F.GranoEnMovimiento() == "animacion" and not N.HayTarea("vista.grano"), "el grano no se mueve con su animación: " .. tostring(F.GranoEnMovimiento()))
  N.PonerAjuste("vista.grano", nil)
  TIEMPO(1)
  REVISA(F.GranoEnMovimiento() == nil, "al apagarlo siguió moviéndose")
end)

PASO("cero usos del motor en las carpetas de este paquete", function()
  -- (lo mide tools/sin_polestar.py; aquí, que lo nuevo no lea Alfa.QoL ni Alfa.Gear)
  REVISA(AlfaComodidades.Oferta and AlfaComodidades.Experiencia and AlfaComodidades.ConsejoMuerte, "falta la API propia para los demás módulos")
end)

rawset(_G, "AlfaGuia", GUIA_REAL)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

-- Prueba de la 1.5.0, oleada 3 (B3): la base de misiones y la búsqueda del motor, propias.
--
-- Lo que el motor hacía para el jugador con su base de misiones y su búsqueda
-- (los globos con tus misiones, «¿lo recompras?», «lo pide una misión» al borrar,
-- el nivel antes del título, los avisos de las misiones con tiempo, la marca ∞ de
-- lo nuevo de Forever, de dónde sale un objeto y la montura de otro jugador) lo
-- hace ahora Alfa con sus datos y el juego, con los mismos ajustes. Con el motor
-- cargado, lo propio calla (nunca dos veces); sin él, corre. Falla con HEAD
-- (tools/falla_antes.py): ahí nada de esto existe.
PRUEBA_AREA("1.5.0 o3b misiones")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MC = NS_OF("Alfa_Comodidades")
local ME = NS_OF("Alfa_Enciclopedia")
local Md, Gl, Av, Nv, Tm = MC.MisionesDatos, MC.MisionesGlobo, MC.MisionesAvisos, MC.MisionesNivel, MC.MisionesTiempo
local Go = ME.GloboOrigen

local impreso = {}
local imprimirReal = N.Imprimir
N.Imprimir = function(...) impreso[#impreso + 1] = table.concat({ ... }, " ") return imprimirReal(...) end
local function dijo(trozo)
  for _, t in ipairs(impreso) do if tostring(t):find(trozo, 1, true) then return true end end
  return false
end

local B = AlfaBase
local motorReal = rawget(B, "MotorTiene")
local function sinMotor() rawset(B, "MotorTiene", function() return false end) end
local function conMotor() rawset(B, "MotorTiene", function() return true end) end

-- Un registro de misiones de mentira (N.Cliente) y datos de Alfa de mentira.
local Cl = N.Cliente
local CL_REAL = {}
for _, k in ipairs({ "MisionesDelDiario", "ObjetivosMision", "TituloMision", "ListaParaEntregar", "CuantosObjetos", "NombreObjeto", "IdPnj", "EnMision" }) do CL_REAL[k] = rawget(Cl, k) end
local AD = AlfaDatos
local AD_REAL = { Listo = rawget(AD, "Listo"), Mision = rawget(AD, "Mision"), Fuentes = rawget(AD, "Fuentes") }

local diario = {}
local function registro(t)
  diario = t
  rawset(Cl, "MisionesDelDiario", function() local out = {} for _, m in ipairs(diario) do out[#out + 1] = m.q end return out end)
  local function de(q) for _, m in ipairs(diario) do if m.q == q then return m end end end
  rawset(Cl, "ObjetivosMision", function(q) local m = de(q) return m and m.obj end)
  rawset(Cl, "TituloMision", function(q) local m = de(q) return m and m.titulo end)
  rawset(Cl, "ListaParaEntregar", function(q) local m = de(q) return m and m.lista or false end)
  rawset(Cl, "EnMision", function(q) return de(q) ~= nil end)
  rawset(Cl, "CuantosObjetos", function(id) return id == 750 and 3 or 0 end)
  rawset(Cl, "NombreObjeto", function(id) return ({ [750] = "Vela grande", [900] = "Pluma de arpía" })[id] end)
  rawset(Cl, "IdPnj", function(u) return ({ lobo = 299, kobold = 6, arpia = 0 })[u] end)
end
local MISIONES = {
  [60] = { nivel = 7, limite = nil, objetivos = { 1, 6, 10 } },                 -- matar 10 kobolds (6)
  [61] = { nivel = 9, objetivos = { 2, 750, 8 } },                                 -- juntar 8 velas
  [62] = { nivel = 12, limite = 600, objetivos = {} },                             -- con límite en los datos
}
local function datos()
  rawset(AD, "Listo", function() return true end)
  rawset(AD, "Mision", function(q) return MISIONES[q] end)
  rawset(AD, "Fuentes", function(item) if item == 750 then return { pnj = { { id = 299, pct = 40 } }, obj = { { id = 1700, pct = 100 } }, vende = {} } end end)
end
local function devolver()
  for k, v in pairs(CL_REAL) do rawset(Cl, k, v) end
  for k, v in pairs(AD_REAL) do rawset(AD, k, v) end
  rawset(B, "MotorTiene", motorReal)
end

local function ponerRegistro()
  registro({
    { q = 60, titulo = "La amenaza kobold", obj = { { text = "Kobold minero muerto: 3/10", type = "monster", finished = false, numFulfilled = 3, numRequired = 10 } } },
    { q = 61, titulo = "Velas para Elwynn", obj = { { text = "Vela grande: 3/8", type = "item", finished = false, numFulfilled = 3, numRequired = 8 } } },
    -- una de Forever que los datos no conocen: por el nombre
    { q = 30123, titulo = "Plumas del cielo", obj = { { text = "Pluma de arpía: 1/5", type = "item", finished = false, numFulfilled = 1, numRequired = 5 } } },
    { q = 30124, titulo = "La bruma", obj = { { text = "Lobo de la bruma muerto: 2/4", type = "monster", finished = false, numFulfilled = 2, numRequired = 4 } } },
  })
end

PASO("los ajustes de siempre y quién manda", function()
  for _, k in ipairs({ "qol.questDB", "qol.questTooltips", "qol.questLevels", "qol.questSellWarning", "qol.questTimerAlerts", "ui.newInForever",
    "lookup.enabled", "lookup.tooltip", "lookup.mounts", "lookup.altClick" }) do
    REVISA(N.AjusteDeFabrica(k) == true, k .. " no viene prendido de fábrica")
  end
  REVISA(Md and Gl and Av and Nv and Tm and Go, "faltan los archivos propios (MisionesDatos/Globo/Avisos/Nivel/Tiempo, GloboOrigen)")
  if not Md then return end
  REVISA(rawget(B, "MotorTiene") == nil or not B.MotorTiene("Rares"), "sin Polestar el puente no se carga: MotorTiene falta o dice que no")
  conMotor()
  REVISA(not Md.Manda(), "con la base de misiones del motor cargada, Alfa también las hace (saldrían dos veces)")
  sinMotor()
  REVISA(Md.Manda(), "sin el motor, Alfa no hace lo de las misiones")
  CON(AlfaDB.settings, { qol = { questDB = false } }, function()
    REVISA(not Md.Manda(), "con qol.questDB apagado, Alfa sigue")
  end)
  rawset(B, "MotorTiene", motorReal)
end)

PASO("lo que tu registro pide, junto (con los datos y por nombre)", function()
  if not Md then return end
  sinMotor() datos() ponerRegistro()
  Md.Armar()
  local k = Md.DePnj(6)
  REVISA(k and k[1] and k[1].tipo == "matar" and k[1].lleva == 3 and k[1].pide == 10, "el kobold no cuenta para «La amenaza kobold» 3/10")
  local v = Md.DeObjeto(750)
  REVISA(v and v[1] and v[1].pide == 8 and v[1].lleva == 3, "la vela no cuenta 3/8")
  local lobo = Md.DePnj(299)
  REVISA(lobo and lobo[1] and lobo[1].suelta and lobo[1].texto == "Vela grande", "el lobo que suelta velas no se sabe")
  REVISA(Md.DeMundo(1700), "el objeto del mundo que da velas no se sabe")
  REVISA(Md.DeNombre("pluma de arpía"), "la misión de Forever (sin datos) no se junta por el nombre")
  REVISA(Md.Necesita(750) and Md.Necesita(900), "lo que falta juntar no se sabe (vela por id, pluma por nombre)")
  REVISA(not Md.Necesita(6), "un bicho cuenta como objeto que falta")
  devolver()
end)

PASO("las líneas del globo", function()
  if not Gl then return end
  sinMotor() datos() ponerRegistro() Md.Armar()
  local puestas = {}
  CON(N, { AgregarLinea = function(_, izq, der) puestas[#puestas + 1] = { izq, der } end }, function()
    CON(_G, { UnitIsPlayer = function() return false end, UnitName = function(u) return ({ kobold = "Kobold minero", bruma = "Lobo de la bruma" })[u] or "x" end }, function()
      Gl.Unidad({}, "kobold")
      REVISA(puestas[1] and puestas[1][1] == "La amenaza kobold:" and puestas[1][2] == "Matar Kobold minero 3/10",
        "el globo del kobold no dice «La amenaza kobold: Matar Kobold minero 3/10»: " .. tostring(puestas[1] and puestas[1][2]))
      puestas = {}
      Gl.Unidad({}, "bruma")
      REVISA(puestas[1] and puestas[1][1]:find("La bruma", 1, true) and puestas[1][2] == "Matar Lobo de la bruma 2/4",
        "el lobo de la bruma (misión de Forever, sin datos) no sale por su nombre: " .. tostring(puestas[1] and puestas[1][2]))
      puestas = {}
      Gl.Unidad({}, "lobo")
      REVISA(puestas[1] and puestas[1][2] == "Vela grande 3/8", "el lobo no dice que suelta «Vela grande 3/8»")
      puestas = {}
      Gl.Objeto({}, nil, 750)
      REVISA(puestas[1] and puestas[1][1] == "Velas para Elwynn:" and puestas[1][2] == "3/8", "la vela no dice «Velas para Elwynn: 3/8»")
      puestas = {}
      Gl.Objeto({}, nil, 900)
      REVISA(puestas[1] and puestas[1][1]:find("Plumas del cielo", 1, true) and puestas[1][1]:find("com-infinito", 1, true),
        "la pluma (misión de Forever) no sale por el nombre con su ∞")
      puestas = {}
      CON(AlfaDB.settings, { qol = { questTooltips = false } }, function() Gl.Objeto({}, nil, 750) end)
      REVISA(#puestas == 0, "con qol.questTooltips apagado, el globo sigue")
      conMotor()
      Gl.Objeto({}, nil, 750)
      REVISA(#puestas == 0, "con el motor, el globo lleva también la línea de Alfa (dos veces)")
    end)
  end)
  devolver()
end)

PASO("vendiste algo que una misión pide: ¿lo recompras?", function()
  if not Av then return end
  sinMotor() datos() ponerRegistro() Md.Armar()
  local bolsa = { [1] = { itemID = 750, stackCount = 3 } }
  local mostrado
  CON(_G, {
    C_Container = { GetContainerNumSlots = function(b) return b == 0 and 1 or 0 end, GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end },
    GetNumBuybackItems = function() return 1 end,
    GetBuybackItemLink = function() return "|cffffffff|Hitem:750::|h[Vela grande]|h|r" end,
    GetBuybackItemInfo = function() return "Vela grande", nil, 15 end,
    StaticPopup_Show = function(cual, texto) mostrado = { cual, texto } end,
    StaticPopup_Hide = function() end,
  }, function()
    Av.Abierto(true)
    bolsa[1] = nil
    Av.Revisar()
    REVISA(mostrado and mostrado[1] == "ALFA_QUEST_BUYBACK" and mostrado[2]:find("Velas para Elwynn", 1, true),
      "al vender la vela no pregunta si la recompras: " .. tostring(mostrado and mostrado[2]))
    REVISA(StaticPopupDialogs.ALFA_QUEST_BUYBACK and StaticPopupDialogs.ALFA_QUEST_BUYBACK.OnAccept, "el cuadro no recompra con «Sí»")
    Av.Abierto(false)
  end)
  devolver()
end)

PASO("al borrar algo que una misión pide, el cuadro lo dice", function()
  if not Av then return end
  sinMotor() datos() ponerRegistro() Md.Armar()
  local texto = CreateFrame("Frame"):CreateFontString()
  texto:SetFont("Fonts\\FRIZQT__.TTF", 12)
  texto:SetText("¿Borrar la Vela grande?")
  local cuadro = CreateFrame("Frame")
  cuadro.text = texto
  cuadro:SetHeight(100)
  CON(_G, { GetCursorInfo = function() return "item", 750 end, StaticPopup_FindVisible = function() return cuadro end }, function()
    Av.Borrar("DELETE_ITEM")
    REVISA((texto:GetText() or ""):find("Lo pide:", 1, true) and texto:GetText():find("Velas para Elwynn", 1, true),
      "el cuadro de borrar no dice qué misión la pide: " .. tostring(texto:GetText()))
    texto:SetText("x")
    Av.Borrar("CONFIRM_SUMMON")
    REVISA(texto:GetText() == "x", "otro cuadro del juego (no de borrar) también lleva la línea")
  end)
  devolver()
end)

PASO("el nivel antes del título en la charla, el saludo y el detalle", function()
  if not Nv then return end
  sinMotor() datos()
  local fs = CreateFrame("Frame"):CreateFontString()
  fs:SetFont("Fonts\\FRIZQT__.TTF", 12)
  fs:SetText("Velas para Elwynn")
  Nv.Poner(fs, 61, 9, 1)
  REVISA(fs:GetText() == "[9] Velas para Elwynn", "la charla no dice «[9] Velas para Elwynn»: " .. tostring(fs:GetText()))
  fs:SetText("|cff000000[9] Velas|r")
  Nv.Poner(fs, 61, 9, 1)
  REVISA(fs:GetText() == "|cff000000[9] Velas|r", "el nivel sale dos veces")
  fs:SetText("Sin nivel del juego")
  Nv.Poner(fs, 62, nil, 3)
  REVISA(fs:GetText() == "[12] Sin nivel del juego", "sin nivel de la lista no usa el de los datos: " .. tostring(fs:GetText()))
  N.PonerAjuste("qol.questLevels", false)
  REVISA(fs:GetText() == "Sin nivel del juego", "al apagarlo no devuelve el título del juego")
  N.PonerAjuste("qol.questLevels", true)
  devolver()
end)

PASO("la misión con tiempo: avisos a los 5 min, al minuto y al fallar", function()
  if not Tm then return end
  sinMotor() datos()
  local inicio = GetTime()
  local total = 330
  local fallo = false
  local QL = C_QuestLog
  local avisos = 0
  N.Escuchar("QUEST_TIMER", function() avisos = avisos + 1 end)
  CON(QL, {
    GetNumQuestLogEntries = function() return 1, 1 end,
    GetInfo = function(i) return i == 1 and { questID = 60, isHeader = false } or nil end,
    GetTimeAllowed = function(q) if q == 60 then return total, GetTime() - inicio end end,
    IsFailed = function() return fallo end,
  }, function()
    registro({ { q = 60, titulo = "La amenaza kobold", obj = {} } })
    impreso = {}
    Tm.Leer()
    REVISA(Tm.Queda(60) and Tm.Queda(60) > 320, "no lee el reloj de la misión")
    REVISA(Tm.Primera() == 60, "la que acaba antes no es la de la misión")
    for _ = 1, 40 do TIEMPO_CORTO(0.5) TIEMPO_CORTO(0.5) RUN_TIMERS(1) end
    REVISA(dijo("te quedan 5 minutos"), "al pasar los 5 minutos no avisa en el chat")
    REVISA(avisos > 10, "no avisa QUEST_TIMER cada segundo para la flecha: " .. avisos)
    for _ = 1, 24 do TIEMPO(10) end
    REVISA(dijo("te queda 1 minuto"), "al pasar el minuto no avisa")
    fallo = true
    TIEMPO(6)
    REVISA(dijo("se acabó el tiempo"), "al fallar no lo dice")
    REVISA(Tm.Queda(60) == nil, "la fallida sigue contando")
  end)
  -- Con límite en los datos y sin reloj del juego: cuenta desde que la tomaste.
  CON(QL, { GetTimeAllowed = function() return nil end, IsFailed = function() return false end,
    GetNumQuestLogEntries = function() return 0, 0 end }, function()
    registro({ { q = 62, titulo = "Recado veloz", obj = {} } })
    FIRE_EVENT("QUEST_ACCEPTED", 1, 62)
    REVISA(AlfaCharDB.timedAccepts and AlfaCharDB.timedAccepts[62] and AlfaCharDB.timedAccepts[62].limit == 600,
      "no anota cuándo tomaste la misión con límite de los datos (AlfaCharDB.timedAccepts)")
    REVISA(Tm.Queda(62) and Tm.Queda(62) > 590, "no cuenta el tiempo de los datos")
  end)
  devolver()
end)

PASO("la marca ∞ de lo nuevo de Forever", function()
  if not Md then return end
  sinMotor()
  REVISA(Md.Nueva(30123) and not Md.Nueva(61), "no distingue lo nuevo de Forever")
  datos()
  REVISA(Md.Nueva(1234) and not Md.Nueva(61), "con los datos, una misión que no está en las bases no es nueva")
  REVISA(Md.Marca(30123):find("com-infinito", 1, true), "la marca no es el ∞ propio")
  N.PonerAjuste("ui.newInForever", false)
  REVISA(Md.Marca(30123) == "", "con ui.newInForever apagado sigue la marca")
  N.PonerAjuste("ui.newInForever", true)
  REVISA(N.MisionNueva == Md.Nueva or type(N.MisionNueva) == "function", "falta N.MisionNueva para los demás")
  devolver()
end)

PASO("de dónde sale un objeto y la montura de otro, en su globo", function()
  if not Go then return end
  sinMotor()
  CON(ME, { DatosListos = function() return true end, ObjetosListos = function() return true end }, function()
    CON(ME.Lk, { Sources = function() return {
      { type = "drop", label = "Kobold excavador", zone = "Bosque de Elwynn", chance = 12, available = true },
      { type = "drop", label = "Otro kobold", zone = "Bosque de Elwynn", chance = 5, available = true },
      { type = "vendor", label = "Tendero Brizna", zone = "Villadorada", available = true },
    } end }, function()
      local l = Go.LineasObjeto(750)
      REVISA(#l == 2 and l[1][1] == "Lo suelta Kobold excavador" and l[1][2]:find("Bosque de Elwynn", 1, true) and l[2][1] == "Lo vende Tendero Brizna",
        "las dos mejores fuentes (de clases distintas) no salen: " .. tostring(l[1] and l[1][1]) .. " / " .. tostring(l[2] and l[2][1]))
    end)
  end)
  CON(_G, {
    UnitExists = function() return true end, UnitIsPlayer = function() return true end,
    C_UnitAuras = { GetAuraDataByIndex = function(_, i) if i == 1 then return { spellId = 23250 } end end },
    C_MountJournal = { GetMountFromSpell = function(h) return h == 23250 and 7 or nil end, GetMountInfoByID = function() return "Lobo gris veloz" end },
  }, function()
    local m = Go.Montura("target")
    REVISA(m and m.nombre == "Lobo gris veloz", "la montura de otro jugador no se sabe")
  end)
  devolver()
end)

PASO("el ratón sigue siendo del jugador", function() devolver() N.Imprimir = imprimirReal TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

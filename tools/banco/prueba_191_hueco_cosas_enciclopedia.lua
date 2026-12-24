-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos): fichas de la Enciclopedia que ninguna escena llenaba.
--   La guía de los puntos del Legado con lo que dice el juego (puntos, retos, partes y premios), la ficha de una zona
--   completa (misiones en orden, raros y tesoros de esa zona), llevarla al mapa y quitarla, sus filas, y «Vincular».
PRUEBA_AREA("1.9.1 enciclopedia por dentro")
JUGADOR_TOXIC()
-- El Legado como lo da el juego: puntos por árbol, dos categorías de retos y los premios.
local gastados = { [1187] = 1, [1188] = 2, [1189] = 0 }
C_Traits = { GetConfigIDByTreeID = function(a) return a * 10 end,
  GetTreeCurrencyInfo = function(_, a) return { { quantity = 2, spent = 3, maxQuantity = 16, spentInTree = gastados[a] } } end,
  GetTraitCurrencyForAchievement = function() return 1 end }
C_MajorFactions = { GetCurrentRenownLevel = function() return 5 end, GetRenownLevels = function() return { { level = 4 }, { level = 12 } } end,
  GetRenownRewardsForLevel = function(_, n) return { { name = n == 4 and "Rifle de réplica" or "Riendas del oso" } } end }
LEGACY_TREE_PROFESSIONS, LEGACY_TREE_ADVENTURE, LEGACY_TREE_PROGRESSION = "Profesiones", "Aventura", "Recursos"
-- id, nombre, puntos, hecho, _, _, _, texto, _, _, _, _, hecho por ti
local RETOS = { [10] = { { 501, "Guerrero 25", true, true }, { 502, "Mago 25", true, false }, { 503, "Guerrero 45", false, false } },
  [20] = { { 601, "Herrería 150", false, false }, { 602, "Mazmorras 15-25", false, false } } }
GetCategoryList = function() return { 1, 10, 20 } end
GetCategoryInfo = function(c) if c == 1 then return "Legado", -1 elseif c == 10 then return "Clases", 1 end return "Oficios", -1 end
GetCategoryNumAchievements = function(c) return RETOS[c] and #RETOS[c] or 0 end
GetAchievementInfo = function(c, k)
  local r = RETOS[c] and RETOS[c][k]
  if r then return r[1], r[2], 10, r[3], nil, nil, nil, "Texto de " .. r[2], 0, 0, "", false, r[4] end
end
GetAchievementNumCriteria = function(id) return id == 601 and 1 or id == 602 and 4 or 0 end
GetAchievementCriteriaInfo = function(id, j)
  if id == 601 then return "Habilidad", 0, false, 51, 150, nil, nil, 164 end
  return "Jefe " .. j, 0, j <= 3, j <= 3 and 1 or 0, 1, nil, nil, 1000 + j
end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local En = NS_OF("Alfa_Enciclopedia")
local V, I = En.V, En.Indices
local function sec(f, clave) for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end end
local function dato(f, t) for _, x in ipairs(f and f.datos and f.datos.filas or {}) do if x[1] == t then return x[2] end end end
local function insignia(f, t) for _, x in ipairs(f and f.insignias or {}) do if tostring(x[1]):find(t, 1, true) then return true end end return false end
local function fila(titulo)
  for _, f in ipairs(ALL_FRAMES()) do if f:IsVisible() and type(rawget(f, "dato")) == "table" and f.dato.titulo == titulo and rawget(f, "Flecha") then return f end end
end

PASO("Puntos del Legado: tus puntos, los retos con su avance y lo siguiente", function()
  -- (sin Rutas metida: lo siguiente sale de los retos)
  CON(AlfaRuta, { LegadoEnCamino = function() return nil end }, function()
    SlashCmdList.ALFA("legado") TIEMPO(3)
    local f = V.est.ficha
    REVISA(V.Visible() and f and f.id == "legado", "no abrió la guía")
    REVISA(dato(f, "Para gastar") == "2" and dato(f, "Gastados") == "3" and dato(f, "Tope por personaje") == "16" and dato(f, "Ganados") == "5", "tus puntos")
    REVISA(dato(f, "En Aventura") == "2" and dato(f, "En Recursos") == "0", "los árboles: " .. tostring(dato(f, "En Aventura")))
    REVISA(insignia(f, "Tienes 2 para gastar") and insignia(f, "2 de 5 retos"), "las insignias")
    local c, o = sec(f, "retos:10"), sec(f, "retos:20")
    REVISA(c and c.titulo:find("Legado", 1, true) and c.titulo:find("Clases", 1, true) and c.cuenta == "2 de 3", "la sección de clases: " .. tostring(c and c.titulo) .. " " .. tostring(c and c.cuenta))
    REVISA(c and c.filas[1].titulo == "Guerrero 45" and c.filas[1].valor == "1 pt", "lo que falta no va primero")
    REVISA(c and c.filas[2].texto:find("^hecho") and c.filas[3].texto:find("hecho por otro personaje", 1, true), "quién lo hizo")
    REVISA(o and o.filas[1].valor == "51/150" and o.filas[2].valor == "3 de 4 partes", "el avance: " .. tostring(o and o.filas[1].valor) .. ", " .. tostring(o and o.filas[2].valor))
    REVISA(f.mejor and f.mejor.titulo == "Mazmorras 15-25", "lo siguiente no es lo más avanzado: " .. tostring(f.mejor and f.mejor.titulo))
    local p = sec(f, "registro")
    REVISA(p and p.filas[1].titulo == "Rifle de réplica" and p.filas[1].texto:find("ya lo ganaste", 1, true) and p.filas[2].texto:find("te faltan 7", 1, true), "los premios: " .. tostring(p and p.filas[2].texto))
    -- Ganas uno: la ficha se rehace sola.
    RETOS[20][2][3], RETOS[20][2][4] = true, true
    FIRE_EVENT("ACHIEVEMENT_EARNED", 602, false) TIEMPO(3)
    REVISA(insignia(V.est.ficha, "3 de 5 retos"), "al ganar un reto no se rehízo")
  end)
end)

local ZONA = 1431 -- Bosque del Ocaso
PASO("la ficha de una zona: sus misiones (las tuyas primero), sus raros y sus tesoros", function()
  AlfaEnciclopedia.Abrir("zona", ZONA)
  for _ = 1, 3000 do TIEMPO_CORTO(0.02) RUN_TIMERS(1) if I.Listo("misiones") and I.RarosListos() and I.ServiciosListos() then break end end
  TIEMPO(3)
  local f = V.est.ficha
  REVISA(f and f.kind == "zone" and f.id == ZONA, "no abrió la zona")
  REVISA(I.Listo("misiones") and I.RarosListos() and I.ServiciosListos(), "no terminó de preparar sus datos")
  local m, r = sec(f, "misiones"), sec(f, "raros")
  REVISA(m and #m.filas > 20, "sin misiones: " .. tostring(m and #m.filas))
  local mias, tenue = 0, false
  for _, x in ipairs(m and m.filas or {}) do
    if x.tenue then tenue = true else
      mias = mias + 1
      if tenue then REVISA(false, "una tuya va después de las que no puedes hacer: " .. tostring(x.titulo)) break end
    end
  end
  REVISA(mias > 0 and tenue and m.cuenta == ("%d para ti"):format(mias), "la cuenta: " .. tostring(m and m.cuenta) .. " y son " .. mias)
  -- Los raros: los de los datos que aparecen aquí, de menor a mayor nivel, y ninguno de otra zona.
  local antes = 0
  REVISA(r and #r.filas >= 3, "sin raros: " .. tostring(r and #r.filas))
  for _, x in ipairs(r and r.filas or {}) do
    local n = En.Datos().Npc(x.ir.id)
    REVISA(n and n.spawns and n.spawns[1].map == ZONA, "un raro de otra zona: " .. tostring(x.titulo))
    local nv = tonumber(tostring(x.texto):match("%d+")) or 0
    REVISA(nv >= antes, "los raros no van por nivel")
    antes = nv
  end
end)

PASO("«Ver en el mapa» pone sus lugares y abre la zona; otra vez los quita", function()
  local boton
  for _, f in ipairs(ALL_FRAMES()) do if f:IsVisible() and rawget(f, "Mapa") and rawget(f, "GuiaZona") then boton = f.Mapa end end
  REVISA(boton and boton:IsVisible(), "no está el botón")
  if not boton then return end
  local abierto, capa, limpia
  CON(AlfaMundo, { Abrir = function(m) abierto = m return true end }, function()
    CON(N.Pines, { Capa = function(c, p) capa = p end, Limpiar = function(c) limpia = c end }, function()
      boton:Click() TIEMPO(1)
      REVISA(abierto == ZONA, "no abrió el mapa de la zona: " .. tostring(abierto))
      REVISA(capa and #capa > 0 and capa[1].map and capa[1].tooltip, "sin puntos en el mapa")
      REVISA(boton.Texto:GetText() == "Quitar del mapa" and V.est.enMapa, "el botón no cambió: " .. tostring(boton.Texto:GetText()))
      -- El clic en un punto pone la flecha ahí.
      local puesto
      CON(AlfaMundo, { SeguirPunto = function(m, x, y) puesto = { m, x, y } return true end }, function() if capa then capa[1].onClick() end end)
      REVISA(puesto and capa and puesto[1] == capa[1].map and puesto[2] == capa[1].x, "el punto no pone la flecha")
      boton:Click() TIEMPO(1)
      REVISA(limpia and V.est.enMapa == nil and boton.Texto:GetText() == "Ver en el mapa", "no lo quitó")
    end)
  end)
end)

PASO("sus filas: clic abre la ficha del raro y «Atrás» vuelve a la zona; clic derecho, su menú", function()
  local r = sec(V.est.ficha, "raros")
  local x = r and r.filas[1]
  local f = x and fila(x.titulo)
  REVISA(f, "no se ve la fila del raro " .. tostring(x and x.titulo))
  if not f then return end
  f:Click("RightButton") TIEMPO(1)
  local m = rawget(_G, "AlfaKitMenu")
  REVISA(m and m:IsShown() and #m.lista.datos > 0, "el clic derecho no abrió su menú")
  K.CerrarMenu()
  f:Click("LeftButton") TIEMPO(3)
  REVISA(V.est.ficha.kind == "rare" and V.est.ficha.id == x.ir.id, "no abrió la ficha del raro: " .. tostring(V.est.ficha.kind))
  REVISA(#V.est.pila > 0 and V.est.pila[#V.est.pila].id == ZONA, "no recuerda de dónde venías")
end)

PASO("«Vincular» pone el enlace en el chat: el del juego, o uno armado con su nombre y su color", function()
  local puesto
  ChatFrameUtil = { InsertLink = function(l) puesto = l return true end }
  AlfaEnciclopedia.Abrir("mision", 214) TIEMPO(3)
  local f = V.est.ficha
  REVISA(f and f.acciones.vincular and f.acciones.vincular() == true, "la misión no se puede vincular")
  REVISA(puesto and puesto:find("|Hquest:214:%d+|h%[.+%]|h|r"), "el enlace de la misión: " .. tostring(puesto))
  AlfaEnciclopedia.Abrir("objeto", 2589) TIEMPO(3)
  f = V.est.ficha
  CON(N.Cliente, { EnlaceObjeto = function() return "|cff0070dd|Hitem:2589::|h[el del juego]|h|r" end }, function() f.acciones.vincular() end)
  REVISA(puesto == "|cff0070dd|Hitem:2589::|h[el del juego]|h|r", "no usó el del juego")
  CON(N.Cliente, { EnlaceObjeto = function() return nil end }, function() f.acciones.vincular() end)
  REVISA(puesto:find("^|cff%x%x%x%x%x%x|Hitem:2589::::::::|h%[" .. f.titulo:gsub("%p", "%%%0") .. "%]|h|r$"), "el armado: " .. tostring(puesto))
end)
V.Cerrar()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

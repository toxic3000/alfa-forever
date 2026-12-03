-- Escena de la 1.5.7 (equipo «guías», D1): quien va a media guía cuando las guías se rearman.
--
-- Las guías de la 1.5.7 se planean con el camino de verdad: solo ~1/3 de los pasos queda igual y
-- en su orden. Quien va a media guía con las de la 1.5.6 sigue con la misma guía (mismo id) y lo
-- que hizo sale del juego; lo que la guía nueva pide y ya no se puede lo aparta «Ponerte al día»
-- (1.5.6, G2: src/Alfa_Rutas/AlDia.lua). Aquí: un jugador que siguió la guía VIEJA al pie de la
-- letra hasta la mitad de una de sus guías (lo entregado, lo que lleva en el registro y su nivel)
-- abre esa guía ya NUEVA; se cuenta qué ve, qué aparta «Ponerte al día» y cuántas metas tendría
-- que omitir a mano después (meta: 0).
-- Solo mide (no es prueba de tools/prueba.py): necesita las guías viejas fuera de src/:
--   git archive HEAD src/Alfa_Guias src/Alfa_Guias_Alianza_1 ... | tar -x -C <carpeta>
--   BANCO_GUIAS_VIEJAS=<carpeta>/src ALFA_DIST=dist157-guias python -I tools/escena.py analisis157_guias_aldia.lua
PRUEBA_AREA("análisis 1.5.7 guias: de la guía vieja a la nueva")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local Ru = NS_OF("Alfa_Rutas")
local P = G and G._p
local AD = rawget(_G, "AlfaDatos")
local format = string.format

local VIEJAS = os.getenv and os.getenv("BANCO_GUIAS_VIEJAS")
PASO("cargan los datos, las guías nuevas y las viejas", function()
  REVISA(type(G) == "table" and P, "no hay AlfaGuia")
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  local CA = rawget(_G, "C_AddOns")
  local cargar = (CA and CA.LoadAddOn) or rawget(_G, "LoadAddOn")
  REVISA(cargar and cargar("Alfa_Guias"), "no cargó Alfa_Guias")
  REVISA(VIEJAS, "falta BANCO_GUIAS_VIEJAS (la carpeta src/ de las guías de antes)")
  REVISA(Ru.AlDia and Ru.AlDia.Calcular, "no hay «Ponerte al día»")
end)
if not (type(G) == "table" and P and VIEJAS and Ru.AlDia) then PRUEBA_FIN() return end

---------------------------------------------------------------------------
-- Las guías viejas, leídas como texto (sin registrarlas en el motor)
---------------------------------------------------------------------------
local viejas, sigueVieja = {}, {}
local function leerArchivo(ruta, entorno)
  local f = io.open(ruta, "rb")
  if not f then return false end
  local fn = assert(loadstring(f:read("*a"), "@" .. ruta))
  f:close()
  setfenv(fn, entorno)
  fn()
  return true
end
do
  local entorno = { AlfaGuia = {
    Catalogo = function(_, filas) for _, r in ipairs(filas) do sigueVieja[r[1]] = r[10] end end,
    Registrar = function(def) viejas[def.id] = def.pasos end,
  } }
  leerArchivo(VIEJAS .. "/Alfa_Guias/Catalogo.lua", entorno)
  for _, fac in ipairs({ "Alianza", "Horda" }) do
    for tr = 1, 3 do
      for n = 1, 9 do
        if not leerArchivo(format("%s/Alfa_Guias_%s_%d/Pasos%d.lua", VIEJAS, fac, tr, n), entorno) then break end
      end
    end
  end
end
PASO("las guías viejas se leen", function()
  local n = 0
  for _ in pairs(viejas) do n = n + 1 end
  print("   guías viejas: " .. n)
  REVISA(n >= 45, "solo " .. n .. " guías viejas")
end)

---------------------------------------------------------------------------
-- El jugador (como prueba_156_guias.lua G2)
---------------------------------------------------------------------------
local Cl = N.Cliente
local yo = { c = 0, wx = -8949.9, wy = -132.5 }
local vPos = Cl.PosicionJugador
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
local nivel, raza, faccion = 1, "Human", "Alliance"
UnitRace = function() return raza, raza, 1 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitFactionGroup = function() return faccion, faccion end
UnitLevel = function() return nivel end
InCombatLockdown = function() return false end
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q) local m = log[q] if not m then return {} end return { { text = "x", type = "monster", finished = m.lista, numFulfilled = m.lista and 1 or 0, numRequired = 1 } } end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local function limpiar()
  AlfaCharDB = {}
  for k in pairs(log) do log[k] = nil end
  for k in pairs(hechas) do hechas[k] = nil end
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas()
end
local function evaluar() P.OlvidarCompletas() P.Pedir(true) end

-- Siguió la guía vieja al pie de la letra desde la primera hasta la `parte` de los pasos de `hasta`.
local function historia(primera, hasta, parte)
  local id = primera
  while id do
    local t = viejas[id] or ""
    local lineas = {}
    for l in t:gmatch("[^\n]+") do lineas[#lineas + 1] = l end
    local pasos = 0
    for _, l in ipairs(lineas) do if not l:find("^Z") then pasos = pasos + 1 end end
    local corte = id == hasta and math.floor(pasos * parte) or math.huge
    local k = 0
    for _, l in ipairs(lineas) do
      local z, nv = l:match("^Z(%d+) (%d+)")
      if z then
        nivel = math.max(nivel, tonumber(nv))
      else
        k = k + 1
        if k > corte then return end
        for tok in l:gmatch("%S+") do
          local letra, q, resto = tok:match("^(%u)(%d*)(.*)$")
          q = tonumber(q)
          if letra and q and not (resto or ""):find("[k%?]") then
            if letra == "A" and not hechas[q] then log[q] = { lista = false }
            elseif letra == "H" and log[q] then log[q].lista = true
            elseif letra == "E" then log[q] = nil hechas[q] = true end
          elseif letra == "S" and q then nivel = math.max(nivel, q) end
        end
      end
    end
    if id == hasta then return end
    id = sigueVieja[id]
  end
end

-- Recorre la guía activa haciendo lo que se puede; cuenta lo que hay que omitir a mano.
local function jugar()
  local aMano, vueltas, quietas = {}, 0, 0
  while vueltas < 4000 do
    vueltas = vueltas + 1
    evaluar()
    local i, v = G.PasoVivo()
    if not i then break end
    local hizo = false
    for j, o in ipairs(v.objetivos) do
      if not hizo and (o.estado == "abierta" or o.estado == "pendiente") then
        local q, t = o.mision, o.tipo
        if t == "aceptar" and o.estado == "abierta" then log[q] = { lista = false } hizo = true
        elseif t == "aceptar" and o.motivo == "nivel" then nivel = nivel + 1 hizo = true
        elseif t == "hacer" and log[q] then log[q].lista = true hizo = true
        elseif t == "entregar" and log[q] then log[q] = nil hechas[q] = true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0) hizo = true
        elseif t == "subir" then nivel = math.max(nivel, o.nivel or nivel + 1) FIRE_EVENT("PLAYER_LEVEL_UP", nivel) hizo = true
        elseif not o.mision then G.MarcarMeta(i, j, true) hizo = true
        elseif not o.opcional then
          aMano[#aMano + 1] = format("paso %d: %s %s (%s)", i, t, tostring(q), tostring(o.motivo or o.estado))
          G.OmitirMeta(i, j) hizo = true
        end
      end
    end
    if not hizo then
      quietas = quietas + 1
      if quietas > 3 then aMano[#aMano + 1] = format("paso %d no avanza", i) G.Omitir(i) quietas = 0 end
    else
      quietas = 0
    end
  end
  return aMano
end

local CASOS = {
  { "Human", "Alliance", 0, -8949.9, -132.5, "a/humano/1", "a/humano/3", 0.5 },
  { "Human", "Alliance", 0, -8949.9, -132.5, "a/humano/1", "a/humano/5", 0.3 },
  { "Dwarf", "Alliance", 0, -6240.3, 331.0, "a/enano/1", "a/enano/2", 0.6 },
  { "NightElf", "Alliance", 1, 10311.3, 831.5, "a/elfo/1", "a/elfo/4", 0.5 },
  { "Orc", "Horde", 1, -618.5, -4251.7, "h/orco/1", "h/orco/3", 0.5 },
  { "Scourge", "Horde", 0, 1676.4, 1677.5, "h/nomuerto/1", "h/nomuerto/5", 0.7 },
}
for _, c in ipairs(CASOS) do
  local r, fac, mc, mx, my, primera, id, parte = unpack(c)
  PASO(format("%s a la mitad (%d %%) de %s (vieja) abre %s nueva", r, parte * 100, id, id), function()
    limpiar()
    raza, faccion, nivel = r, fac, 1
    yo.c, yo.wx, yo.wy = mc, mx, my
    P.OlvidarParaTi()
    historia(primera, id, parte)
    local nlog = 0
    for _ in pairs(log) do nlog = nlog + 1 end
    local nh = 0
    for _ in pairs(hechas) do nh = nh + 1 end
    REVISA(G.Abrir(id), "no abre " .. id)
    evaluar()
    local h0, t0 = G.Avance()
    local i0 = G.PasoVivo()
    local lista = Ru.AlDia.Calcular()
    local pregunta = Ru.AlDia.Revisar(id)
    local n = Ru.AlDia.Aplicar(true) or 0
    evaluar()
    local i1 = G.PasoVivo()
    local f = G.Ficha(id)
    local aMano = jugar()
    print(format("   nivel %d, %d entregadas, %d en el registro; la nueva (%d-%d): %d de %d pasos hechos al abrir, paso vivo %s; "
      .. "«Ponerte al día» %s, aparta %d metas (%s pasos) -> paso vivo %s; omisiones a mano después: %d",
      nivel, nh, nlog, f and f.desde or 0, f and f.hasta or 0, h0 or 0, t0 or 0, tostring(i0), pregunta and "pregunta" or "no pregunta",
      lista and #lista or 0, tostring(n), tostring(i1), #aMano))
    for k = 1, math.min(#aMano, 5) do print("     a mano: " .. aMano[k]) end
    if #aMano > 0 then print(format("AVISO %s: %d omisiones a mano", id, #aMano)) end
    G.CerrarPestana(1, true)
  end)
end

Cl.PosicionJugador = vPos
PRUEBA_FIN()

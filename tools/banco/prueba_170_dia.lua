-- banco: BANCO_FIEL=1
-- banco: BANCO_MOMENTOS=1
-- Prueba de la 1.7.0: un día de juego con los cuatro frentes juntos (como prueba_140_dia).
--
-- Cada frente tiene sus pruebas; aquí se cruzan, varios días seguidos y en el orden en que se juega:
--   mañana   «Mis oficios» con sus tres tarjetas · una vuelta de oro de 30 min · el rastreador
--   campo    el cuadro de una criatura · /alfa botin · pelea con lo secreto del juego · buscar quién
--            hace tu misión · «Cazan contigo» · invitar
--   pueblo   comerciante (una sola tarjeta) · subasta · /reload no hace falta: los días se repiten
--   mazmorra el plano de cerca · la ficha del jefe con sus filtros · los enemigos · morir un jefe · salir
--   noche    todo cerrado: nada tapa el ratón, nada queda corriendo
-- Falla con un error de Lua, con una acción que el juego bloquearía, con un mensaje mandado solo, con más
-- de una tarjeta por visita al comerciante y si los marcos, las tareas o los OnUpdate crecen cada día.
PRUEBA_AREA("1.7.0 un día")
local adentro = false
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N, K = AlfaNucleo, AlfaNucleo.Kit
local T, MN = M170, M170.MN
local CoM, Mz, Ru, E = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Mazmorras"), NS_OF("Alfa_Rutas"), NS_OF("Alfa_Enciclopedia")
local Av, Md, Pj = CoM.AlVender, Mz.MapaDentro, Mz.PinJefe
local Bu, Cc = MN.Buscador, MN.CazanContigo
if not REVISA(Av and Md and Pj and Bu and Cc and CoM.Puerta and AlfaEnciclopedia.MiBlanco, "falta un frente de la 1.7.0") then return PRUEBA_FIN() end
if N.Entrando then N.Entrando = function() return false end end
AlfaDatos.Cargar()
AlfaDatos.CargarBotin()

---------------------------------------------------------------------------
-- El juego de mentira
---------------------------------------------------------------------------
local OBJ = { [4306] = { "Paño de seda", 150, 7, 20, 1 }, [5637] = { "Colmillo grande", 75, 7, 5, 1 }, [7073] = { "Colmillo roto", 6, 15, 5, 0 } }
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  local o = id and (OBJ[id] or { "Objeto " .. id, 60, 7, 20, 1 })
  if not o then return nil end
  return o[1], "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r", o[5], 30, 1, "Varios", "Varios", o[4], "", 134400, o[2], o[3], 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
C_Item.GetItemNameByID = function(id) return (info(id)) end
C_Item.IsItemDataCachedByID = function() return true end
N.Cliente.NombreObjeto = function(id) return (info(id)) end
local bolsa = {}
local function poner(s, id, n) bolsa[s] = { itemID = id, stackCount = n, quality = OBJ[id][5], hyperlink = select(2, info(id)), isBound = false, hasNoValue = false } end
for k, v in pairs({
  GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
  GetContainerNumFreeSlots = function(b) if b ~= 0 then return 0, 0 end local n = 0 for s = 1, 16 do if not bolsa[s] then n = n + 1 end end return n, 0 end,
  GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
  GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and bolsa[s].hyperlink or nil end,
  GetContainerItemID = function(b, s) return b == 0 and bolsa[s] and bolsa[s].itemID or nil end,
}) do C_Container[k] = v end
GetMerchantNumItems = function() return 0 end
CanMerchantRepair = function() return false end
local vendidos = 0
AlfaComodidades.Vender = function(l) vendidos = vendidos + #l for _, x in ipairs(l) do bolsa[x[2]] = nil end return true end
local reino = CoM.Reino()
reino.p[4306], reino.h[4306] = nil, nil
CoM.Anotar(4306, 900, 30, 1)

local blanco, secreta, pelea = nil, false, false
local GUID0, UN0 = UnitGUID, UnitName
UnitGUID = function(u)
  if u == "target" or u == "mouseover" then
    if not blanco then return nil end
    local g = "Creature-0-1-0-0-" .. blanco .. "-0000000001"
    return secreta and SECRETO(g) or g
  end
  return GUID0(u)
end
UnitName = function(u) if (u == "target" or u == "mouseover") and blanco then return secreta and SECRETO("Jabalí") or "Jabalí" end return UN0(u) end
local IC0 = InCombatLockdown
InCombatLockdown = function() return pelea or (IC0 and IC0()) or false end
local function combate(si)
  pelea, secreta = si, si
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
  TIEMPO(1)
end
local function comando(t)
  local fn = SlashCmdList and (SlashCmdList.ALFA or SlashCmdList["ALFA"])
  if fn then fn(t) end
end
local function mundo(dentro)
  adentro = dentro
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
end
local function clicTodos(l) for _, b in ipairs(l) do if b and b.IsShown and b:IsShown() then CLIC(b) TIEMPO_CORTO(0.2) end end end

T.Compartir(true)
T.Diario()

---------------------------------------------------------------------------
-- El día
---------------------------------------------------------------------------
local H = AlfaRuta.Hacer
local function dia(n)
  local d = "día " .. n .. ": "
  PASO(d .. "la mañana: «Mis oficios» y una vuelta de oro", function()
    bolsa = {}
    poner(1, 4306, 20) poner(2, 5637, 3) poner(3, 7073, 4)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    N.Abrir("oficios")
    TIEMPO(2)
    local t = CoM.Puerta.Tarjetas()
    REVISA(#t == 3, "«Mis oficios» no abre con sus tres preguntas: " .. #t)
    REVISA(tostring(t[1] and t[1].titulo):find("%d"), "«¿Qué vendo?» sin cifra: " .. tostring(t[1] and t[1].titulo))
    if H.Rato then H.Rato(30) end
    for _ = 1, 400 do RUN_TIMERS(1) if not (Ru.Tareas.Alguna and Ru.Tareas.Alguna()) then break end end
    TIEMPO(2)
  end)
  PASO(d .. "el campo: la criatura, la pelea y quién caza contigo", function()
    blanco = 113
    FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
    local l = E.Blanco and E.Blanco.Lineas and E.Blanco.Lineas(113)
    REVISA(l == nil or #l <= 2, "el cuadro de una criatura pasa de dos líneas")
    comando("botin") TIEMPO(1)
    REVISA(E.V.Visible(), "/alfa botin no abrió la página")
    comando("botin") TIEMPO(1)
    Bu.Olvidar()
    NOW = NOW + 60
    Cc.Abrir(101) TIEMPO(1)
    Bu.Buscar(101)
    T.vaciar()
    local c = Bu.Consulta()
    T.lobo("Ana Smith", 0.43, 0.66, 13, "ROGUE")
    if c then T.llega(("1n|%s|101|4/10,2/5|13|1429|ROGUE|enUS"):format(c.cid), "Ana Smith", "WHISPER") end
    Cc.Pintar() TIEMPO(1)
    REVISA(#Bu.Resultados() == 1, "no salió quién caza contigo: " .. #Bu.Resultados())
    -- Empieza la pelea con las ventanas abiertas: nada se abre, nada truena, nada se bloquea.
    combate(true)
    FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
    comando("botin")
    REVISA(not E.V.Visible(), "/alfa botin abrió en plena pelea")
    Cc.Pintar() Ru.Rastreador.Pintar()
    T.log[101].objs[1] = { "Raptor del Risco muerto: 5/10", "monster", 5, 10 }
    T.Diario()
    combate(false)
    T.log[101].objs[1] = { "Raptor del Risco muerto: 4/10", "monster", 4, 10 }
    T.Diario()
    if E.V.Visible() then comando("botin") end
    Cc.Cerrar()
    blanco = nil
    TIEMPO(2)
  end)
  PASO(d .. "el pueblo: comerciante y subasta, una tarjeta por visita", function()
    for _, q in ipairs({ "MERCHANT", "AUCTION_HOUSE" }) do
      FIRE_EVENT(q .. "_SHOW")
      TIEMPO(6) TIEMPO(1) TIEMPO(1) -- (1.8.4: el reparto va en tres cuadros; el banco corre una tanda de temporizadores por vez)
      local v = Av.Visita()
      REVISA(v.tarjetas <= 1, "más de una tarjeta en una visita: " .. v.tarjetas)
      if q == "MERCHANT" then
        REVISA(v.tarjetas == 1, "el comerciante no trajo su tarjeta")
        local antes = vendidos
        Av.Vender()
        REVISA(vendidos - antes == 1 and bolsa[1] and bolsa[3], "vendió de más o de menos: " .. (vendidos - antes))
      end
      FIRE_EVENT(q .. "_CLOSED")
      TIEMPO(1)
    end
  end)
  PASO(d .. "la mazmorra: el plano, los jefes y lo que sueltan", function()
    mundo(true)
    Md.Abrir() TIEMPO(1)
    local pl = Md.Plano()
    REVISA(pl and pl.arte, "no abrió el plano")
    for _, z in ipairs({ 2, 8, 1 }) do pl:Zoom(z) TIEMPO_CORTO(0.2) end
    local fichas = 0
    for _, m in ipairs(pl.jefes or {}) do
      if m:IsShown() then
        FIRE(m, "OnMouseDown", "LeftButton") FIRE(m, "OnMouseUp", "LeftButton") TIEMPO(0.5)
        if Pj.Visible() then fichas = fichas + 1 end
        Pj.Cerrar()
      end
    end
    REVISA(fichas >= 3, "los jefes no abren su ficha: " .. fichas)
    combate(true)
    comando("botin")
    FIRE_EVENT("ENCOUNTER_START", 2744, "Rhahk'Zor", 1, 5)
    TIEMPO(1)
    FIRE_EVENT("ENCOUNTER_END", 2744, "Rhahk'Zor", 1, 5, 1)
    combate(false)
    if Md.Visible() then Md.Alternar() end
    mundo(false)
  end)
  PASO(d .. "la noche: todo cerrado y el ratón es tuyo", function()
    N.CerrarVentana()
    if E.V.Visible() then E.V.Cerrar() end
    TIEMPO(5)
    RATON_LIMPIO(d .. "al final")
  end)
end

local function medir()
  local onu = 0
  for _, f in ipairs(ALL_FRAMES()) do
    local s = rawget(f, "_scripts")
    if s and s.OnUpdate and f.IsVisible and f:IsVisible() then onu = onu + 1 end
  end
  return { marcos = #ALL_FRAMES(), onupdate = onu, mem = collectgarbage("count") }
end
local med = {}
for n = 1, 5 do
  dia(n)
  collectgarbage() collectgarbage()
  med[n] = medir()
  print(("DIA %d: %d marcos, %d OnUpdate, %.1f MB"):format(n, med[n].marcos, med[n].onupdate, med[n].mem / 1024))
end

PASO("cinco días: nada crece de un día al siguiente", function()
  REVISA(med[5].marcos <= med[4].marcos or med[4].marcos <= med[3].marcos, ("los marcos crecen cada día: %d, %d, %d"):format(med[3].marcos, med[4].marcos, med[5].marcos))
  REVISA(med[5].onupdate <= med[3].onupdate, ("los OnUpdate crecen: %d, %d"):format(med[3].onupdate, med[5].onupdate))
  -- (la Enciclopedia arma su catálogo por pedazos mientras tanto: hasta 2,5 MB que se quedan fijos y se
  -- sueltan a los 5 min sin usarla; en 14 días, marcos y OnUpdate no cambian ni en uno)
  REVISA(med[5].mem - med[3].mem < 2500, ("la memoria crece: %.0f KB en dos días"):format(med[5].mem - med[3].mem))
end)
PASO("nada restringido y nada mandado solo", function()
  REVISA(#T.bloqueadas == 0, "llamó a algo restringido: " .. table.concat(T.bloqueadas, ", "))
  REVISA(#T.invitados == 0 and #T.susurros == 0, "invitó o susurró sin tu clic")
  REVISA(T.cuantos("^1m|") == 5, "una búsqueda por día, y solo con tu clic: " .. T.cuantos("^1m|"))
end)
PRUEBA_FIN()

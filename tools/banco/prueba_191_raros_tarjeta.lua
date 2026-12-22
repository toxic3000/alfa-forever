-- Prueba de la 1.9.1 (mejora 46): la tarjeta de un raro (motor/Alfa/Rares/Toast.lua), de la que casi nada se probaba (8 %).
-- Lo que dice, la macro de «Seleccionarlo», las tres clases de aviso (raro, tesoro, fundador), los tres botones, la pelea en
-- medio, el tiempo que se acaba y lo que pasa con los anuncios grandes, en mazmorra o con el nombre secreto.
PRUEBA_AREA("1.9.1 tarjeta de raros")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local B = AlfaBase
local Tr = B.Tarjeta
local V = B.Viaje or N.Viaje
local MAPA = 1429
local pelea = false
InCombatLockdown = function() return pelea end
local function raro(o)
  local a = { kind = "rare", id = 61, name = "Thuros Dedosligeros", level = 11, zone = "Bosque de Elwynn", map = MAPA, x = 50, y = 60, yards = 85 }
  for k, v in pairs(o or {}) do if v == "nada" then a[k] = nil else a[k] = v end end
  return a
end
local function boton(b) local f = b and b:GetScript("OnClick") if f then f(b, "LeftButton") end return f ~= nil end

PASO("lo que dice: nivel, zona y distancia", function()
  local d = Tr.Datos(raro())
  REVISA(d:find("11", 1, true) and d:find("Bosque de Elwynn", 1, true), "datos: " .. d)
  REVISA(Tr.Datos(raro({ level = 11, levelMax = 13 })):find("13", 1, true), "no dice el rango de niveles")
  REVISA(Tr.Datos(raro({ level = "nada", zone = "nada" })) ~= "", "sin nivel ni zona se queda vacío")
  REVISA(Tr.Distancia(raro()):find("85", 1, true), "distancia: " .. tostring(Tr.Distancia(raro())))
  REVISA(Tr.Distancia(raro({ yards = "nada", inSight = true })) == "A la vista", "a la vista")
  REVISA(Tr.Distancia(raro({ yards = "nada", spawnYards = 120 })):find("120", 1, true), "donde suele salir")
  REVISA(Tr.Distancia(raro({ yards = "nada" })) == nil, "inventó una distancia")
  REVISA(Tr.Distancia({ kind = "founder", name = "X", enemy = true }) ~= Tr.Distancia({ kind = "founder", name = "X" }), "el fundador del otro bando se saluda igual")
end)
PASO("la macro: raro, fundador, tesoro, nombre raro y marca", function()
  local m = Tr.Macro(raro())
  REVISA(m and m:find("/targetexact Thuros Dedosligeros", 1, true), "macro: " .. tostring(m))
  REVISA(Tr.Macro(raro({ kind = "treasure" })) == nil, "un tesoro no se selecciona")
  REVISA(Tr.Macro(raro({ name = "Mala\n/quit" })) == nil, "un nombre con salto de línea metió otra orden")
  REVISA(Tr.Macro(nil) == nil and Tr.Macro(raro({ source = "sample", id = "nada" })) == nil, "la muestra trae macro")
  local s = "Nombre Secreto"
  local antes = issecretvalue
  issecretvalue = function(v) return v == s end
  REVISA(Tr.Macro(raro({ name = s })) == nil, "hizo una macro con un nombre secreto")
  issecretvalue = antes
  local w = Tr.Macro({ kind = "founder", name = "Toxic Lobo" })
  REVISA(w and w:find("/wave", 1, true) and w:find("[noexists] Toxic", 1, true), "la del fundador: " .. tostring(w))
  B.PonerAjuste("qol.markTarget", true)
  local solo = Tr.Macro(raro())
  REVISA(solo:find("/tm [@target,harm,nodead] !8", 1, true), "solo no pone la marca: " .. solo)
  local r, g, l, as = IsInRaid, IsInGroup, UnitIsGroupLeader, UnitIsGroupAssistant
  IsInRaid, IsInGroup = function() return false end, function() return true end
  UnitIsGroupLeader, UnitIsGroupAssistant = function() return false end, function() return false end
  REVISA(Tr.Macro(raro()):find("~8", 1, true), "en grupo sin mando pisa la marca de otro")
  IsInRaid = function() return true end
  REVISA(not Tr.Macro(raro()):find("/tm", 1, true), "en banda sin mando pone marcas")
  B.PonerAjuste("qol.markMob", "cycle")
  UnitIsGroupLeader = function() return true end
  REVISA(Tr.Macro(raro()):find("/tm [@target,harm,nodead] ~", 1, true), "la marca que cambia")
  IsInRaid, IsInGroup, UnitIsGroupLeader, UnitIsGroupAssistant = r, g, l, as
  B.PonerAjuste("qol.markMob", nil) B.PonerAjuste("qol.markTarget", false)
end)

N.PonerAjuste("bienvenida.anuncios", false) -- (con los anuncios grandes sale el anuncio; sin ellos, la tarjeta)
local destino
local D = V.Destino
V.Destino = function(m, x, y, n) destino = { m, x, y, n } return true end
PASO("la tarjeta de un raro: sus tres botones y a dónde lleva", function()
  B.Emitir("RARE_SPOTTED", raro())
  TIEMPO(1)
  local f = Tr.marco
  if not REVISA(f and f:IsShown(), "no salió la tarjeta") then return end
  CAPTURA("191-raro", f)
  REVISA(f.Name:GetText() == "Thuros Dedosligeros", "nombre: " .. tostring(f.Name:GetText()))
  REVISA(f.Target:IsShown() and f.Open:IsShown() and f.Waypoint:IsShown(), "faltan botones")
  REVISA(Tr.seguro and Tr.seguro:GetAttribute("macrotext"), "el botón de seleccionar no trae macro")
  boton(f.Waypoint)
  REVISA(destino and destino[1] == MAPA and destino[2] == 50, "«Ir de caza» no pone la flecha")
  REVISA(not f:IsShown() and Tr.Actual() == nil, "no se quitó al ir de caza")
  local ficha
  local desvio = B.Desvios.SHOW_RARES -- (la Enciclopedia)
  B.Desvios.SHOW_RARES = function(_, id) ficha = id return true end
  Tr.Mostrar(raro()) TIEMPO(1)
  boton(f.Open)
  B.Desvios.SHOW_RARES = desvio
  REVISA(ficha == 61 and not f:IsShown(), "«Su ficha» no la abre")
end)
PASO("una pelea en medio: el botón se suelta y vuelve", function()
  local f = Tr.marco
  if not f then return end
  Tr.Mostrar(raro()) TIEMPO(1)
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  pelea = true
  REVISA(not Tr.seguro:IsShown(), "el botón protegido se quedó en la pelea")
  REVISA(f:IsShown(), "la tarjeta se fue al pelear")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(Tr.seguro:IsShown(), "no volvió al acabar la pelea")
  Tr.Ocultar()
end)
PASO("tesoro y fundador", function()
  local f = Tr.marco
  if not f then return end
  Tr.Mostrar(raro({ kind = "treasure", id = "nada", name = "Cofre abollado" })) TIEMPO(1)
  CAPTURA("191-tesoro", f)
  REVISA(not f.Target:IsShown() and not f.Open:IsShown() and f.Waypoint:IsShown(), "los botones del tesoro")
  Tr.Mostrar({ kind = "founder", name = "Toxic", zone = "Orgrimmar", button = true }) TIEMPO(1)
  REVISA(f.Target:IsShown() and not f.Badge:IsShown(), "la del fundador")
  Tr.Ocultar()
end)
PASO("se va sola, y con el ratón encima espera", function()
  local f = Tr.marco
  if not f then return end
  N.PonerAjuste("rares.toastSeconds", 5)
  Tr.Mostrar(raro()) TIEMPO(8)
  REVISA(not f:IsShown(), "no se fue a los 5 s")
  N.PonerAjuste("rares.toastSeconds", nil)
end)
PASO("con los anuncios grandes: sale el anuncio y no la tarjeta; en mazmorra, el chico", function()
  N.PonerAjuste("bienvenida.anuncios", true)
  local grande, chico = nil, nil
  local G, C = K.Anuncio, K.AnuncioChico
  K.Anuncio = function(o) grande = o return true end
  K.AnuncioChico = function(o) chico = o return true end
  Tr.Mostrar(raro())
  REVISA(grande and grande.titulo == "Thuros Dedosligeros" and chico == nil, "no salió el anuncio grande")
  REVISA(grande and grande.vigente and grande.vigente() == true, "recién visto y ya no está")
  if grande and grande.vigente then TIEMPO(8) REVISA(grande.vigente() == false, "sigue anunciando a uno que ya se fue") end
  destino = nil
  if grande and grande.alClic then grande.alClic() end
  REVISA(destino ~= nil, "el clic del anuncio no te lleva")
  grande = nil
  local E = B.Cliente.EnInstancia
  B.Cliente.EnInstancia = function() return true end
  Tr.Mostrar(raro())
  B.Cliente.EnInstancia = E
  REVISA(chico and not grande, "en mazmorra salió el grande")
  chico, pelea = nil, true
  Tr.Mostrar(raro())
  pelea = false
  REVISA(chico and grande, "en pelea: el chico ya y el grande después")
  grande = nil
  N.PonerAjuste("anuncios.raro", false)
  Tr.Mostrar(raro())
  N.PonerAjuste("anuncios.raro", nil)
  REVISA(grande == nil and not (Tr.marco and Tr.marco:IsShown()), "apagado y salió algo")
  K.Anuncio, K.AnuncioChico = G, C
end)
PASO("ocultar Alfa la quita", function()
  N.PonerAjuste("bienvenida.anuncios", false)
  Tr.Mostrar(raro()) TIEMPO(1)
  B.Emitir("ALFA_HIDDEN", true)
  REVISA(not (Tr.marco and Tr.marco:IsShown()), "se quedó con Alfa oculto")
  N.PonerAjuste("bienvenida.anuncios", nil)
end)
V.Destino = D
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

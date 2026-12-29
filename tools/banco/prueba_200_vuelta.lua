-- Prueba de la 2.0.0 (carril jugador, 3): de vuelta tras días sin jugar.
--
-- Sales con tu guía a medias y vuelves a los 45 días: antes, pasados 30, Alfa no decía nada, y el renglón de tu guía en Inicio
-- era el de siempre. Ahora ese mismo renglón dice hace cuánto, en qué zona y qué sigue, con «Retomar».
--   * 45 días: sale (sin límite de 30); a las pocas horas, el renglón de siempre
--   * con algo listo para entregar, «Retomar» arma esa ruta (AlfaRuta.Hacer) y no abre otra cosa; sin nada, sigue tu guía
--   * después de retomar, o si la guía avanza, vuelve el renglón de siempre; y no se dice dos veces en «Mientras entrabas»
--   * al salir, si el juego ya da la zona vacía, se guarda la última que leyó
-- Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 de vuelta")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MI = NS_OF("Alfa_Inicio")
local Po, U = MI.Portada, N.UltimaVez
local reloj0, corrida = GetServerTime, 0
local base = (reloj0 and reloj0()) or time()
GetServerTime = function() return base + corrida end

-- Una guía a medias: lo que da el motor de guías y el paso de ahora
local G, avance = N.Guia, 12
local de = { titulo = "Los Baldíos 20-25" }
G.Actual = function() return de end
G.Avance = function() return avance, 40 end
AlfaInicio.Paso = function() return { guia = de.titulo, num = avance + 1, hechos = avance, todos = 40, titulo = "Mata 8 trotadoras", metas = {} } end
local zona, H = "Los Baldíos", AlfaRuta.Hacer
GetRealZoneText = function() return zona end
local listas, pedidas, seguida = 0, 0, 0
H.Listas = function() return listas, 1, 5 end
H.Entregar = function() pedidas = pedidas + 1 return true end
MI.Pagina.SeguirRuta = function() seguida = seguida + 1 end

local function salirYVolver(seg)
  U.LeerListas()
  local z = zona
  zona = "" -- (al salir, el juego ya no la da)
  FIRE_EVENT("PLAYER_LOGOUT")
  zona = z
  corrida = corrida + seg
  if N.OlvidarAlEntrar then N.OlvidarAlEntrar() end
  U.AlEntrar()
  U.Guardar() -- (una pantalla de carga nada más entrar no borra lo de la vez pasada)
  local b = Po.BarraGuia()
  print("   " .. tostring(b.titulo) .. " | " .. tostring(b.texto) .. " | " .. tostring(b.accion and b.accion.texto))
  return b
end

PASO("a las tres horas, el renglón de siempre", function()
  local b = salirYVolver(3 * 3600)
  REVISA(b.titulo:find("Sigue tu guía", 1, true), "a las tres horas dice: " .. b.titulo)
end)

PASO("a los 45 días dice hace cuánto, dónde y qué sigue", function()
  local b = salirYVolver(45 * 86400)
  REVISA(b.titulo:find("Retoma tu guía: Los Baldíos 20-25", 1, true), "el renglón dice: " .. b.titulo)
  REVISA(tostring(b.texto):find("45 días", 1, true) and tostring(b.texto):find("en Los Baldíos", 1, true), "no dice hace cuánto ni dónde: " .. tostring(b.texto))
  REVISA(tostring(b.texto):find("Mata 8 trotadoras", 1, true), "no dice qué sigue: " .. tostring(b.texto))
  local otra
  for _, x in ipairs(N.AlEntrar()) do if x.id == "ultimaVez" then otra = x end end
  REVISA(not otra, "«Mientras entrabas» repite lo del renglón: " .. tostring(otra and otra.texto))
  b.accion.alClic()
  REVISA(seguida == 1 and pedidas == 0, "sin nada listo, «Retomar» no siguió la guía")
  REVISA(Po.BarraGuia().titulo:find("Sigue tu guía", 1, true), "después de retomar sigue diciendo que vuelves")
end)

PASO("con misiones listas, «Retomar» las entrega primero", function()
  listas = 3
  local b = salirYVolver(5 * 86400)
  REVISA(tostring(b.texto):find("Primero, entregar 3 misiones listas", 1, true), "no dice que primero entrega: " .. tostring(b.texto))
  seguida, pedidas = 0, 0
  if b.accion.texto == "Retomar" then b.accion.alClic() end
  REVISA(pedidas == 1 and seguida == 0, "«Retomar» no armó la ruta de lo listo")
  listas = 0
end)

PASO("si tu guía avanza sola, el renglón vuelve a ser el de siempre", function()
  local b = salirYVolver(5 * 86400)
  REVISA(b.titulo:find("Retoma", 1, true), "no salió")
  avance = 13
  REVISA(Po.BarraGuia().titulo:find("Sigue tu guía", 1, true), "la guía avanzó y sigue diciendo que vuelves")
end)

PASO("si te fuiste sin guía, la que eliges al volver no es «Retoma»", function()
  local mia, antes = de, avance
  de = nil
  U.LeerListas()
  FIRE_EVENT("PLAYER_LOGOUT")
  corrida = corrida + 5 * 86400
  if N.OlvidarAlEntrar then N.OlvidarAlEntrar() end
  U.AlEntrar()
  de, avance = mia, 0
  local b = Po.BarraGuia()
  REVISA(b.titulo:find("Sigue tu guía", 1, true), "una guía recién elegida dice: " .. b.titulo .. " | " .. tostring(b.texto))
  avance = antes
end)

PASO("se pinta en Inicio y cabe", function()
  salirYVolver(12 * 86400)
  N.Abrir("inicio") RUN_TIMERS(2)
  local function lee(f)
    for _, r in ipairs({ f:GetRegions() }) do if r.GetText and tostring(r:GetText()):find("Retoma tu guía", 1, true) then return true end end
    for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() and lee(h) then return true end end
  end
  REVISA(lee(N.Ventana.view), "Inicio no lo enseña")
end)

GetServerTime = reloj0
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 de vuelta")

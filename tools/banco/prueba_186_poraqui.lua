-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, 1): «Por aquí no» se enseña UNA vez, cuando hace falta.
--
-- En tu juego la flecha tiene 19 acciones y ninguna se tocó; «Por aquí no» (1.8.0) cierra el tramo de adelante y busca otro
-- camino, pero nadie lo sabe. Ahora, si pasas otra vez (minutos después) por donde la flecha te dejó atorado, sale un aviso
-- que lo dice, con el botón. Una sola vez por cuenta; si ya lo usaste, nunca.
--   * el atoro no lo dice (acabas de enterarte: la flecha busca otro camino y listo)
--   * volver a pasar a los pocos segundos (todavía es el mismo atoro) tampoco
--   * volver 70 s después, caminando por el mismo lugar: el aviso sale, una vez
--   * otro atoro y otro regreso después: no sale otra vez (cuenta y sesión)
--   * quien ya usó «Por aquí no» no lo recibe nunca
--   * peleando no sale (y no se gasta la única vez)
-- Falla con la 1.8.5: no hay ALFA_VIAJE_ATORO_REPETIDO ni M.PorAquiNo.
PRUEBA_AREA("1.8.6 por aquí no")
local format = string.format

JUGADOR_TOXIC()
local INICIO = { c = 0, wx = -9000, wy = -100 }
local META = { c = 0, wx = -9100, wy = -60, nombre = "La meta" }
local cam = CAMINANTE({ c = INICIO.c, wx = INICIO.wx, wy = INICIO.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
local Ru = NS_OF("Alfa_Rutas")
RELOJ_CONTADO(0.01)

local mensajes = 0
AlfaBase.Escuchar("ALFA_VIAJE_ATORO_REPETIDO", function() mensajes = mensajes + 1 end)
local avisos = {}
local aviso0 = Ru.Aviso
Ru.Aviso = function(titulo, texto, extra) avisos[#avisos + 1] = { titulo = titulo, texto = texto, extra = extra } end

local function conMeta()
  OLVIDAR_CAMINOS()
  if Se.OlvidarCierres then Se.OlvidarCierres() end
  cam:Poner(INICIO.c, INICIO.wx, INICIO.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  cam:Destino(META)
  cam:Andar(3, "quieto")
  local g = V.CaminoFlecha()
  REVISA(g and g.pts and g.fuente ~= "recta", "la flecha no halló su camino a pie en Elwynn: " .. tostring(g and g.fuente))
  return g
end
local function atorado(seg)
  cam:Andar(1.5, "flecha")
  local bx, by = cam.x, cam.y
  cam:Andar(seg, "flecha", { alCuadro = function(c) c:Poner(c.c, bx, by) end })
  return bx, by
end

PASO("el módulo y el mensaje existen", function()
  REVISA(Ru.PorAquiNo and type(Ru.PorAquiNo.Ensenar) == "function", "no hay M.PorAquiNo.Ensenar")
  REVISA(P.Atorado and type(P.Atorado.Vuelves) == "function", "no hay At.Vuelves")
end)

PASO("el atoro y volver enseguida no lo dicen", function()
  Ru.Cuenta().porAquiNoDicho = nil
  if not conMeta() then return end
  local bx, by = atorado(12)
  print(format("MIDE [poraqui] atorado en (%.0f, %.0f): mensajes %d, avisos %d", bx, by, mensajes, #avisos))
  REVISA(mensajes == 0 and #avisos == 0, format("atorarte ya lo dijo (%d mensajes, %d avisos)", mensajes, #avisos))
  -- unos segundos después, todavía en el mismo lugar caminando
  cam:Poner(cam.c, bx, by)
  cam:Andar(10, "flecha", { alCuadro = function(c) c:Poner(c.c, bx, by) end })
  REVISA(mensajes == 0 and #avisos == 0, "a los 10 s del atoro (el mismo atoro) ya lo dijo")
end)

PASO("70 s después, caminando por el mismo lugar: sale una vez", function()
  local bx, by = cam.x, cam.y
  cam:Andar(70, "quieto")
  cam:Poner(cam.c, bx, by)
  cam:Andar(4, "flecha")
  print(format("MIDE [poraqui] al volver: mensajes %d, avisos %d", mensajes, #avisos))
  REVISA(mensajes == 1, format("al volver el mensaje salió %d veces (debe ser 1)", mensajes))
  REVISA(#avisos == 1, format("al volver hubo %d avisos (debe ser 1)", #avisos))
  local a = avisos[1]
  REVISA(a and a.titulo == "Otra vez por aquí" and tostring(a.texto):find("Por aquí no", 1, true), "el aviso no dice lo que debe: " .. tostring(a and a.texto))
  REVISA(a and a.extra and a.extra.acciones and a.extra.acciones[1] and a.extra.acciones[1].texto == "Por aquí no", "el aviso no trae el botón «Por aquí no»")
  REVISA(a and tostring(a.texto):len() <= 200, "el texto pasa de 200 letras")
  REVISA(Ru.Cuenta().porAquiNoDicho == true, "no anotó en la cuenta que ya lo dijo")
end)

PASO("otro atoro y otro regreso: no se repite", function()
  local antes, antesA = mensajes, #avisos
  local bx, by = atorado(12)
  cam:Andar(70, "quieto")
  cam:Poner(cam.c, bx, by)
  cam:Andar(4, "flecha")
  REVISA(mensajes == antes and #avisos == antesA, format("se repitió: mensajes %d -> %d, avisos %d -> %d", antes, mensajes, antesA, #avisos))
  -- (y aunque el mensaje saliera otra vez, la cuenta ya lo dijo)
  Ru.PorAquiNo.Ensenar()
  REVISA(#avisos == antesA, "la cuenta ya lo dijo y lo dijo otra vez")
end)

PASO("el clic en «Por aquí no» dice qué pasó", function()
  REVISA(Ru.Flecha and type(Ru.Flecha.PorAquiNo) == "function", "no hay M.Flecha.PorAquiNo")
  if not (Ru.Flecha and Ru.Flecha.PorAquiNo) then return end
  if not conMeta() then return end
  cam:Andar(1.5, "flecha")
  local antes = #avisos
  -- (por el menú, como lo hace el jugador)
  local clic
  for _, o in ipairs(Ru.Flecha.Opciones()) do if o.texto == "Por aquí no" then clic = o end end
  REVISA(clic ~= nil, "el menú de la flecha no trae «Por aquí no» con un camino a pie")
  if clic then clic.valor() end
  local a = avisos[#avisos]
  print(format("MIDE [poraqui] el clic con camino: %d aviso(s): «%s»", #avisos - antes, tostring(a and a.texto)))
  REVISA(#avisos == antes + 1 and a and tostring(a.texto):find("Cerré ese tramo", 1, true), "el clic con un camino que cerrar no dijo que cerró el tramo")
  REVISA(a and a.extra and a.extra.pedido == true, "la respuesta al clic no va como pedida (otros avisos la taparían)")
  -- sin nada que cerrar (el camino ya no está, o no hay uno a pie): lo dice
  local antes2 = #avisos
  local orig = V.PorAquiNo
  V.PorAquiNo = function() return false, "nada" end
  Ru.Flecha.PorAquiNo()
  V.PorAquiNo = orig
  local b = avisos[#avisos]
  REVISA(#avisos == antes2 + 1 and b and tostring(b.texto):find("No hay un camino a pie que cerrar", 1, true), "sin camino que cerrar no lo dijo: " .. tostring(b and b.texto))
end)

PASO("quien ya lo usó no lo recibe", function()
  Ru.Cuenta().porAquiNoDicho = nil
  N.Uso.Anotar("flecha", "porAquiNo")
  local antes = #avisos
  REVISA(Ru.PorAquiNo.Ensenar() == false and #avisos == antes, "le enseñó «Por aquí no» a quien ya lo usó")
  REVISA(Ru.Cuenta().porAquiNoDicho == true, "no anotó que ya no hace falta")
end)

PASO("peleando no sale, y no gasta su única vez", function()
  Ru.Cuenta().porAquiNoDicho = nil
  local At = P.Atorado
  At.ensenado = nil
  local antes = mensajes
  CON(_G, { UnitAffectingCombat = function() return true end, InCombatLockdown = function() return true end }, function()
    local bx, by = cam.x, cam.y
    At.Marcar(cam.c, bx, by, P.Ahora() - 100)
    cam:Andar(3, "flecha")
  end)
  REVISA(mensajes == antes, "peleando dijo «Por aquí no»")
  REVISA(not At.ensenado, "peleando gastó su única vez")
  Ru.Aviso = aviso0
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 por aquí no")

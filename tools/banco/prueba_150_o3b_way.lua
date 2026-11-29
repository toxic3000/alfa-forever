-- Prueba de la 1.5.0, oleada 3 (B): /way propio y «Saltar este tramo», sobre N.Viaje.
--
-- Sin Polestar se iban dos cosas de todos los días: el /way del motor (su
-- sustituto de TomTom) y «Saltar este tramo» (Nav/Prompts del motor). Ahora:
--   1. /way lee las formas de siempre: «45.2 67.8», «45,67», «Zona 45 67 Texto»,
--      «#1429 45 67», «reset»; la zona por su nombre (sin mayúsculas ni acentos);
--   2. /way se registra solo si ningún otro addon lo tiene (TomTom manda);
--      /alfa way sigue;
--   3. saltar un tramo de transporte lo deja fuera y el resto se planea sin él;
--      una caminata se da por hecha; a bordo no se puede; con otro destino se olvida;
--   4. el menú de la flecha (clic derecho) ofrece «Saltar este tramo».
-- Falla con el código de antes (tools/falla_antes.py).
PRUEBA_AREA("1.5.0 o3b way y tramos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local P = V and V._p
local S = P and P.S or (V and V.Seguimiento and V.Seguimiento())

PASO("1. /way lee las formas de siempre", function()
  REVISA(P and type(P.LeerWay) == "function", "falta P.LeerWay (el /way propio)")
  if not (P and P.LeerWay) then return end
  local m, x, y, t = P.LeerWay("45.2 67.8")
  REVISA(m == false and x == 45.2 and y == 67.8 and t == nil, "«45.2 67.8» no se leyó en tu mapa")
  m, x, y = P.LeerWay("45,67")
  REVISA(m == false and x == 45 and y == 67, "«45,67» no se leyó como x,y")
  m, x, y, t = P.LeerWay("Bosque de Elwynn 45 67 La granja")
  REVISA(m == 1429 and x == 45 and y == 67 and t == "La granja", "«Bosque de Elwynn 45 67 La granja» dio " .. tostring(m) .. " " .. tostring(t))
  m = P.LeerWay("bosque de elwynn 45 67")
  REVISA(m == 1429, "sin mayúsculas no encontró la zona")
  m = P.LeerWay("Elwynn 45 67")
  REVISA(m == 1429, "un pedazo del nombre no encontró la zona")
  m, x, y = P.LeerWay("#1453 30 40")
  REVISA(m == 1453 and x == 30 and y == 40, "«#1453 30 40» no tomó el número del mapa")
  local mal, porque, cual = P.LeerWay("Zona Que No Existe Jamás 10 10")
  REVISA(mal == nil and porque == "zona" and cual == "Zona Que No Existe Jamás", "una zona que no existe no lo dijo")
  REVISA(P.LeerWay("hola") == nil, "sin números aceptó algo")
end)

PASO("1b. /way pone y quita la flecha", function()
  if not (P and P.Way) then REVISA(false, "falta P.Way") return end
  local puesto, borrado
  CON(V, { Destino = function(mapa, x, y, nombre) puesto = { mapa, x, y, nombre } end, Borrar = function() borrado = true end }, function()
    P.Way("Bosque de Elwynn 45 67 La granja")
    REVISA(puesto and puesto[1] == 1429 and puesto[2] == 45 and puesto[4] == "La granja", "/way con zona no puso la flecha ahí")
    puesto = nil
    CON(P.Cl(), { PosicionEnMapa = function() return 1411 end }, function() P.Way("45.2 67.8") end)
    REVISA(puesto and puesto[1] == 1411 and puesto[2] == 45.2, "/way sin zona no usó tu mapa")
    local dijo
    CON(B, { Escribir = function(s) dijo = s end }, function() P.Way("") end)
    REVISA(borrado and type(dijo) == "string" and dijo:find("/way", 1, true), "/way sin nada no dijo cómo se usa")
    borrado = nil
    P.Way("reset")
    REVISA(borrado, "/way reset no quitó la flecha")
  end)
end)

PASO("2. /way solo si nadie más lo tiene", function()
  if not (P and P.RegistrarWay) then REVISA(false, "falta P.RegistrarWay") return end
  local lista = SlashCmdList
  local antes1, antesL = rawget(_G, "SLASH_ALFAWAY1"), lista.ALFAWAY
  rawset(_G, "SLASH_ALFAWAY1", nil) lista.ALFAWAY = nil
  rawset(_G, "SLASH_TOMTOM_WAY1", "/way")
  REVISA(P.RegistrarWay() == false and rawget(_G, "SLASH_ALFAWAY1") == nil, "con TomTom cargado Alfa tomó /way")
  rawset(_G, "SLASH_TOMTOM_WAY1", nil)
  REVISA(P.RegistrarWay() == true and rawget(_G, "SLASH_ALFAWAY1") == "/way" and lista.ALFAWAY == P.Way, "sin nadie, Alfa no tomó /way")
  rawset(_G, "SLASH_ALFAWAY1", antes1) lista.ALFAWAY = antesL
  local cmd = B.Comandos and B.Comandos() or nil
  REVISA(cmd == nil or cmd.way ~= nil, "/alfa way ya no existe")
end)

PASO("3. saltar un tramo: fuera del plan, el resto sin él", function()
  REVISA(type(V.SaltarTramo) == "function" and type(V.PuedeSaltarTramo) == "function", "falta V.SaltarTramo / V.PuedeSaltarTramo")
  if not (V.SaltarTramo and S) then return end
  local dest = { c = 0, wx = 1642.1, wy = 239.8 }
  local antes = { S.legs, S.ci, S.abordo }
  local revisado = 0
  CON(V, { DestinoActual = function() return dest end }, function()
  CON(S, { Revisar = function() revisado = revisado + 1 end }, function()
    -- Un zepelín: queda fuera (su id), se vuelve a planear.
    S.legs, S.ci, S.abordo = { { kind = "walk", to = {} }, { kind = "zeppelin", transport = { id = 164871 }, to = {} } }, 2, false
    REVISA(V.PuedeSaltarTramo(), "un zepelín no se puede saltar")
    local ver = P.evitarVersion
    local ok, k = V.SaltarTramo()
    REVISA(ok and k == "zeppelin", "saltar el zepelín no respondió")
    REVISA(P.Evitar()["t164871"] == true, "el zepelín saltado no quedó fuera del plan")
    REVISA(P.evitarVersion > ver, "la memoria de rutas no se enteró del salto")
    REVISA(revisado == 1, "no se volvió a planear el resto")
    -- Piedra, portal, vuelo y hechizo: sus claves.
    S.legs, S.ci = { { kind = "walk", to = {} }, { kind = "hearth", to = {} } }, 2
    V.SaltarTramo()
    REVISA(P.Evitar().piedra, "la piedra saltada no quedó fuera")
    S.legs, S.ci = { { kind = "walk", to = {} }, { kind = "fly", from = { nodo = 25 }, to = {} } }, 2
    V.SaltarTramo()
    REVISA(P.Evitar()["n25"], "el vuelo saltado no dejó fuera su maestro de vuelo")
    -- Una caminata se da por hecha.
    S.legs, S.ci = { { kind = "walk", to = {} }, { kind = "boat", transport = { id = 1 }, to = {} } }, 1
    local ok2, k2 = V.SaltarTramo()
    REVISA(ok2 and k2 == "walk" and S.ci == 2, "la caminata no se dio por hecha")
    -- A bordo, no.
    S.abordo = true
    REVISA(not V.PuedeSaltarTramo() and select(2, V.SaltarTramo()) == "abordo", "a bordo se pudo saltar")
    S.abordo = false
  end)
  -- Con otro destino, lo saltado se olvida.
  dest = { c = 1, wx = 0, wy = 0 }
  REVISA(next(P.Evitar()) == nil, "con otro destino siguió fuera lo saltado")
  end)
  S.legs, S.ci, S.abordo = antes[1], antes[2], antes[3]
end)

PASO("3b. el plan de verdad no toma lo saltado", function()
  if not (V.Ruta and P.Evitar) then return end
  local Cl = P.Cl()
  local dest = { c = 0, wx = 1642.1, wy = 239.8 } -- Entrañas
  CON(Cl, { PosicionJugador = function() return 1, 1677.6, -4315.7 end }, function() -- Orgrimmar
  CON(V, { DestinoActual = function() return dest end }, function()
  CON(_G, { UnitFactionGroup = function() return "Horde", "Horde" end }, function()
    local r = V.Ruta()
    local usado
    for _, t in ipairs(r or {}) do if t.transporte then usado = t.transporte end end
    if not usado then print("AVISO: el banco no da una ruta con transporte de Orgrimmar a Entrañas: 3b sin probar") return end
    P.Evitar()["t" .. tostring(usado)] = true
    P.evitarVersion = P.evitarVersion + 1
    local r2 = V.Ruta()
    for _, t in ipairs(r2 or {}) do
      REVISA(t.transporte ~= usado, "el plan volvió a tomar el transporte saltado (" .. tostring(usado) .. ")")
    end
    P.Evitar()["t" .. tostring(usado)] = nil
    P.evitarVersion = P.evitarVersion + 1
  end) end) end)
end)

PASO("4. el menú de la flecha ofrece «Saltar este tramo»", function()
  local MR = NS_OF("Alfa_Rutas")
  local Fl = MR and MR.Flecha
  if not (Fl and Fl.Opciones) then print("AVISO: sin el menú de la flecha (Alfa_Rutas) en el banco") return end
  local antes = { S.legs, S.ci, S.abordo }
  S.legs, S.ci, S.abordo = { { kind = "walk", to = {} }, { kind = "boat", transport = { id = 1 }, to = {} } }, 2, false
  local hay
  for _, o in ipairs(Fl.Opciones()) do if o.texto == V.TextoSaltarTramo() then hay = true end end
  REVISA(hay, "el menú de la flecha no ofrece «Saltar este tramo»")
  S.legs, S.ci, S.abordo = antes[1], antes[2], antes[3]
end)

PASO("5. la placa de una flecha escondida no detiene los anuncios", function()
  local K = N.Kit
  local Ar = V.Flecha and V.Flecha()
  if Ar and Ar.frame and Ar.PintarPiedra then Ar.frame:Show() Ar.PintarPiedra({ kind = "hearth", place = "Mesón", saved = 130 }) end
  local f = Ar and Ar.PlacaMarco and Ar.PlacaMarco()
  if not (K and K.AnuncioBloqueo and f and Ar.frame) then print("AVISO: sin la placa de la flecha en el banco") return end
  local vis = Ar.frame:IsShown()
  Ar.frame:Hide()
  f:Show()
  REVISA(f:IsShown() and not f:IsVisible(), "la placa no quedó «mostrada» pero sin verse")
  REVISA(K.AnuncioBloqueo({ estilo = "zona", titulo = "Mulgore", ya = true }) ~= "placa",
    "la placa de la flecha escondida detuvo al anuncio")
  f:Hide()
  if vis then Ar.frame:Show() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

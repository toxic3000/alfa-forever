-- Prueba de la 1.5.2 (equipo A): «Subir Desuello».
--
-- Pendiente 6 de la 1.5.1 (docs/notas-1.5.1/oficios.md): Recolección sabía
-- subir Minería y Herboristería, pero no Desuello: los datos de Alfa no decían
-- qué criaturas se desuellan. Ahora pnj_info trae el tipo de criatura (campo 9)
-- y si se desuella (campo 10), AlfaDatos.Desollables() las junta y
-- Alfa_Recoleccion/Desuello.lua busca la zona con más de las que te dan puntos
-- y pone la flecha en su coto. Con el código de antes falla desde el paso 1.
PRUEBA_AREA("1.5.2 desuello")
-- (el juego pasa los puntos del mundo a su mapa: serie150_comun.lua lo simula con los marcos medidos)
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local AD = AlfaDatos
local Rc = NS_OF("Alfa_Recoleccion")
local R, Ll, De = Rc.R, Rc.Llevar, Rc.Desuello

local function alfaDatos()
  if not AD then return false end
  if AD.Listo() then return true end
  return AD.Cargar() and true or false
end

PASO("1: los datos de Alfa saben qué criaturas se desuellan", function()
  REVISA(alfaDatos(), "no se cargaron los datos de Alfa")
  -- 1131 (lobo de nivel 7-8 de Dun Morogh): bestia y se desuella. 197 (el alguacil McBride): humanoide, no.
  local lobo, mcbride = AD.Info(1131), AD.Info(197)
  REVISA(lobo and lobo.tipoCriatura == 1, "el lobo 1131 no dice que es una bestia: " .. tostring(lobo and lobo.tipoCriatura))
  REVISA(lobo and lobo.desollable == true, "el lobo 1131 no dice que se desuella")
  REVISA(mcbride and mcbride.tipoCriatura == 7 and not mcbride.desollable, "el alguacil McBride sale como desollable o sin tipo")
  REVISA(type(AD.Desollables) == "function", "no existe AlfaDatos.Desollables")
  if type(AD.Desollables) ~= "function" then return end
  local l, hay = AD.Desollables(), false
  for _, c in ipairs(l) do if c.id == 1131 then hay = c end end
  REVISA(#l > 500, "muy pocas criaturas desollables: " .. #l)
  REVISA(hay and hay.nivelMin == 7 and hay.nivelMax == 8, "el lobo 1131 no está entre las desollables con sus niveles")
  for _, c in ipairs(l) do
    if c.id == 197 then REVISA(false, "el alguacil McBride salió entre las desollables") end
  end
end)

PASO("2: la regla del juego (lo que pide cada nivel y sus colores)", function()
  REVISA(De ~= nil, "no existe Alfa_Recoleccion/Desuello.lua")
  if not De then return end
  REVISA(De.Requiere(5) == 0 and De.Requiere(15) == 50 and De.Requiere(19) == 90, "lo que pide un nivel bajo no es el del juego")
  REVISA(De.Requiere(20) == 100 and De.Requiere(30) == 150 and De.Requiere(60) == 300, "lo que pide un nivel alto no es nivel × 5")
  REVISA(De.Color(30, 140) == "rojo", "con 140 se pudo desollar una criatura de nivel 30")
  REVISA(De.Color(30, 150) == "naranja" and De.Color(30, 180) == "amarillo" and De.Color(30, 220) == "verde"
    and De.Color(30, 250) == "gris", "los colores de una criatura de nivel 30 no son los del juego")
end)

PASO("3: «Subir Desuello» elige zona y pone la flecha en el coto", function()
  if not (De and alfaDatos()) then REVISA(false, "sin Desuello.lua o sin datos") return end
  local puesto
  CON(R, { LeerOficio = function(o) return o == 393 and 1 or nil end }, function()
    CON(N.Cliente, { Jugador = function() return { level = 6, faction = "Alliance" } end }, function()
      CON(N.Viaje, { Destino = function(m, x, y, e) puesto = { m, x, y, e } return puesto end }, function()
        local fuertes = De.Criaturas(1, 6)
        REVISA(#fuertes > 20, "con Desuello 1 casi no hay criaturas que den puntos: " .. #fuertes)
        for _, c in ipairs(fuertes) do
          if c.nivelMax > 10 then REVISA(false, "con Desuello 1 se ofrece una criatura de nivel " .. c.nivelMax) break end
        end
        local z, op = De.Mejor()
        REVISA(type(z) == "table" and type(op) == "table", "no encontró zona: " .. tostring(op))
        if type(z) ~= "table" then return end
        REVISA(Ll.FactorFaccion(z.mapa, "A") >= 1, "a un aliado lo manda a una zona de la Horda: " .. tostring(z.mapa))
        REVISA((z.puntos or 0) >= 5, "la zona elegida casi no tiene criaturas")
        local ok = De.Llevar()
        REVISA(ok == true, "Subir Desuello no salió bien")
        REVISA(puesto and puesto[1] == z.mapa and puesto[2] > 0 and puesto[2] < 100, "la flecha no apunta al coto de la zona")
        REVISA(De.ultima and De.ultima.texto:find("Desuello 1", 1, true), "el aviso no dice tu habilidad")
      end)
    end)
  end)
end)

PASO("4: con 150 manda a criaturas de nivel 20 a 30, no a las de 1", function()
  if not (De and alfaDatos()) then return end
  local fuertes, flojas = De.Criaturas(150, 32)
  REVISA(#fuertes > 20, "con 150 no hay criaturas que den puntos")
  for _, c in ipairs(fuertes) do
    if c.nivelMax > 30 or c.nivelMax < 21 then REVISA(false, "con 150 se ofrece fuerte una de nivel " .. c.nivelMax) break end
  end
  for _, c in ipairs(flojas) do
    if c.nivelMax > 20 then REVISA(false, "con 150 sale como verde una de nivel " .. c.nivelMax) break end
  end
  local zonas = De.Zonas({ fuertes = fuertes, flojas = flojas, nivel = 32, faccion = "H", actual = 1, pos = false })
  REVISA(zonas[1] ~= nil, "con 150 no hay zona para la Horda")
  if zonas[1] then REVISA(Ll.FactorFaccion(zonas[1].mapa, "H") > 0.1, "a la Horda la manda a una zona de la Alianza") end
end)

PASO("5: sin Desuello o al máximo lo dice; Recolección solo lo ofrece si lo tienes", function()
  if not De then return end
  CON(R, { LeerOficio = function() return nil end }, function()
    local z, motivo = De.Mejor()
    REVISA(z == nil and motivo == "oficio", "sin Desuello no dijo que te falta el oficio: " .. tostring(motivo))
    REVISA(not De.Puedes(), "sin Desuello se ofrece subirlo")
  end)
  CON(R, { LeerOficio = function(o) return o == 393 and 300 or nil end }, function()
    local z, motivo = De.Mejor()
    REVISA(z == nil and motivo == "tope", "al máximo no lo dijo: " .. tostring(motivo))
  end)
  -- La página de Recolección: con Desuello y sin Minería ni Herboristería, la tarjeta es para subirlo.
  CON(R, { LeerOficio = function(o) return o == 393 and 40 or nil end, Habilidad = function() return nil end,
    HabilidadesListas = function() return true end }, function()
    N.Set("recoleccion", "rutaTipo", "auto")
    local d = Rc.Pagina.Tarjeta and Rc.Pagina.Tarjeta() or {}
    if not (Rc.R.EnInstancia and Rc.R.EnInstancia()) and Rc.Ruta.ZonaActual() then
      REVISA(d.titulo == "Sube tu Desuello" and d.accion and d.accion.texto == "Subir Desuello",
        "la tarjeta de Recolección no ofrece subir Desuello: " .. tostring(d.titulo))
    end
    REVISA(De.Puedes(), "con Desuello 40 no se ofrece subirlo")
  end)
  -- /alfa recoleccion subir desuello
  local llamado = false
  CON(De, { Llevar = function() llamado = true return true end }, function()
    SlashCmdList.ALFA("recoleccion subir desuello")
  end)
  REVISA(llamado, "/alfa recoleccion subir desuello no sube Desuello")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

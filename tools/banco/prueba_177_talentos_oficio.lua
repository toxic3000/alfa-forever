-- Prueba de la 1.7.7 (talentos, 38): lo que tu oficio te puede hacer.
--
-- Eres herrero 100 y en «Equipo y estadísticas» nadie te dice que puedes hacerte una pieza mejor que la tuya.
-- Ahora una línea: «Con tu Herrería puedes hacerte: X (+12 %).» De las recetas que sabes o que tu instructor
-- te enseña con tu habilidad (no un plano que te falta), la pieza que más gana con los pesos de tu plan. Se
-- busca en pedazos, una vez, y se guarda con la firma de tu equipo; sin oficio de equipo, nada.
PRUEBA_AREA("1.7.7 talentos: lo que tu oficio te puede hacer")
JUGADOR({ clase = "WARRIOR", nivel = 20, oficios = { [164] = { 100, 150 } } })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Builds")
local Ox = M.OficioEquipo

-- Tres recetas de Herrería: una que sabes, una del instructor que ya alcanzas y un plano que no tienes.
local SABES, INSTRUCTOR, PLANO = 2661, 2662, 2663
local RECETAS = {
  [SABES] = { objeto = 7001, oficio = 164, rango = 90 },
  [INSTRUCTOR] = { objeto = 7002, oficio = 164, rango = 95, instructor = 500, aprende = 95 },
  [PLANO] = { objeto = 7003, oficio = 164, rango = 100 },
}
local valia, busquedas = nil, 0

local function conDatos(fn)
  local AD = AlfaDatos
  CON(AD, { RecetasDe = function(l) return l == 164 and { SABES, INSTRUCTOR, PLANO } or {} end,
    Receta = function(h) return RECETAS[h] end, Cargar = function() return true end, CargarObjetos = function() return true end }, function()
    CON(N.Cliente, { ConoceHechizo = function(h) return h == SABES end }, function()
      CON(M.Equipo, { Buscar = function(b, alListo, _, op)
        busquedas = busquedas + 1
        valia = {}
        for _, id in ipairs({ 7001, 7002, 7003, 7004 }) do valia[id] = op.vale(id) end
        alListo({ grupos = {
          { clave = "pecho", items = { { id = 7001, puntos = 30, mejora = 8 } } },
          { clave = "manos", items = { { id = 7002, puntos = 40, mejora = 14.4 } } },
        } })
        return true
      end, Nombre = function(id) return id == 7002 and "Guanteletes de cobre pesado" or ("Objeto " .. id) end }, fn)
    end)
  end)
end

PASO("la línea: la pieza que más gana, de una receta que puedes hacer", function()
  REVISA(Ox and Ox.Linea, "falta OficioEquipo.lua") if not (Ox and Ox.Linea) then return end
  conDatos(function()
    Ox.Olvidar()
    local listo = false
    REVISA(Ox.Linea(function() listo = true end) == nil, "dijo algo antes de buscar")
    TIEMPO(2)
    REVISA(listo, "no avisó a la página al terminar")
    REVISA(valia and valia[7001] and valia[7002] and not valia[7003] and not valia[7004],
      "no se queda solo con lo que puedes hacer (la que sabes y la del instructor; el plano que falta, no)")
    local t = Ox.Linea() or ""
    REVISA(t:find("Guanteletes de cobre pesado (+14 %)", 1, true), "la línea no dice la pieza que más gana: " .. t)
    REVISA(t:find("Con tu ", 1, true), "la línea no dice tu oficio: " .. t)
    local antes = busquedas
    Ox.Linea()
    TIEMPO(2)
    REVISA(busquedas == antes, "volvió a buscar con el mismo equipo")
  end)
end)

PASO("sin oficio de equipo: nada", function()
  conDatos(function()
    CON(N.Cliente, { RangoOficio = function() return nil end }, function()
      Ox.Olvidar()
      Ox.Linea()
      TIEMPO(2)
      REVISA(Ox.Linea() == nil, "sin oficio de equipo dice algo")
    end)
  end)
end)

PASO("la página Equipo la pinta", function()
  conDatos(function()
    Ox.Olvidar()
    AlfaBuilds.Abrir("equipo")
    TIEMPO(3)
    M.Pagina.Rehacer()
    TIEMPO(2)
    local v = N.Ventana and N.Ventana.frame
    local hallado = false
    local function mirar(f)
      for _, r in ipairs({ f:GetRegions() }) do
        if r.GetText and r:IsVisible() and type(r:GetText()) == "string" and r:GetText():find("puedes hacerte", 1, true) then hallado = true end
      end
      for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() then mirar(h) end end
    end
    if v then mirar(v) end
    REVISA(hallado, "la vista Equipo no muestra lo que tu oficio te puede hacer")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()

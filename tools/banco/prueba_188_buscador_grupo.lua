-- Prueba de la 1.8.8 (frente grupo, M9 y M10): el buscador de la manada y tu grupo.
--   M9   con 5 en el grupo (no banda) no se pregunta a la manada: no cabe nadie y la red no recibe un mensaje de balde
--   M10  quien ya va en tu grupo no sale entre las respuestas (no hay a quién invitar)
PRUEBA_AREA("1.8.8 buscador y grupo")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N = AlfaNucleo
local T = M170
local MN = T.MN
local Bu = MN.Buscador
if not REVISA(Bu, "falta Buscador.lua") then PRUEBA_FIN() return end
T.Compartir(true)
T.Diario()
T.lobo("Ana", 0.43, 0.66, 13, "ROGUE")
T.lobo("Beto Ruiz", 0.45, 0.60, 14, "PRIEST")
T.llega("1M|101", "Ana")
T.llega("1M|101", "Beto Ruiz")

PASO("M9: con 5 en el grupo no se pregunta a la manada", function()
  T.enGrupo({}, function()
    local n = GetNumGroupMembers
    GetNumGroupMembers = function() return 5 end
    T.salidos = {}
    local ok, por = Bu.Buscar(101)
    T.vaciar()
    GetNumGroupMembers = n
    REVISA(ok == false and por == "lleno", "con 5 en el grupo dejó buscar (" .. tostring(ok) .. ", " .. tostring(por) .. ")")
    REVISA(T.cuantos("^1m|") == 0, "salió una pregunta a la red con el grupo lleno")
    REVISA(type(Bu.Motivo("lleno")) == "string" and Bu.Motivo("lleno"):find("completo", 1, true), "«lleno» no dice nada: " .. tostring(Bu.Motivo("lleno")))
    print("MEDIDA GRUPO: preguntas a la red con el grupo lleno = " .. T.cuantos("^1m|") .. " (antes 1)")
  end)
end)

PASO("M9: en banda (con sitio) sí se puede", function()
  NOW = NOW + 60
  T.enGrupo({ banda = true }, function()
    local n = GetNumGroupMembers
    GetNumGroupMembers = function() return 12 end
    T.salidos = {}
    local ok, por = Bu.Buscar(101)
    T.vaciar()
    GetNumGroupMembers = n
    REVISA(ok and Bu.Consulta() ~= nil, "en banda no dejó buscar (" .. tostring(por) .. ")")
  end)
  Bu.Olvidar()
end)

PASO("M10: quien ya va en tu grupo no sale entre las respuestas", function()
  NOW = NOW + 60
  Bu.Olvidar()
  T.enGrupo({}, function()
    local ui = UnitIsUnit
    UnitIsUnit = function(a, b) if a == "Ana" and b == "party1" then return true end return a == b end
    REVISA(Bu.Buscar(101), "no dejó buscar con 3 en el grupo")
    local cid = Bu.Consulta().cid
    T.llega(("1n|%s|101|4/10|13|1429|ROGUE|esMX"):format(cid), "Ana", "WHISPER")
    T.llega(("1n|%s|101|5/10|14|1429|PRIEST|esMX"):format(cid), "Beto Ruiz", "WHISPER")
    local r = Bu.Resultados()
    UnitIsUnit = ui
    local nombres = {}
    for i, x in ipairs(r) do nombres[i] = x.nombre end
    print("MEDIDA GRUPO: respuestas = " .. table.concat(nombres, ","))
    REVISA(#r == 1 and r[1].nombre == "Beto Ruiz", "Ana (ya en tu grupo) salió entre las respuestas: " .. table.concat(nombres, ", "))
  end)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

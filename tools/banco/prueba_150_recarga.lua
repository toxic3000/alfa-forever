-- Prueba de la 1.5.0 (C73): un /reload de verdad en el banco.
-- banco: BANCO_RECARGA=2
--   tools/banco/run.py corre esta escena dos veces en procesos de Lua nuevos:
--   al final de la primera vuelta el juego avisa PLAYER_LOGOUT y se escriben las
--   variables guardadas; la segunda vuelta las carga antes de los módulos, como
--   el juego tras un /reload. Aquí: lo guardado sobrevive, las migraciones no
--   corren otra vez (la 9 de Lya incluida) y lo que se guarda al salir vuelve.
PRUEBA_AREA("1.5.0 recarga")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local MB = NS_OF("Alfa_Bienvenida")
local vuelta = BANCO_FASE_RECARGA or 0

PASO("el banco sabe en qué vuelta va", function()
  REVISA(BANCO_VUELTAS == 2 and (vuelta == 1 or vuelta == 2), "BANCO_RECARGA no llegó a la escena: " .. tostring(BANCO_VUELTAS) .. "/" .. tostring(vuelta))
end)

if vuelta == 1 then
  PASO("vuelta 1: dejar cosas guardadas", function()
    AlfaNucleoDB.prueba150r = { a = 1, lista = { "x", "y" } }
    N.PonerAjuste("lya.frecuencia", "llamada")
    MB.Perfiles.Guardar("Prueba recarga")
    local h = AlfaDB.alfaMigraciones
    REVISA(type(h) == "table" and h[9], "la migración 9 no quedó anotada como hecha")
    -- Lo que se guarda al salir (PLAYER_LOGOUT): el último festejo, la sesión...
    N.DatosPersonaje("inicio").pruebaRecarga = "antes"
  end)
elseif vuelta == 2 then
  PASO("vuelta 2: lo guardado volvió y nada corrió dos veces", function()
    local d = AlfaNucleoDB.prueba150r
    REVISA(type(d) == "table" and d.a == 1 and d.lista and d.lista[2] == "y", "AlfaNucleoDB no sobrevivió al /reload")
    REVISA(N.Ajuste("lya.frecuencia") == "llamada", "lo que elegiste de Lya no sobrevivió (o la migración 9 lo pisó): " .. tostring(N.Ajuste("lya.frecuencia")))
    local hay = false
    for _, n in ipairs(MB.Perfiles.Lista()) do if n == "Prueba recarga" then hay = true end end
    REVISA(hay, "el perfil guardado no sobrevivió")
    REVISA(N.DatosPersonaje("inicio").pruebaRecarga == "antes", "los datos del personaje no sobrevivieron")
    MB.Perfiles.Borrar("Prueba recarga")
    AlfaNucleoDB.prueba150r = nil
  end)
end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

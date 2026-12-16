-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: las bandas de Forever. La Cima Hyjal es una banda de 13 jefes en orden; de las Cavernas del
-- Túmulo no se sabe cuántos son, así que Alfa nunca dice «¡Completaste!». Sin nada visto, la lista lo explica.
PRUEBA_AREA("1.7.9 bandas de Forever")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, V, D = J.N, J.E, J.E.V, J.Mz.D
if not REVISA(AlfaMazmorras.Jefes and AlfaMazmorras.Clave(2981), "Alfa no conoce las bandas de Forever") then PRUEBA_FIN() return end
AlfaDatos.Cargar()

PASO("La Cima Hyjal: banda de 60, trece jefes en orden", function()
  local d
  for _, x in ipairs(D.Lista()) do if x.key == "mount-hyjal" then d = x end end
  REVISA(d and d.kind == "raid" and d.minLevel == 60 and d.bosses == 13, "no es una banda de 60 con 13 jefes")
  local l = AlfaMazmorras.Jefes(2981)
  REVISA(#l == 13, "jefes: " .. #l)
  for i, j in ipairs(l) do REVISA(j.encuentro == 3336 + i and j.nombre == "Jefe " .. i, "el " .. i .. " es " .. tostring(j.encuentro) .. " " .. tostring(j.nombre)) end
  local js = D.Jefes("mount-hyjal")
  REVISA(js[13].final and not js[12].final, "el último no es el final")
  REVISA(AlfaDatos.ClaveMazmorra(2981) == "mount-hyjal" and AlfaDatos.ClaveMazmorra(3052) == "barrow-deeps", "AlfaDatos no tiene las mismas claves")
end)

PASO("las Cavernas del Túmulo nunca se dan por completas", function()
  local dicho = {}
  local a0 = N.Kit.Aviso
  N.Kit.Aviso = function(o, ...) dicho[#dicho + 1] = tostring(o.titulo) .. " " .. tostring(o.texto) return a0(o, ...) end
  J.Entrar(3052)
  for _, enc in ipairs({ 3484, 3486, 3488, 3490, 3491 }) do J.Vencer(enc, { { 241000 + enc, 4 } }) end
  D.AprenderFinal("barrow-deeps", 3491, 5)
  TIEMPO(10)
  J.Entrar(nil)
  TIEMPO(10)
  for _, s in ipairs(dicho) do REVISA(not s:find("Completaste", 1, true), "dijo que la completaste: " .. s) end
  for _, j in ipairs(D.Jefes("barrow-deeps")) do REVISA(not j.final, "puso un jefe final: " .. tostring(j.encuentro)) end
  REVISA(not D.Hecha("barrow-deeps"), "la dio por hecha")
  REVISA(#AlfaMazmorras.Jefes(3052) == 5, "no salen los cinco que venciste: " .. #AlfaMazmorras.Jefes(3052))
  N.Kit.Aviso = a0
end)

PASO("no se recomienda una banda de la que no se sabe la entrada", function()
  local n0 = D.Nivel
  D.Nivel = function() return 60 end
  local r = AlfaMazmorras.Recomendada()
  REVISA(not (r and (r.key == "mount-hyjal" or r.key == "barrow-deeps")), "recomendó " .. tostring(r and r.key))
  D.Nivel = n0
end)

PASO("sin nada visto: lo explica y tiene salida", function()
  AlfaEnciclopedia.BotinJefe("m2981")
  J.Quieta()
  REVISA(#J.Filas() == 0, "salió algo de la nada")
  local function revisar(donde)
    local o = V.VacioSin("objeto", true)
    REVISA(o.texto:find("Alfa todavía no ha visto qué suelta", 1, true), donde .. ": no lo explica: " .. o.texto)
    REVISA(o.accion and o.accion.alClic, donde .. ": sin salida")
  end
  revisar("la banda")
  REVISA(#J.Control("jefe").opciones == 14, "el filtro no trae los trece jefes")
  J.Elegir("jefe", 3340)
  revisar("un jefe")
end)

PASO("y se llena al caer", function()
  J.Entrar(2981)
  J.Vencer(3340, { { 241001, 4 }, { 241002, 3 } })
  TIEMPO(5) J.Quieta()
  REVISA(J.Ids()[241001] and J.Ids()[241002], "no se llenó sola")
  local b = D.BotinDe("mount-hyjal", D.Jefes("mount-hyjal")[4])
  REVISA(b and #b == 2, "la página de la banda no enseña lo visto: " .. tostring(b and #b))
  V.Cerrar()
end)

PASO("una banda que Alfa no conoce se guarda por su mapa", function()
  J.Entrar(3999)
  J.Vencer(4001, { { 241020, 4 } })
  local l = AlfaMazmorras.Jefes(3999)
  REVISA(#l == 1 and l[1].encuentro == 4001, "no quedó guardada")
  local esta
  for _, o in ipairs(E.BotinZona.Opciones()) do if o.valor == "m3999" then esta = true end end
  REVISA(esta, "no sale en «Zona»")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

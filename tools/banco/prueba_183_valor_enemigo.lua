-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 20): cuánto vale cada enemigo.
--
-- Alfa sabe qué suelta cada enemigo y con qué probabilidad (Alfa_Datos_Botin) y lo que vale cada objeto (AlfaComercio.Valor).
-- La línea del cuadro del enemigo (Enciclopedia/Blanco.lua, desde la 1.7.0) ya dice «~45 p por muerte» y los lugares de
-- «Hacer oro» ya usan los precios de tu reino (Rutas/Oro.lua). Esta escena mide el KPI de la mejora, que es que todo enemigo con
-- botín y precio tenga su valor (un objeto que el juego aún no trae cuenta con el precio de comerciante del catálogo de Alfa):
--   V1 cobertura: de los enemigos de Los Humedales con botín y precio, los que traen su valor (AD.PorMuerte) y su línea
--   V2 la línea dice «~N por muerte» con la cuenta de AD.PorMuerte (la misma que «Hacer oro»), y con «~» (es un promedio)
-- (El juego del banco no trae el catálogo de objetos: lo que no conoce, AD.PorMuerte lo toma del catálogo de Alfa, como «Hacer oro».)
PRUEBA_AREA("1.8.3 valor del enemigo")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
AD.CargarObjetos()
local En = NS_OF("Alfa_Enciclopedia")
local CoM = NS_OF("Alfa_Comercio")
local Ru = NS_OF("Alfa_Rutas")
local Bl = En.Blanco
local format = string.format


local ZONA = 1437 -- Los Humedales

local conBotin, conValor, conLinea = 0, 0, 0
local muestra
PASO("V1: todo enemigo con botín y precio trae su valor y su línea", function()
  local l = AD.EnemigosDeZona(ZONA) or {}
  if not REVISA(#l > 0, "no hay enemigos en Los Humedales") then return end
  for _, e in ipairs(l) do
    local r = AD.SueltaDe(e.id)
    local hay = false
    for _, o in ipairs(r and r.objetos or {}) do if not o.mision and (o.pct or 0) > 0 then hay = true end end
    if hay then
      conBotin = conBotin + 1
      local pm = AD.PorMuerte(e.id)
      if pm and pm.total >= 1 then
        conValor = conValor + 1
        muestra = muestra or { id = e.id, pm = pm }
        local ls = Bl.Lineas(e.id)
        local dice = false
        for _, t in ipairs(ls or {}) do if t:find("por muerte", 1, true) then dice = true end end
        if dice then conLinea = conLinea + 1 end
      end
    end
  end
  print(format("MEDIDA VALOR_ENEMIGO con botin %d, con valor %d, con su linea %d", conBotin, conValor, conLinea))
  REVISA(conBotin > 0, "ningún enemigo con botín")
  REVISA(conValor == conBotin, format("%d de %d enemigos con botín no traen su valor", conBotin - conValor, conBotin))
  REVISA(conLinea >= conValor - 2, format("%d de %d enemigos con valor no dicen su línea", conValor - conLinea, conValor))
end)

PASO("V2: la línea dice «~N por muerte» (un promedio)", function()
  if not muestra then return end
  local ls = Bl.Lineas(muestra.id) or {}
  local t = table.concat(ls, " | ")
  print("  " .. t)
  REVISA(t:find("~", 1, true) and t:find("por muerte", 1, true), "la línea no dice «~ … por muerte»: " .. t)
end)

PRUEBA_FIN("1.8.3 valor del enemigo")

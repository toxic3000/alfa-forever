-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8 (6): un oficio en su tope, arriba y con «Llévame».
--
-- Minería 150 de 150: cada veta deja de dar puntos y el mitril pide 175. «Mis oficios» decía «Llegaste al tope» en su lugar de
-- siempre y el botón abría la guía. Ahora: los topados van primero (Minería la primera), dicen qué falta y «Llévame» va
-- directo a quien lo enseña: el instructor de ESE rango, de tu lado; quien vende el libro; o quien da la misión.
PRUEBA_AREA("1.9.8 oficios en su tope")
JUGADOR({ bando = "Horda", raza = "Orc", clase = "WARRIOR", nivel = 39,
  oficios = { [164] = { 60, 75 }, [186] = { 150, 150 }, [129] = { 150, 150 }, [185] = { 225, 225 }, [356] = { 75, 75 } }, vuelos = { 22, 23, 25 } })
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(3, 60)
FIEL_POSICION_MAPA(1454, 0.5, 0.7) -- Orgrimmar
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
local N, AD = AlfaNucleo, AlfaDatos
AD.Cargar() AD.CargarObjetos()
CUADROS_JUEGO(2, 60)
local Ru, Co = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Comercio")
local Po, Of = Co.PaginaOficios, Ru.OficiosGuia
local enPagina = 0 -- (armar la guía de un oficio al pintar es lo que no debe pasar)
do
  local ctx = Of.Ctx
  Of.Ctx = function(...) if not Ru.Tareas.Actual() then enPagina = enPagina + 1 end return ctx(...) end
end
local function filas()
  local por, orden = {}, {}
  for i, d in ipairs((Po.Oficios())) do por[d.linea], orden[i] = d, d.linea end
  return por, orden
end
local function esta(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end
local function ir(d)
  local va
  local destino = N.Viaje.Destino
  N.Viaje.Destino = function(map, x, y, nombre, op) -- (a quién va: el destino solo guarda el lugar)
    if type(op) == "table" then va = { map = map, label = nombre, pnj = op.pnj } end
    return destino(map, x, y, nombre, op)
  end
  d.accion.alClic()
  CUADROS_JUEGO(2, 60)
  N.Viaje.Destino = destino
  local t = N.Viaje.DestinoActual()
  return t and va and t.map == va.map and va or nil
end

PASO("los topados van arriba, Minería la primera, y dicen lo que falta", function()
  N.Abrir("oficios")
  CUADROS_JUEGO(3, 60)
  local por, orden = filas()
  print("PRUEBA: orden " .. table.concat(orden, " "))
  for _, l in ipairs(orden) do print("PRUEBA: " .. por[l].titulo .. " | " .. tostring(por[l].texto) .. " | " .. por[l].accion.texto) end
  REVISA(orden[1] == 186, "Minería no va primero")
  REVISA(orden[#orden] == 164, "Herrería (60 de 75) no va después de los topados")
  REVISA(por[186].texto:find("Experto", 1, true) and por[186].texto:find("mitril", 1, true), "Minería no dice qué rango falta ni qué abre: " .. por[186].texto)
  REVISA(por[129].texto:find("libro", 1, true), "Primeros auxilios no dice que es un libro: " .. por[129].texto)
  for _, l in ipairs({ 186, 129, 185, 356 }) do REVISA(por[l].accion.texto == "Llévame", l .. ": su botón es «" .. por[l].accion.texto .. "»") end
  REVISA(por[164].accion.texto == Co.L["Subir [oficio]"], "Herrería no está en su tope y ofrece «Llévame»")
  REVISA(enPagina == 0, "la página arma la guía del oficio al pintar (" .. enPagina .. " veces)")
  REVISA(Po.ui.mios.barras[1].alfaLinea == 186, "en la página, el primer renglón no es Minería")
end)

PASO("«Llévame» va a quien enseña ese rango", function()
  local por = filas()
  local t = ir(por[186])
  local rangos = AD.Oficio(186).rangos
  print("PRUEBA: Minería -> " .. tostring(t and t.label) .. " pnj " .. tostring(t and t.pnj))
  if REVISA(t and t.map and t.pnj, "Minería no puso la flecha") then
    REVISA(esta(rangos[3], t.pnj), "ese instructor no enseña Experto: " .. t.pnj)
    REVISA(AD.Info(t.pnj).lado ~= "A", "es de la otra facción")
  end
  t = ir(por[129])
  print("PRUEBA: Primeros auxilios -> " .. tostring(t and t.label) .. " pnj " .. tostring(t and t.pnj))
  if REVISA(t and t.pnj, "Primeros auxilios no puso la flecha") then
    local libro, tiene = AD.Oficio(129).libros[3], false
    for _, v in ipairs(AD.Vende(t.pnj) or {}) do if v.id == libro then tiene = true end end
    REVISA(tiene, "ese comerciante no vende el libro")
  end
  t = ir(por[185])
  print("PRUEBA: Cocina -> " .. tostring(t and t.label) .. " pnj " .. tostring(t and t.pnj) .. " | " .. por[185].texto)
  REVISA(t and t.pnj and por[185].texto:find("misión", 1, true), "Cocina no lleva a quien da la misión")
end)

PASO("sin el nivel, dice cuál y no promete llevarte", function()
  UnitLevel = function() return 19 end
  local por, orden = filas()
  REVISA(por[186].texto:find("nivel 20", 1, true), "no dice el nivel que falta: " .. por[186].texto)
  REVISA(por[186].accion.texto ~= "Llévame", "ofrece llevarte sin el nivel")
  REVISA(orden[1] == 186, "Minería ya no va primero")
  UnitLevel = function() return 39 end
end)

PASO("en 75 de 75 no promete el mitril: el rango que sigue llega a 150", function()
  local d = Ru.Destrabar.Estado(186, 75, 75)
  CUADROS_JUEGO(2, 60)
  d = Ru.Destrabar.Estado(186, 75, 75)
  print("PRUEBA: 75/75: " .. tostring(d and d.texto))
  REVISA(d and d.texto and not d.texto:find("mitril", 1, true), "promete el mitril con un rango que solo llega a 150")
  REVISA(Ru.Destrabar.Estado(186, 150, 150).texto:find("mitril", 1, true), "en 150 ya no lo dice")
end)

PASO("un instructor que solo sale en una fiesta no cuenta", function()
  local Cb = Ru.CercaBuscar
  local p = Cb.Find("trainer", 186, nil, nil, 3)
  if not REVISA(p, "no hay instructor de Minería") then return end
  CON(AD, { EsDeFiesta = function(ref) return ref == p.id end }, function()
    local q = Cb.Find("trainer", 186, nil, nil, 3)
    REVISA(q and q.id ~= p.id, "manda a uno que solo está en una fiesta")
  end)
end)

PASO("al final", function() CUADROS_JUEGO(5, 30) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

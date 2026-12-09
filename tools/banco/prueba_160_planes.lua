-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.0: lo que faltaba de la junta de modelos mentales sobre Planes (Toxic, 09/12: «todos los
-- comentarios de mejora entren en esta misma versión»). Eligió: hasta 5 planes a la vez (antes 12), una sola palabra
-- en Planes («plan»: los de Alfa con su insignia «De Alfa», los tuyos «Tuyo») y una sola puerta («Elegir otra guía»,
-- venga de donde venga, abre Planes; el catálogo se abre desde ahí). Falla con la 1.5.11.
PRUEBA_AREA("1.6.0 planes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Pl, EC, B = Ru.Planes, Ru.EnCurso, Ru.Biblioteca
local Gu = AlfaGuia
RUN_TIMERS(3)
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
for i = #(Gu.Pestanas() or {}), 1, -1 do Gu.CerrarPestana(i, true) end

local ids = {}
for i = 1, 8 do
  local id = "prueba160/" .. i
  Gu.Registrar({ id = id, categoria = "nivel", faccion = "A", niveles = { i, i + 2 }, zona = 1429,
    pasos = { { objetivos = { { tipo = "aceptar", mision = 783 } } }, { objetivos = { { tipo = "entregar", mision = 783 } } } } })
  ids[i] = id
end
local function abierta(id) for _, t in ipairs(Gu.Pestanas() or {}) do if t.id == id then return true end end return false end

PASO("hasta 5 planes a la vez", function()
  REVISA(Gu.MAX_PESTANAS == 5, "el tope es " .. tostring(Gu.MAX_PESTANAS))
  local n, maxi = EC.Cuantas()
  REVISA(maxi == 5, "EnCurso dice que caben " .. tostring(maxi))
end)

PASO("quien traía más de 5 guarda los que no tocaba, nunca el que sigue ni los fijados", function()
  -- Una cuenta de la 1.5.9 con 8 guías abiertas (el motor viejo dejaba 12).
  local e = AlfaCharDB.guia
  e.pestanas = {}
  for i = 1, 8 do e.pestanas[i] = ids[i] end
  e.activa = 2
  local t = Ru.Personaje().tocadas
  for i = 1, 8 do t[ids[i]] = 1000 + i * 100 end
  t[ids[1]] = 1 -- la más vieja de todas, pero fijada
  EC.Fijar(ids[1], true)
  REVISA(type(EC.Recortar) == "function", "no hay EC.Recortar")
  if not EC.Recortar then return end
  local guardo = EC.Recortar()
  REVISA(guardo == 3, "guardó " .. tostring(guardo) .. " (debían ser 3)")
  REVISA(#Gu.Pestanas() == 5, "quedaron " .. #Gu.Pestanas())
  REVISA(abierta(ids[1]) and abierta(ids[2]), "guardó la fijada o la que sigues")
  REVISA(not abierta(ids[3]) and not abierta(ids[4]) and not abierta(ids[5]), "no guardó las que tocó hace más tiempo")
  -- El avance se queda: vuelve desde las cerradas.
  local cerradas = table.concat(Gu.Cerradas(), " ")
  REVISA(cerradas:find(ids[3], 1, true), "la 3.ª no está entre las cerradas: " .. cerradas)
  REVISA(EC.Recortar() == 0, "la segunda vez volvió a guardar")
  EC.Fijar(ids[1], false)
end)

PASO("una sola puerta: «Elegir otra guía» abre Planes; el catálogo, desde Planes o con su tecla", function()
  if B.Visible() then B.Abrir({ alternar = true }) end
  local abrio
  local real = N.Abrir
  N.Abrir = function(clave, ...) abrio = clave return real(clave, ...) end
  N.Emitir("SHOW_PICKER")
  RUN_TIMERS(2)
  N.Abrir = real
  REVISA(abrio == "planes", "«Elegir otra guía» abrió " .. tostring(abrio))
  REVISA(not B.Visible(), "abrió el catálogo en vez de Planes")
  N.Emitir("TOGGLE_PICKER")
  RUN_TIMERS(2)
  REVISA(B.Visible(), "la tecla de las guías ya no abre el catálogo")
  if B.Visible() then B.Abrir({ alternar = true }) end
end)

PASO("una sola palabra en Planes: «plan»", function()
  local s = assert(io.open("src/Alfa_Rutas/PaginaPlanes.lua", "rb")):read("*a") .. assert(io.open("src/Alfa_Rutas/EnCurso.lua", "rb")):read("*a")
  local con = {}
  for k in s:gmatch('L%["([^"]*)"%]') do
    if (" " .. k:lower()):find("[^%a]guía") then con[#con + 1] = k end -- (la palabra, no «seguías»)
  end
  REVISA(#con == 0, "textos con «guía» en Planes: " .. table.concat(con, " | "))
end)
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
PRUEBA_FIN()

-- Prueba de la 1.8.3 (21): avisos que aprenden.
-- 1.8.3 (48): esta escena arma a propósito avisos importantes sin botón («Plan t21d») para ver que nunca se callan.
-- banco: BANCO_NUNCA=aviso
--
-- Datos de Toxic (7 días): 50 avisos, tocó 4 (8 %). Un tipo de aviso que se va solo o con la X tres veces seguidas
-- deja de salir y queda en «Lo que me perdí»; una vez se dice y se puede volver. Tocarlo reinicia la cuenta; lo
-- urgente, el peligro y lo que pediste nunca se callan.
PRUEBA_AREA("1.8.3 avisos que aprenden")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit

local function aviso(id, i, extra)
  local o = { id = id, titulo = "Plan " .. id, texto = "texto " .. id .. " " .. i .. string.rep("x", i), firma = "bolsas",
    lya = false, repetir = true, duracion = 3, sonido = false }
  for k, v in pairs(extra or {}) do o[k] = v end
  return K.Aviso(o)
end

PASO("tres sin tocar: el cuarto ya no sale y se dice una vez", function()
  for i = 1, 3 do
    local a = aviso("t21a", i)
    REVISA(type(a) == "table", "el aviso " .. i .. " tenía que salir")
    TIEMPO(8)
  end
  REVISA(N.AvisosAprendidos() == 1, "tras tres avisos sin tocar el tipo tenía que quedar callado (hay " .. N.AvisosAprendidos() .. ")")
  local cuarto = aviso("t21a", 4)
  REVISA(cuarto == false, "el cuarto aviso del mismo tipo no debía salir")
  local enPerdidos = false
  for _, p in ipairs(N.Perdidos() or {}) do if p.titulo == "Plan t21a" then enPerdidos = true end end
  REVISA(enPerdidos, "lo que no salió tenía que quedar en «Lo que me perdí»")
end)

PASO("«Volver a avisar» lo regresa", function()
  N.ReactivarTodos()
  REVISA(N.AvisosAprendidos() == 0, "ReactivarTodos no olvidó lo aprendido")
  local a = aviso("t21a", 5)
  REVISA(type(a) == "table", "tras volver a avisar el aviso tenía que salir")
  TIEMPO(8)
end)

PASO("tocarlo reinicia la cuenta", function()
  N.ReactivarTodos()
  for i = 1, 2 do aviso("t21b", i) TIEMPO(8) end
  local a = aviso("t21b", 3, { acciones = { { texto = "Ir", alClic = function() end } } })
  REVISA(type(a) == "table" and a.Boton, "el aviso con botón tenía que salir")
  if type(a) == "table" and a.Boton then a.Boton:Click() end
  TIEMPO(2)
  for i = 4, 5 do aviso("t21b", i) TIEMPO(8) end
  REVISA(N.AvisosAprendidos() == 0, "tocarlo tenía que reiniciar la cuenta: dos ignorados después no callan")
  local seis = aviso("t21b", 6)
  REVISA(type(seis) == "table", "el aviso seguía saliendo")
  TIEMPO(8)
end)

PASO("el peligro y lo importante nunca se callan", function()
  N.ReactivarTodos()
  for i = 1, 5 do
    local a = aviso("t21c", i, { tono = "peligro" })
    REVISA(type(a) == "table", "un aviso de peligro tenía que salir siempre (vez " .. i .. ")")
    TIEMPO(8)
  end
  for i = 1, 5 do
    local a = aviso("t21d", i, { importante = true })
    REVISA(type(a) == "table", "un aviso importante tenía que salir siempre (vez " .. i .. ")")
    TIEMPO(8)
  end
  REVISA(N.AvisosAprendidos() == 0, "nada de peligro ni de importante se calla")
end)

-- Lo aprendido se GUARDA con una clave hecha del título: con un acento («Acomodé») N.Normalizar la dejaba con una «é» a
-- medias y el archivo guardado ya no era UTF-8 válido (prueba_ajustes fallaba al recargar). Ahora la clave es solo ASCII.
PASO("la clave que se guarda es texto válido, con acentos o sin ellos", function()
  N.ReactivarTodos()
  for i = 1, 3 do
    K.Aviso({ titulo = "Acomodé tus ajustes para la " .. i, texto = "x" .. i, lya = false, repetir = true, duracion = 3, sonido = false })
    TIEMPO(8)
  end
  local d = N.Datos("kit").aprendidos or {}
  local n = 0
  for clave in pairs(d) do
    n = n + 1
    REVISA(not tostring(clave):find("[\128-\255]"), "la clave guardada trae bytes sueltos: " .. tostring(clave):gsub("[\128-\255]", "?"))
  end
  REVISA(n >= 1, "el aviso con acento no quedó aprendido (no hay claves)")
  N.ReactivarTodos()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

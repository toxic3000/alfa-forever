-- Prueba de la 2.0.0 (carril jugador, 4): el personaje nuevo, a la medida de su clase.
--
-- Los ajustes son de la cuenta: tu sacerdote nuevo entraba con lo de tu guerrero (la ayuda de rotación prendida, los marcos de
-- curación apagados) y Alfa solo ofrecía guardarlo así. Ahora el mismo aviso trae «El recomendado para tu clase».
--   * guarda antes el perfil del primero con su nombre, pone lo de tu clase y se deshace con un clic
--   * si no se deshace, queda como el perfil del nuevo; si se deshace, no
--   * si ya está como se recomienda, o es un personaje crecido sin perfiles guardados, no sale nada nuevo
--   * si el primero ya tenía su perfil, no se le pisa
-- Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 perfil de tu clase")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local MB = NS_OF("Alfa_Bienvenida")
local Pf = MB.Perfiles
local avisos = {}
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
local nivel, rol = 3, "cura"
UnitLevel = function() return nivel end
MB.Rol = function() return rol end
local PRIMERO = "Fenrir (Guerrero)"
local mio = Pf.NombreSugerido()
local dp = N.DatosPersonaje(MB.ID)

-- Entra el segundo personaje, con lo que dejó el primero
local function entrar(conPerfil)
  for _, n in ipairs(Pf.Lista()) do Pf.Borrar(n) end
  dp.perfil, dp.perfilAuto, dp.perfilNoPreguntar, dp.perfilOfrecido = nil, nil, nil, nil
  N.PonerAjuste("combate.rotacion", true)
  N.PonerAjuste("curacion.activo", false)
  N.PonerAjuste("lya.tamano", 90)
  if conPerfil then Pf.Guardar(conPerfil) N.PonerAjuste("lya.tamano", 77) end
  if Pf.Anterior then Pf.Anterior(PRIMERO) end
  Pf.OlvidarOfrecido()
  avisos = {}
  return Pf.OfrecerAlEntrar()
end
local function boton(txt)
  for _, a in ipairs(avisos) do
    for _, b in ipairs(a.acciones or { a.accion }) do if b.texto == txt then return b, a end end
  end
end
local RECOMENDADO = "El recomendado para tu clase"

PASO("tu sacerdote nuevo: lo recomendado, con lo del guerrero guardado", function()
  REVISA(entrar() == "guardar", "no ofreció nada")
  local b = boton(RECOMENDADO)
  if not REVISA(b, "el aviso no trae «El recomendado para tu clase»") then return end
  REVISA(#avisos == 1, "salieron " .. #avisos .. " avisos")
  b.alClic() RUN_TIMERS(1)
  REVISA(N.Ajuste("curacion.activo") == true and not N.Ajuste("combate.rotacion"), "no quedó como se recomienda a quien cura")
  local g = {}
  for _, n in ipairs(Pf.Lista()) do g[n] = true end
  REVISA(g[PRIMERO], "no guardó el perfil del primero")
  TIEMPO(15)
  REVISA(Pf.DelPersonaje() == mio and not Pf.Difiere(mio), "lo recomendado no quedó como su perfil")
  -- y el guerrero recupera lo suyo con su perfil
  Pf.Aplicar(PRIMERO)
  REVISA(N.Ajuste("combate.rotacion") and not N.Ajuste("curacion.activo"), "el perfil del primero no trae lo suyo")
end)

PASO("«Deshacer» lo deja como estaba y no guarda perfil", function()
  entrar()
  local b = boton(RECOMENDADO)
  if not REVISA(b, "no salió") then return end
  b.alClic()
  local d = boton("Deshacer")
  if not REVISA(d, "no hay «Deshacer»") then return end
  d.alClic()
  REVISA(N.Ajuste("combate.rotacion") and not N.Ajuste("curacion.activo"), "no volvió a como estaba")
  TIEMPO(15)
  REVISA(Pf.DelPersonaje() == nil, "deshecho, le guardó un perfil")
end)

PASO("si ya está como se recomienda, o no es nuevo, nada de más", function()
  rol = "dano"
  REVISA(entrar() == nil and #avisos == 0, "con lo recomendado ya puesto salió un aviso")
  entrar(PRIMERO)
  REVISA(not boton(RECOMENDADO) and boton("Guardar su perfil"), "ofrece lo recomendado sin que cambie nada")
  rol, nivel = "cura", 40
  REVISA(entrar() == nil and #avisos == 0, "a un personaje de nivel 40 sin perfiles le salió un aviso")
  nivel = 3
end)

PASO("no pisa el perfil que el primero ya tenía", function()
  entrar(PRIMERO)
  local b = boton(RECOMENDADO)
  if not REVISA(b, "no salió") then return end
  b.alClic() RUN_TIMERS(1)
  Pf.Aplicar(PRIMERO)
  REVISA(N.Ajuste("lya.tamano") ~= 77, "pisó el perfil del primero con lo de ahora")
end)

PASO("si el primero ya tenía perfil y luego cambió algo, eso tampoco se pierde", function()
  entrar(PRIMERO) -- (su perfil dice 90; lo que tiene puesto, 77)
  local b = boton(RECOMENDADO)
  if not REVISA(b, "no salió") then return end
  avisos = {}
  b.alClic()
  local _, a = boton("Deshacer")
  local quedo = a and tostring(a.texto):match("«(.-)»")
  TIEMPO(15)
  REVISA(quedo and Pf.Aplicar(quedo), "el aviso nombra un perfil que no existe: " .. tostring(quedo))
  REVISA(N.Ajuste("lya.tamano") == 77 and N.Ajuste("combate.rotacion"), "«" .. tostring(quedo) .. "» no trae lo que tenía puesto el primero")
  -- vuelve con el primero, acepta su perfil de siempre y lo último sigue guardado
  Pf.Aplicar(PRIMERO)
  Pf.Aplicar(quedo)
  REVISA(N.Ajuste("lya.tamano") == 77, "al poner su perfil de siempre se perdió lo último que tenía")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 perfil de tu clase")

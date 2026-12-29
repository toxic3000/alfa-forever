-- Prueba de la 2.0.0 (carril jugador, 4): la oferta del perfil de tu clase aguanta un /reload.
--
-- Entras con un personaje nuevo y recargas (o se corta la conexión) antes de que salga el aviso, unos 12 s después de entrar.
-- Alfa ya había anotado que los ajustes eran del nuevo y, al volver, no ofrecía nada. Se anota hasta que la oferta se resuelve.
-- Falla con la 2.0.0 antes de cerrarla.
PRUEBA_AREA("2.0.0 perfil y recarga")
local N = AlfaNucleo
local PRIMERO = "Fenrir (Guerrero)"
local nivel = 3
UnitLevel = function() return nivel end
AlfaNucleoDB = AlfaNucleoDB or {}
AlfaNucleoDB.bienvenida = AlfaNucleoDB.bienvenida or {}
AlfaNucleoDB.bienvenida.perfilDe = PRIMERO
local recienEntrado
N.AlConectar(function() recienEntrado = N.Datos("bienvenida").perfilDe end) -- (después de lo de Perfiles.lua)
PRUEBA_ENTRAR()
TIEMPO(60) -- (la oferta de esta entrada ya pasó)
local MB = NS_OF("Alfa_Bienvenida")
local Pf = MB.Perfiles
local d, dp = N.Datos(MB.ID), N.DatosPersonaje(MB.ID)
MB.Rol = function() return "cura" end
N.PonerAjuste("combate.rotacion", true)
N.PonerAjuste("curacion.activo", false)
local avisos = {}
N.Kit.Aviso = function(o) avisos[#avisos + 1] = o return true end

-- Como un /reload: vuelve a correr lo de al entrar, con lo que quedó guardado
local function recargar()
  dp.perfilOfrecido = nil
  Pf.OlvidarOfrecido()
  avisos = {}
  if Pf.AlEntrar then Pf.AlEntrar() end
end
local function ofrece()
  for _, a in ipairs(avisos) do
    for _, b in ipairs(a.acciones or {}) do if b.texto == "El recomendado para tu clase" then return true end end
  end
  return false
end

PASO("recargar antes del aviso no pierde de quién son los ajustes", function()
  REVISA(recienEntrado == PRIMERO, "recién entrado ya anotó que los ajustes son de «" .. tostring(recienEntrado) .. "»")
  d.perfilDe = PRIMERO
  recargar()
  TIEMPO_CORTO(3) -- (el banco corre los temporizadores de golpe: aquí todavía no)
  REVISA(Pf.AlEntrar and d.perfilDe == PRIMERO, "a los 3 s ya dice que los ajustes son de «" .. tostring(d.perfilDe) .. "»")
  recargar()
  REVISA(Pf.Anterior() == PRIMERO, "al volver ya no sabe con quién jugaste antes")
  TIEMPO(30)
  REVISA(ofrece(), "después de recargar ya no ofrece el recomendado")
  REVISA(d.perfilDe == Pf.NombreSugerido(), "ya ofrecido, sigue diciendo que los ajustes son de «" .. tostring(d.perfilDe) .. "»")
end)

PASO("si no toca ofrecer nada, queda anotado el de ahora", function()
  nivel = 40
  d.perfilDe = PRIMERO
  recargar()
  TIEMPO(30)
  REVISA(#avisos == 0 and d.perfilDe == Pf.NombreSugerido(), "quedó «" .. tostring(d.perfilDe) .. "» con " .. #avisos .. " avisos")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 perfil y recarga")

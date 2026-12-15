-- Prueba de la 1.7.9 (mejora 70): el panel de capas dice cuántos hay aquí.
--
-- El panel «Capas de Alfa» tiene unas 50 capas y cada fila solo decía su nombre:
-- no sabías si había algo en tu zona sin prender y mirar. Ahora cada capa que pinta
-- pines lleva su cuenta en la zona a la vista; las de 0 van en tenue y un grupo donde
-- todo da 0 se pliega (un clic lo abre). No se apaga nada.
PRUEBA_AREA("1.7.9 panel de capas con cuentas")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Panel = Mu and Mu.Panel
local Pn = N.Pines

local ELWYNN, DUROTAR = 1429, 1411

local function filaDe(nombre)
  local filas = Panel._Filas and Panel._Filas() or {}
  for _, r in ipairs(filas) do
    if r:IsShown() and r.amCapa and r.amCapa.nombre == nombre then return r end
  end
  return nil
end
local function tituloDe(nombre)
  local _, titulos = Panel._Filas()
  for _, h in ipairs(titulos) do
    if h:IsShown() and h.amGrupo == nombre then return h end
  end
  return nil
end

PASO("cada capa con pines dice cuántos hay en la zona a la vista", function()
  REVISA(Panel and Panel.Alternar, "no está el panel de capas")
  if not Panel then return end
  REVISA(type(Pn.Cuenta) == "function", "N.Pines no sabe contar los pines de una capa en un mapa")
  REVISA(type(Panel._Filas) == "function", "el panel no deja ver sus filas al banco")
  if type(Pn.Cuenta) ~= "function" or type(Panel._Filas) ~= "function" then return end
  Pn.Capa("mundo.peligros", {
    { map = ELWYNN, x = 40, y = 40 }, { map = ELWYNN, x = 50, y = 52 }, { map = ELWYNN, x = 61, y = 70 },
    { map = DUROTAR, x = 50, y = 50 },
  }, { mundo = true, minimapa = false })
  Pn.Capa("maps.inns", { { map = DUROTAR, x = 52, y = 42 } }, { mundo = true, minimapa = false })
  REVISA(Pn.Cuenta("mundo.peligros", ELWYNN) == 3, "Pn.Cuenta de los peligros en Elwynn no da 3: " .. tostring(Pn.Cuenta("mundo.peligros", ELWYNN)))
  REVISA(Pn.Cuenta("maps.inns", ELWYNN) == 0, "una posada de Durotar se contó en Elwynn")
  REVISA(Pn.Cuenta("no.existe", ELWYNN) == nil, "una capa que no existe dio un número")

  Panel.Alternar(UIParent, { mapa = ELWYNN })
  TIEMPO_CORTO(0.3)
  local r = filaDe("Peligros")
  REVISA(r ~= nil, "no está la fila «Peligros»")
  if r then
    REVISA(r.Cuenta and r.Cuenta:IsShown() and r.Cuenta:GetText() == "3",
      "«Peligros» no dice 3 junto a su nombre: «" .. tostring(r.Cuenta and r.Cuenta:GetText()) .. "»")
  end
  local p = filaDe("Posadas")
  REVISA(p ~= nil, "no está la fila «Posadas»")
  if p then
    REVISA(p.Cuenta:GetText() == "0", "«Posadas» sin posadas aquí no dice 0")
    local cr, cg, cb = p.Texto:GetTextColor()
    local tr, tg, tb = N.Kit.Color("textoTenue")
    REVISA(math.abs(cr - tr) < 0.02 and math.abs(cg - tg) < 0.02 and math.abs(cb - tb) < 0.02,
      "«Posadas» con 0 aquí no va en tenue")
    REVISA(N.Ajuste("maps.innPins") == true or p.Interruptor ~= nil, "se apagó algo")
  end
  -- Lo que no es de pines (las coordenadas) no lleva número.
  local c = filaDe("Coordenadas en el mapa")
  if c then REVISA(not c.Cuenta:IsShown(), "«Coordenadas en el mapa» lleva un número y no pinta pines") end
  Panel.Ocultar()
end)

PASO("un grupo donde todo da 0 se pliega y un clic lo abre", function()
  if not (Panel and Panel._Filas and Pn.Cuenta) then return end
  local antes = N.Ajuste("rares.enabled")
  for _, nombre in ipairs({ "rares.treasure", "mundo.peligros", "mundo.raros" }) do
    Pn.Capa(nombre, { { map = DUROTAR, x = 30, y = 30 } }, { mundo = true, minimapa = false })
  end
  Panel.Alternar(UIParent, { mapa = ELWYNN })
  TIEMPO_CORTO(0.3)
  local h = tituloDe("Raros y tesoros")
  REVISA(h ~= nil, "no está el título «Raros y tesoros»")
  if not h then Panel.Ocultar() return end
  REVISA(h.amVacio == true, "«Raros y tesoros» sin nada en Elwynn no se ve vacío")
  REVISA(filaDe("Peligros") == nil, "el grupo vacío no se plegó: «Peligros» sigue a la vista")
  REVISA(h.Pista:IsShown() and (h.Pista:GetText() or "") ~= "", "el grupo plegado no dice que se puede abrir")
  FIRE(h.Plegar, "OnClick", "LeftButton", false)
  TIEMPO_CORTO(0.3)
  REVISA(filaDe("Peligros") ~= nil, "un clic en el grupo plegado no lo abrió")
  FIRE(h.Plegar, "OnClick", "LeftButton", false)
  TIEMPO_CORTO(0.3)
  REVISA(filaDe("Peligros") == nil, "un segundo clic no lo volvió a plegar")
  -- Con algo aquí, el grupo se abre solo (la cuenta se pone al día con el panel abierto).
  Pn.Capa("mundo.raros", { { map = ELWYNN, x = 45, y = 45 } }, { mundo = true, minimapa = false })
  TIEMPO(1)
  local r = filaDe("Raros de tu zona")
  REVISA(r ~= nil and r.Cuenta:GetText() == "1", "con un raro aquí, el grupo no se abrió con su cuenta al día")
  REVISA(N.Ajuste("rares.enabled") == antes, "el panel cambió un ajuste")
  Panel.Ocultar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN("179_interfaz_capas")

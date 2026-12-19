-- Prueba de la 1.8.3 (frente compañía, mejora 30): macros listas para tu clase.
--
-- Alfa no creaba macros (0). Ahora, en Talentos > «Macros para tu clase», unas 5 por clase que se crean con un clic
-- y fuera de combate, y se arrastran de /macro a la barra. Se revisa:
--   A  el guerrero tiene 5 macros (cargar/interceptar, ejecutar, interrumpir, provocar, rabia) y cada clase otras 5;
--      los textos caben (255 letras) y llevan el nombre del hechizo en el idioma del juego (por su número)
--   B  un hechizo que el juego no conoce deja esa macro fuera (nunca una macro rota)
--   C  «Crear» crea UNA macro del personaje, con su texto, solo fuera de combate y si cabe; una que ya tienes no se pisa
--   D  si el juego no deja crearla (la función falla), se ofrece el texto para copiar, y /alfa confirmar lo anota
--   E  nada se crea solo: ver la lista, abrir la página y cambiar de clase no crean nada
--   F  la página de Talentos tiene su renglón «Macros para tu clase» y su vista con una fila por macro
-- Falla con el código de antes: no hay AlfaBuilds.Macros.
PRUEBA_AREA("1.8.3 macros por clase")
JUGADOR({ clase = "WARRIOR", nivel = 30 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local Mc = M.Macros
local fmt = string.format

PASO("A: cada clase tiene sus macros y caben", function()
  if not REVISA(type(Mc) == "table" and Mc.CLASES, "no existe AlfaBuilds.Macros") then return end
  local clases, total = 0, 0
  for clase, lista in pairs(Mc.CLASES) do
    clases = clases + 1
    total = total + #lista
    REVISA(#lista == 5, clase .. " tiene " .. #lista .. " macros, no 5")
  end
  print(fmt("MEDIDA MACROS: %d clases, %d macros en total", clases, total))
  REVISA(clases == 9, "faltan clases: " .. clases)
end)
if type(Mc) ~= "table" then PRUEBA_FIN() return end

-- El juego: los nombres de los hechizos (en el idioma del cliente), las macros que ya hay y el combate.
local NOMBRE = { [100] = "Cargar", [20252] = "Interceptar", [2457] = "Actitud de batalla", [5308] = "Ejecutar", [6552] = "Zurrar",
  [72] = "Golpe de escudo", [355] = "Provocar", [694] = "Golpe burlón", [71] = "Actitud defensiva", [2687] = "Rabia de sangre",
  [78] = "Golpe heroico", [2458] = "Actitud rabiosa" }
local macros, pelea, creadas = {}, false, 0
local copiados = {}
local viejoCopiar = K.Copiar
K.Copiar = function(titulo, texto) copiados[#copiados + 1] = { titulo = titulo, texto = texto } end
local function mundo(fn, o)
  o = o or {}
  CON(_G, {
    C_Spell = setmetatable({ GetSpellName = function(id) return NOMBRE[id] end, GetSpellInfo = function(id) return NOMBRE[id] and { name = NOMBRE[id] } or nil end },
      { __index = C_Spell }),
    InCombatLockdown = function() return pelea end,
    GetNumMacros = function() return 0, #macros end,
    GetMacroIndexByName = function(n) for i, m in ipairs(macros) do if m.nombre == n then return i end end return 0 end,
    CreateMacro = (not o.sinCrear) and function(nombre, icono, texto, personaje)
      if o.falla then error("Interface action failed because of an AddOn") end
      if pelea then error("CreateMacro en pelea") end
      macros[#macros + 1] = { nombre = nombre, icono = icono, texto = texto, personaje = personaje }
      creadas = creadas + 1
      return #macros
    end or nil,
    MAX_CHARACTER_MACROS = o.tope or 30,
  }, fn)
end

PASO("A2: el guerrero y sus textos", function()
  mundo(function()
    local lista = Mc.Lista("WARRIOR")
    print(fmt("MEDIDA MACROS DEL GUERRERO OFRECIDAS: %d", #lista))
    REVISA(#lista == 5, "el guerrero ofrece " .. #lista .. " macros")
    for _, m in ipairs(lista) do
      REVISA(#m.texto <= 255, m.nombre .. " no cabe: " .. #m.texto)
      REVISA(#m.nombre > 0 and #m.nombre <= 16 * 4, "nombre raro: " .. m.nombre)
      REVISA(not m.texto:find("{", 1, true) and not m.texto:find("%?"), "quedó un hueco sin llenar en " .. m.nombre .. ": " .. m.texto)
    end
    local c = lista[1]
    REVISA(c and c.texto == "#showtooltip\n/cast [stance:1] Cargar; [stance:3] Interceptar; Actitud de batalla",
      "la macro de cargar no quedó como se espera: " .. tostring(c and c.texto))
  end)
end)

PASO("B: un hechizo que el juego no conoce deja la macro fuera", function()
  local antes = NOMBRE[5308]
  NOMBRE[5308] = nil
  mundo(function()
    local lista = Mc.Lista("WARRIOR")
    REVISA(#lista == 4, "con un hechizo desconocido salieron " .. #lista .. " macros, no 4")
    for _, m in ipairs(lista) do REVISA(not m.texto:find("?", 1, true), "una macro rota: " .. m.texto) end
  end)
  NOMBRE[5308] = antes
end)

PASO("E: ver, abrir y listar no crean nada", function()
  mundo(function()
    Mc.Lista("WARRIOR") Mc.Lista("MAGE") Mc.Hay() Mc.Cupo()
    REVISA(creadas == 0, "Alfa creó una macro sola")
  end)
end)

PASO("C: Crear crea una, con su texto, fuera de combate y una sola vez", function()
  mundo(function()
    pelea = true
    local ok, por = Mc.Crear("w-cargar")
    REVISA(not ok and por == "combate", "creó en combate o no dijo por qué: " .. tostring(por))
    REVISA(creadas == 0, "llamó a CreateMacro en combate")
    pelea = false
    ok, por = Mc.Crear("w-cargar")
    REVISA(ok, "no la creó fuera de combate: " .. tostring(por))
    REVISA(creadas == 1 and macros[1] and macros[1].personaje == true, "no es una macro de este personaje")
    REVISA(macros[1] and macros[1].nombre == "Alfa Cargar" and macros[1].texto:find("/cast [stance:1] Cargar", 1, true), "el texto de la macro no es el esperado")
    ok, por = Mc.Crear("w-cargar")
    REVISA(not ok and por == "existe" and creadas == 1, "la pisó o la creó dos veces: " .. tostring(por))
    local lista = Mc.Lista("WARRIOR")
    REVISA(lista[1].existe == true, "la lista no dice que ya la tienes")
  end)
end)

PASO("C2: sin espacios no crea", function()
  mundo(function()
    local n = creadas
    local ok, por = Mc.Crear("w-ejecutar")
    REVISA(ok, "no creó la segunda: " .. tostring(por))
  end, { tope = 30 })
  mundo(function()
    local n = creadas
    local ok, por = Mc.Crear("w-provocar")
    REVISA(not ok and por == "cupo" and creadas == n, "con los espacios llenos creó o no dijo por qué: " .. tostring(por))
  end, { tope = 2 })
end)

PASO("D: si el juego no deja, se ofrece el texto y /alfa confirmar lo anota", function()
  mundo(function()
    local n = creadas
    local ok, por = Mc.Crear("w-rabia")
    REVISA(not ok and por == "fallo" and creadas == n, "con la función fallando no dijo «fallo»: " .. tostring(por))
  end, { falla = true })
  mundo(function()
    local ok, por = Mc.Crear("w-interrumpir")
    REVISA(not ok and por == "fallo", "sin CreateMacro no dijo «fallo»")
    REVISA(Mc.Copiar("w-interrumpir") and #copiados >= 1 and copiados[#copiados].texto:find("/cast", 1, true), "no ofrece el texto para copiar")
  end, { sinCrear = true })
  local s = N.DatosPersonaje("builds").macroSonda
  REVISA(type(s) == "table" and (s.si or 0) >= 2 and (s.no or 0) >= 2, "no anotó lo que dijo el juego: " .. tostring(s and (s.si .. "/" .. s.no)))
  -- /alfa confirmar: está registrada, callada hasta que la pruebas; Alfa la marca sola con lo que dijo el juego
  REVISA(N.FaltaProbar("builds.macros") ~= nil, "no hay nada")
  N.RevisarPorProbar()
  local punto
  for _, p in ipairs(N.PuntosPorProbar()) do if p.id == "builds.macros" then punto = p end end
  REVISA(punto and punto.estado == "si", "«¿El juego deja a Alfa crear una macro?» no se marcó sola en /alfa confirmar: " .. tostring(punto and punto.estado))
end)

PASO("F: la página de Talentos tiene su renglón y su vista", function()
  mundo(function()
    local A = Alfa
    A.Fire("SHOW_OPTIONS", "builds")
    RUN_TIMERS(3)
    local P = M.Pagina
    REVISA(P and P.Ir, "no hay página de Talentos")
    P.Ir("macros")
    RUN_TIMERS(3)
    local ui = Mc.ui
    REVISA(ui and ui.bloque and ui.bloque.alfaN == 5, "la vista de macros no tiene sus 5 filas: " .. tostring(ui and ui.bloque and ui.bloque.alfaN))
    REVISA(ui and ui.bloque and ui.bloque.filas[1] and ui.bloque.filas[1].Crear, "la fila no tiene su botón Crear")
    P.Ir("talentos")
  end)
end)

K.Copiar = viejoCopiar
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

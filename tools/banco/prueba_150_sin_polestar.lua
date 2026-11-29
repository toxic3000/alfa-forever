-- Prueba de la 1.5.0 (oleada 3, D): Alfa sin Polestar en el armado.
--
-- 1. Las piezas viejas: quien copió el zip de la 1.5.0 a mano encima de una
--    versión de antes todavía tiene Alfa_Codex, Alfa_Guides, Alfa_esMX… en
--    AddOns. Al entrar, Alfa las apaga (sin borrar nada) y lo dice una sola vez.
-- 2. Con un build sin Polestar (tools/build.py --sin-polestar): el addon Alfa
--    carga solo, sin errores, con sus atajos y sin nada del motor. Con el build
--    de Polestar esta parte no corre (lo dice y sigue).
PRUEBA_AREA("1.5.0 sin Polestar")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

---------------------------------------------------------------------------
-- 1. Las piezas viejas
---------------------------------------------------------------------------
-- Un AddOns falso: lo de Alfa de ahora, lo viejo (encendido y apagado) y un
-- addon ajeno que se llama parecido.
local function addonsFalsos(lista)
  local apagadas, borradas = {}, {}
  local orden = {}
  for nombre in pairs(lista) do orden[#orden + 1] = nombre end
  table.sort(orden)
  local C = {
    GetNumAddOns = function() return #orden end,
    GetAddOnInfo = function(i)
      local n = type(i) == "number" and orden[i] or i
      if not lista[n] then return nil end
      return n, n, "", true, nil, "INSECURE"
    end,
    GetAddOnMetadata = function(n, campo)
      if campo == "Author" and lista[n] then return lista[n].autor end
      return nil
    end,
    GetAddOnEnableState = function(n)
      if not lista[n] then return 0 end
      return (lista[n].prendida and not apagadas[n]) and 2 or 0
    end,
    IsAddOnLoaded = function(n) return lista[n] and lista[n].cargada or false end,
    DisableAddOn = function(n) apagadas[n] = true end,
    LoadAddOn = function() return false end,
  }
  return C, apagadas, borradas
end

local LISTA = {
  Alfa = { autor = "toxic3000 - La Jauria", prendida = true, cargada = true },
  Alfa_Nucleo = { autor = "toxic3000 - La Jauria", prendida = true, cargada = true },
  Alfa_Textos_deDE = { autor = "toxic3000 - La Jauria", prendida = true },
  Alfa_Guides = { autor = "Alfa", prendida = true, cargada = true },
  Alfa_Guides_Horde_Pasos1 = { autor = "Alfa", prendida = true },
  Alfa_Codex = { autor = "Alfa", prendida = true },
  Alfa_Nav_EK = { autor = "Alfa; walking maps: Leffe's navigation maps", prendida = true },
  Alfa_QuestDB = { autor = "Alfa", prendida = true },
  Alfa_esMX = { autor = "Alfa", prendida = true },
  Alfa_ItemDB = { autor = "Alfa", prendida = false },         -- ya apagada: nada que hacer
  Alfa_deDE = { autor = "Otro autor", prendida = true },      -- no es de Alfa: no se toca
}

PASO("las piezas viejas se apagan, una vez, sin tocar lo de ahora", function()
  REVISA(type(N.ApagarPiezasViejas) == "function", "no hay N.ApagarPiezasViejas (Alfa_Nucleo/Viejas.lua)")
  if type(N.ApagarPiezasViejas) ~= "function" then return end
  N.Datos("viejas").dichas = nil
  local C, apagadas = addonsFalsos(LISTA)
  local avisos = {}
  local avisoAntes = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
  local ok, e = pcall(CON, _G, { C_AddOns = C }, function()
    local n, cargadas = N.ApagarPiezasViejas()
    REVISA(n == 6, "se apagaron " .. tostring(n) .. " piezas viejas, no 6")
    REVISA(cargadas == 1, "Alfa_Guides estaba cargada y no se contó (" .. tostring(cargadas) .. ")")
    for _, nombre in ipairs({ "Alfa_Guides", "Alfa_Guides_Horde_Pasos1", "Alfa_Codex", "Alfa_Nav_EK", "Alfa_QuestDB", "Alfa_esMX" }) do
      REVISA(apagadas[nombre], nombre .. " seguía encendida")
    end
    for _, nombre in ipairs({ "Alfa", "Alfa_Nucleo", "Alfa_Textos_deDE", "Alfa_deDE", "Alfa_ItemDB" }) do
      REVISA(not apagadas[nombre], nombre .. " se apagó y no debía")
    end
    REVISA(#avisos == 1, #avisos .. " avisos al apagar, no 1")
    local a = avisos[1] or {}
    REVISA(tostring(a.texto):find("piezas viejas de Alfa", 1, true), "el aviso no dice que quitó piezas viejas: " .. tostring(a.texto))
    -- Otra vez (otra entrada, el zip viejo copiado de nuevo): se apagan, pero no se repite el aviso.
    for k in pairs(apagadas) do apagadas[k] = nil end
    N.ApagarPiezasViejas()
    REVISA(apagadas.Alfa_Codex, "a la segunda vez Alfa_Codex no se apagó")
    REVISA(#avisos == 1, "a la segunda vez se avisó otra vez (" .. #avisos .. " avisos)")
  end)
  K.Aviso = avisoAntes
  if not ok then error(e, 0) end
end)

PASO("una sola pieza vieja: el aviso en singular", function()
  if type(N.ApagarPiezasViejas) ~= "function" then return end
  N.Datos("viejas").dichas = nil
  local C, apagadas = addonsFalsos({ Alfa = LISTA.Alfa, Alfa_Codex = { autor = "Alfa", prendida = true } })
  local avisos = {}
  local avisoAntes = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
  local ok, e = pcall(CON, _G, { C_AddOns = C }, function()
    N.ApagarPiezasViejas()
    REVISA(apagadas.Alfa_Codex, "Alfa_Codex seguía encendida")
    REVISA(#avisos == 1 and tostring(avisos[1].texto):find("una pieza vieja", 1, true),
      "el aviso de una pieza no salió en singular: " .. tostring(avisos[1] and avisos[1].texto))
  end)
  K.Aviso = avisoAntes
  if not ok then error(e, 0) end
end)

PASO("sin piezas viejas no se dice nada", function()
  if type(N.ApagarPiezasViejas) ~= "function" then return end
  N.Datos("viejas").dichas = nil
  local C, apagadas = addonsFalsos({ Alfa = LISTA.Alfa, Alfa_Nucleo = LISTA.Alfa_Nucleo })
  local avisos = 0
  local avisoAntes = K.Aviso
  K.Aviso = function() avisos = avisos + 1 return {} end
  local ok, e = pcall(CON, _G, { C_AddOns = C }, function()
    REVISA(N.ApagarPiezasViejas() == 0, "apagó algo sin piezas viejas")
    REVISA(avisos == 0, "avisó sin piezas viejas")
    REVISA(next(apagadas) == nil, "apagó un addon de ahora")
  end)
  K.Aviso = avisoAntes
  if not ok then error(e, 0) end
end)

---------------------------------------------------------------------------
-- 1b. Errores reales que salieron al correr todo sin Polestar
---------------------------------------------------------------------------
-- prueba_140_dia (con BANCO_SECRETOS=azar): «Bienvenida.lua:429: bad argument #2 to
-- 'format' (string expected, got userdata)». Al entrar, el saludo «¡De vuelta en la
-- manada, %s!» usaba el nombre del jugador sin preguntar si es un valor secreto.
PASO("el saludo al entrar con el nombre del jugador en secreto", function()
  local Bv = NS_OF("Alfa_Bienvenida")
  N.Datos("bienvenida").introDia = nil
  local B = rawget(_G, "AlfaBienvenida")
  CON(Bv, { Pendiente = function() return false end, NotasVisibles = function() return false end,
            Visible = function() return false end, Intro = function() end }, function()
    SECRETOS_PRENDER({ "UnitName" })
    local antes = #ERRORS
    local ok, e = pcall(function()
      FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
      RUN_TIMERS(30)
    end)
    SECRETOS_APAGAR()
    if not ok then error(e, 0) end
    REVISA(#ERRORS == antes, "el saludo con el nombre en secreto dio un error")
  end)
end)

---------------------------------------------------------------------------
-- 2. El build sin Polestar
---------------------------------------------------------------------------
local sinPolestar = PY_ADDON_EXISTS("Alfa_Codex") == "" and PY_ADDON_EXISTS("Alfa") ~= ""
if not sinPolestar then
  print("SIN EFECTO: build con Polestar (la parte 2 corre con tools/build.py --sin-polestar)")
else
  PASO("el build no trae ninguna carpeta del motor", function()
    for _, n in ipairs({ "Alfa_Codex", "Alfa_Codex_Mundo", "Alfa_Codex_Objetos", "Alfa_Guides", "Alfa_Guides_Horde",
        "Alfa_Guides_Pasos", "Alfa_Nav", "Alfa_Nav_EK", "Alfa_QuestDB", "Alfa_ItemDB", "Alfa_esMX", "Alfa_deDE" }) do
      REVISA(PY_ADDON_EXISTS(n) == "", n .. " viaja en el build sin Polestar")
    end
    for _, n in ipairs({ "Alfa_Textos_deDE", "Alfa_Textos_zhTW", "Alfa_Ingles", "Alfa_Datos", "Alfa_Viajes" }) do
      REVISA(PY_ADDON_EXISTS(n) == "1", n .. " falta o no es a pedido")
    end
  end)

  PASO("el addon Alfa: lo guardado y su identidad", function()
    REVISA(GetAddOnMetadata("Alfa", "SavedVariables") == "AlfaDB", "Alfa ya no guarda AlfaDB")
    REVISA(GetAddOnMetadata("Alfa", "SavedVariablesPerCharacter") == "AlfaCharDB", "Alfa ya no guarda AlfaCharDB")
    REVISA(GetAddOnMetadata("Alfa", "Interface") == "16001", "Alfa no dice Interface 16001")
    REVISA(type(rawget(_G, "Alfa_OnAddonCompartmentClick")) == "function", "la lista de addons no puede abrir Alfa")
    REVISA(type(rawget(_G, "AlfaBase")) == "table" and type(rawget(_G, "AlfaViaje")) == "table" or type(N.Viaje) == "table",
      "la base o la navegación propias no cargaron")
  end)

  -- Lo que todavía falta para el jugador: cada uno sale como HUECO (y la
  -- prueba falla) hasta que su dueño lo resuelve.
  PASO("los atajos de Alfa hacen algo", function()
    local Bn = type(rawget(_G, "Alfa")) == "table" and rawget(Alfa, "Bindings") or nil
    for _, f in ipairs({ "Toggle", "Hide", "Next", "Prev", "Focus", "Menu", "Options", "Report", "NextWaypoint", "PrevWaypoint", "ReopenTab" }) do
      REVISA(type(Bn) == "table" and type(rawget(Bn, f)) == "function", "HUECO atajo: Alfa.Bindings." .. f .. " no existe (UI/Teclas.lua)")
    end
    for _, b in ipairs({ "ALFA_TOGGLE", "ALFA_HIDE", "ALFA_NEXT", "ALFA_OPTIONS", "ALFA_NEXT_WAYPOINT" }) do
      REVISA(type(rawget(_G, "BINDING_NAME_" .. b)) == "string", "HUECO atajo: falta el nombre BINDING_NAME_" .. b)
    end
  end)
end

PRUEBA_FIN()

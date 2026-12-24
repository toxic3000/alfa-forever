-- Prueba de la 1.9.1 (huecos): Paisaje y gráficos (Alfa_Vista) con las variables del juego de verdad.
--   El banco no tenía ninguna de las variables, así que la ventana salía sin filas y nada de esto corría: escribir un número,
--   los límites, el combate, «Por defecto», los preajustes con Deshacer, «Volver a lo de antes» y reiniciar los gráficos.
PRUEBA_AREA("1.9.1 paisaje y gráficos")
local FABRICA = { farclip = "1000", horizonStart = "800", horizonClip = "1600", ResampleSharpness = "1", ResampleAlwaysSharpen = "0",
  shadowMode = "1", volumeFog = "1", volumeFogLevel = "1", groundEffectDensity = "48", waterDetail = "1", HDROutput = "0", HDRFactor = "1",
  nameplateMaxDistance = "20" }
local cv, topes, bloqueada = {}, { nameplateMaxDistance = 41 }, {}
for k, v in pairs(FABRICA) do cv[k] = v end
C_CVar = {
  GetCVar = function(k) return cv[k] end,
  GetCVarDefault = function(k) return FABRICA[k] end,
  GetCVarBool = function(k) return cv[k] == "1" end,
  GetCVarInfo = function(k) if cv[k] then return cv[k], FABRICA[k], false, false, k == "waterDetail", false, false end end,
  SetCVar = function(k, v)
    if InCombatLockdown() then error("en combate no se escribe " .. k) end
    if cv[k] == nil then error("variable desconocida " .. tostring(k)) end
    if topes[k] then v = math.min(tonumber(v), topes[k]) end
    cv[k] = tostring(v)
  end,
}
GetCVar = C_CVar.GetCVar
local pelea = false
InCombatLockdown = function() return pelea end
local function entra() pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED") end
local function sale() pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(1) end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local M = NS_OF("Alfa_Vista")
local V = M.Ventana

local function fila(cvar)
  for _, b in ipairs(V.bloques) do for _, f in ipairs(b.filas or {}) do if f.def and f.def.cvar == cvar then return f end end end
end
local function filaDe(titulo)
  for _, b in ipairs(V.bloques) do for _, f in ipairs(b.filas or {}) do if f.def and f.def.titulo == titulo then return f end end end
end
local function escribe(cvar, texto)
  local e = fila(cvar).Control.Campo.Campo
  e:SetText(texto)
  e:GetScript("OnEnterPressed")(e)
  TIEMPO(1)
  return e:GetText()
end
local function globo(f)
  local dicho
  CON(K, { MostrarInfo = function(_, t, x) dicho = tostring(t) .. "\n" .. (type(x) == "table" and table.concat(x, "\n") or tostring(x)) end },
    function() FIRE(f, "OnEnter") FIRE(f, "OnLeave") end)
  return dicho or ""
end
PASO("la ventana enseña solo lo que el juego tiene, y nada cambia por abrirla", function()
  V.Abrir("entorno") TIEMPO(1)
  REVISA(V.Visible() and fila("farclip"):IsVisible(), "no se ve la distancia de visión")
  REVISA(not fila("cameraFov"):IsShown(), "enseña una variable que este juego no tiene")
  for k, v in pairs(FABRICA) do REVISA(cv[k] == v, "abrir la ventana cambió " .. k) end
  REVISA(V.Estado:GetText():find("nada cambia hasta que toques", 1, true), "el estado: " .. tostring(V.Estado:GetText()))
end)

PASO("escribir el número exacto: se aplica, se queda en su rango y lo que no es número no cambia nada", function()
  REVISA(escribe("farclip", "2500") == "2500" and cv.farclip == "2500", "no aplicó 2500: " .. cv.farclip)
  REVISA(escribe("farclip", "99999") == "8000" and cv.farclip == "8000", "se salió del rango: " .. cv.farclip)
  REVISA(escribe("farclip", "hola") == "8000" and cv.farclip == "8000", "con letras cambió: " .. cv.farclip)
  -- (la nitidez va al revés: 0 en el juego es lo más nítido; y con coma decimal)
  V.Abrir("calidad") TIEMPO(1)
  REVISA(escribe("ResampleSharpness", "1,5") == "1.5" and tonumber(cv.ResampleSharpness) == 0.5, "la nitidez 1,5 quedó en " .. cv.ResampleSharpness)
  local g = globo(fila("ResampleSharpness"))
  REVISA(g:find("Ahora: 1.5 · De fábrica: 1", 1, true) and g:find("ResampleSharpness", 1, true), "el globo: " .. g)
  REVISA(g:find("Alfa la vuelve a poner al entrar", 1, true), "el globo no dice que Alfa la mantiene: " .. g)
  REVISA(M.Elegidas() == 2 and V.Estado:GetText():find("mantiene 2 ajustes", 1, true), "cuántas mantiene: " .. V.Estado:GetText())
end)

PASO("lo que el juego recorta se dice en la fila", function()
  V.Abrir("interfaz") TIEMPO(1)
  REVISA(escribe("nameplateMaxDistance", "60") == "41", "el campo no enseña lo que quedó")
  REVISA(tostring(fila("nameplateMaxDistance").alfaDatos.texto):find("Pediste 60; el juego lo dejó en 41", 1, true), "la fila no lo dice")
end)

PASO("«Por defecto»: vuelve a la de fábrica y Alfa deja de mantenerla; en combate espera", function()
  V.Abrir("entorno") TIEMPO(1)
  local c = fila("farclip").Control
  REVISA(globo(c.Def):find("valor de fábrica del juego: 1000", 1, true), "el globo de «Por defecto»")
  c.Def:Click() TIEMPO(1)
  REVISA(cv.farclip == "1000" and not M.Elegida("farclip"), "no volvió: " .. cv.farclip)
  escribe("farclip", "3000")
  entra()
  c.Def:Click() TIEMPO(1)
  REVISA(cv.farclip == "3000" and M.ValorDe("farclip") == "1000" and c.Campo.Campo:GetText() == "1000", "en combate: " .. cv.farclip)
  REVISA(globo(fila("farclip")):find("Espera a que termine el combate", 1, true), "el globo no dice que espera")
  escribe("horizonStart", "1200")
  REVISA(cv.horizonStart == "800" and M.Pendientes() == 2, "escribió en combate")
  sale()
  REVISA(cv.farclip == "1000" and cv.horizonStart == "1200" and M.Pendientes() == 0, "al salir: " .. cv.farclip .. " " .. cv.horizonStart)
  REVISA(not M.Elegida("farclip") and M.Elegida("horizonStart"), "lo que mantiene después del combate")
end)

PASO("un preajuste y Deshacer: vuelve lo de antes, y lo que no elegiste vuelve a ser del juego", function()
  V.Abrir("calidad") TIEMPO(1)
  local antes = {}
  for k, v in pairs(cv) do antes[k] = v end
  local rejilla = V.bloques[1].b.Rejilla
  local ultra
  for i, p in ipairs(M.PRESETS) do if p.id == "ultra" then ultra = rejilla.pool[i] end end
  ultra.Accion:Click() TIEMPO(1)
  REVISA(cv.farclip == "4000" and cv.shadowMode == "3" and cv.groundEffectDensity == "256", "ultra no se puso: " .. cv.farclip)
  REVISA(cv.nameplateMaxDistance == "41" and tonumber(cv.ResampleSharpness) == 0.5, "tocó algo que no es del preajuste")
  REVISA(M.UltimoPreset() == M.PRESET.ultra and ultra.Accion.Texto:GetText() == "Puesto", "no dice cuál está puesto")
  V.BotonDeshacer:Click() TIEMPO(1)
  for k, v in pairs(antes) do REVISA(tonumber(cv[k]) == tonumber(v), "Deshacer dejó " .. k .. " en " .. cv[k] .. ", era " .. v) end
  REVISA(not M.Elegida("shadowMode") and M.Elegida("horizonStart") and not M.PuedeDeshacer(), "lo que mantiene después de deshacer")
end)

PASO("el HDR pide reiniciar los gráficos; con el botón, y ya no lo pide", function()
  V.Abrir("avanzado") TIEMPO(1)
  local reinicios, pedido = 0, nil
  RestartGx = function() reinicios = reinicios + 1 end
  REVISA(not V.BotonReinicio:IsShown(), "lo pide sin hacer falta")
  fila("HDROutput").Control.Inter:Click() TIEMPO(1)
  REVISA(cv.HDROutput == "1" and V.BotonReinicio:IsShown(), "con el HDR puesto no lo pide: " .. cv.HDROutput)
  CON(K, { Dialogo = function(o) pedido = o end }, function() V.BotonReinicio:Click() end)
  REVISA(pedido and reinicios == 0, "reinició sin preguntar")
  pedido.alAceptar() TIEMPO(1)
  REVISA(reinicios == 1 and not V.BotonReinicio:IsShown(), "después de reiniciar lo sigue pidiendo")
end)

PASO("«Volver a lo de antes» devuelve todo lo que Alfa tocó, también pedido en combate", function()
  local pedido
  local f = filaDe("Todo como estaba antes de Alfa")
  CON(K, { Dialogo = function(o) pedido = o end }, function() f.Control:Click() end)
  REVISA(pedido and pedido.peligro, "no pregunta antes")
  entra()
  pedido.alAceptar() TIEMPO(1)
  REVISA(cv.horizonStart == "1200", "lo hizo en combate")
  sale()
  for k, v in pairs(FABRICA) do REVISA(tonumber(cv[k]) == tonumber(v), k .. " quedó en " .. cv[k] .. ", era " .. v) end
  REVISA(M.Elegidas() == 0 and not M.HayOriginales(), "sigue manteniendo ajustes")
end)

PASO("los tintes: un clic lo pone y «Quitar filtros» lo quita", function()
  V.Abrir("filtros") TIEMPO(1)
  local b
  for _, x in ipairs(V.bloques) do if x.b.botones then b = x.b end end
  local x = b.botones[2]
  REVISA(x:IsVisible() and x:GetWidth() > 60 and b.botones[1]:GetRight() <= x:GetLeft(), "los tintes no se acomodan")
  x:Click() TIEMPO(1)
  REVISA(N.Get("vista", "tinte") == x.tinte.id, "el clic no puso el tinte")
  filaDe("Quitar todos los filtros").Control:Click() TIEMPO(1)
  REVISA((N.Get("vista", "tinte") or "ninguno") == "ninguno", "no lo quitó")
end)
V.Cerrar()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()

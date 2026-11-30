-- Prueba de la 1.5.0 (barrido de paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md):
-- los comandos que la gente tecleaba en la 1.4.6 con su nombre del motor (/alfa bags,
-- /alfa near vendor, /alfa talents...) se fueron con el motor y la 1.5.0 contestaba
-- «¿Quisiste decir…?». Ahora llevan al comando de Alfa que hace lo mismo.
-- Falla con HEAD: cada uno cae en «comando desconocido».
PRUEBA_AREA("1.5.0 comandos viejos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = N.Comandos
local desconocidos = {}
local d0 = Co.Desconocido
Co.Desconocido = function(nombre, ...) desconocidos[#desconocidos + 1] = nombre return d0(nombre, ...) end
-- lo que corre de verdad (el comando de Alfa al que lleva)
local corridos = {}
local B = AlfaBase
local antes = B.AntesDeComando
B.AntesDeComando(function(nombre) corridos[#corridos + 1] = nombre end)

local VIEJOS = { bags = "bolsas", near = "cerca", talents = "talentos", dungeons = "mazmorras", instances = "mazmorras",
  welcome = "bienvenida", report = "reportar", gear = "builds", alts = "ficha", lookup = "enciclopedia", route = "rutas", path = "rutas" }
for viejo, nuevo in pairs(VIEJOS) do
  PASO("/alfa " .. viejo, function()
    desconocidos, corridos = {}, {}
    SlashCmdList.ALFA(viejo)
    RUN_TIMERS(2)
    REVISA(#desconocidos == 0, "/alfa " .. viejo .. " cae en «comando desconocido»")
    local hecho = false
    for _, c in ipairs(corridos) do if c == nuevo then hecho = true end end
    REVISA(hecho, "/alfa " .. viejo .. " no llevó a /alfa " .. nuevo)
    local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
    if o then o:Hide() end
  end)
end
PASO("lo que va después del nombre se conserva (/alfa near vendor)", function()
  corridos = {}
  local resto
  B.AntesDeComando(function(nombre, r) if nombre == "cerca" then resto = r end end)
  SlashCmdList.ALFA("near vendor")
  RUN_TIMERS(2)
  REVISA(resto == "vendor", "a /alfa cerca le llegó «" .. tostring(resto) .. "»")
end)
PASO("uno que no existe sigue diciendo que no existe", function()
  desconocidos = {}
  SlashCmdList.ALFA("zzzinventado")
  REVISA(#desconocidos == 1, "un comando inventado no dijo «desconocido»")
end)
PRUEBA_FIN()

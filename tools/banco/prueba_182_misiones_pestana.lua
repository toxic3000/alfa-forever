-- banco: BANCO_RECARGA=2
-- Prueba de la 1.8.2: cada sección abre en la última pestaña que usaste en ella, también tras /reload (mejora 36).
--
-- Toxic abrió Mis misiones 88 veces; la sección Misiones (Mis misiones, Para ti, Mazmorras, Enciclopedia) solo se
-- acordaba de su última pestaña hasta el /reload o la siguiente entrada: después, siempre la primera.
--   T1  (antes del /reload) usas «Para ti» y luego vas a Planes
--   T2  (después) tocar Misiones abre «Para ti»
PRUEBA_AREA("1.8.2 misiones en su pestaña")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
local fmt = string.format

local function abrir(clave)
  N.Emitir("SHOW_OPTIONS", clave)
  RUN_TIMERS(4)
end
local function pagina() return O.page and O.page.key end
local SECCION = O.SectionOf and O.SectionOf("parati")

if (tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1) == 2 then
  PASO("T2: después del /reload, Misiones abre en «Para ti»", function()
    REVISA(SECCION and SECCION == O.SectionOf("rutas"), "«Para ti» y Mis misiones no son de la misma sección")
    abrir("planes")
    REVISA(pagina() == "planes", "no abrió Planes: " .. tostring(pagina()))
    O.SelectSection(SECCION)
    RUN_TIMERS(4)
    print(fmt("PESTANA tras /reload: %s", tostring(pagina())))
    REVISA(pagina() == "parati", "tras /reload, Misiones abrió en «" .. tostring(pagina()) .. "» y no en «Para ti», la última que usaste")
  end)
  PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
  PRUEBA_FIN()
  return
end

PASO("T1: usas «Para ti» y luego vas a Planes", function()
  REVISA(SECCION ~= nil, "no hay sección de «Para ti»")
  abrir("parati")
  REVISA(pagina() == "parati", "no abrió «Para ti»: " .. tostring(pagina()))
  abrir("planes")
  REVISA(pagina() == "planes", "no abrió Planes")
  -- (en la misma sesión ya funcionaba: la memoria de la ventana)
  O.SelectSection(SECCION)
  RUN_TIMERS(4)
  REVISA(pagina() == "parati", "en la misma sesión Misiones no volvió a «Para ti»: " .. tostring(pagina()))
  abrir("planes")
  local u = AlfaCharDB.ui or {}
  local n = 0
  for _ in pairs(type(u.optionsSecciones) == "table" and u.optionsSecciones or {}) do n = n + 1 end
  print(fmt("MEDIDA GUARDADO %d secciones", n))
end)
PRUEBA_FIN()

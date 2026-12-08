-- Entrar a la 1.5.9 con la copia de los datos de hoy, abrir cada página y jugar un rato.
PRUEBA_AREA("1.5.9 con los datos de Toxic")
if JUGADOR_TOXIC then JUGADOR_TOXIC() end
local e0 = #ERRORS
PRUEBA_ENTRAR()
local N = AlfaNucleo
print("errores al entrar: " .. (#ERRORS - e0))
print("modo: " .. tostring(N.Modo()) .. ", esquema " .. tostring(N.Esquema()) .. ", tope " .. tostring(N.Ajuste("nucleo.tope")))
local r = N.RuidoAntes and N.RuidoAntes()
for k, v in pairs(r and r.antes or {}) do print("  antes " .. k .. " = " .. tostring(v)) end
PASO("cada página abre", function()
  for _, p in ipairs(N.Ventana.Paginas()) do
    local n = #ERRORS
    N.Abrir(p.key)
    TIEMPO(1)
    REVISA(#ERRORS == n, "página " .. p.key .. ": " .. tostring(ERRORS[#ERRORS]))
  end
  N.Abrir("inicio")
  TIEMPO(4)
  local f = N.Ventana.Marco()
  if f then local e, l, b, w, h = DUMP(f) SNAPSHOTS["159-datos-inicio"] = { entries = e, l = l, b = b, w = w, h = h } end
end)
PASO("un minuto", function() TIEMPO(30) RUN_TIMERS(5) TIEMPO(20) REVISA(#ERRORS == e0, (#ERRORS - e0) .. " errores: " .. tostring(ERRORS[#ERRORS])) end)
PRUEBA_FIN()
